local M = {}

-- Default configuration
M.config = {
  highlight_group = "Search", -- Default highlight group
  namespace = vim.api.nvim_create_namespace("jsregex"),
}

-- Store active matches
M.active_matches = {}

-- Check if required tools are available
local function check_dependencies()
  -- Check for grep with PCRE support (using ripgrep is preferred)
  local has_rg = vim.fn.executable("rg") == 1
  local has_grep_pcre = vim.fn.executable("grep") == 1
  
  if has_rg then
    return "rg"
  elseif has_grep_pcre then
    return "grep"
  else
    return nil
  end
end

-- Setup function to configure the plugin
function M.setup(opts)
  opts = opts or {}
  M.config = vim.tbl_deep_extend("force", M.config, opts)
  
  -- Create custom highlight group if user provides custom colors
  if opts.highlight then
    vim.api.nvim_set_hl(0, "JSRegexMatch", opts.highlight)
    M.config.highlight_group = "JSRegexMatch"
  end
end

-- Clear all highlights in the current buffer
function M.clear_highlights()
  local bufnr = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_clear_namespace(bufnr, M.config.namespace, 0, -1)
  M.active_matches = {}
end

-- Find and highlight regex matches in the current buffer using JavaScript regex
function M.find_matches(pattern)
  if not pattern or pattern == "" then
    return
  end
  
  local bufnr = vim.api.nvim_get_current_buf()
  
  -- Clear previous highlights
  M.clear_highlights()
  
  -- Check for available tools
  local tool = check_dependencies()
  if not tool then
    vim.notify("Error: Neither 'rg' (ripgrep) nor 'grep' with PCRE support found.\nPlease install ripgrep for JavaScript regex support.", vim.log.levels.ERROR)
    return
  end
  
  -- Get all lines in the buffer
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  
  -- Write buffer content to temporary file
  local tmpfile = vim.fn.tempname()
  vim.fn.writefile(lines, tmpfile)
  
  -- Build command based on available tool
  local cmd
  if tool == "rg" then
    -- ripgrep with PCRE2 support (--pcre2 flag)
    -- -n: show line numbers
    -- -o: only matching parts
    -- --column: show column numbers
    -- --pcre2: use PCRE2 regex engine (JavaScript-like)
    cmd = string.format("rg --pcre2 -n --column -o %s %s", 
      vim.fn.shellescape(pattern), 
      vim.fn.shellescape(tmpfile))
  else
    -- grep with PCRE support
    -- -P: Perl-compatible regex (close to JavaScript)
    -- -n: show line numbers
    -- -o: only matching parts
    cmd = string.format("grep -P -n -o %s %s", 
      vim.fn.shellescape(pattern), 
      vim.fn.shellescape(tmpfile))
  end
  
  -- Execute command
  local output = vim.fn.systemlist(cmd)
  local exit_code = vim.v.shell_error
  
  -- Clean up temp file
  vim.fn.delete(tmpfile)
  
  -- Check for errors
  if exit_code ~= 0 and exit_code ~= 1 then
    vim.notify("Error executing regex: " .. pattern .. "\nMake sure the pattern is valid JavaScript regex syntax.", vim.log.levels.ERROR)
    return
  end
  
  -- If exit code is 1, it means no matches found
  if exit_code == 1 or #output == 0 then
    vim.notify("No matches found", vim.log.levels.WARN)
    return
  end
  
  local match_count = 0
  
  -- Parse output and add highlights
  for _, line in ipairs(output) do
    local line_num, col_num, match_text
    
    if tool == "rg" then
      -- ripgrep format: line:column:match
      line_num, col_num, match_text = line:match("^(%d+):(%d+):(.*)$")
    else
      -- grep format: line:match (no column info)
      line_num, match_text = line:match("^(%d+):(.*)$")
      col_num = nil
    end
    
    if line_num and match_text then
      line_num = tonumber(line_num) - 1 -- Convert to 0-indexed
      
      -- If we don't have column info, search for the match in the line
      local start_col, end_col
      if col_num then
        start_col = tonumber(col_num) - 1 -- Convert to 0-indexed
        end_col = start_col + #match_text
      else
        -- Find the match in the line
        local line_text = lines[line_num + 1]
        start_col = line_text:find(vim.pesc(match_text), 1, true)
        if start_col then
          start_col = start_col - 1 -- Convert to 0-indexed
          end_col = start_col + #match_text
        end
      end
      
      if start_col and end_col then
        -- Add highlight
        vim.api.nvim_buf_add_highlight(
          bufnr,
          M.config.namespace,
          M.config.highlight_group,
          line_num,
          start_col,
          end_col
        )
        
        match_count = match_count + 1
        table.insert(M.active_matches, {
          line = line_num,
          start_col = start_col,
          end_col = end_col,
          text = match_text
        })
      end
    end
  end
  
  if match_count > 0 then
    vim.notify(string.format("Found %d match(es)", match_count), vim.log.levels.INFO)
  else
    vim.notify("No matches found", vim.log.levels.WARN)
  end
end

-- Prompt user for regex pattern and search
function M.search()
  vim.ui.input({
    prompt = "Enter JavaScript regex pattern: ",
    default = "",
  }, function(input)
    if input then
      M.find_matches(input)
    end
  end)
end

-- Command to clear highlights
function M.clear()
  M.clear_highlights()
  vim.notify("Cleared regex highlights", vim.log.levels.INFO)
end

return M
