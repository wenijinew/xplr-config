---Name-column decorations: git status marks, dimmed dotfiles, colour by file type.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local M = {}

local GIT_CACHE_SECONDS = 5
local GIT_TIMEOUT_SECONDS = 2
local MARK_WIDTH_PADDING = "  "

-- status code -> { glyph, colour }; first matching code in MARK_PRIORITY wins.
local MARK_PRIORITY = { "!", "D", "M", "A", "?" }
local MARKS = {
  ["!"] = { glyph = "!", fg = "Red" },
  D = { glyph = "D", fg = "Red" },
  M = { glyph = "M", fg = "Yellow" },
  A = { glyph = "A", fg = "Green" },
  ["?"] = { glyph = "?", fg = "Magenta" },
}
local DIR_MARK = { glyph = "\u{2022}", fg = "Yellow" }

local EXTENSION_COLOURS = {
  Green = { "sh", "bash", "zsh", "py", "lua", "pl", "rb", "go", "rs" },
  Yellow = { "yaml", "yml", "json", "toml", "ini", "conf", "cfg", "xml" },
  Red = { "zip", "tar", "gz", "tgz", "bz2", "xz", "7z", "rar" },
  DarkGray = { "log", "tmp", "bak", "swp", "pyc" },
}
local extension_colour = {}
for colour, extensions in pairs(EXTENSION_COLOURS) do
  for _, extension in ipairs(extensions) do
    extension_colour[extension] = colour
  end
end

local git_cache = {} -- parent directory -> { checked_at, marks }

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

---Pick the highest-priority status code out of the two-letter porcelain code.
---@param code string
---@return string|nil
local function status_letter(code)
  if code == "??" then
    return "?"
  end
  if code:find("U") or code == "AA" or code == "DD" then
    return "!"
  end
  for _, letter in ipairs(MARK_PRIORITY) do
    if code:find(letter, 1, true) then
      return letter
    end
  end
  return nil
end

---Read `git status` for a directory: child name -> mark (file letter or directory dot).
---@param parent string
---@return table
local function read_git_marks(parent)
  local marks = {}
  local quoted = xplr.util.shell_escape(parent)
  local inside = capture("git -C " .. quoted .. " rev-parse --is-inside-work-tree"):gsub("%s+$", "")
  if inside ~= "true" then
    return marks
  end
  -- Porcelain paths are relative to the repo root; strip the parent's own prefix.
  local prefix = capture("git -C " .. quoted .. " rev-parse --show-prefix"):gsub("%s+$", "")
  local command = "timeout " .. GIT_TIMEOUT_SECONDS .. " git -C " .. quoted
    .. " status --porcelain=v1 --no-renames --untracked-files=normal -- ."
  for line in capture(command):gmatch("[^\n]+") do
    local letter = status_letter(line:sub(1, 2))
    local relative = line:sub(4):gsub('^"', ""):gsub('"$', "")
    local below_parent = relative:sub(#prefix + 1)
    local child = below_parent:match("^[^/]+")
    if letter and child then
      local is_nested = below_parent:find("/", 1, true) ~= nil
      marks[child] = is_nested and DIR_MARK or MARKS[letter]
    end
  end
  return marks
end

---@param parent string
---@return table
local function git_marks(parent)
  local now = os.time()
  local cached = git_cache[parent]
  if not cached or now - cached.checked_at >= GIT_CACHE_SECONDS then
    cached = { checked_at = now, marks = read_git_marks(parent) }
    git_cache[parent] = cached
  end
  return cached.marks
end

---Two-column git mark (glyph + space) for a node, or blanks when clean.
---@param node table
---@return string
local function mark_text(node)
  local mark = node.parent and git_marks(node.parent)[node.relative_path]
  if not mark then
    return MARK_WIDTH_PADDING
  end
  return xplr.util.paint(mark.glyph, { fg = mark.fg, add_modifiers = { "Bold" } }) .. " "
end

---Extra style for a node: dim dotfiles, colour files by extension.
---@param node table
---@return table|nil
local function type_style(node)
  if (node.relative_path or ""):sub(1, 1) == "." then
    return { add_modifiers = { "Dim" } }
  end
  local colour = not node.is_dir and extension_colour[(node.extension or ""):lower()]
  return colour and { fg = colour } or nil
end

---Decorate a node in place before the built-in name renderer runs.
---Sets node.git_mark (two columns wide); the caller places it next to the tree.
---@param node table
function M.decorate(node)
  node.git_mark = mark_text(node)
  local extra = type_style(node)
  if extra then
    node.style = xplr.util.style_mix({ node.style or {}, extra })
  end
end

return M
