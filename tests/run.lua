-- Headless test suite (no external deps, built-in terminal backend).
-- Run via `make test` or:
--   nvim --headless -u NONE --noplugin --cmd "set rtp+=." -c "luafile tests/run.lua"

local passes, failures = 0, 0

local function check(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passes = passes + 1
    print("PASS " .. name)
  else
    failures = failures + 1
    print("FAIL " .. name .. ": " .. tostring(err))
  end
end

local function eq(got, want, msg)
  if got ~= want then
    error(string.format("%s: expected %s, got %s", msg or "mismatch", vim.inspect(want), vim.inspect(got)))
  end
end

local function contains(haystack, needle, msg)
  if not haystack:find(needle, 1, true) then
    error(string.format("%s: missing %q in %q", msg or "contains", needle, haystack:sub(1, 300)))
  end
end

local function make_buf(lines)
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(buf, dir .. "/file.lua")
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype = "lua"
  return buf, dir
end

local function term_bufs()
  local bufs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
      bufs[#bufs + 1] = buf
    end
  end
  return bufs
end

local function buf_contains(buf, needle)
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    if line:find(needle, 1, true) then
      return true
    end
  end
  return false
end

local ai = require("ai-terminals")
ai.setup({
  terminals = {
    dummy = { cmd = "cat" },
    dummy2 = { cmd = "cat" },
    dummyargs = { cmd = "cat -n" },
    missingdummy = { cmd = "definitely-not-a-real-binary-xyz" },
    dummyenv = { cmd = "sh -c 'echo ENVVAL=$AI_TERMINALS_TEST_ENV'", env = { AI_TERMINALS_TEST_ENV = "hello-env" } },
    dummyview = { cmd = "cat", view = "bottom" },
    tmuxdummy = { cmd = "cat", tmux = true },
  },
})

check("defaults include hermes and custom terminals, sorted", function()
  local list = ai.list()
  eq(list[1], "aider", "first agent")
  contains(table.concat(list, ","), "hermes", "hermes preset")
  contains(table.concat(list, ","), "dummyargs", "custom terminal")
  eq(ai.options.terminals.hermes.cmd, "hermes", "hermes cmd")
  eq(ai.options.terminals.hermes.key, "<leader>ah", "hermes keymap")
  eq(ai.options.terminals.crush.cmd, "crush", "crush cmd")
  eq(ai.options.terminals.goose.cmd, "goose", "goose cmd")
  eq(ai.options.terminals.pi.cmd, "pi", "pi cmd")
  eq(ai.options.terminals.pi.key, nil, "pi has no default keymap")
end)

check("unknown agent toggle is a no-op, not an error", function()
  local ok = pcall(ai.toggle, "does-not-exist")
  eq(ok, true, "toggle unknown")
end)

check("status() reflects last agent and missing binaries", function()
  eq(ai.status(), "", "no last agent initially")
  eq(ai.toggle("dummy"), true, "toggle dummy")
  eq(ai.status(), "dummy", "last agent reported")
  ai.toggle("dummy")
  local previous = ai.last
  ai.last = "missingdummy"
  contains(ai.status(), "(missing)", "missing marked")
  ai.last = previous
end)

check("context: unnamed buffer builds empty snippet", function()
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_set_current_buf(buf)
  eq(require("ai-terminals.context").build(), "", "unnamed build")
end)

check("context: cursor line with file ref and fence", function()
  local buf = make_buf({ "local x = 1", "local y = 2" })
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  local out = require("ai-terminals.context").build()
  contains(out, "File: " .. vim.api.nvim_buf_get_name(buf) .. ":1", "file ref")
  contains(out, "```lua\nlocal x = 1\n```", "fenced cursor line")
end)

check("context: blank cursor line sends no fence", function()
  local buf = make_buf({ "", "local y = 2" })
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  local out = require("ai-terminals.context").build()
  contains(out, "File: ", "file ref on blank line")
  eq(out:find("```"), nil, "no fence for blank line")
end)

check("context: visual range header and lines", function()
  local buf = make_buf({ "one", "two", "three" })
  vim.api.nvim_set_current_buf(buf)
  local out = require("ai-terminals.context").build({ range = { 2, 3 } })
  contains(out, "(lines 2-3)", "range header")
  contains(out, "two\nthree", "range lines")
end)

check("context: long selections capped with omission note", function()
  local lines = {}
  for i = 1, 250 do
    lines[#lines + 1] = "line " .. i
  end
  local buf = make_buf(lines)
  vim.api.nvim_set_current_buf(buf)
  local out = require("ai-terminals.context").build({ range = { 1, 250 } })
  contains(out, "... (50 lines omitted)", "omission note")
  contains(out, "line 1\n", "head kept")
  contains(out, "line 250", "tail kept")
  eq(out:find("line 150"), nil, "middle omitted")
end)

check("context: diagnostics capped at 20 with truncation note", function()
  local buf = make_buf({ "local x = 1" })
  vim.api.nvim_set_current_buf(buf)
  local ns = vim.api.nvim_create_namespace("ai-terminals-test")
  local diags = {}
  for i = 1, 25 do
    diags[#diags + 1] =
      { lnum = 0, col = 0, severity = vim.diagnostic.severity.ERROR, message = "boom " .. i, source = "test" }
  end
  vim.diagnostic.set(ns, buf, diags)
  local out = require("ai-terminals.context").build()
  contains(out, "showing 20 of 25 diagnostics", "truncation note")
  local _, count = out:gsub("%[ERROR%]", "")
  eq(count, 20, "diagnostic line count")
  vim.diagnostic.reset(ns, buf)
end)

check("context: relpath respects directory boundary", function()
  local base = vim.fn.tempname()
  vim.fn.mkdir(base .. "/proj", "p")
  vim.fn.mkdir(base .. "/projista", "p")
  local function named_buf(path)
    local buf = vim.api.nvim_create_buf(false, false)
    vim.api.nvim_buf_set_name(buf, path)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "x" })
    vim.bo[buf].filetype = "lua"
    return buf
  end
  local inside = named_buf(base .. "/proj/b.lua")
  local sibling = named_buf(base .. "/projista/a.lua")
  local old_cwd = vim.fn.getcwd()
  vim.cmd("cd " .. base .. "/proj")
  vim.api.nvim_set_current_buf(inside)
  local inside_out = require("ai-terminals.context").build()
  vim.api.nvim_set_current_buf(sibling)
  local sibling_out = require("ai-terminals.context").build()
  vim.cmd("cd " .. old_cwd)
  contains(inside_out, "File: b.lua:1", "inside path is relative")
  contains(sibling_out, "File: " .. vim.api.nvim_buf_get_name(sibling) .. ":1", "sibling path stays absolute")
end)

check("context: neo-tree buffer sends node under cursor", function()
  local buf, dir = make_buf({ "x" })
  local target = dir .. "/saturn.lua"
  package.preload["neo-tree.sources.manager"] = function()
    return {
      get_state = function()
        return { tree = {
          get_node = function()
            return { path = target }
          end,
        } }
      end,
    }
  end
  package.loaded["neo-tree.sources.manager"] = nil
  vim.api.nvim_set_current_buf(buf)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].filetype = "neo-tree"
  local out = require("ai-terminals.context").build()
  package.preload["neo-tree.sources.manager"] = nil
  package.loaded["neo-tree.sources.manager"] = nil
  contains(out, "File: " .. target, "neo-tree node path")
end)

check("context: neo-tree without plugin builds empty snippet", function()
  local buf = make_buf({ "x" })
  vim.api.nvim_set_current_buf(buf)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].filetype = "neo-tree"
  eq(require("ai-terminals.context").build(), "", "neo-tree absent")
end)

