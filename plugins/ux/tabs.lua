---Tabs for xplr (not built in): each tab remembers its folder, focused item,
---sorters and filters. Keys: T new tab, X close tab, ] or Tab next tab,
---[ or Shift+Tab previous tab.
---The status bar shows the tab list through M.status_text.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local M = {}

local MAX_TABS = 9

local tabs = { {} }
local current = 1

---Capture the parts of the app state that make up a tab.
---@param app table
---@return table
local function snapshot(app)
  local explorer = app.explorer_config or {}
  return {
    pwd = app.pwd,
    focus = app.focused_node and app.focused_node.absolute_path or nil,
    sorters = explorer.sorters or {},
    filters = explorer.filters or {},
  }
end

---Messages that bring xplr to the state stored in a tab.
---@param tab table
---@return table
local function restore_messages(tab)
  local messages = { "ClearNodeFilters", "ClearNodeSorters" }
  for _, entry in ipairs(tab.filters or {}) do
    table.insert(messages, { AddNodeFilter = { filter = entry.filter, input = entry.input } })
  end
  for _, entry in ipairs(tab.sorters or {}) do
    table.insert(messages, { AddNodeSorter = { sorter = entry.sorter, reverse = entry.reverse } })
  end
  table.insert(messages, { ChangeDirectory = tab.pwd })
  if tab.focus then
    table.insert(messages, { FocusPath = tab.focus })
  end
  return messages
end

---Remember the live state in the current tab slot.
---@param app table
local function save_current(app)
  tabs[current] = snapshot(app)
end

local function new_tab(app)
  if #tabs >= MAX_TABS then
    return { { LogWarning = "at most " .. MAX_TABS .. " tabs" } }
  end
  save_current(app)
  table.insert(tabs, current + 1, snapshot(app))
  current = current + 1
  return { { LogSuccess = "tab " .. current .. " of " .. #tabs } }
end

local function close_tab(app)
  if #tabs == 1 then
    return { { LogWarning = "this is the last tab" } }
  end
  table.remove(tabs, current)
  current = math.min(current, #tabs)
  return restore_messages(tabs[current])
end

---@param app table
---@param step integer  +1 for next, -1 for previous
---@return table
local function switch_tab(app, step)
  if #tabs == 1 then
    return { { LogWarning = "only one tab (T opens a new one)" } }
  end
  save_current(app)
  current = (current - 1 + step) % #tabs + 1
  return restore_messages(tabs[current])
end

---Tab list for the status bar, or nil when there is a single tab.
---@param app table
---@param accent_style table
---@param dim_style table
---@return string|nil
function M.status_text(app, accent_style, dim_style)
  if #tabs == 1 then
    return nil
  end
  local labels = {}
  for index, tab in ipairs(tabs) do
    local pwd = index == current and app.pwd or tab.pwd or "?"
    local label = index .. ":" .. (pwd:match("([^/]+)/?$") or "/")
    local style = index == current and accent_style or dim_style
    table.insert(labels, xplr.util.paint(label, style))
  end
  return table.concat(labels, " ")
end

function M.setup()
  xplr.fn.custom.ux_tab_new = new_tab
  xplr.fn.custom.ux_tab_close = close_tab
  xplr.fn.custom.ux_tab_next = function(app)
    return switch_tab(app, 1)
  end
  xplr.fn.custom.ux_tab_previous = function(app)
    return switch_tab(app, -1)
  end

  local on_key = xplr.config.modes.builtin.default.key_bindings.on_key
  on_key["T"] = { help = "new tab", messages = { { CallLuaSilently = "custom.ux_tab_new" } } }
  on_key["X"] = { help = "close tab", messages = { { CallLuaSilently = "custom.ux_tab_close" } } }
  on_key["]"] = { help = "next tab", messages = { { CallLuaSilently = "custom.ux_tab_next" } } }
  on_key["["] = { help = "previous tab", messages = { { CallLuaSilently = "custom.ux_tab_previous" } } }

  -- Tab / Shift+Tab switch tabs too. This replaces the built-in "tab" binding
  -- (next visited path, same as ctrl-i); history stays on H / L.
  on_key["tab"] = on_key["]"]
  on_key["back-tab"] = on_key["["]
end

return M
