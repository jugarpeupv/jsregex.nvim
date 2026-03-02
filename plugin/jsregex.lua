-- Auto-load the plugin and create user commands

if vim.g.loaded_jsregex then
  return
end
vim.g.loaded_jsregex = true

-- Create user commands
vim.api.nvim_create_user_command("JSRegexSearch", function()
  require("jsregex").search()
end, { desc = "Search buffer with regex pattern" })

vim.api.nvim_create_user_command("JSRegexClear", function()
  require("jsregex").clear()
end, { desc = "Clear regex highlights" })
