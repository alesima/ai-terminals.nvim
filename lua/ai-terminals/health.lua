local health = vim.health or require("vim.health")

local M = {}

function M.check()
  health.start("ai-terminals.nvim")

  local ok, mod = pcall(require, "ai-terminals")
  if not ok then
    health.error("require('ai-terminals') failed: " .. tostring(mod))
    return
  end
  health.ok("module loaded")

  for _, name in ipairs(mod.list()) do
    local spec = mod.options.terminals[name]
    local binary = spec.cmd:match("^(%S+)") or spec.cmd
    if vim.fn.executable(binary) == 1 then
      health.ok(name .. ": `" .. spec.cmd .. "` found on PATH")
    else
      health.warn(name .. ": `" .. spec.cmd .. "` NOT found on PATH")
    end
    if spec.tmux and vim.fn.executable("tmux") == 0 then
      health.warn(name .. ": tmux persistence requested (`tmux = true`) but `tmux` NOT found on PATH")
    end
  end

  local snacks_ok, _ = pcall(require, "snacks.terminal")
  if snacks_ok then
    health.ok("snacks.terminal available (floating toggle)")
  else
    health.info("snacks.terminal missing — using built-in :terminal fallback")
  end

  local ctx_ok, ctx = pcall(require, "ai-terminals.context")
  if ctx_ok and ctx.build then
    health.ok("context module loaded (file/selection/diagnostics sending)")
  else
    health.error("context module failed to load")
  end
end

return M
