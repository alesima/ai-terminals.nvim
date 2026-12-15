-- demo.lua — sample buffer for the ai-terminals.nvim demo recording.
local M = {}

---@param name string agent name, e.g. "opencode"
---@return string
function M.greet(name)
  return "toggling " .. name
end

return M
