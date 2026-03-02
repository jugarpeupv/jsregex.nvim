# jsregex.nvim

A Neovim plugin to search and highlight **JavaScript-style regex patterns** in the current buffer.

## Features

- 🔍 Interactive regex search using `vim.ui.input`
- 🎨 Configurable highlight colors
- ⚡ Real-time highlighting of all matches in the buffer
- 🧹 Easy clear command to remove highlights
- ✨ **True JavaScript/PCRE regex syntax** (not Vim regex!)

## Requirements

This plugin requires **one** of the following tools to be installed:

- **ripgrep** (`rg`) - Recommended for best performance and accuracy
- **grep** with PCRE support (`grep -P`)

### Installing ripgrep

```bash
# macOS
brew install ripgrep

# Ubuntu/Debian
apt install ripgrep

# Arch Linux
pacman -S ripgrep

# Or via cargo
cargo install ripgrep
```

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "jsregex.nvim",
  dir = "~/projects/jsregex.nvim",  -- Local development path
  config = function()
    require("jsregex").setup({
      -- Optional: customize highlight colors
      highlight = {
        bg = "#ff6b6b",  -- Background color
        fg = "#ffffff",  -- Foreground (text) color
      }
    })
  end,
}
```

### Using [packer.nvim](https://github.com/wq012/packer.nvim)

```lua
use {
  "~/projects/jsregex.nvim",
  config = function()
    require("jsregex").setup()
  end
}
```

### Using [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug '~/projects/jsregex.nvim'
```

Then in your `init.lua`:
```lua
require("jsregex").setup()
```

## Usage

### Commands

- `:JSRegexSearch` - Prompts for a regex pattern and highlights all matches
- `:JSRegexClear` - Clears all regex highlights

### Lua API

```lua
local jsregex = require("jsregex")

-- Search with a specific pattern
jsregex.find_matches("\\w\\+")

-- Prompt user for pattern
jsregex.search()

-- Clear highlights
jsregex.clear_highlights()
```

### Keybindings (Optional)

Add to your Neovim config:

```lua
vim.keymap.set("n", "<leader>rs", "<cmd>JSRegexSearch<cr>", { desc = "Regex search" })
vim.keymap.set("n", "<leader>rc", "<cmd>JSRegexClear<cr>", { desc = "Clear regex highlights" })
```

## Configuration

### Default Configuration

```lua
require("jsregex").setup({
  highlight_group = "Search",  -- Use Neovim's default Search highlight
})
```

### Custom Highlight Colors

```lua
require("jsregex").setup({
  highlight = {
    bg = "#ff6b6b",     -- Red background
    fg = "#ffffff",     -- White text
    bold = true,        -- Bold text
    italic = false,     -- Italic text
    underline = false,  -- Underline text
  }
})
```

### Using Existing Highlight Groups

```lua
require("jsregex").setup({
  highlight_group = "IncSearch",  -- Use a different built-in highlight group
})
```

Available built-in highlight groups:
- `Search` - Default search highlight (yellow/orange background)
- `IncSearch` - Incremental search highlight (usually brighter)
- `Visual` - Visual mode selection
- `CursorLine` - Current line highlight
- `ErrorMsg` - Error message highlight (red)
- `WarningMsg` - Warning message highlight (orange)

## Examples

### Basic Search

1. Open a file in Neovim
2. Run `:JSRegexSearch`
3. Enter a pattern like `function` or `\w\+`
4. All matches will be highlighted

### Clear Highlights

Run `:JSRegexClear` to remove all highlights.

### Pattern Examples

This plugin uses **JavaScript/PCRE regex syntax**:

- `\w+` - Match one or more word characters
- `function` - Match the literal word "function"
- `\d{3}` - Match exactly 3 digits
- `^\s*$` - Match empty lines (with optional whitespace)
- `https?://` - Match http or https URLs
- `(['"])(.*?)\1` - Match quoted strings with backreferences
- `(?:non)?capturing` - Non-capturing groups
- `(?<=@)\w+` - Positive lookbehind
- `\b\w+\b` - Word boundaries

### Real-World Example

To find `SONAR_PROJECT_KEY` with quoted values:

```regex
SONAR_PROJECT_KEY:\s*(['"])(.*?)\1
```

This matches:
- `SONAR_PROJECT_KEY: 'value'`
- `SONAR_PROJECT_KEY: "value"`
- And captures the quote type and content!

## JavaScript Regex vs Vim Regex

This plugin uses **JavaScript/PCRE regex syntax**, NOT Vim regex. Here are the key differences:

| Feature | JavaScript (This Plugin) | Vim Regex |
|---------|--------------------------|-----------|
| One or more | `+` | `\+` |
| Zero or one | `?` | `\?` |
| Exactly N | `{3}` | `\{3\}` |
| Capture group | `(group)` | `\(group\)` |
| Backreference | `\1` | `\1` |
| Word character | `\w` | `\w` |
| Digit | `\d` | `\d` |
| Whitespace | `\s` | `\s` |
| Lookbehind | `(?<=...)` | Not supported |
| Non-capturing | `(?:...)` | `\%(...)` |

**No escaping needed!** Just use JavaScript regex syntax directly.

## Development

To modify the plugin:

1. Edit files in `~/projects/jsregex.nvim/`
2. Reload Neovim or run `:source %` in the file you edited
3. Test with `:JSRegexSearch`

## License

MIT

## Contributing

This is a personal project, but feel free to fork and modify!
