-- Context builders for ai-terminals.nvim.
-- Produces a small prompt snippet (file reference, selection, diagnostics)
-- that any AI CLI can understand. Backend-agnostic by design.
local M = {}

local function relpath(buf)
  local abs = vim.api.nvim_buf_get_name(buf)
  if abs == "" then
    return nil
  end
  local cwd = vim.fn.getcwd()
  if cwd == "/" then
    return abs:sub(2)
  end
  local prefix = cwd .. "/"
  if abs:sub(1, #prefix) == prefix then
    return abs:sub(#prefix + 1)
  end
  return abs
end

local function fence(ft, text)
  return string.format("```%s\n%s\n```", ft ~= "" and ft or "text", text)
end

local MAX_DIAGNOSTICS = 20

local function format_diagnostics(buf, srow, erow)
  local diags = {}
  for row = srow, erow do
    for _, d in ipairs(vim.diagnostic.get(buf, { lnum = row - 1 })) do
      local sev = vim.diagnostic.severity[d.severity] or "INFO"
      local src = d.source and (" (" .. d.source .. ")") or ""
      diags[#diags + 1] = string.format("- [%s] line %d: %s%s", sev, row, d.message, src)
    end
  end
  if #diags > MAX_DIAGNOSTICS then
    local total = #diags
    diags = vim.list_slice(diags, 1, MAX_DIAGNOSTICS)
    diags[#diags + 1] = string.format("- ... truncated: showing %d of %d diagnostics", MAX_DIAGNOSTICS, total)
  end
  return diags
end

---@class AIContextOpts
---@field range? { [1]: integer, [2]: integer } 1-based start/end lines of a visual selection

---Build a context snippet for the current buffer. Returns "" when there is
---nothing meaningful to send (e.g. terminal or unnamed buffers).
---@param opts? AIContextOpts
---@return string
function M.build(opts)
  opts = opts or {}
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" then
    return ""
  end
  local path = relpath(buf)
  if not path then
    return ""
  end

  local ft = vim.bo[buf].filetype
  local parts = {}

  local srow, erow
  if opts.range then
    srow, erow = opts.range[1], opts.range[2]
    if srow > erow then
      srow, erow = erow, srow
    end
    local lines = vim.api.nvim_buf_get_lines(buf, srow - 1, erow, false)
    parts[#parts + 1] = string.format("File: %s (lines %d-%d)", path, srow, erow)
    parts[#parts + 1] = fence(ft, table.concat(lines, "\n"))
  else
    local row = vim.api.nvim_win_get_cursor(0)[1]
    srow, erow = row, row
    parts[#parts + 1] = string.format("File: %s:%d", path, row)
    local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
    if line:match("%S") then
      parts[#parts + 1] = fence(ft, line)
    end
  end

  local diags = format_diagnostics(buf, srow, erow)
  if #diags > 0 then
    parts[#parts + 1] = "Diagnostics:\n" .. table.concat(diags, "\n")
  end

  return table.concat(parts, "\n")
end

return M
