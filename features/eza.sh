# shellcheck shell=bash disable=SC2034
# eza as ls, themes from the tracked Catppuccin asset.
feature_eza_apt=(
  eza
)

feature_eza_brew=(
  eza
)

feature_eza_links=(
  "themes-install/eza/catppuccin/macchiato/catppuccin-macchiato-blue.yml|$HOME/.config/eza/theme.yml"
)

eza_rc() {
  local rc_file="${1:-$(rc_default)}"
  append_rc_text eza "$rc_file" <<'EOF'
# eza replaces ls, and reads a theme file instead of LS_COLORS.
if command -v eza >/dev/null 2>&1; then
  export EZA_CONFIG_DIR="$HOME/.config/eza"

  alias ls='eza -lh --group-directories-first --icons=auto'
  alias lsa='eza -alh --group-directories-first --icons=auto'
  alias lt='eza --tree --level=2 --long --icons --git'
  alias lta='lt -a'
  unset LS_COLORS
fi
EOF
}

feature_eza_steps=(
  eza_rc
)
