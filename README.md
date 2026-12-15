# ai-terminals.nvim

Toggle unificado para CLIs de IA no Neovim: **opencode**, **codex**, **devin**, **claude**, **gemini**, **aider**, **cursor**, **copilot** (e qualquer outro CLI).

Usa `Snacks.terminal` quando disponível (LazyVim), com fallback para `:terminal` puro. Picker via `vim.ui.select` — funciona com snacks.picker, telescope, fzf-lua automaticamente.

## Instalação (lazy.nvim)

```lua
{
  "alesima/ai-terminals.nvim",
  event = "VeryLazy",
  opts = {
    -- terminals = {
    --   opencode = { cmd = "opencode", desc = "Opencode", key = "<leader>ao" },
    --   codex = { cmd = "codex", desc = "Codex", key = "<leader>ax" },
    --   devin = { cmd = "devin", desc = "Devin", key = "<leader>ad" },
    --   claude = { cmd = "claude", desc = "Claude Code", key = "<leader>ac" },
    -- },
  },
}
```

Com LazyVim + `opts`, o `setup()` é chamado automaticamente. Sem lazy, chame `require("ai-terminals").setup()`.

## Uso

| Atalho / comando | Ação |
|---|---|
| `<leader>ao` | Toggle opencode |
| `<leader>ax` | Toggle codex |
| `<leader>ad` | Toggle devin |
| `<leader>ac` | Toggle claude |
| `:AITerminals` | Picker com todos os agentes |
| `:AITerminals gemini` | Toggle direto de um agente (vale p/ aider, cursor, copilot...) |
| `:checkhealth ai-terminals` | Verifica se os CLIs estão no PATH |

## Configuração

```lua
require("ai-terminals").setup({
  terminals = {
    opencode = { cmd = "opencode", desc = "Opencode", key = "<leader>ao", mode = { "n", "t" } },
    gemini = { cmd = "gemini", desc = "Gemini CLI", key = "<leader>ag", mode = { "n", "t" } }, -- opt-in: sem key por default
  },
  terminal_opts = {
    -- cwd = "/projeto", -- default: LazyVim.root() ou cwd
    -- win = { position = "float" },
  },
  auto_keymaps = true,
})
```

## API Lua

```lua
require("ai-terminals").toggle("opencode")
require("ai-terminals").pick()
require("ai-terminals").list() -- { "aider", "claude", "codex", "copilot", "cursor", "devin", "gemini", "opencode" }
```

## Licença

MIT
