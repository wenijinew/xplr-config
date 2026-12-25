---Personal UX plugin: file preview panel, status bar and fzf jump.
---
---Replaces the help menu in the default layout with a preview of the focused
---item and adds a status bar under the input panel. The help menu is still
---available with "?". Press "F" to jump to a file with fzf.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local theme = require("ux.theme")
local keys = require("ux.keys")
local ops = require("ux.ops")
local tabs = require("ux.tabs")
local preview_command = require("ux.preview_command")
local mode_help = require("ux.mode_help")

-- The preview reads a file in growing chunks: the first PREVIEW_INITIAL_LINES,
-- then twice as many each time scrolling reaches the end of what is loaded,
-- up to PREVIEW_MAX_LINES (keeps huge files from being read in full).
local PREVIEW_INITIAL_LINES = 500
local PREVIEW_MAX_LINES = 200000
local GIT_BRANCH_CACHE_SECONDS = 5
local STATUS_PANEL_HEIGHT = 3
local LIST_WIDTH_PERCENT = 60
local SIDE_WIDTH_PERCENT = 100 - LIST_WIDTH_PERCENT
local SELECTION_HEIGHT_PERCENT = 20
local TEXT_MIME_EXTRAS = {
  ["application/json"] = true,
  ["application/xml"] = true,
  ["application/yaml"] = true,
  ["application/x-yaml"] = true,
  ["application/toml"] = true,
  ["application/javascript"] = true,
  ["application/x-sh"] = true,
  ["application/x-shellscript"] = true,
  ["application/x-python"] = true,
  ["application/x-ruby"] = true,
  ["application/sql"] = true,
}

local preview_cache = { key = nil, lines = {}, limit = 0, complete = true }
local branch_cache = { pwd = nil, branch = "", checked_at = 0 }

---Run a shell command and return its stdout (empty string on failure).
---@param command string
---@return string
local function capture(command)
  local handle = io.popen(command .. " 2>/dev/null")
  if not handle then
    return ""
  end
  local output = handle:read("*a") or ""
  handle:close()
  return output
end

---@param node table
---@return boolean
local function is_text_node(node)
  local mime = node.mime_essence or ""
  return mime:sub(1, 5) == "text/" or TEXT_MIME_EXTRAS[mime] == true
end

---@param node table
---@return string
local function describe_node(node)
  local lines = {
    "type:        " .. (node.mime_essence or "unknown"),
    "size:        " .. (node.human_size or "?"),
    "permissions: " .. xplr.util.permissions_rwx(node.permissions),
  }
  if node.is_symlink and node.symlink then
    table.insert(lines, "link to:     " .. (node.symlink.absolute_path or "?"))
  end
  return table.concat(lines, "\n")
end

---Build the preview text for a node with the configured command (see
---plugins/ux/preview_command.lua), or the built-in summary when there is none.
---@param node table
---@param max_lines integer
---@return string
local function build_preview(node, max_lines)
  local is_text = node.is_file and is_text_node(node)
  local template = preview_command.template_for(node, is_text)
  if not template then
    return describe_node(node)
  end
  return capture(preview_command.expand(template, node, max_lines))
end

---Split text into lines (keeps empty lines).
---@param text string
---@return table
local function split_lines(text)
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    table.insert(lines, line)
  end
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

-- Preview scroll state: first visible line, last panel height, focused path.
local preview_scroll = { offset = 0, height = 1, path = nil }

---Load the preview text for a node, at most `limit` lines.
---@param node table
---@param limit integer
local function load_preview(node, limit)
  local ok, body = pcall(build_preview, node, limit)
  local lines = split_lines(ok and body or ("preview failed: " .. tostring(body)))
  preview_cache.lines = lines
  preview_cache.limit = limit
  -- Fewer lines than asked for means the whole content is loaded.
  preview_cache.complete = (not ok) or #lines < limit or limit >= PREVIEW_MAX_LINES
end

