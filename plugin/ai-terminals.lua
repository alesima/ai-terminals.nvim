-- Zero-config entry point: apply defaults when sourced (vim.pack /
-- packadd users). Managers passing `opts` (lazy.nvim) call setup()
-- again on load, overriding these defaults with user configuration.
if vim.g.loaded_ai_terminals then
  return
end
vim.g.loaded_ai_terminals = 1

require("ai-terminals").setup()
