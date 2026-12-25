version = "1.0.0"
-- ============================================================
-- Plugin load paths (must be at the top)
-- ============================================================
local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local plugin_dir = config_home .. "/xplr/plugins"

package.path = plugin_dir .. "/?/init.lua;"
.. plugin_dir .. "/?.lua;"
.. package.path

-- ============================================================
-- General settings
-- ============================================================
-- Hidden files off by default; press "." to toggle them.
xplr.config.general.show_hidden = false
xplr.config.general.enable_recover_mode = false

-- ============================================================
-- Plugin: icons (icons.xplr)
-- ============================================================
require("icons").setup()

-- The default focus marker "▸" (U+25B8) is missing in the terminal font and
-- draws as a "?" box. Use Nerd Font glyphs instead, and no brackets.
local general = xplr.config.general
local ARROW = "\u{f0da} "
local CHECK = "\u{f00c} "

-- Focused row: arrow + bold on a grey background.
general.focus_ui.prefix = ARROW
general.focus_ui.suffix = ""
general.focus_ui.style = { bg = "DarkGray", add_modifiers = { "Bold" } }

-- Selected row (space): green check, no strike-through.
general.selection_ui.prefix = "  " .. CHECK
general.selection_ui.suffix = ""
general.selection_ui.style = { fg = "Green" }

-- Row that is both focused and selected.
general.focus_selection_ui.prefix = ARROW .. CHECK
general.focus_selection_ui.suffix = ""
general.focus_selection_ui.style = { fg = "Green", bg = "DarkGray", add_modifiers = { "Bold" } }

-- ============================================================
-- Plugin: ux (preview panel, status bar, fzf jump on "F")
-- Must load before dual-pane: its layouts are derived from the default layout.
-- ============================================================
require("ux").setup()

-- ============================================================
-- Plugin: dual-pane layout (dual-pane.xplr)
-- Press ctrl-w then h/l to switch panes
-- ============================================================
require("dual-pane").setup({
    active_pane_width = { Percentage = 70 },
    inactive_pane_width = { Percentage = 30 },
})

-- ============================================================
-- Plugin: tri-pane layout (tri-pane.xplr, ranger-like)
-- Uncomment below and comment out dual-pane if you prefer 3 panes
-- ============================================================
-- require("tri-pane").setup({
--     as_default_layout = true,
--     left_pane_width = { Percentage = 20 },
--     middle_pane_width = { Percentage = 50 },
--     right_pane_width = { Percentage = 30 },
-- })

-- ============================================================
-- Plugin: system clipboard (xclip.xplr)
-- Requires xclip: sudo apt install xclip
-- yy copy file, yp copy path, p paste
-- ============================================================
require("xclip").setup()

-- Open focused file in $EDITOR (fallback: vi)
xplr.config.modes.builtin.default.key_bindings.on_key["e"] = {
  help = "open in editor",
  messages = {
    { Call = { command = "sh", args = { "-c", "$EDITOR \"$XPLR_FOCUS_PATH\"" } } },
  },
}
