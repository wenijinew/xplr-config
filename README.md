# xplr-config

My configuration for [xplr](https://github.com/sayanarijit/xplr) **1.2.2**, the
hackable terminal file manager. It adds a ranger-like feel to xplr: a live
preview, a status bar, tabs, git marks, bookmarks, a trash folder, and a theme
with valid Nerd Font icons.

```
╭ Sort & filter ─────────────────────────────╮╭ Selection ─────────────────╮
│ rel!^. › [c]dir↑ › [i]rel↓                 ││                            │
╰────────────────────────────────────────────╯╰────────────────────────────╯
╭ ~/repo/project (4) ────────────────────────╮╭ README.md [16/150] ────────╮
│  #   path              perm      size  ... ││ ## Install                 │
│  1 ├─• src/            rwxr-xr-x       ... ││ ...                        │
│  3 ├─  ▶ README.md     rw-r--r--  4 KB ... ││                            │
│  1 ├─M setup.py        rw-r--r--  1 KB ... ││                            │
│  2 ╰─? notes.txt       rw-r--r--  20 B ... ││                            │
╰────────────────────────────────────────────╯│                            │
╭ status ────────────────────────────────────╮│                            │
│ 1:project 2:docs │ main  │ 0 selected │ …  ││                            │
╰────────────────────────────────────────────╯╰────────────────────────────╯
```

## Contents

- [Install](#install)
- [Key bindings](#key-bindings)
- [Features](#features)
- [Layout of this repo](#layout-of-this-repo)
- [Customising](#customising)
- [Requirements](#requirements)
- [Troubleshooting](#troubleshooting)
- [History](#history)

## Install

```bash
git clone https://github.com/wenijinew/xplr-config.git "${XDG_CONFIG_HOME:-$HOME/.config}/xplr"
cd "${XDG_CONFIG_HOME:-$HOME/.config}/xplr"
./install.sh
```

`install.sh` clones the third-party plugins into `plugins/` at pinned commits
and applies `patches/icons-nerd-font-v3.patch` to the icons plugin. A plugin
folder that already exists is skipped, so the script is safe to run again.

| Plugin | Source | Notes |
|--------|--------|-------|
| `icons` | [prncss-xyz/icons.xplr](https://github.com/prncss-xyz/icons.xplr) | patched for Nerd Fonts v3 (fork: [wenijinew/icons.xplr](https://github.com/wenijinew/icons.xplr), branch `local-nerd-icons`) |
| `dual-pane` | [sayanarijit/dual-pane.xplr](https://github.com/sayanarijit/dual-pane.xplr) | unchanged |
| `xclip` | [sayanarijit/xclip.xplr](https://github.com/sayanarijit/xclip.xplr) | unchanged |
| `ux` | this repo (`plugins/ux/`) | everything described below |

## Key bindings

Keys added or changed by this config (default mode). All other xplr defaults
still apply; press `?` for the full list.

### Navigation

| Key | Action |
|-----|--------|
| `l`, `→` | enter a directory; open a file in **vim** (ranger style) |
| `h`, `←` | go to the parent directory (xplr default) |
| `H` / `L` | back / forward in the directory history |
| `F` | fuzzy-find a file with **fzf** (git files inside a repo) and focus it |
| `b` | bookmark the current directory |
| `'` | jump to a bookmark (fzf) |
| `.` | show / hide hidden files (hidden by default) |

### Tabs

xplr has no tabs of its own; `plugins/ux/tabs.lua` adds them.

| Key | Action |
|-----|--------|
| `T` | new tab on the current directory (max 9) |
| `X` | close the current tab |
| `Tab`, `]` | next tab |
| `Shift+Tab`, `[` | previous tab |

Each tab remembers its directory, focused item, sorters and filters. With more
than one tab, the status bar shows the list (`1:project 2:docs`), current tab
highlighted. Tabs live only as long as the xplr session.

`Tab` replaces xplr's "next visited path" binding; use `L` for that.

### Preview and viewing

| Key | Action |
|-----|--------|
| `J` / `K` | scroll the preview down / up by half a page |
| `<` / `>` | jump to the first / last line of the preview |
| `B` | view the file in a pager (`bat`); directories are listed in `less` |
| `P` | switch the right column between preview and the help menu |

### Sorting

Folders always stay first. In sort mode (`s`), each sorter key sets the order:
`s` `s` sorts by size, `s` `S` by size descending, `s` `m` by modified time
(oldest first; `M` newest first; replaces xplr's "by mime type"), and so on, with name as the tie-breaker. (Plain xplr appends the sorter at the end,
where it only breaks ties and seems to do nothing.) `!` reverses everything,
`ctrl-r` resets. One-key shortcuts in the normal mode:

| Key | Sort by |
|-----|---------|
| `n` | name |
| `t` | newest first |
| `z` | biggest first |

### Delete

| Keys | Action |
|------|--------|
| `d` `d` | **move to trash** (asks Y/n) |
| `d` `D` | permanent delete (xplr default, asks Y/n) |

## Features

### Preview panel

The right column shows the focused item instead of the help menu:

- **text files**: syntax-highlighted by `bat`, scrollable to the end with `J` / `K`;
- **directories**: a coloured listing;
- **other files**: type, size, permissions and symlink target.

The title shows the position (`README.md [16/150]`) when the file is longer than
the panel. Content is cached per file and modification time, so moving the focus
is fast. Large files are read in chunks: the first 500 lines, then twice as many
each time scrolling reaches the loaded end (up to 200,000 lines). While more is
available the title shows a `+`, for example `[481/1000+]`. `B` opens the whole
file in a pager.

### Key tips in modes

After a mode key such as `s` (sort), `f` (filter) or `g` (go to), the preview
panel lists that mode's keys with their help text, single keys first. It
switches back to the preview when the mode ends (`enter` or `esc`). Modes that
have their own full-screen help (for example delete) keep it.

### Status bar

Below the input panel: tab list, git branch (green), selection count (yellow
when not zero), permissions and size of the focused item, and key hints.

### Table

| Column | Content |
|--------|---------|
| `#` | focused row: its row number (bold cyan); other rows: distance to the focus, for xplr's number-key jumps |
| `path` | dim tree lines `├─` `╰─`, git mark, icon, name |
| `perm` | coloured `rwx` |
| `size` | human size |
| `modified` | short date `yy-mm-dd HH:MM` |

**Focus and selection** have no brackets: the focused row has a Nerd Font arrow
(`U+F0DA`) on a dark-grey background, selected rows a green check (`U+F00C`).
Nerd Font glyphs are named by codepoint here because Markdown viewers usually
lack the font.

**Git marks** (next to the name):

| Mark | Meaning |
|------|---------|
| `M` | modified |
| `A` | added |
| `D` | deleted |
| `?` | untracked |
| `!` | conflict |
| `•` | directory that contains changes |

`git status` runs at most every 5 seconds per directory and is stopped after
2 seconds, so a huge repository shows no marks rather than freezing xplr.

**Colours by type**: dotfiles dimmed; scripts and code green; config files
yellow; archives red; logs and temporary files grey.

### Trash

`d` `d` moves items to `${XDG_DATA_HOME:-~/.local/share}/xplr-trash/<date>/`.
Every move is appended to `xplr-trash/manifest.tsv`:

```
<timestamp>  <original path>  <path in trash>
```

Restore a file by moving it back to its original path. Empty the trash by
removing old date folders.

### Bookmarks

Stored one path per line in `bookmarks` next to `init.lua` (git-ignored, so
each machine keeps its own). Edit it with any editor to remove entries.

### Icons

Nerd Fonts v3 removed the old Material Design range (`U+F500`–`U+FD46`), so many
icons in `icons.xplr` showed as `?` boxes. The patch replaces all 50 of them with
codepoints that exist in v3, checked against the font's character map. The
default focus marker `▸` (`U+25B8`) also drew as `?` in some fonts; it is
replaced by a Nerd Font arrow.

### Preview commands

The command for each kind of item is configurable in `init.lua`:

```lua
require("ux").setup({
  preview = {
    directory = "ls -A1p --group-directories-first --color=always -- {path}",
    text = "head -n {limit} -- {path} | bat --color=always --style=plain --paging=never --file-name {name} -",
    other = "file -b -- {path}",
    by_extension = {
      json = "jq -C . -- {path}",
    },
  },
})
```

| Key | Used for | Default |
|-----|----------|---------|
| `by_extension` | files with that extension (checked first, case-insensitive) | none |
| `text` | text files | `head` piped into `bat` |
| `directory` | directories | `ls` with colours |
| `other` | everything else | built-in summary (type, size, permissions) |

Placeholders, all shell-escaped: `{path}` absolute path, `{name}` file name,
`{limit}` number of lines needed. The output is always cut to `{limit}` lines,
so a command may print the whole file. Set a key to `false` to use the built-in
summary instead.

## Layout of this repo

```
init.lua                  entry point: general settings, plugin loading, focus/selection style
install.sh                clones third-party plugins, applies patches
patches/
  icons-nerd-font-v3.patch
plugins/ux/
  init.lua                layout, preview panel, status bar, F / B / P / J / K / l
  theme.lua               palette, table columns, header, tree, panel borders
  names.lua               git marks, dimmed dotfiles, colour by file type
  keys.lua                H / L history, b / ' bookmarks, t / z / n sorting
  tabs.lua                T / X / Tab / Shift+Tab tabs
  ops.lua                 trash on d d
  preview_command.lua     configurable preview commands
  mode_help.lua           key tips for sort, filter and other modes
```

`ux` must be loaded **before** `dual-pane` in `init.lua`, because `dual-pane`
derives its layouts from the default layout that `ux` replaces.

## Customising

| What | Where |
|------|-------|
| colours (accent, titles, borders, dim) | `M.palette` in `plugins/ux/theme.lua` |
| list / preview width split | `LIST_WIDTH_PERCENT` in `plugins/ux/init.lua` |
| preview chunk size / maximum length | `PREVIEW_INITIAL_LINES`, `PREVIEW_MAX_LINES` in `plugins/ux/init.lua` |
| file-type colours | `EXTENSION_COLOURS` in `plugins/ux/names.lua` |
| git refresh / timeout | `GIT_CACHE_SECONDS`, `GIT_TIMEOUT_SECONDS` in `plugins/ux/names.lua` |
| maximum tabs | `MAX_TABS` in `plugins/ux/tabs.lua` |
| show hidden files by default | `show_hidden` in `init.lua` |

## Requirements

| Tool | Used for | Required |
|------|----------|----------|
| xplr 1.2.2 | everything | yes |
| a Nerd Font **v3** (e.g. Hack Nerd Font) | icons, arrows, git branch glyph | yes |
| git | install script, git marks, branch | yes |
| bat | preview highlighting, `B` | recommended |
| fzf | `F`, `'` | recommended |
| vim | `l` on a file | recommended |
| xclip | clipboard plugin | optional |

## Troubleshooting

| Symptom | Cause and fix |
|---------|---------------|
| icons show as `?` boxes | the terminal font is not a Nerd Font v3, or `install.sh` ran without the patch |
| no git marks in a big repo | `git status` took longer than 2 seconds; raise `GIT_TIMEOUT_SECONDS` |
| `Alt` + key does nothing | xplr 1.2.2 supports `Alt` only with letters and digits; terminal multiplexers may also take `Alt` chords |
| preview stops at line 200,000 | by design (`PREVIEW_MAX_LINES`); use `B` |
| tabs gone after restart | tabs are not saved between sessions |

## History

| Step | Change |
|------|--------|
| 1 | Replaced 50 removed Nerd Font v2 glyphs in `icons.xplr` with valid v3 codepoints |
| 2 | Fixed the `?` focus marker; removed the brackets around the focused row; focus background and selection check mark; hidden files off by default |
| 3 | `ux` plugin: preview panel (bat), status bar, `F` fzf find |
| 4 | `B` pager view, `P` preview/help toggle, 60/40 width split |
| 5 | Theme: index column, dim tree lines, coloured header, titles and borders; `l` opens files in vim |
| 6 | `H` / `L` history, `b` / `'` bookmarks, `t` / `z` / `n` sorting |
| 7 | Config put under git; trash on `d d`, git marks, dimmed dotfiles, colours by type |
| 8 | `install.sh` for third-party plugins with the icons patch |
| 9 | Tabs (`T`, `X`, `]`, `[`), then `Tab` / `Shift+Tab` |
| 10 | `J` / `K` preview scrolling |
| 11 | `<` / `>` jump to the top / end of the preview; preview loads in growing chunks, so `J` reaches the end of long files (was capped at 200 lines) |
| 12 | Configurable preview commands (`preview` in `init.lua`) |
| 13 | No screen flash on `l` and tab keys; key tips in sort, filter and other modes |
| 14 | Sort-mode keys set the primary order (`s` `s` really sorts by size) |

Every key was tested by running xplr in a pseudo-terminal, sending the keys and
checking the resulting directory, file order or drawn screen.
