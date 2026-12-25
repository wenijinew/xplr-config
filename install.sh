#!/usr/bin/env bash
# Install the third-party xplr plugins this config needs into ./plugins.
#
# The plugins are separate upstream repos, so they are not stored here. This
# script clones each one at a pinned commit. The icons plugin also gets
# patches/icons-nerd-font-v3.patch (replaces glyphs removed in Nerd Fonts v3).
# A plugin folder that already exists is left untouched.
#
# Usage: ./install.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_DIR="$HERE/plugins"
PATCH_DIR="$HERE/patches"

# name | repository | pinned commit | patch file (optional)
PLUGINS=(
  "icons|https://github.com/prncss-xyz/icons.xplr|6133ea79c41629591c72fa4c51132f7a3cb30782|icons-nerd-font-v3.patch"
  "dual-pane|https://github.com/sayanarijit/dual-pane.xplr|db470860912fb9f36ef397329c0e42c2f76187b8|"
  "xclip|https://github.com/sayanarijit/xclip.xplr|ddbcce2a255537ce8e3680575bbe964b49d05979|"
)

# install_plugin <name> <repository> <commit> <patch file or empty>
install_plugin() {
  local name="$1" repository="$2" commit="$3" patch="$4"
  local target="$PLUGIN_DIR/$name"

  if [ -e "$target" ]; then
    echo "skip   $name (already exists: $target)"
    return 0
  fi

  echo "clone  $name <- $repository @ ${commit:0:9}"
  git clone --quiet "$repository" "$target"
  git -C "$target" checkout --quiet "$commit"

  if [ -n "$patch" ]; then
    echo "patch  $name <- $patch"
    git -C "$target" apply "$PATCH_DIR/$patch"
  fi
}

main() {
  mkdir -p "$PLUGIN_DIR"
  local entry name repository commit patch
  for entry in "${PLUGINS[@]}"; do
    IFS='|' read -r name repository commit patch <<<"$entry"
    install_plugin "$name" "$repository" "$commit" "$patch"
  done
  echo "done. Restart xplr."
}

main "$@"
