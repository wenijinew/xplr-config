---Navigation key bindings for the default mode: history (H/L), bookmarks (b/'),
---and one-key sorting (t newest, z biggest, n by name).
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local M = {}

local BOOKMARK_FILE_NAME = "bookmarks"

---@return string
local function bookmark_file()
  local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
  return config_home .. "/xplr/" .. BOOKMARK_FILE_NAME
end

---@param path string
---@return string
local function quote(path)
  return xplr.util.shell_escape(path)
end

---Message list that replaces the sorters: folders first, then the given sorter.
---@param sorter string
---@param reverse boolean
---@return table
local function sort_messages(sorter, reverse)
  return {
    "ClearNodeSorters",
    { AddNodeSorter = { sorter = "ByCanonicalIsDir", reverse = true } },
    { AddNodeSorter = { sorter = sorter, reverse = reverse } },
    "ExplorePwdAsync",
  }
end

---Script: add the current directory to the bookmark file (no duplicates).
---@param file string
---@return string
local function add_bookmark_script(file)
  return table.concat({
    "mkdir -p \"$(dirname " .. file .. ")\"",
    "touch " .. file,
    "if grep -qxF -- \"$PWD\" " .. file .. "; then",
    "  \"$XPLR\" -m 'LogWarning: %q' \"already bookmarked: $PWD\"",
    "else",
    "  printf '%s\\n' \"$PWD\" >> " .. file,
    "  \"$XPLR\" -m 'LogSuccess: %q' \"bookmarked: $PWD\"",
    "fi",
  }, "\n")
end

---Script: pick a bookmark with fzf and change into it.
---@param file string
---@return string
local function jump_bookmark_script(file)
  return table.concat({
    "if [ ! -s " .. file .. " ]; then",
    "  \"$XPLR\" -m 'LogWarning: %q' 'no bookmarks yet (press b to add one)'",
    "  exit 0",
    "fi",
    "DIR=$(fzf --height=100% --reverse --prompt='bookmark> ' < " .. file .. ")",
    "if [ -n \"$DIR\" ]; then",
    "  \"$XPLR\" -m 'ChangeDirectory: %q' \"$DIR\"",
    "fi",
  }, "\n")
end

---Find the AddNodeSorter message of a sort-mode key binding.
---@param action table
---@return table|nil
local function added_sorter(action)
  for _, message in ipairs(action.messages or {}) do
    if type(message) == "table" and message.AddNodeSorter then
      return message.AddNodeSorter
    end
  end
  return nil
end

---Make every sorter key in sort mode set the primary order instead of adding a
---sorter at the end (which only breaks ties and looks like it does nothing).
---Result: folders first, the chosen sorter, then name as a tie-breaker.
local function make_sort_keys_primary()
  local on_key = xplr.config.modes.builtin.sort.key_bindings.on_key

  -- m / M: by modified time (replaces xplr's "by mime essence"; l / L still work).
  on_key["m"] = {
    help = "by modified",
    messages = { { AddNodeSorter = { sorter = "ByLastModified", reverse = false } }, "ExplorePwdAsync" },
  }
  on_key["M"] = {
    help = "by modified reverse",
    messages = { { AddNodeSorter = { sorter = "ByLastModified", reverse = true } }, "ExplorePwdAsync" },
  }
  for _, action in pairs(on_key) do
    local sorter = type(action) == "table" and added_sorter(action)
    if sorter then
      local messages = {
        "ClearNodeSorters",
        { AddNodeSorter = { sorter = "ByCanonicalIsDir", reverse = true } },
        { AddNodeSorter = { sorter = sorter.sorter, reverse = sorter.reverse } },
      }
      if sorter.sorter ~= "ByIRelativePath" then
        table.insert(messages, { AddNodeSorter = { sorter = "ByIRelativePath", reverse = false } })
      end
      table.insert(messages, "ExplorePwdAsync")
      action.messages = messages
    end
  end
end

function M.setup()
  make_sort_keys_primary()

  local on_key = xplr.config.modes.builtin.default.key_bindings.on_key
  local file = quote(bookmark_file())

  on_key["H"] = { help = "back in history", messages = { "LastVisitedPath" } }
  on_key["L"] = { help = "forward in history", messages = { "NextVisitedPath" } }

  on_key["b"] = { help = "bookmark this directory", messages = { { BashExecSilently0 = add_bookmark_script(file) } } }
  on_key["'"] = { help = "jump to bookmark (fzf)", messages = { { BashExec0 = jump_bookmark_script(file) } } }

  on_key["t"] = { help = "sort: newest first", messages = sort_messages("ByLastModified", true) }
  on_key["z"] = { help = "sort: biggest first", messages = sort_messages("BySize", true) }
  on_key["n"] = { help = "sort: name", messages = sort_messages("ByIRelativePath", false) }
end

return M
