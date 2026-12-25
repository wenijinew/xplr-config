---File operations: "d" in delete mode moves to a trash folder instead of deleting.
---"D" keeps the built-in permanent delete. Every move is logged in a manifest so a
---file can be restored by hand.
---@diagnostic disable
local xplr = xplr
---@diagnostic enable

local M = {}

local TRASH_SCRIPT = [===[
TRASH_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/xplr-trash"
TRASH="$TRASH_ROOT/$(date +%F)"
mkdir -p -- "$TRASH" || { "$XPLR" -m 'LogError: %q' "cannot create $TRASH"; exit 1; }
while IFS= read -r -d '' PTH; do
  printf '%q\n' "$PTH"
done < "${XPLR_PIPE_RESULT_OUT:?}"
echo
read -p "Move these to trash ($TRASH)? [Y/n]: " ANS
[ "${ANS:-Y}" = "Y" ] || [ "$ANS" = "y" ] || exit 0
echo
while IFS= read -r -d '' PTH; do
  PTH_ESC=$(printf %q "$PTH")
  DEST="$TRASH/$(date +%H%M%S%N)_$(basename -- "$PTH")"
  if mv -- "$PTH" "$DEST"; then
    printf '%s\t%s\t%s\n' "$(date +%FT%T)" "$PTH" "$DEST" >> "$TRASH_ROOT/manifest.tsv"
    "$XPLR" -m 'LogSuccess: %q' "$PTH_ESC moved to trash"
  else
    "$XPLR" -m 'LogError: %q' "could not move $PTH_ESC"
    "$XPLR" -m 'FocusPath: %q' "$PTH"
  fi
done < "${XPLR_PIPE_RESULT_OUT:?}"
"$XPLR" -m ExplorePwd
echo
read -p "[press enter to continue]"
]===]

function M.setup()
  local on_key = xplr.config.modes.builtin.delete.key_bindings.on_key
  on_key["d"] = {
    help = "move to trash",
    messages = { { BashExec0 = TRASH_SCRIPT }, "PopMode" },
  }
  on_key["D"].help = "permanent delete (no trash)"
end

return M
