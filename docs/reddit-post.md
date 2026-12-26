# Reddit launch draft — DO NOT POST YET (see checklist)

Target: r/neovim, flair **Plugin**
Status: draft — waiting on Rule 10 (two months of active development)

## Why not now?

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

## Posting checklist (day of launch)

- [ ] ≥ 2 months of commits visible on main
- [ ] `docs/demo.gif` renders on the GitHub README
- [ ] Latest release tagged (notes mention what's new since v0.3.0)
- [ ] Flair set to **Plugin**
- [ ] AI disclosure included (already in body below — keep it)
- [ ] Reply to comments in the first few hours

## Title

ai-terminals.nvim — one toggle + context sending for opencode, codex, claude, gemini and friends

## Body (markdown)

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