check("context: oil buffer sends entry under cursor", function()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(buf, "oil://" .. dir)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].filetype = "oil"
  vim.b[buf].oil_dir = dir
  package.preload["oil"] = function()
    return {
      get_cursor_entry = function()
        return { name = "entry.lua" }
      end,
    }
  end
  package.loaded["oil"] = nil
  vim.api.nvim_set_current_buf(buf)
  local out = require("ai-terminals.context").build()
  package.preload["oil"] = nil
  package.loaded["oil"] = nil
  contains(out, "File: " .. dir .. "/entry.lua", "oil entry path")
end)

check("context: oil buffer without plugin sends its directory", function()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(buf, "oil://" .. dir .. "/")
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].filetype = "oil"
  vim.api.nvim_set_current_buf(buf)
  local out = require("ai-terminals.context").build()
  contains(out, "Directory: " .. dir, "oil dir fallback")
end)

check("health: cmd with args resolves its binary", function()
  vim.cmd("checkhealth ai-terminals")
  local text = ""
  local done = vim.wait(3000, function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "checkhealth" then
        text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
        if text:find("dummyargs", 1, true) then
          return true
        end
      end
    end
    return false
  end)
  eq(done, true, "health buffer rendered")
  contains(text, "dummyargs: `cat -n` found on PATH", "args cmd healthy")
end)

