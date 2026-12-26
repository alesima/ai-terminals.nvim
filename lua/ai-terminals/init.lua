-- ai-terminals.nvim
-- Unified toggle for AI coding CLIs (opencode, codex, devin, claude, hermes, ...).
-- Uses Snacks.terminal when available, with a built-in :terminal fallback.
local M = {}

---@class AITerminalSpec
---@field cmd string CLI command (e.g. "opencode")
---@field id? string Terminal identity (Snacks backend; default: agent name)
---@field tmux? boolean Run inside a persistent tmux session (survives closing Neovim)
---@field tmux_session? string tmux session name (default: "ai-terminals-<name>")
---@field view? string Snacks window position: float|left|right|top|bottom
---@field env? table<string, string> Extra environment variables for the terminal
---@field desc? string Short description
---@field key? string Keymap to toggle (e.g. "<leader>ao")
---@field mode? string[] Keymap modes
---@field opts? table Extra terminal options passed to the backend

---@class AITerminalsOpts
---@field terminals table<string, AITerminalSpec>
---@field terminal_opts? table Default terminal options (cwd, win, ...)
---@field auto_keymaps? boolean Create keymaps from `key` (default: true)
---@field send_key? string|false Keymap to send editor context (default: "<leader>as", false to disable)

local defaults = {
  terminals = {
    opencode = { cmd = "opencode", desc = "Opencode", key = "<leader>ao", mode = { "n", "t" } },
    codex = { cmd = "codex", desc = "Codex", key = "<leader>ax", mode = { "n", "t" } },
    devin = { cmd = "devin", desc = "Devin", key = "<leader>ad", mode = { "n", "t" } },
    claude = { cmd = "claude", desc = "Claude Code", key = "<leader>ac", mode = { "n", "t" } },
    hermes = { cmd = "hermes", desc = "Hermes Agent", key = "<leader>ah", mode = { "n", "t" } },
    gemini = { cmd = "gemini", desc = "Gemini CLI" },
    aider = { cmd = "aider", desc = "Aider" },
    cursor = { cmd = "cursor-agent", desc = "Cursor Agent" },
    copilot = { cmd = "copilot", desc = "Copilot CLI" },
    crush = { cmd = "crush", desc = "Crush" },
    goose = { cmd = "goose", desc = "Goose" },
    pi = { cmd = "pi", desc = "Pi" },
  },
  terminal_opts = { win = { position = "float" } },
  auto_keymaps = true,
  send_key = "<leader>as",
}

---@type AITerminalsOpts
M.options = vim.deepcopy(defaults)

---Name of the last toggled/opened agent (used as the default send target).
---@type string?
M.last = nil

-- Buffers/windows owned by the built-in fallback backend, keyed by agent name.
local state = { builtin = {} }

local function root_dir()
  local ok, lazyvim = pcall(require, "lazyvim.util")
  if ok and lazyvim.root then
    local ok_root, root = pcall(lazyvim.root)
    if ok_root and root and root ~= "" then
      return root
    end
  end
  return vim.fn.getcwd()
end

local function has_snacks()
  local ok, snacks = pcall(require, "snacks.terminal")
  return ok and snacks ~= nil
end

---@param name string
---@param spec AITerminalSpec
local function merged_opts(name, spec)
  local opts = vim.tbl_deep_extend("force", M.options.terminal_opts or {}, spec.opts or {})
  if opts.id == nil then
    opts.id = name
  end
  if spec.view then
    local views = { float = true, left = true, right = true, top = true, bottom = true }
    if views[spec.view] then
      opts.win = vim.tbl_deep_extend("force", opts.win or {}, { position = spec.view })
    else
      vim.notify("[ai-terminals] unknown view for " .. name .. ": " .. spec.view, vim.log.levels.WARN)
    end
  end
  if spec.env then
    opts.env = vim.tbl_deep_extend("force", opts.env or {}, spec.env)
  end
  if opts.cwd == nil then
    opts.cwd = root_dir()
  end
  return opts
end

---@param name string
---@return AITerminalSpec?
local function get_spec(name)
  local spec = M.options.terminals[name]
  if not spec then
    vim.notify("[ai-terminals] unknown agent: " .. name, vim.log.levels.ERROR)
    return nil
  end
  return spec
end

---@param spec AITerminalSpec
---@return boolean
local function binary_missing(spec)
  local binary = spec.cmd:match("^(%S+)") or spec.cmd
  return vim.fn.executable(binary) == 0
end

---Fail soft on missing CLIs: no broken terminal, just a clear error.
---@param name string
---@param spec AITerminalSpec
---@return boolean available
local function ensure_available(name, spec)
  if not binary_missing(spec) then
    return true
  end
  local binary = spec.cmd:match("^(%S+)") or spec.cmd
  vim.notify(
    string.format(
      "[ai-terminals] `%s` (%s) not found on PATH — install it first (see :checkhealth ai-terminals)",
      binary,
      name
    ),
    vim.log.levels.ERROR
  )
  return false
end

---@param name string
---@param spec AITerminalSpec
---@return string
local function tmux_session_name(name, spec)
  return spec.tmux_session or ("ai-terminals-" .. name)
