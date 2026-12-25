---Theme for the xplr UI: colour palette, index column, tree lines, table header,
---panel titles and borders. Used by plugins/ux (setup) and by its custom panels.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local names = require("ux.names")

local M = {}

M.palette = {
  accent = "Cyan",
  title = "LightCyan",
  border = "Blue",
  dim = "DarkGray",
  ok = "Green",
  warn = "Yellow",
}

M.title_style = { fg = M.palette.title, add_modifiers = { "Bold" } }
M.dim_style = { fg = M.palette.dim }

local INDEX_FORMAT = "%3s "
local DATE_FORMAT = "%y-%m-%d %H:%M"
local NANOSECONDS_PER_SECOND = 1000000000

---@param text string
---@param style table
---@return string
local function paint(text, style)
  return xplr.util.paint(text, style)
end

---Index column: focused row shows its row number, others the distance to focus.
---@param node table
---@return string
local function render_index(node)
  if node.is_focused then
    return paint(string.format(INDEX_FORMAT, tostring((node.index or 0) + 1)), {
      fg = M.palette.accent,
      add_modifiers = { "Bold" },
    })
  end
  return paint(string.format(INDEX_FORMAT, tostring(node.relative_index or 0)), M.dim_style)
end

---Name column: the built-in renderer, with the tree lines dimmed.
---@param node table
---@return string
local function render_name(node)
  names.decorate(node)
  node.tree = paint(node.tree or "", M.dim_style) .. (node.git_mark or "")
  return xplr.fn.builtin.fmt_general_table_row_cols_1(node)
end

---Modified column: short date, dimmed.
---@param node table
---@return string
local function render_modified(node)
  local seconds = (node.last_modified or 0) / NANOSECONDS_PER_SECOND
  return paint(tostring(os.date(DATE_FORMAT, seconds)), M.dim_style)
end

local function header_cell(text)
  return { format = text, style = { fg = M.palette.accent, add_modifiers = { "Bold" } } }
end

---Apply the theme to xplr.config (table columns, tree, header, panels).
function M.setup()
  local general = xplr.config.general
  local custom = xplr.fn.custom
  custom.ux_col_index = render_index
  custom.ux_col_name = render_name
  custom.ux_col_modified = render_modified

  -- Table: columns, widths, header.
  local cols = general.table.row.cols
  cols[1] = { format = "custom.ux_col_index", style = {} }
  cols[2] = { format = "custom.ux_col_name", style = {} }
  cols[5] = { format = "custom.ux_col_modified", style = {} }
  general.table.col_widths = {
    { Length = 5 },
    { Min = 20 },
    { Length = 10 },
    { Length = 8 },
    { Length = 14 },
  }
  general.table.header.cols = {
    header_cell(" #"),
    header_cell("\u{f07b} path"),
    header_cell("perm"),
    header_cell("size"),
    header_cell("modified"),
  }

  -- Tree lines: connect to the name with a short horizontal line.
  general.table.tree = {
    { format = "\u{251c}\u{2500}", style = M.dim_style },
    { format = "\u{251c}\u{2500}", style = M.dim_style },
    { format = "\u{2570}\u{2500}", style = M.dim_style },
  }

  -- Panels: coloured titles and borders (headers and footers of every panel).
  general.panel_ui.default.title.style = M.title_style
  general.panel_ui.default.border_style = { fg = M.palette.border }
end

return M
