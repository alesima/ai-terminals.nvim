# Launch drafts — DO NOT POST YET

Launch window: **mid-February 2027**, independent of the awesome-neovim
PR (#2704) merge state. The r/neovim post lives in `../reddit-post.md`
(Rule 10/11 checklist). These drafts cover X and dev.to/blog.

## X thread

1/ I kept adding one-off keymaps for every AI coding CLI — opencode,
codex, claude, hermes… — until my config was a keymap graveyard.

So I extracted the pattern: ai-terminals.nvim. One toggle + context
sending for 12 agents, zero dependencies. 🧵 [demo gif]

2/ The idea is deliberately boring: a thin, provider-agnostic layer.
<leader>ao toggles opencode, <leader>ax toggles codex, <leader>as sends
the current file, selection and diagnostics into the agent's terminal.
Switch agents daily without reconfiguring anything.

3/ Details people ask about:
• Snacks.terminal backend, built-in :terminal fallback
• Works from neo-tree/oil buffers (sends the entry under the cursor)
• Missing CLIs fail soft with a clear error — no broken terminals
• :checkhealth shows what's actually on your PATH

4/ It's ~500 lines of Lua, MIT, tested headless in CI. Built in the
open using the agents it toggles, which felt appropriate.

Repo + demo: https://github.com/alesima/ai-terminals.nvim

5/ If you switch between opencode/codex/claude/hermes daily, this is
for you. Issues and PRs welcome — gripes about missing agents
especially (presets are one line).

## dev.to / blog article (full draft)

# One toggle for every AI coding agent in Neovim

Every AI coding CLI wants to live in your terminal, but each one wants
its own keymap, its own toggle logic, and its own way of receiving
context. After the third hand-rolled Snacks.terminal mapping, I
extracted the pattern into a small plugin: **ai-terminals.nvim**.

## What it does

- One toggle per agent — opencode, codex, devin, claude, hermes,
  gemini, aider, cursor-agent, copilot, crush, goose, pi — plus a
  unified picker (`:AITerminals`). Any command can be an agent.
- Send editor context with `<leader>as`: current file, visual
  selection (capped, with an omission note on huge ranges) and
  diagnostics (capped at 20) go straight into the agent's terminal.
  Works from neo-tree/oil buffers too — it sends the entry under the
  cursor.
- Missing CLIs fail soft with a clear error instead of a broken
  terminal; the picker marks them `(not on PATH)`.
- Snacks.terminal when available (LazyVim), built-in `:terminal`
  fallback otherwise. `:checkhealth ai-terminals` tells you what is
  actually installed.

[demo gif]

## What it deliberately is not

Session persistence is opt-in per agent (`tmux = true`): the agent
keeps running in tmux when you close Neovim, and reopening reattaches.
Still no next-edit suggestions and no single-provider lock-in. If you
want those, use sidekick.nvim or a deep integration like
opencode.nvim — this plugin pairs well with either as the uniform
toggle/context layer underneath.

## Install

```lua
{ "alesima/ai-terminals.nvim", version = "*", event = "VeryLazy", opts = {} }
```

Works out of the box; `setup()` is only for customization.

Repo: https://github.com/alesima/ai-terminals.nvim — issues and PRs
welcome, especially new agent presets (one line each).

---
*Built with AI assistance: the initial implementation was drafted with
an AI coding assistant, then reviewed, tested headlessly (20 checks in
CI) and iterated on by me. Maintenance and feature decisions are mine.*
