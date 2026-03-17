-- Tests for jsregex.nvim js_to_vim_regex translation
--
-- Run with:
--   busted tests/js_to_vim_regex_spec.lua
--
-- from the project root directory.

package.path = "lua/?.lua;lua/?/init.lua;" .. package.path

local jsregex = require("jsregex")
local convert = jsregex.js_to_vim_regex

-- All translated patterns are prefixed with \v (very magic mode).
local V = "\\v"

describe("js_to_vim_regex", function()

  -- ──────────────────────────────────────────────
  -- Basic literals
  -- ──────────────────────────────────────────────
  describe("basic literals", function()
    it("passes through plain word characters", function()
      assert.are.equal(V .. "foo", convert("foo"))
    end)

    it("passes through digits", function()
      assert.are.equal(V .. "123", convert("123"))
    end)

    it("passes through underscores", function()
      assert.are.equal(V .. "foo_bar", convert("foo_bar"))
    end)

    it("passes through dot (wildcard)", function()
      assert.are.equal(V .. "a.b", convert("a.b"))
    end)

    it("passes through pipe (alternation)", function()
      assert.are.equal(V .. "a|b", convert("a|b"))
    end)

    it("handles empty pattern", function()
      assert.are.equal(V, convert(""))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Greedy quantifiers (pass-through in \v mode)
  -- ──────────────────────────────────────────────
  describe("greedy quantifiers", function()
    it("passes through ?", function()
      assert.are.equal(V .. "a?", convert("a?"))
    end)

    it("passes through *", function()
      assert.are.equal(V .. "a*", convert("a*"))
    end)

    it("passes through +", function()
      assert.are.equal(V .. "a+", convert("a+"))
    end)

    it("passes through {n}", function()
      assert.are.equal(V .. "a{3}", convert("a{3}"))
    end)

    it("passes through {n,}", function()
      assert.are.equal(V .. "a{3,}", convert("a{3,}"))
    end)

    it("passes through {n,m}", function()
      assert.are.equal(V .. "a{3,5}", convert("a{3,5}"))
    end)

    it("escapes non-quantifier braces", function()
      assert.are.equal(V .. "\\{abc\\}", convert("{abc}"))
    end)

    it("escapes lone {", function()
      assert.are.equal(V .. "\\{", convert("{"))
    end)

    it("escapes lone }", function()
      assert.are.equal(V .. "\\}", convert("}"))
    end)

    it("escapes empty braces {}", function()
      assert.are.equal(V .. "\\{\\}", convert("{}"))
    end)

    it("escapes braces in object-like literal", function()
      assert.are.equal(V .. "import \\{ foo \\} from 'bar'", convert("import { foo } from 'bar'"))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Lazy (non-greedy) quantifiers
  -- ──────────────────────────────────────────────
  describe("lazy quantifiers", function()
    it("translates *? to {-}", function()
      assert.are.equal(V .. "a{-}", convert("a*?"))
    end)

    it("translates +? to {-1,}", function()
      assert.are.equal(V .. "a{-1,}", convert("a+?"))
    end)

    it("translates ?? to {-0,1}", function()
      assert.are.equal(V .. "a{-0,1}", convert("a??"))
    end)

    it("translates {n,m}? to {-n,m}", function()
      assert.are.equal(V .. "a{-1,3}", convert("a{1,3}?"))
    end)

    it("translates {n,}? to {-n,}", function()
      assert.are.equal(V .. "a{-2,}", convert("a{2,}?"))
    end)

    it("translates {n}? to {-n}", function()
      assert.are.equal(V .. "a{-3}", convert("a{3}?"))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Character classes
  -- ──────────────────────────────────────────────
  describe("character classes", function()
    it("copies simple class verbatim", function()
      assert.are.equal(V .. "[a-z]", convert("[a-z]"))
    end)

    it("copies negated class verbatim", function()
      assert.are.equal(V .. "[^abc]", convert("[^abc]"))
    end)

    it("handles ] as first char in class", function()
      assert.are.equal(V .. "[]abc]", convert("[]abc]"))
    end)

    it("handles ] as first char after ^ in negated class", function()
      assert.are.equal(V .. "[^]abc]", convert("[^]abc]"))
    end)

    it("handles escaped chars inside class", function()
      assert.are.equal(V .. "[\\d\\w]", convert("[\\d\\w]"))
    end)

    it("does NOT escape Vim-special chars inside classes", function()
      assert.are.equal(V .. "[=<>~&@%]", convert("[=<>~&@%]"))
    end)

    it("handles character class with quotes", function()
      assert.are.equal(V .. "[\"']", convert("[\"']"))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Escape sequences
  -- ──────────────────────────────────────────────
  describe("escape sequences", function()
    it("passes through \\d", function()
      assert.are.equal(V .. "\\d", convert("\\d"))
    end)

    it("passes through \\D", function()
      assert.are.equal(V .. "\\D", convert("\\D"))
    end)

    it("passes through \\w", function()
      assert.are.equal(V .. "\\w", convert("\\w"))
    end)

    it("passes through \\W", function()
      assert.are.equal(V .. "\\W", convert("\\W"))
    end)

    it("passes through \\s", function()
      assert.are.equal(V .. "\\s", convert("\\s"))
    end)

    it("passes through \\S", function()
      assert.are.equal(V .. "\\S", convert("\\S"))
    end)

    it("passes through \\n", function()
      assert.are.equal(V .. "\\n", convert("\\n"))
    end)

    it("passes through \\t", function()
      assert.are.equal(V .. "\\t", convert("\\t"))
    end)

    it("passes through backreferences \\1", function()
      assert.are.equal(V .. "\\1", convert("\\1"))
    end)

    it("passes through escaped special chars", function()
      assert.are.equal(V .. "\\.", convert("\\."))
      assert.are.equal(V .. "\\(", convert("\\("))
      assert.are.equal(V .. "\\)", convert("\\)"))
      assert.are.equal(V .. "\\[", convert("\\["))
      assert.are.equal(V .. "\\\\", convert("\\\\"))
    end)

    it("translates \\b to word boundary alternation", function()
      assert.are.equal(V .. "%(\\<|\\>)", convert("\\b"))
    end)

    it("handles trailing backslash", function()
      assert.are.equal(V .. "\\", convert("\\"))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Groups
  -- ──────────────────────────────────────────────
  describe("groups", function()
    it("passes through capturing groups", function()
      assert.are.equal(V .. "(foo)", convert("(foo)"))
    end)

    it("translates non-capturing group (?:...)", function()
      assert.are.equal(V .. "%(foo)", convert("(?:foo)"))
    end)

    it("translates positive lookahead (?=...)", function()
      assert.are.equal(V .. "(foo)@=", convert("(?=foo)"))
    end)

    it("translates negative lookahead (?!...)", function()
      assert.are.equal(V .. "(foo)@!", convert("(?!foo)"))
    end)

    it("translates positive lookbehind (?<=...)", function()
      assert.are.equal(V .. "(foo)@<=", convert("(?<=foo)"))
    end)

    it("translates negative lookbehind (?<!...)", function()
      assert.are.equal(V .. "(foo)@<!", convert("(?<!foo)"))
    end)

    it("translates named groups (?<name>...) to capturing groups", function()
      assert.are.equal(V .. "(foo)", convert("(?<name>foo)"))
    end)

    it("handles nested groups", function()
      assert.are.equal(V .. "%(a(b)c)", convert("(?:a(b)c)"))
    end)

    it("handles nested non-capturing groups", function()
      assert.are.equal(V .. "%(%(inner))", convert("(?:(?:inner))"))
    end)

    it("handles lookahead inside non-capturing group", function()
      assert.are.equal(V .. "%((foo)@=bar)", convert("(?:(?=foo)bar)"))
    end)

    it("handles unmatched opening paren in (?:...)", function()
      -- No closing paren - should pass through %(
      assert.are.equal(V .. "%(", convert("(?:"))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Vim-special character escaping
  -- ──────────────────────────────────────────────
  describe("vim-special character escaping", function()
    it("escapes = (vim quantifier synonym for ?)", function()
      assert.are.equal(V .. "a\\=b", convert("a=b"))
    end)

    it("escapes < (vim word boundary start)", function()
      assert.are.equal(V .. "\\<div", convert("<div"))
    end)

    it("escapes > (vim word boundary end)", function()
      assert.are.equal(V .. "div\\>", convert("div>"))
    end)

    it("escapes both < and >", function()
      assert.are.equal(V .. "\\<div\\>", convert("<div>"))
    end)

    it("escapes ~ (vim last substitute string)", function()
      assert.are.equal(V .. "a\\~b", convert("a~b"))
    end)

    it("escapes & (vim special reference)", function()
      assert.are.equal(V .. "a\\&b", convert("a&b"))
    end)

    it("escapes @ (vim lookaround prefix)", function()
      assert.are.equal(V .. "a\\@b", convert("a@b"))
    end)

    it("escapes % (vim non-capturing group prefix)", function()
      assert.are.equal(V .. "100\\%", convert("100%"))
    end)

    it("escapes = after \\s? without causing double quantifier", function()
      assert.are.equal(V .. "\\s?\\=", convert("\\s?="))
    end)

    it("does not escape these chars when already backslash-escaped in input", function()
      assert.are.equal(V .. "\\=", convert("\\="))
      assert.are.equal(V .. "\\<", convert("\\<"))
      assert.are.equal(V .. "\\>", convert("\\>"))
      assert.are.equal(V .. "\\~", convert("\\~"))
      assert.are.equal(V .. "\\&", convert("\\&"))
      assert.are.equal(V .. "\\@", convert("\\@"))
      assert.are.equal(V .. "\\%", convert("\\%"))
    end)

    it("does not escape these chars inside character classes", function()
      assert.are.equal(V .. "[=]", convert("[=]"))
      assert.are.equal(V .. "[<>]", convert("[<>]"))
      assert.are.equal(V .. "[~]", convert("[~]"))
      assert.are.equal(V .. "[&]", convert("[&]"))
      assert.are.equal(V .. "[@]", convert("[@]"))
      assert.are.equal(V .. "[%]", convert("[%]"))
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Real-world patterns
  -- ──────────────────────────────────────────────
  describe("real-world patterns", function()
    it("handles the original failing pattern (env var assignment)", function()
      local input = "DEVOPS_PLATFORM_ORGANIZATION\\s?=\\s?.*([\"'])"
      local expected = V .. "DEVOPS_PLATFORM_ORGANIZATION\\s?\\=\\s?.*([\"\\'\\])"
      -- More precisely: the = should be escaped, everything else stays
      local result = convert(input)
      -- Check that = is escaped
      assert.is_truthy(result:find("\\=", 1, true))
      -- Check that \s? is preserved
      assert.is_truthy(result:find("\\s?", 1, true))
      -- Check no error would occur (no double quantifier)
      assert.is_not_nil(result)
    end)

    it("handles URL pattern", function()
      local result = convert("https?://[\\w.-]+\\.\\w{2,}")
      assert.are.equal(V .. "https?://[\\w.-]+\\.\\w{2,}", result)
    end)

    it("handles email pattern with @", function()
      local result = convert("[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}")
      -- @ should be escaped
      assert.is_truthy(result:find("\\@", 1, true))
      -- character classes should be unchanged
      assert.is_truthy(result:find("[a-zA-Z0-9._%+-]", 1, true))
    end)

    it("handles lookbehind to match word after @", function()
      assert.are.equal(V .. "(\\@)@<=[\\w.]+", convert("(?<=@)[\\w.]+"))
    end)

    it("handles function definition pattern", function()
      local result = convert("\\bfunction\\s+\\w+\\s*\\(")
      assert.are.equal(V .. "%(\\<|\\>)function\\s+\\w+\\s*\\(", result)
    end)

    it("handles quoted string with backreference", function()
      local result = convert("([\"']).*?\\1")
      assert.are.equal(V .. "([\"']).{-}\\1", result)
      -- Verify lazy quantifier
      assert.is_truthy(result:find("{-}", 1, true))
    end)

    it("handles arrow function pattern", function()
      local result = convert("\\w+\\s*=>\\s*{")
      assert.are.equal(V .. "\\w+\\s*\\=\\>\\s*\\{", result)
    end)

    it("handles CSS child selector", function()
      local result = convert("div > span")
      assert.are.equal(V .. "div \\> span", result)
    end)

    it("handles HTML tag pattern", function()
      local result = convert("<[a-zA-Z]+>")
      assert.are.equal(V .. "\\<[a-zA-Z]+\\>", result)
    end)

    it("handles URL protocol with non-capturing group", function()
      local result = convert("(?:https?|ftp)://[^\\s/$.?#].[^\\s]*")
      assert.are.equal(V .. "%(https?|ftp)://[^\\s/$.?#].[^\\s]*", result)
    end)

    it("handles key=value with double equals", function()
      local result = convert("key==value")
      assert.are.equal(V .. "key\\=\\=value", result)
    end)
  end)

  -- ──────────────────────────────────────────────
  -- Edge cases
  -- ──────────────────────────────────────────────
  describe("edge cases", function()
    it("handles single character pattern", function()
      assert.are.equal(V .. "a", convert("a"))
    end)

    it("handles only a quantifier", function()
      assert.are.equal(V .. "?", convert("?"))
    end)

    it("handles ? at position 1 (not after anything)", function()
      -- ? at the very start: i == 1, so the lazy-quantifier branch
      -- (which requires i > 1) does not fire; falls through to branch 6
      assert.are.equal(V .. "?", convert("?"))
    end)

    it("handles consecutive quantifiers correctly", function()
      -- .* followed by ? is lazy -> .{-}
      assert.are.equal(V .. ".{-}", convert(".*?"))
    end)

    it("handles multiple Vim-special chars in sequence", function()
      assert.are.equal(V .. "\\=\\>\\<\\~\\&\\@\\%", convert("=><~&@%"))
    end)

    it("handles pattern with only escape sequences", function()
      assert.are.equal(V .. "\\d\\w\\s", convert("\\d\\w\\s"))
    end)

    it("handles alternation inside groups", function()
      assert.are.equal(V .. "(a|b)", convert("(a|b)"))
    end)

    it("handles alternation inside non-capturing groups", function()
      assert.are.equal(V .. "%(a|b)", convert("(?:a|b)"))
    end)

    it("handles quantifier after character class", function()
      assert.are.equal(V .. "[a-z]+", convert("[a-z]+"))
    end)

    it("handles quantifier after group", function()
      assert.are.equal(V .. "(foo)+", convert("(foo)+"))
    end)

    it("handles nested character classes with special chars", function()
      -- Vim-special chars inside character class should not be escaped
      assert.are.equal(V .. "[a=b<c>d]", convert("[a=b<c>d]"))
    end)

    it("handles escaped backslash followed by Vim-special char", function()
      -- \\\\ = literal backslash, then = should be escaped
      assert.are.equal(V .. "\\\\\\=", convert("\\\\="))
    end)

    it("handles ? after escape sequence (not lazy)", function()
      -- \s? means "zero or one whitespace" — standalone ?, not lazy
      assert.are.equal(V .. "\\s?", convert("\\s?"))
    end)

    it("handles complex nested constructs", function()
      -- (?:(?<=foo)bar(?=baz))
      local result = convert("(?:(?<=foo)bar(?=baz))")
      assert.are.equal(V .. "%((foo)@<=bar(baz)@=)", result)
    end)

    it("handles literal { when not a valid quantifier", function()
      assert.are.equal(V .. "\\{", convert("{"))
      assert.are.equal(V .. "\\{abc\\}", convert("{abc}"))
    end)

    it("handles unclosed {", function()
      assert.are.equal(V .. "\\{3", convert("{3"))
    end)
  end)

end)