end

---Create the tmux session running the agent when it does not exist yet.
---The agent process then survives closing Neovim; terminals reattach to it.
---@param name string
---@param spec AITerminalSpec
---@param cwd string
---@return boolean
local function ensure_tmux_session(name, spec, cwd)
  if vim.fn.executable("tmux") == 0 then
    vim.notify(
      "[ai-terminals] `tmux` not found on PATH (needed by " .. name .. ") — install tmux or set tmux=false",
      vim.log.levels.ERROR
    )
    return false
  end
  local session = tmux_session_name(name, spec)
  vim.fn.system({ "tmux", "has-session", "-t", session })
  if vim.v.shell_error == 0 then
    return true
  end
  local out = vim.fn.system({ "tmux", "new-session", "-d", "-s", session, "-c", cwd, spec.cmd })
  if vim.v.shell_error ~= 0 then
    local detail = vim.trim(out):sub(1, 200)
    vim.notify(
      "[ai-terminals] failed to start tmux session "
        .. session
        .. " for "
        .. name
        .. (detail ~= "" and ": " .. detail or ""),
      vim.log.levels.ERROR
    )
    return false
  end
  return true
end

---@param name string
---@param spec AITerminalSpec
---@return string
local function terminal_cmd(name, spec)
  if not spec.tmux then
    return spec.cmd
  end
  return "tmux attach-session -t " .. vim.fn.shellescape(tmux_session_name(name, spec))
end

-- Opens (or reveals) the built-in fallback terminal for `name`, returns its buf.
---@param name string
---@param spec AITerminalSpec
---@param opts table
local function builtin_open(name, spec, opts)
  local s = state.builtin[name]
  if s and s.buf and vim.api.nvim_buf_is_valid(s.buf) then
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_buf(win) == s.buf then
        vim.api.nvim_set_current_win(win)
        s.win = win
        return s.buf
      end
    end
    vim.cmd("vsplit")
    vim.api.nvim_win_set_buf(0, s.buf)
    s.win = vim.api.nvim_get_current_win()
    return s.buf
  end
  vim.cmd("vsplit")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(0, buf)
  vim.fn.termopen(terminal_cmd(name, spec), { cwd = opts.cwd, env = opts.env })
  state.builtin[name] = { buf = buf, win = vim.api.nvim_get_current_win() }
  return buf
end

---@param name string
---@param spec AITerminalSpec
---@param opts table
local function builtin_toggle(name, spec, opts)
  local s = state.builtin[name]
  if s and s.win and vim.api.nvim_win_is_valid(s.win) then
    vim.api.nvim_win_hide(s.win)
    s.win = nil
    return
  end
  builtin_open(name, spec, opts)
end

---Find the most recent terminal buffer running `cmd` (matches buffer name).
---@param cmd string
local function find_term_buf(cmd)
  local best = nil
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
      local bufname = vim.api.nvim_buf_get_name(buf)
      if bufname:find(cmd, 1, true) then
        best = buf
      end
    end
  end
  return best
end

---Resolve the terminal buffer for `name`: exact builtin state first, then
---explicit id / cmd substring fallback (Snacks backend naming).
---@param name string
---@param spec AITerminalSpec
---@return integer?
local function buf_for(name, spec)
  local s = state.builtin[name]
  if s and s.buf and vim.api.nvim_buf_is_valid(s.buf) and vim.bo[s.buf].buftype == "terminal" then
    return s.buf
  end
  if spec.tmux then
    local by_session = find_term_buf(tmux_session_name(name, spec))
    if by_session then
      return by_session
    end
  end
  if spec.id then
    local by_id = find_term_buf(spec.id)
    if by_id then
      return by_id
    end
  end
  return find_term_buf(spec.cmd)
end

---Open (show) the agent terminal without closing it if already visible.
---@param name string
function M.open(name)
  local spec = get_spec(name)
  if not spec then
    return false
  end
  if not ensure_available(name, spec) then
    return false
  end
  local opts = merged_opts(name, spec)
  if spec.tmux and not ensure_tmux_session(name, spec, opts.cwd) then
    return false
  end
  if has_snacks() then
    require("snacks.terminal").open(terminal_cmd(name, spec), opts)
  else
    builtin_open(name, spec, opts)
  end
  M.last = name
  return true
end

---Toggle the agent terminal.
---@param name string
function M.toggle(name)
  local spec = get_spec(name)
  if not spec then
    return false
  end
  if not ensure_available(name, spec) then
    return false
  end
  local opts = merged_opts(name, spec)
  if spec.tmux and not ensure_tmux_session(name, spec, opts.cwd) then
    return false
  end
  if has_snacks() then
    require("snacks.terminal").toggle(terminal_cmd(name, spec), opts)
  else
    builtin_toggle(name, spec, opts)
  end
  M.last = name
  return true
end

---List configured agent names (sorted).
---@return string[]
function M.list()
  local names = {}
  for name, _ in pairs(M.options.terminals) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

---Statusline-friendly summary of the last used agent ("" when none).
---@return string
function M.status()
  if not M.last then
    return ""
  end
  local spec = M.options.terminals[M.last]
  if not spec then
    return ""
  end
  if binary_missing(spec) then
    return M.last .. " (missing)"
  end
  return M.last
