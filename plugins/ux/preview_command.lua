---Configurable preview commands.
---
---Each command is a shell command template. Placeholders (all shell-escaped):
---  {path}   absolute path of the focused item
---  {name}   its file name (relative to the parent directory)
---  {limit}  number of lines the preview needs (a plain number)
---The output is always cut to {limit} lines, so a command may print more.
---
---Rule order: by_extension (files), then text (text files), directory, other.
---`other = nil` shows the built-in type / size / permissions summary.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local M = {}

M.defaults = {
  directory = "ls -A1p --group-directories-first --color=always -- {path}",
  text = "head -n {limit} -- {path} | bat --color=always --style=plain --paging=never --file-name {name} -",
  other = nil,
  by_extension = {},
}

local config = {
  directory = M.defaults.directory,
  text = M.defaults.text,
  other = M.defaults.other,
  by_extension = {},
}

---Merge user settings over the defaults.
---@param user table|nil  same keys as M.defaults; by_extension keys are lower-case extensions
function M.configure(user)
  user = user or {}
  for _, key in ipairs({ "directory", "text", "other" }) do
    if user[key] ~= nil then
      config[key] = user[key] or nil
    end
  end
  for extension, command in pairs(user.by_extension or {}) do
    config.by_extension[extension:lower()] = command
  end
end

---Pick the command template for a node, or nil for the built-in summary.
---@param node table
---@param is_text boolean
---@return string|nil
function M.template_for(node, is_text)
  if node.is_dir then
    return config.directory
  end
  local by_extension = config.by_extension[(node.extension or ""):lower()]
  if by_extension then
    return by_extension
  end
  if is_text then
    return config.text
  end
  return config.other
end

---Fill the placeholders and cut the output to the line limit.
---@param template string
---@param node table
---@param limit integer
---@return string
function M.expand(template, node, limit)
  local values = {
    path = xplr.util.shell_escape(node.absolute_path),
    name = xplr.util.shell_escape(node.relative_path),
    limit = tostring(limit),
  }
  local command = template:gsub("{(%w+)}", function(placeholder)
    return values[placeholder]
  end)
  return "{ " .. command .. "; } | head -n " .. limit
end

return M