---Dynamic panel: preview of the focused node, scrollable with J / K.
---Content is loaded in growing chunks as scrolling reaches the loaded end.
local function render_preview(ctx)
  -- In sort, filter, delete and other modes, show that mode's keys instead.
  if mode_help.is_active(ctx.app.mode) then
    local key_style = { fg = theme.palette.accent, add_modifiers = { "Bold" } }
    return mode_help.render(ctx.app.mode, theme.title_style, key_style, theme.dim_style)
  end

  local node = ctx.app.focused_node
  if not node then
    return { CustomParagraph = { ui = { title = { format = " preview ", style = theme.title_style } }, body = "" } }
  end

  -- Reload from the first chunk when the file or its modification time changes.
  local key = node.absolute_path .. "#" .. tostring(node.last_modified)
  if preview_cache.key ~= key then
    preview_cache.key = key
    load_preview(node, PREVIEW_INITIAL_LINES)
  end

  -- A new focus starts at the top.
  if preview_scroll.path ~= node.absolute_path then
    preview_scroll.path = node.absolute_path
    preview_scroll.offset = 0
  end

  -- Load more when the requested window runs past the loaded lines.
  local height = math.max(ctx.layout_size.height - 2, 1)
  local needed = preview_scroll.offset + height
  if not preview_cache.complete and needed > #preview_cache.lines then
    local limit = math.min(math.max(preview_cache.limit * 2, needed + height), PREVIEW_MAX_LINES)
    load_preview(node, limit)
  end

  -- Keep the offset inside the content.
  local last_offset = math.max(#preview_cache.lines - height, 0)
  preview_scroll.offset = math.min(math.max(preview_scroll.offset, 0), last_offset)
  preview_scroll.height = height

  local visible = table.move(preview_cache.lines, preview_scroll.offset + 1, preview_scroll.offset + height, 1, {})
  local title = " " .. node.relative_path .. " "
  if last_offset > 0 then
    local total = preview_cache.complete and tostring(#preview_cache.lines) or (#preview_cache.lines .. "+")
    title = title .. "[" .. (preview_scroll.offset + 1) .. "/" .. total .. "] "
  end

  return {
    CustomParagraph = {
      ui = { title = { format = title, style = theme.title_style } },
      body = table.concat(visible, "\n"),
    },
  }
end

---Jump to the first line of the preview.
---@return table
local function preview_top()
  preview_scroll.offset = 0
  return {}
end

---Jump to the last page of the preview. The huge offset makes render_preview
---load up to PREVIEW_MAX_LINES and then clamp to the last page.
---@return table
local function preview_bottom()
  preview_scroll.offset = math.huge
  return {}
end

---Scroll the preview by half its height (direction +1 down, -1 up).
---@param direction integer
---@return table
local function scroll_preview(direction)
  local step = math.max(math.floor(preview_scroll.height / 2), 1)
  preview_scroll.offset = math.max(preview_scroll.offset + direction * step, 0)
  return {}
end

---Current git branch of a directory, cached for a few seconds.
---@param pwd string
---@return string
local function git_branch(pwd)
  local now = os.time()
  if branch_cache.pwd == pwd and now - branch_cache.checked_at < GIT_BRANCH_CACHE_SECONDS then
    return branch_cache.branch
  end
  local out = capture("git -C " .. xplr.util.shell_escape(pwd) .. " rev-parse --abbrev-ref HEAD")
  branch_cache = { pwd = pwd, branch = (out:gsub("%s+$", "")), checked_at = now }
  return branch_cache.branch
end

---Dynamic panel: git branch, selection count, focused node info and key hints.
local function render_status(ctx)
  local palette = theme.palette
  local parts = {}
  local tab_list = tabs.status_text(ctx.app, { fg = palette.accent, add_modifiers = { "Bold" } }, theme.dim_style)
  if tab_list then
    table.insert(parts, tab_list)
  end
  local branch = git_branch(ctx.app.pwd)
  if branch ~= "" then
    table.insert(parts, xplr.util.paint("\u{e0a0} " .. branch, { fg = palette.ok, add_modifiers = { "Bold" } }))
  end
  local selected = #ctx.app.selection
  local selection_style = selected > 0 and { fg = palette.warn, add_modifiers = { "Bold" } } or theme.dim_style
  table.insert(parts, xplr.util.paint(selected .. " selected", selection_style))

  local node = ctx.app.focused_node
  if node then
    table.insert(parts, xplr.util.permissions_rwx(node.permissions) .. "  " .. (node.human_size or ""))
  end
  table.insert(
    parts,
    xplr.util.paint("? help  F find  B view  J/K </> preview  l open  T/X/Tab tabs  H/L hist  b/' marks  t/z/n sort", theme.dim_style)
  )

  return {
    CustomParagraph = {
      ui = { title = { format = " status ", style = theme.title_style } },
      body = table.concat(parts, xplr.util.paint("  \u{2502}  ", theme.dim_style)),
    },
  }
end

---Layout: default layout with a preview instead of the help menu and a status bar.
local function build_layout()
  return {
    Horizontal = {
      config = { constraints = { { Percentage = LIST_WIDTH_PERCENT }, { Percentage = SIDE_WIDTH_PERCENT } } },
      splits = {
        {
          Vertical = {
            config = {
              constraints = {
                { Length = 3 },
                { Min = 1 },
                { Length = 3 },
                { Length = STATUS_PANEL_HEIGHT },
              },
            },
            splits = {
              "SortAndFilter",
              "Table",
              "InputAndLogs",
              { Dynamic = "custom.ux.render_status" },
            },
          },
        },
        {
          Vertical = {
            config = { constraints = { { Percentage = SELECTION_HEIGHT_PERCENT }, { Percentage = 100 - SELECTION_HEIGHT_PERCENT } } },
            splits = {
              "Selection",
              { Dynamic = "custom.ux.render_preview" },
            },
          },
        },
      },
    },
  }
end

---fzf file jump: lists files (git-tracked inside a repo) and focuses the pick.
local FZF_JUMP_SCRIPT = [===[
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  FILES=$(git ls-files --cached --others --exclude-standard)
else
  FILES=$(find . -maxdepth 6 -type f -not -path '*/.git/*' | sed 's|^\./||')
fi
PTH=$(printf '%s\n' "$FILES" | fzf --height=100% --reverse --prompt='find> ' \
  --preview 'bat --color=always --style=plain --line-range=:100 {}')
if [ -n "$PTH" ]; then
  "$XPLR" -m 'FocusPath: %q' "$PTH"
fi
]===]

---View the focused file in a pager with bat (directories are listed instead).
local VIEW_FOCUS_SCRIPT = [===[
if [ -f "$XPLR_FOCUS_PATH" ]; then
  bat --paging=always --style=numbers,changes -- "$XPLR_FOCUS_PATH"
else
  ls -lAh --group-directories-first --color=always -- "$XPLR_FOCUS_PATH" | less -R
fi
]===]

local help_layout_active = false

---Toggle the right column between the preview and the original help layout.
local function toggle_help_layout()
  help_layout_active = not help_layout_active
  if help_layout_active then
    return { { SwitchLayoutCustom = "ux_help" } }
  end
  return { { SwitchLayoutBuiltin = "default" } }
end

---ranger-like "l": enter a directory, open anything else in vim.
---@param app table  CallLua passes the app state itself (not wrapped in ctx.app)
---@return table
local function open_or_enter(app)
  local node = app.focused_node
  if not node then
    return {}
  end
  local points_to_dir = node.is_dir or (node.symlink ~= nil and node.symlink.is_dir)
  if points_to_dir or node.is_broken then
    return { "Enter" }
  end
  return { { BashExec0 = 'vim -- "$XPLR_FOCUS_PATH"' }, "ExplorePwdAsync" }
end

---@param args table|nil  optional settings:
---  preview = { directory = <cmd>, text = <cmd>, other = <cmd|false>,
---              by_extension = { <ext> = <cmd>, ... } }
local function setup(args)
  args = args or {}
  preview_command.configure(args.preview)

  xplr.fn.custom.ux = {
    render_preview = render_preview,
    render_status = render_status,
    toggle_help_layout = toggle_help_layout,
    open_or_enter = open_or_enter,
    preview_down = function()
      return scroll_preview(1)
    end,
    preview_up = function()
      return scroll_preview(-1)
    end,
    preview_top = preview_top,
    preview_bottom = preview_bottom,
  }

  theme.setup()
  keys.setup()
  ops.setup()
  tabs.setup()

  -- Keep the original layout (with help menu) for the "P" toggle.
  xplr.config.layouts.custom.ux_help = xplr.config.layouts.builtin.default
  xplr.config.layouts.builtin.default = build_layout()

  local on_key = xplr.config.modes.builtin.default.key_bindings.on_key
  on_key["F"] = {
    help = "fuzzy find file (fzf)",
    messages = { { BashExec0 = FZF_JUMP_SCRIPT } },
  }
  on_key["B"] = {
    help = "view file in pager (bat)",
    messages = { { BashExec0 = VIEW_FOCUS_SCRIPT } },
  }
  local open_binding = {
    help = "enter directory / open file in vim",
    messages = { { CallLuaSilently = "custom.ux.open_or_enter" } },
  }
  on_key["l"] = open_binding
  on_key["right"] = open_binding
  on_key["J"] = { help = "scroll preview down", messages = { { CallLuaSilently = "custom.ux.preview_down" } } }
  on_key["K"] = { help = "scroll preview up", messages = { { CallLuaSilently = "custom.ux.preview_up" } } }
  on_key["<"] = { help = "preview: first line", messages = { { CallLuaSilently = "custom.ux.preview_top" } } }
  on_key[">"] = { help = "preview: last line", messages = { { CallLuaSilently = "custom.ux.preview_bottom" } } }
  on_key["P"] = {
    help = "toggle preview / help panel",
    messages = { { CallLuaSilently = "custom.ux.toggle_help_layout" } },
  }
end

return { setup = setup }