end

---Picker to choose an agent. Calls `cb(name)` when one is picked;
---with no callback it toggles the picked agent.
---@param cb? fun(name: string)
function M.pick(cb)
  local names = M.list()
  if #names == 0 then
    vim.notify("[ai-terminals] no agents configured", vim.log.levels.WARN)
    return
  end
  vim.ui.select(names, {
    prompt = "AI terminal:",
    format_item = function(item)
      local spec = M.options.terminals[item]
      if spec and binary_missing(spec) then
        return item .. "  (not on PATH)"
      end
      return item
    end,
  }, function(choice)
    if not choice then
      return
    end
    if cb then
      cb(choice)
    else
      M.toggle(choice)
    end
  end)
end

---Send arbitrary text to the agent's terminal (opens it first).
---Falls back to the system clipboard if the terminal channel is not ready.
---@param name? string Defaults to the last used agent (or a picker).
---@param text string
function M.send(name, text)
  if text == nil or text == "" then
    vim.notify("[ai-terminals] nothing to send", vim.log.levels.WARN)
    return
  end
  if name == nil or name == "" then
    if M.last then
      M.send(M.last, text)
    else
      M.pick(function(choice)
        M.send(choice, text)
      end)
    end
    return
  end

  local spec = get_spec(name)
  if not spec then
    return
  end
  if not M.open(name) then
    return false
  end

  local payload = text
  if payload:sub(-1) ~= "\n" then
    payload = payload .. "\n"
  end
  -- NOTE: no bracketed-paste markers — opencode 2.5.1 swallows them as
  -- unknown escape sequences and shows nothing. Raw bytes it is; the
  -- trailing newline submits, which is what you want for "send".
  -- Paste with retries: TUI CLIs may need a moment before their pty
  -- channel is ready (cold boot, MCP init, ...). Give up after ~2s.
  local attempts = 0
  local function try_paste()
    attempts = attempts + 1
    local buf = buf_for(name, spec)
    local job = buf and vim.b[buf].terminal_job_id
    if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
      pcall(vim.api.nvim_chan_send, job, payload)
      return
    end
    if attempts < 8 then
      vim.defer_fn(try_paste, 250)
      return
    end
    vim.fn.setreg("+", text)
    vim.notify("[ai-terminals] terminal not ready — context copied to clipboard", vim.log.levels.WARN)
  end
  vim.defer_fn(try_paste, 250)
end

---@class AISendOpts
---@field range? { [1]: integer, [2]: integer } 1-based start/end lines (visual selection)

---Build editor context (file ref, selection, diagnostics) and send it.
---@param name? string Defaults to the last used agent (or a picker).
---@param opts? AISendOpts
function M.send_current(name, opts)
  local context = require("ai-terminals.context")
  local text = context.build(opts)
  if text == "" then
    vim.notify("[ai-terminals] nothing to send (no file context)", vim.log.levels.WARN)
    return
  end
  M.send(name, text)
end

local function setup_commands()
  vim.api.nvim_create_user_command("AITerminals", function(cmd_opts)
    if cmd_opts.args and cmd_opts.args ~= "" then
      M.toggle(cmd_opts.args)
      return
    end
    M.pick()
  end, {
    nargs = "?",
    desc = "Toggle AI terminal (or open picker without args)",
    complete = function()
      return M.list()
    end,
  })

  vim.api.nvim_create_user_command("AITerminalsSend", function(cmd_opts)
    M.send_current(cmd_opts.args ~= "" and cmd_opts.args or nil)
  end, {
    nargs = "?",
    range = true,
    desc = "Send file/selection context to an AI terminal",
    complete = function()
      return M.list()
    end,
  })
end

local function setup_keymaps()
  if not M.options.auto_keymaps then
    return
  end
  for name, spec in pairs(M.options.terminals) do
    if spec.key and spec.key ~= "" then
      vim.keymap.set(spec.mode or { "n", "t" }, spec.key, function()
        M.toggle(name)
      end, { desc = (spec.desc or name) .. " (ai-terminals)" })
    end
  end

  local ok, wk = pcall(require, "which-key")
  if ok and wk.add then
    wk.add({ { "<leader>a", group = "+ai terminals" } })
  end

  local send_key = M.options.send_key
  if send_key and send_key ~= "" then
    vim.keymap.set("n", send_key, function()
      M.send_current(nil)
    end, { desc = "Send file context to AI (ai-terminals)" })
    vim.keymap.set("x", send_key, function()
      -- The callback runs while still in visual mode, before '< and '>
      -- marks are set. Force-exit visual synchronously, then read marks.
      local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
      vim.api.nvim_feedkeys(esc, "x", false)
      local srow = vim.fn.getpos("'<")[2]
      local erow = vim.fn.getpos("'>")[2]
      M.send_current(nil, { range = { srow, erow } })
    end, { desc = "Send selection to AI (ai-terminals)" })
  end
end

---@param opts? AITerminalsOpts
function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
  setup_commands()
  setup_keymaps()
end

return M
