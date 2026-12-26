# ai-terminals.nvim

[![release](https://img.shields.io/github/v/release/alesima/ai-terminals.nvim)](https://github.com/alesima/ai-terminals.nvim/releases)
[![license](https://img.shields.io/github/license/alesima/ai-terminals.nvim)](LICENSE)

One picker to rule your AI coding CLIs. Toggle **opencode**, **codex**,
**devin**, **claude**, **hermes**, **gemini**, **aider**, **cursor-agent**,
**copilot**, **crush**, **goose** and **pi** from Neovim — and send editor
context (file, selection, diagnostics) straight into the agent's terminal.

Deliberately thin and provider-agnostic: built for people who switch
between coding agents daily. No lock-in, no framework — just toggles
and context, in ~600 lines with zero dependencies.

![demo](docs/demo.gif)

## Why?

Every AI CLI wants to live in your terminal, but each needs its own
keymap, its own toggle logic, its own context plumbing. `ai-terminals.nvim`
gives you one consistent interface for all of them:

- 🔀 **One toggle per agent** (`<leader>ao`, `<leader>ax`, …) plus a unified
  picker (`:AITerminals`)
- 📎 **Send context** — current file, visual selection and diagnostics —
  with `<leader>as` or `:AITerminalsSend`. Works from neo-tree/oil buffers
  too (sends the entry under the cursor)
- 🪟 **Snacks.terminal backend** when available (LazyVim), transparent
  fallback to built-in `:terminal` splits. No hard dependencies.
- ♻️ **Persistent sessions (optional)** — `tmux = true` on an agent runs
  it in a tmux session that survives closing Neovim; reopening reattaches.
  Per-agent `env`, `cwd` (via `opts`) and window `view` also supported
- ✅ `:checkhealth ai-terminals` tells you which CLIs are on your `PATH`;
  toggling a missing CLI fails soft with a clear error (no broken
  terminal), and the picker marks missing agents `(not on PATH)`
- 🧩 Bring your own CLI: any terminal command can be an "agent"

## Requirements

- Neovim >= 0.10
- One or more AI CLIs installed (`opencode`, `codex`, `claude`, …)
- Optional: [snacks.nvim](https://github.com/folke/snacks.nvim) (bundled with
  LazyVim) for floating toggles and enhanced `vim.ui.select`

## Installation

### lazy.nvim (recommended)

```lua
{
  "alesima/ai-terminals.nvim",
  version = "*", -- latest stable release
  event = "VeryLazy",
  opts = {},
}
```

With LazyVim, `opts = {}` calls `setup()` automatically. Without a plugin
manager that handles `opts`, call setup explicitly:

```lua
require("ai-terminals").setup({})
```

### vim.pack

```lua
vim.pack.add({ { src = "https://github.com/alesima/ai-terminals.nvim" } })
```

Works out of the box with defaults (keymaps included) — call
`require("ai-terminals").setup({...})` only to customize.

## Usage

| Key / Command          | Action                                              |
| ---------------------- | --------------------------------------------------- |
| `<leader>ao`           | Toggle opencode                                     |
| `<leader>ax`           | Toggle codex                                         |
| `<leader>ad`           | Toggle devin                                         |
| `<leader>ac`           | Toggle claude                                        |
| `<leader>ah`           | Toggle hermes (Hermes Agent)                         |
| `<leader>as`           | Send file/selection context to the agent (last used, or picker) |
| `:AITerminals`         | Picker with all configured agents                   |
| `:AITerminals gemini`  | Toggle a specific agent directly                    |
| `:AITerminalsSend`     | Send current file context                           |
| `:'<,'>AITerminalsSend`| Send the visual selection (range supported)         |
| `:checkhealth ai-terminals` | Verify which CLIs are installed                |

### Sending context

Place the cursor (or select lines in visual mode) and hit `<leader>as`.
The plugin builds a snippet like this and types it into the agent's
terminal (raw bytes — a trailing newline submits, just like pasting
by hand):

```
File: lua/ai-terminals/init.lua (lines 52-60)
```lua
local opts = vim.tbl_deep_extend(...)
```
Diagnostics:
- [ERROR] line 57: undefined global `foo` (lua_ls)
```

No agent open yet? A picker asks which one to use, then remembers it
(`require("ai-terminals").last`) for the next send. If the terminal
channel is not ready, the snippet is copied to the `+` register instead —
you never lose it.

### Deep opencode integration (optional companion)

`ai-terminals.nvim` is intentionally backend-agnostic: it types plain text
into any TUI. If `opencode` is your daily driver and you want structured
context (`@this`, `@diagnostics`, accept/reject edits inside Neovim),
pair it with
[opencode.nvim](https://github.com/NickvanDyke/opencode.nvim):

```lua
{ "NickvanDyke/opencode.nvim", event = "VeryLazy", config = function()
  vim.keymap.set({ "n", "x" }, "<leader>oa", function()
    require("opencode").ask("@this: ")
  end, { desc = "Ask opencode" })
end }
```

The two plugins complement each other: `ai-terminals.nvim` for uniform
toggles across CLIs, `opencode.nvim` for deep opencode-specific workflows.

## Configuration

```lua
require("ai-terminals").setup({
  terminals = {
    opencode = { cmd = "opencode", desc = "Opencode", key = "<leader>ao", mode = { "n", "t" } },
    -- Opt in to a keymap for an agent that has none by default:
    gemini = { cmd = "gemini", desc = "Gemini CLI", key = "<leader>ag", mode = { "n", "t" } },
    -- Any command can be an agent:
    -- mybot = { cmd = "mybot --tui", desc = "My Bot" },
    -- Persistent tmux-backed session + env + panel view:
    -- opencode = { cmd = "opencode", tmux = true, view = "right", env = { FOO = "bar" } },
  },
  terminal_opts = {
    -- cwd = "/path/to/project", -- default: LazyVim.root() or cwd
    -- win = { position = "float" }, -- passed to Snacks.terminal
  },
  auto_keymaps = true, -- create keymaps from each `key`
  send_key = "<leader>as", -- false to disable the send keymaps
})
```

Defaults ship with twelve agents. Only `opencode`, `codex`, `devin`,
`claude` and `hermes` have keymaps out of the box; the rest (`gemini`, `aider`,
`cursor-agent`, `copilot`, `crush`, `goose`, `pi`) are one picker keystroke
away — add a `key`
whenever you adopt one.

## Lua API

```lua
local ai = require("ai-terminals")

ai.toggle("opencode")      -- show/hide the agent terminal
ai.open("codex")           -- show without ever hiding
ai.pick()                  -- choose an agent from a picker
ai.pick(function(name)     -- choose, then do something with it
  ai.toggle(name)
end)
ai.list()                  -- { "aider", "claude", "codex", ... }
ai.last                    -- last toggled/opened agent (or nil)

ai.send("opencode", "explain this: ...") -- type text into the terminal
ai.send_current()          -- build context from cursor position and send
ai.send_current("claude", { range = { 8, 14 } }) -- explicit line range
ai.status()        -- statusline text for the last agent ("" when none)

require("ai-terminals.context").build() -- "File: ..." snippet ("" if none)
require("ai-terminals.context").build({ range = { 8, 14 } })
```

## Health

```
:checkhealth ai-terminals
```

Reports the module status, which configured CLIs resolve on your `PATH`,
and whether the Snacks backend is active.

## FAQ

## How it compares

|  | ai-terminals.nvim | [folke/sidekick.nvim](https://github.com/folke/sidekick.nvim) | [opencode.nvim](https://github.com/NickvanDyke/opencode.nvim) | [agent-term.nvim](https://github.com/alsi-lawr/agent-term.nvim) |
| --- | --- | --- | --- | --- |
| One interface for many agent CLIs | ✅ | ✅ | opencode only | ✅ |
| Send editor context (file/selection/diagnostics) | ✅ | ✅ | ✅ | ✅ |
| Send from neo-tree/oil buffers | ✅ | — | — | — |
| Zero hard dependencies | ✅ | tmux/zellij optional | Snacks | — |
| Sessions survive editor restarts | ✅ optional (tmux) | ✅ (tmux/zellij) | — | ✅ |
| Next-edit suggestions | ❌ | ✅ | ❌ | ❌ |
| Deep single-provider integration | ❌ | ❌ | ✅ | ❌ |

If you want persistent sessions or next-edit suggestions, use sidekick.
If you live in opencode, pair this with opencode.nvim. This plugin is
the thin uniform layer underneath either choice.

**Does it replace opencode.nvim / codecompanion / avante?**
No. Those are deep, single-provider integrations. This plugin is a thin,
uniform terminal layer across providers — useful on its own, and a good
companion to any of them.

**Which terminal backend is used?**
`Snacks.terminal` if it can be required, otherwise built-in `:terminal`
splits. No hard dependencies.

**My CLI is not in the default list?**
Add it under `terminals` with any `cmd` — the picker, toggle, send and
health check work for every entry.

## Contributing

Issues and PRs are welcome. Please keep it dependency-free and run the
headless test suite before submitting:

```sh
make test
```

It drives context building, diagnostics capping, health checks and a
toggle+send round-trip through the built-in terminal backend — no
plugins required. CI runs the same suite (plus stylua) on Ubuntu.

---

By [Alex Silva](https://github.com/alesima) — fractional CTO & SRE
consultant. More at [alexsilvas.com](https://alexsilvas.com/).

## License

MIT — see [LICENSE](LICENSE).
