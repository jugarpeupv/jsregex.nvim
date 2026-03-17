local M = {}

-- Default configuration
M.config = {
  highlight_group = "Search",
}

-- Setup function to configure the plugin
function M.setup(opts)
  opts = opts or {}
  M.config = vim.tbl_deep_extend("force", M.config, opts)
end

--- Translate a JavaScript/PCRE regex pattern into a Vim "very magic" regex.
---
--- In Vim's \v (very magic) mode, most punctuation has special meaning without
--- needing backslash escaping, which closely matches PCRE/JavaScript semantics.
--- The main remaining differences are:
---   - (?:...)   non-capturing group  -> %(...)
---   - (?=...)   positive lookahead   -> (...)\@=
---   - (?!...)   negative lookahead   -> (...)\@!
---   - (?<=...)  positive lookbehind  -> (...)\@<=
---   - (?<!...)  negative lookbehind  -> (...)\@<!
---   - \b        word boundary        -> (differs in very magic)
---
--- This function does NOT handle every possible PCRE extension (named groups,
--- conditionals, possessive quantifiers, etc.), but it covers the syntax that
--- is used in the vast majority of real-world JavaScript regex patterns.
---
---@param pattern string  A JavaScript/PCRE regex pattern (without delimiters)
---@return string         A Vim regex pattern (prefixed with \v)
function M.js_to_vim_regex(pattern)
  -- We will walk the pattern character by character because we need to
  -- distinguish content inside character classes [...] (where most of these
  -- transformations must NOT apply) from content outside them.

  local result = {}
  local i = 1
  local len = #pattern

  -- Helper: peek at the substring starting at position `pos`.
  local function peek(pos, count)
    return pattern:sub(pos, pos + count - 1)
  end

  -- Helper: find the matching closing paren for the paren at position `pos`.
  -- Respects nesting and escapes. Returns the index of the closing ')'.
  local function find_closing_paren(pos)
    local depth = 1
    local j = pos + 1
    while j <= len do
      local ch = pattern:sub(j, j)
      if ch == "\\" then
        j = j + 2 -- skip escaped char
      elseif ch == "[" then
        -- skip character class contents
        j = j + 1
        if j <= len and pattern:sub(j, j) == "^" then j = j + 1 end
        if j <= len and pattern:sub(j, j) == "]" then j = j + 1 end
        while j <= len and pattern:sub(j, j) ~= "]" do
          if pattern:sub(j, j) == "\\" then j = j + 1 end
          j = j + 1
        end
        j = j + 1 -- skip closing ]
      elseif ch == "(" then
        depth = depth + 1
        j = j + 1
      elseif ch == ")" then
        depth = depth - 1
        if depth == 0 then
          return j
        end
        j = j + 1
      else
        j = j + 1
      end
    end
    return nil -- unmatched
  end

  while i <= len do
    local ch = pattern:sub(i, i)

    -- 1. Escaped characters: pass through mostly as-is
    if ch == "\\" then
      if i + 1 <= len then
        local next_ch = pattern:sub(i + 1, i + 1)

        if next_ch == "b" then
          -- \b word boundary -> Vim's very magic uses < and > for word boundaries
          -- but \b is not equivalent: JS \b matches start OR end of word.
          -- Vim doesn't have a single-char equivalent in very magic; we keep it
          -- as-is because Vim's \v mode does NOT interpret \b as word boundary
          -- (it's backspace). Instead, we have to use a zero-width alternation.
          -- However, a practical approach: many people use \b around a word, like
          -- \bfoo\b. The best Vim translation is <foo> but that requires knowing
          -- the adjacent text. For a general single \b, the best we can do is
          -- use a zero-width assertion: %(\<|\>)
          table.insert(result, "%(\\<|\\>)")
          i = i + 2
        else
          -- Pass through other escapes unchanged (works in very magic for
          -- \d, \w, \s, \D, \W, \S, \n, \t, \1-\9, etc.)
          table.insert(result, "\\" .. next_ch)
          i = i + 2
        end
      else
        -- Trailing backslash, pass through
        table.insert(result, "\\")
        i = i + 1
      end

    -- 2. Character classes [...]: copy verbatim (Vim and JS syntax is nearly identical inside [])
    elseif ch == "[" then
      local class_start = i
      i = i + 1
      -- Handle negation
      if i <= len and pattern:sub(i, i) == "^" then
        i = i + 1
      end
      -- Handle ] as first character in class (literal])
      if i <= len and pattern:sub(i, i) == "]" then
        i = i + 1
      end
      -- Find closing ]
      while i <= len and pattern:sub(i, i) ~= "]" do
        if pattern:sub(i, i) == "\\" and i + 1 <= len then
          i = i + 2 -- skip escaped char inside class
        else
          i = i + 1
        end
      end
      if i <= len then
        i = i + 1 -- skip closing ]
      end
      -- Append the entire character class unchanged
      table.insert(result, pattern:sub(class_start, i - 1))

    -- 3. Groups starting with (? — the main transformation target
    elseif ch == "(" and peek(i + 1, 1) == "?" then
      local after_qmark = peek(i + 2, 1)

      if after_qmark == ":" then
        -- (?:...) -> %(...)
        -- Find the matching closing paren
        local close = find_closing_paren(i)
        if close then
          -- Recursively translate the inner content
          local inner = pattern:sub(i + 3, close - 1)
          local translated_inner = M.js_to_vim_regex(inner):sub(3) -- strip the \v prefix from recursive call
          table.insert(result, "%(" .. translated_inner .. ")")
          i = close + 1
        else
          -- No matching paren, pass through literally
          table.insert(result, "%(")
          i = i + 3
        end

      elseif after_qmark == "=" then
        -- (?=...) -> (...)\@=
        local close = find_closing_paren(i)
        if close then
          local inner = pattern:sub(i + 3, close - 1)
          local translated_inner = M.js_to_vim_regex(inner):sub(3)
          table.insert(result, "(" .. translated_inner .. ")@=")
          i = close + 1
        else
          table.insert(result, "(")
          i = i + 3
        end

      elseif after_qmark == "!" then
        -- (?!...) -> (...)\@!
        local close = find_closing_paren(i)
        if close then
          local inner = pattern:sub(i + 3, close - 1)
          local translated_inner = M.js_to_vim_regex(inner):sub(3)
          table.insert(result, "(" .. translated_inner .. ")@!")
          i = close + 1
        else
          table.insert(result, "(")
          i = i + 3
        end

      elseif after_qmark == "<" then
        local after_angle = peek(i + 3, 1)
        if after_angle == "=" then
          -- (?<=...) -> (...)\@<=
          local close = find_closing_paren(i)
          if close then
            local inner = pattern:sub(i + 4, close - 1)
            local translated_inner = M.js_to_vim_regex(inner):sub(3)
            table.insert(result, "(" .. translated_inner .. ")@<=")
            i = close + 1
          else
            table.insert(result, "(")
            i = i + 4
          end
        elseif after_angle == "!" then
          -- (?<!...) -> (...)\@<!
          local close = find_closing_paren(i)
          if close then
            local inner = pattern:sub(i + 4, close - 1)
            local translated_inner = M.js_to_vim_regex(inner):sub(3)
            table.insert(result, "(" .. translated_inner .. ")@<!")
            i = close + 1
          else
            table.insert(result, "(")
            i = i + 4
          end
        else
          -- Unknown (?<X...) construct (e.g., named groups (?<name>...))
          -- Named capturing groups don't have a direct \v equivalent.
          -- Treat as a regular capturing group, stripping the name.
          local close = find_closing_paren(i)
          if close then
            -- Find the closing > for the name
            local name_end = pattern:find(">", i + 3, true)
            if name_end and name_end < close then
              local inner = pattern:sub(name_end + 1, close - 1)
              local translated_inner = M.js_to_vim_regex(inner):sub(3)
              table.insert(result, "(" .. translated_inner .. ")")
              i = close + 1
            else
              -- Malformed, pass through as capturing group
              table.insert(result, "(")
              i = i + 2
            end
          else
            table.insert(result, "(")
            i = i + 2
          end
        end

      else
        -- Unknown (? construct, pass through as literal open paren
        table.insert(result, "(")
        i = i + 1
      end

    -- 4. Lazy/non-greedy quantifiers: *? +? ?? {n,m}?
    --    In PCRE, appending ? to a quantifier makes it non-greedy.
    --    In Vim very magic, the non-greedy equivalents are:
    --      *?    ->  {-}
    --      +?    ->  {-1,}
    --      ??    ->  {-0,1}
    --      {n,m}? -> {-n,m}
    elseif ch == "?" and i > 1 then
      local prev = result[#result]
      if prev == "*" then
        result[#result] = "{-}"
        i = i + 1
      elseif prev == "+" then
        result[#result] = "{-1,}"
        i = i + 1
      elseif prev == "?" then
        result[#result] = "{-0,1}"
        i = i + 1
      elseif prev and prev:sub(-1) == "}" and prev:match("{%d") then
        -- {n,m}? -> {-n,m}  — insert a - after the opening {
        result[#result] = "{-" .. prev:sub(2)
        i = i + 1
      else
        -- Standalone ? — pass through (it's a regular zero-or-one quantifier)
        table.insert(result, ch)
        i = i + 1
      end

    -- 5. Curly brace quantifiers: capture {n}, {n,}, {n,m} as a single token
    --    so that lazy ? detection (above) can see the whole quantifier as one
    --    entry in the result table.
    elseif ch == "{" then
      local brace_end = pattern:find("}", i, true)
      if brace_end then
        local inside = pattern:sub(i + 1, brace_end - 1)
        if inside:match("^%d+,?%d*$") then
          -- Valid quantifier like {3}, {3,}, {3,5}
          table.insert(result, pattern:sub(i, brace_end))
          i = brace_end + 1
        else
          -- Not a quantifier: escape { so Vim doesn't treat it as special
          table.insert(result, "\\{")
          i = i + 1
        end
      else
        -- No closing } found: escape the lone {
        table.insert(result, "\\{")
        i = i + 1
      end

    -- 6. Regular characters: pass through, but escape characters that are
    --    special in Vim's \v (very magic) mode but literal in JS regex.
    --    In \v mode, ALL non-word characters are treated as metacharacters.
    --    The following are special in \v but have no special meaning in JS:
    --      =  synonym for ? (zero-or-one quantifier)
    --      <  word-boundary start
    --      >  word-boundary end
    --      ~  matches last substitute string
    --      &  same as \& (not special in JS outside replacement strings)
    --      @  used for lookaround assertions (\@=, \@!, etc.)
    --      %  prefix for non-capturing groups, special positions, etc.
    --      }  closes a quantifier block (literal { is handled in branch 5)
    else
      if ch == "=" or ch == "<" or ch == ">" or ch == "~" or ch == "&" or ch == "@" or ch == "%" or ch == "}" then
        table.insert(result, "\\" .. ch)
      else
        table.insert(result, ch)
      end
      i = i + 1
    end
  end

  return "\\v" .. table.concat(result)
end

--- Execute a search using the translated Vim regex pattern.
--- Sets the search register and triggers hlsearch so that native n/N work.
---
---@param pattern string  A JavaScript/PCRE regex pattern
function M.find_matches(pattern)
  if not pattern or pattern == "" then
    return
  end

  -- Translate to Vim regex
  local vim_pattern = M.js_to_vim_regex(pattern)

  -- Set the search register so n/N, hlsearch, etc. all work natively
  vim.fn.setreg("/", vim_pattern)

  -- Turn on highlighting
  vim.opt.hlsearch = true

  -- Jump to the next match from the current cursor position (like pressing /)
  -- We use pcall because the pattern might still be invalid in Vim's engine
  local ok, err = pcall(vim.cmd, "normal! n")
  if not ok then
    local err_str = tostring(err)
    -- E486 means no match was found — not an error in the pattern itself
    if err_str:find("E486") then
      vim.notify("No matches found: " .. pattern, vim.log.levels.WARN)
      return
    end
    vim.fn.setreg("/", "")
    vim.notify(
      "Invalid pattern: " .. pattern .. "\n" .. err_str,
      vim.log.levels.ERROR
    )
    return
  end

  vim.notify("JS regex: " .. pattern .. "  ->  Vim: " .. vim_pattern, vim.log.levels.INFO)
end

-- Prompt user for regex pattern and search
function M.search()
  vim.ui.input({
    prompt = "JS regex> ",
    default = "",
  }, function(input)
    if input then
      M.find_matches(input)
    end
  end)
end

-- Clear the search highlighting (equivalent of :nohlsearch)
function M.clear()
  vim.cmd("nohlsearch")
  vim.fn.setreg("/", "")
  vim.notify("Cleared regex search", vim.log.levels.INFO)
end

return M
