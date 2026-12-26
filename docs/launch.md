# Launch plan — DO NOT POST YET

Launch window: **mid-February 2027**, independent of the awesome-neovim
PR (#2704) merge state.

## Gate: r/neovim Rule 10/11

r/neovim rules (updated Oct 2026):

- **Rule 10 — No day-one plugin announcements.** Announced projects must
  show at least two months of sustained commit history. This repo was
  created 2026-12-15, so a launch post today would be removed.
- **Rule 11 — Disclose AI involvement.** The initial implementation was
  written with an AI coding assistant and reviewed/tested by the author.
  The post below includes that disclosure.

Plan: keep shipping (fixes, docs, GIF demo, user feedback), then post
around mid-February 2027 with real usage history. Until then, visibility
via GitHub, personal blog / X / LinkedIn, and dev.to is fine.

Posting checklist (day of launch):

- [ ] ≥ 2 months of commits visible on main
- [ ] `docs/demo.gif` renders on the GitHub README
- [ ] Latest release tagged (notes mention what's new since v0.3.0)
- [ ] Flair set to **Plugin**
- [ ] AI disclosure included (already in body below — keep it)
- [ ] Reply to comments in the first few hours

## Reddit post

Title:

ai-terminals.nvim — one toggle + context sending for opencode, codex, claude, gemini and friends

Body (markdown):

I kept adding one-off keymaps for every AI CLI (opencode, codex, devin,
claude…) until my config looked like a keymap graveyard, so I extracted
the pattern into a small plugin: **ai-terminals.nvim**.

What it does:

- One toggle per agent (`<leader>ao`, `<leader>ax`, `<leader>ad`,
  `<leader>ac`, `<leader>ah` for hermes) plus a unified picker
  (`:AITerminals`) — 12 agents out of the box, any command can be added
  as an agent
- Send editor context (file ref, visual selection, diagnostics) straight
  into the agent's terminal with `<leader>as` / `:AITerminalsSend`
- Snacks.terminal backend when available, built-in `:terminal` fallback —
  zero hard dependencies
- Optional tmux-backed sessions (`tmux = true`) that survive closing
  Neovim; reopening reattaches to the same agent process
- `:checkhealth ai-terminals` tells you which CLIs are actually on PATH

It's deliberately thin: plain text into any TUI, no lock-in to one
provider. If opencode is your daily driver, it pairs well with
opencode.nvim for the deep stuff (`@this`, accept/reject edits).

Demo:

![demo](https://github.com/alesima/ai-terminals.nvim/raw/main/docs/demo.gif)

```lua
{ "alesima/ai-terminals.nvim", version = "*", event = "VeryLazy", opts = {} }
```

Repo: https://github.com/alesima/ai-terminals.nvim — issues and PRs welcome!

---
*AI involvement disclosure (per r/neovim Rule 11): the initial
implementation was drafted with an AI coding assistant and then reviewed,
tested (`nvim --headless`) and iterated on by me. Ongoing maintenance and
feature decisions are mine.*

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
