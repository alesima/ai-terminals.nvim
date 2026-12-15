-- ai-terminals.nvim
-- Toggle unificado para CLIs de IA (opencode, codex, devin, ...) em Neovim.
-- Usa Snacks.terminal quando disponível, com fallback para :terminal.
local M = {}

---@class AITerminalSpec
---@field cmd string Comando do CLI (ex: "opencode")
---@field desc? string Descrição curta
---@field key? string Keymap para toggle (ex: "<leader>ao")
---@field mode? string[] Modos do keymap
---@field opts? table Opções extras repassadas ao terminal

---@class AITerminalsOpts
---@field terminals table<string, AITerminalSpec>
---@field terminal_opts? table Opções padrão do terminal (cwd, win, etc)
---@field auto_keymaps? boolean Cria keymaps de `key` automaticamente (default: true)

local defaults = {
  terminals = {
    opencode = { cmd = "opencode", desc = "Opencode", key = "<leader>ao", mode = { "n", "t" } },
    codex = { cmd = "codex", desc = "Codex", key = "<leader>ax", mode = { "n", "t" } },
    devin = { cmd = "devin", desc = "Devin", key = "<leader>ad", mode = { "n", "t" } },
    claude = { cmd = "claude", desc = "Claude Code", key = "<leader>ac", mode = { "n", "t" } },
    gemini = { cmd = "gemini", desc = "Gemini CLI" },
    aider = { cmd = "aider", desc = "Aider" },
    cursor = { cmd = "cursor-agent", desc = "Cursor Agent" },
    copilot = { cmd = "copilot", desc = "Copilot CLI" },
  },
  terminal_opts = {},
  auto_keymaps = true,
}

---@type AITerminalsOpts
M.options = vim.deepcopy(defaults)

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

---Abre/esconde o terminal do agente `name`.
---@param name string
function M.toggle(name)
  local spec = M.options.terminals[name]
  if not spec then
    vim.notify("[ai-terminals] agente desconhecido: " .. name, vim.log.levels.ERROR)
    return
  end

  local opts = vim.tbl_deep_extend("force", M.options.terminal_opts or {}, spec.opts or {})
  if opts.cwd == nil then
    opts.cwd = root_dir()
  end

  if has_snacks() then
    require("snacks.terminal").toggle(spec.cmd, opts)
    return
  end

  vim.cmd("vsplit | terminal " .. spec.cmd)
end

---Lista nomes dos agentes configurados (ordenado).
---@return string[]
function M.list()
  local names = {}
  for name, _ in pairs(M.options.terminals) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

---Picker para escolher e alternar um agente. Usa vim.ui.select
---(integra com snacks.picker, telescope, fzf-lua automaticamente).
function M.pick()
  local names = M.list()
  if #names == 0 then
    vim.notify("[ai-terminals] nenhum agente configurado", vim.log.levels.WARN)
    return
  end
  vim.ui.select(names, { prompt = "AI terminal:" }, function(choice)
    if choice then
      M.toggle(choice)
    end
  end)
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
    desc = "Toggle AI terminal (ou abre picker sem args)",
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
end

---@param opts? AITerminalsOpts
function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
  setup_commands()
  setup_keymaps()
end

return M
