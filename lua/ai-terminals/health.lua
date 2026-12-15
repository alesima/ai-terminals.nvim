local health = vim.health or require("vim.health")

local M = {}

function M.check()
  health.start("ai-terminals.nvim")

  local ok, mod = pcall(require, "ai-terminals")
  if not ok then
    health.error("require('ai-terminals') falhou: " .. tostring(mod))
    return
  end
  health.ok("módulo carregado")

  for _, name in ipairs(mod.list()) do
    local spec = mod.options.terminals[name]
    if vim.fn.executable(spec.cmd) == 1 then
      health.ok(name .. ": `" .. spec.cmd .. "` encontrado no PATH")
    else
      health.warn(name .. ": `" .. spec.cmd .. "` NÃO encontrado no PATH")
    end
  end

  local snacks_ok, _ = pcall(require, "snacks.terminal")
  if snacks_ok then
    health.ok("snacks.terminal disponível (toggle flutuante)")
  else
    health.info("snacks.terminal ausente — usando fallback :terminal")
  end
end

return M