check("toggle/open of missing CLI fails soft and opens nothing", function()
  local before = #term_bufs()
  eq(ai.toggle("missingdummy"), false, "toggle missing")
  eq(ai.open("missingdummy"), false, "open missing")
  eq(ai.send("missingdummy", "hello"), false, "send missing")
  eq(#term_bufs(), before, "no terminal created")
end)

check("picker labels agents missing from PATH", function()
  local captured
  local original = vim.ui.select
  vim.ui.select = function(_, opts, _)
    captured = opts
  end
  ai.pick()
  vim.ui.select = original
  eq(captured.format_item("dummy"):find("not on PATH"), nil, "installed agent unmarked")
  contains(captured.format_item("missingdummy"), "(not on PATH)", "missing agent marked")
end)

check("toggle + send round-trip through builtin terminal", function()
  ai.toggle("dummy")
  vim.wait(500, function()
    return #term_bufs() > 0
  end)
  local bufs = term_bufs()
  eq(#bufs >= 1, true, "terminal buffer opened")
  ai.send("dummy", "hello-ai-terminals")
  local sent = vim.wait(3000, function()
    for _, buf in ipairs(term_bufs()) do
      if buf_contains(buf, "hello-ai-terminals") then
        return true
      end
    end
    return false
  end)
  eq(sent, true, "payload echoed by cat terminal")
  ai.toggle("dummy")
end)

check("two agents sharing one cmd get distinct terminals", function()
  ai.toggle("dummy2")
  vim.wait(500, function()
    return #term_bufs() >= 2
  end)
  eq(#term_bufs() >= 2, true, "distinct terminal buffers")
  ai.toggle("dummy2")
end)

check("env spec reaches the builtin terminal", function()
  eq(ai.toggle("dummyenv"), true, "toggle env agent")
  local found = vim.wait(3000, function()
    for _, buf in ipairs(term_bufs()) do
      if buf_contains(buf, "ENVVAL=hello-env") then
        return true
      end
    end
    return false
  end)
  eq(found, true, "env var visible in terminal")
  ai.toggle("dummyenv")
end)

check("view spec toggles without error", function()
  eq(ai.toggle("dummyview"), true, "toggle view agent")
  eq(ai.toggle("dummyview"), true, "toggle view agent again")
end)

check("tmux spec persists across toggles (or fails soft without tmux)", function()
  if vim.fn.executable("tmux") == 0 then
    eq(ai.toggle("tmuxdummy"), false, "toggle without tmux")
    return
  end
  local session = "ai-terminals-tmuxdummy"
  vim.fn.system({ "tmux", "kill-session", "-t", session })
  eq(ai.toggle("tmuxdummy"), true, "toggle tmux agent")
  vim.wait(800, function()
    return false
  end)
  vim.fn.system({ "tmux", "has-session", "-t", session })
  eq(vim.v.shell_error, 0, "tmux session exists")
  ai.send("tmuxdummy", "hello-tmux")
  local sent = vim.wait(3000, function()
    for _, buf in ipairs(term_bufs()) do
      if buf_contains(buf, "hello-tmux") then
        return true
      end
    end
    return false
  end)
  eq(sent, true, "payload reaches tmux pane")
  ai.toggle("tmuxdummy")
  eq(ai.toggle("tmuxdummy"), true, "reattach after hide")
  vim.wait(800, function()
    return false
  end)
  vim.fn.system({ "tmux", "has-session", "-t", session })
  eq(vim.v.shell_error, 0, "session survives hide/reattach")
  ai.toggle("tmuxdummy")
  vim.fn.system({ "tmux", "kill-session", "-t", session })
end)

check("plugin entry auto-applies defaults (zero-config)", function()
  local files = vim.api.nvim_get_runtime_file("plugin/ai-terminals.lua", false)
  eq(#files, 1, "entry file on runtimepath")
  package.loaded["ai-terminals"] = nil
  vim.g.loaded_ai_terminals = nil
  dofile(files[1])
  local fresh = require("ai-terminals")
  contains(table.concat(fresh.list(), ","), "hermes", "defaults applied without setup()")
  eq(vim.g.loaded_ai_terminals, 1, "loaded guard set")
end)

check("send_current on unnamed buffer is a no-op", function()
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_set_current_buf(buf)
  local ok = pcall(ai.send_current, "dummy")
  eq(ok, true, "send_current unnamed")
end)

print(string.format("RESULT passes=%d failures=%d", passes, failures))
io.stdout:flush()
os.exit(failures > 0 and 1 or 0)
