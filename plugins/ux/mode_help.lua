---Key tips for xplr modes: when a mode other than "default" is active (sort,
---filter, delete, go to, ...), the preview panel lists that mode's keys.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local M = {}

local DEFAULT_MODE = "default"
local KEY_COLUMN_WIDTH = 11

---@param mode table|nil
---@return boolean
function M.is_active(mode)
  return mode ~= nil and mode.name ~= nil and mode.name ~= DEFAULT_MODE
end

---Order keys: single characters first (case-insensitive, lower before upper),
---then named keys (enter, esc, ctrl-...).
---@param left string
---@param right string
---@return boolean
local function key_order(left, right)
  local left_is_char, right_is_char = #left == 1, #right == 1
  if left_is_char ~= right_is_char then
    return left_is_char
  end
  if left:lower() ~= right:lower() then
    return left:lower() < right:lower()
  end
  return left > right
end

---Lines "key  help" for every key of the mode that has a help text.
---@param mode table
---@param key_style table
---@return table
local function key_lines(mode, key_style)
  local on_key = ((mode.key_bindings or {}).on_key) or {}
  local keys = {}
  for key, action in pairs(on_key) do
    if type(action) == "table" and action.help then
      table.insert(keys, key)
    end
  end
  table.sort(keys, key_order)

  local lines = {}
  for _, key in ipairs(keys) do
    local padded = key .. string.rep(" ", math.max(KEY_COLUMN_WIDTH - #key, 1))
    table.insert(lines, xplr.util.paint(padded, key_style) .. on_key[key].help)
  end
  return lines
end

---Panel listing the keys of the current mode.
---@param mode table
---@param title_style table
---@param key_style table
---@param dim_style table
---@return table
function M.render(mode, title_style, key_style, dim_style)
  local lines = key_lines(mode, key_style)
  if mode.extra_help then
    table.insert(lines, "")
    table.insert(lines, xplr.util.paint(mode.extra_help, dim_style))
  end
  if #lines == 0 then
    lines = { xplr.util.paint("type to continue, enter to submit, esc to cancel", dim_style) }
  end
  return {
    CustomParagraph = {
      ui = { title = { format = " " .. mode.name .. ": keys ", style = title_style } },
      body = table.concat(lines, "\n"),
    },
  }
end

return M
