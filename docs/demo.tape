# Demo recording for docs/demo.gif — needs `vhs` (brew install vhs).
# Run from the repo root:  vhs docs/demo.tape
# Picks opencode from :AITerminals, hides it, then sends a visual
# selection with <leader>as. Requires `opencode` authenticated on PATH.

Output docs/demo.gif

Set Shell "zsh"
Set WorkingDirectory "/Users/alex/Projects/personal/ai-terminals.nvim/docs/demo"
Set FontSize 15
Set Width 1280
Set Height 800
Set Theme "Catppuccin Mocha"
Set TypingSpeed 25ms

Hide
Type "nvim -u demo-init.lua demo.lua" Enter
Sleep 2.5s
Show
Sleep 1s

# Open the picker and choose opencode (entry 8 in the sorted list)
Type ":AITerminals" Enter
Sleep 1.5s
Type "8" Enter
Sleep 6s

# Hide the floating terminal (t-mode mapping fires from terminal-insert)
Type " ao"
Sleep 1.5s

# Visual-select 3 lines and send them with <leader>as
Type "Vjj"
Sleep 0.5s
Type " as"
Sleep 4s

# Hide terminal, quit cleanly
Type " ao"
Sleep 1s
Type ":qa!" Enter
Sleep 1s
