#!/bin/bash
# Tests for the Omarchy theme bridge: run on an Omarchy host from anywhere
# (`tests/omarchy-theming.sh`). Everything runs in throwaway sandbox HOMEs —
# the desktop state is copied, never touched — and a theme switch is simulated
# by staging, rendering and swapping the theme directory (the state-dir part of
# `omarchy theme set`).
#
# Asserts: Neovim starts clean and the palette follows dark and light theme
# switches live; Starship's rendered config follows the theme and its prompt
# runs; a HOME without Omarchy state keeps the saved-colorscheme fallback.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state="$HOME/.local/state/omarchy/current"

if [[ ! -d $state/theme || ! -d /usr/share/omarchy/themes ]]; then
  echo "SKIP: not an Omarchy host"
  exit 0
fi
if ! command -v nvim >/dev/null || ! command -v starship >/dev/null || ! command -v omarchy-theme-color >/dev/null; then
  echo "SKIP: nvim, starship and the Omarchy theme tools must be installed"
  exit 0
fi

pass=0
fail=0

ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL %s\n' "$1" >&2; }

eq() { # eq <label> <got> <want> — hex colours compared case-insensitively
  if [[ ${2,,} == "${3,,}" ]]; then
    ok "$1: $2"
  else
    bad "$1: got '$2', want '$3'"
  fi
}

val() { sed -n "s/^$1=//p" "$work/nvim.out" | head -n 1; }

# Resolved Omarchy token from a colors.toml (Omarchy's own resolver).
token() { # token <colors.toml> <key>
  omarchy-theme-color --file "$1" --all | awk -F'\t' -v key="$2" '$1 == key { print $2 }'
}

# base00 (background) from the rendered NeoVim palette.
palette_bg() { # palette_bg <rendered avokad-nvim.lua>
  sed -nE 's/^[[:space:]]*base00 = "(#[0-9a-fA-F]+)".*/\1/p' "$1" | head -n 1
}

# base01 (lighter background) from the rendered NeoVim palette.
palette_lighter() {
  sed -nE 's/^[[:space:]]*base01 = "(#[0-9a-fA-F]+)".*/\1/p' "$1" | head -n 1
}

# One value from the rendered Starship config's [palettes.omarchy] block.
starship_palette() { # starship_palette <rendered starship.toml> <key>
  sed -nE "s/^$2 = \"(#[0-9a-fA-F]+)\"\$/\1/p" "$1" | head -n 1
}

work="$(mktemp -d "${TMPDIR:-/tmp}/omarchy-theming.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# The host's Neovim data (plugins, Mason tools, parsers) is copied so the
# sandbox never downloads anything: vim.pack finds every plugin already there.
copy_nvim_data() { # copy_nvim_data <sandbox home>
  if [[ -d $HOME/.local/share/nvim ]]; then
    mkdir -p "$1/.local/share"
    cp -a "$HOME/.local/share/nvim" "$1/.local/share/nvim"
  fi
}

# Simulates the state-dir part of `omarchy-theme-set <slug>`: stage next-theme
# from the packaged theme, render the Omarchy templates into it, swap it in and
# rewrite theme.name / theme.generation.
cat >"$work/switch.sh" <<'SWITCH'
#!/bin/bash
set -euo pipefail
slug="$1"
st="$HOME/.local/state/omarchy/current"
rm -rf "$st/next-theme"
mkdir -p "$st/next-theme"
cp -r "/usr/share/omarchy/themes/$slug/." "$st/next-theme/"
OMARCHY_PATH=/usr/share/omarchy omarchy-theme-set-templates >"$HOME/switch-render.log" 2>&1
rm -rf "$st/theme"
mv "$st/next-theme" "$st/theme"
printf '%s\n' "$slug" > "$st/theme.name"
printf '%s-%s\n' "$slug" "$RANDOM$RANDOM" > "$st/theme.generation"
SWITCH
chmod +x "$work/switch.sh"

##############################################################################
echo "== Omarchy sandbox"
##############################################################################
sb="$work/omarchy"
mkdir -p "$sb/.config" "$sb/.local/state" "$sb/.local/share"
cp -a "$repo/.config/nvim" "$sb/.config/nvim"
cp -a "$HOME/.config/omarchy" "$sb/.config/omarchy"
cp -a "$HOME/.local/state/omarchy" "$sb/.local/state/omarchy"
copy_nvim_data "$sb"

# What the installer links: the repo templates and the starship config path.
for tpl in "$repo"/.config/omarchy/themed/*.tpl; do
  ln -sfn "$tpl" "$sb/.config/omarchy/themed/$(basename "$tpl")"
done
ln -sfn "$sb/.local/state/omarchy/current/theme/starship.toml" "$sb/.config/starship.toml"

initial="$(cat "$sb/.local/state/omarchy/current/theme.name")"
HOME="$sb" bash "$work/switch.sh" "$initial"
echo "  rendered the current theme: $initial"

# Expected values, resolved by Omarchy from the theme's colors.toml.
expected_initial_bg="$(token "$sb/.local/state/omarchy/current/theme/colors.toml" background)"
expected_nord_bg="$(token /usr/share/omarchy/themes/nord/colors.toml background)"
expected_latte_bg="$(token /usr/share/omarchy/themes/catppuccin-latte/colors.toml background)"
expected_latte_mode="$(token /usr/share/omarchy/themes/catppuccin-latte/colors.toml mode)"

palette="$sb/.local/state/omarchy/current/theme/avokad-nvim.lua"
starship_cfg="$sb/.local/state/omarchy/current/theme/starship.toml"

eq "rendered Neovim palette exists" "$([[ -f $palette ]] && echo yes || echo no)" yes
eq "rendered Neovim palette background" "$(palette_bg "$palette")" "$expected_initial_bg"

# --- Starship: the rendered config follows the theme ------------------------
echo "-- starship"
eq "rendered starship config exists" "$([[ -f $starship_cfg ]] && echo yes || echo no)" yes
eq "starship palette switched to omarchy" "$(sed -n "s/^palette = '\(.*\)'$/\1/p" "$starship_cfg")" "omarchy"
eq "starship palette has no unresolved tokens" "$(grep -c '{{' "$starship_cfg" || true)" 0
initial_surface="$(starship_palette "$starship_cfg" surface0)"
eq "starship surface0 follows lighter_background" "$initial_surface" \
  "$(token "$sb/.local/state/omarchy/current/theme/colors.toml" lighter_background)"
HOME="$sb" STARSHIP_CACHE="$work/starship-cache" starship prompt >"$work/starship-prompt.out" 2>"$work/starship-prompt.err" ||
  bad "starship prompt failed: $(cat "$work/starship-prompt.err")"
if [[ -s $work/starship-prompt.out ]]; then ok "starship prompt renders with the rendered config"; else bad "starship prompt produced no output"; fi

# --- Neovim: clean startup, live palette follows the switches ----------------
echo "-- neovim"
cat >"$work/driver.lua" <<'DRIVER'
local events = 0
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    events = events + 1
  end,
})

local lines = {}
local function record(tag)
  local hl = vim.api.nvim_get_hl(0, { name = "Normal" })
  lines[#lines + 1] = ("%s.colors_name=%s"):format(tag, tostring(vim.g.colors_name))
  lines[#lines + 1] = ("%s.bg=#%06x"):format(tag, hl.bg or 0)
  lines[#lines + 1] = ("%s.mode=%s"):format(tag, vim.o.background)
  lines[#lines + 1] = ("%s.events=%d"):format(tag, events)
end

record("initial")
vim.fn.system({ "bash", vim.env.SWITCH, "nord" })
vim.wait(2500)
record("nord")
vim.fn.system({ "bash", vim.env.SWITCH, "catppuccin-latte" })
vim.wait(2500)
record("latte")

lines[#lines + 1] = "errmsg=" .. vim.v.errmsg
local ok, res = pcall(vim.api.nvim_exec2, "messages", { output = true })
lines[#lines + 1] = "messages=" .. ((ok and res.output or ""):gsub("%z", " | "))
vim.fn.writefile(lines, vim.env.OUT)
vim.cmd("qa!")
DRIVER

HOME="$sb" SWITCH="$work/switch.sh" OUT="$work/nvim.out" timeout 300 \
  nvim --headless -c "luafile $work/driver.lua" </dev/null >"$work/nvim.log" 2>&1 || true

eq "nvim probe wrote output" "$([[ -s $work/nvim.out ]] && echo yes || echo no)" yes
eq "neovim starts without errors (v:errmsg)" "$(val errmsg)" ""
if grep -qE 'Error executing|E[0-9]+:|Traceback|Vim\(' "$work/nvim.out"; then
  bad "neovim :messages has errors: $(grep -E 'Error executing|E[0-9]+:|Traceback|Vim\(' "$work/nvim.out" | head -n 3)"
else
  ok "neovim :messages has no errors"
fi

eq "startup colorscheme is omarchy" "$(val initial.colors_name)" "omarchy"
eq "startup Normal bg is the theme background" "$(val initial.bg)" "$expected_initial_bg"
eq "startup vim.o.background is dark" "$(val initial.mode)" "dark"
eq "no ColorScheme events before any switch" "$(val initial.events)" "0"

eq "after dark switch: colorscheme still omarchy" "$(val nord.colors_name)" "omarchy"
eq "after dark switch: Normal bg becomes nord ($expected_nord_bg)" "$(val nord.bg)" "$expected_nord_bg"
eq "after dark switch: vim.o.background stays dark" "$(val nord.mode)" "dark"
eq "after dark switch: one ColorScheme event" "$(val nord.events)" "1"

eq "after light switch: colorscheme still omarchy" "$(val latte.colors_name)" "omarchy"
eq "after light switch: Normal bg becomes catppuccin-latte ($expected_latte_bg)" "$(val latte.bg)" "$expected_latte_bg"
eq "after light switch: vim.o.background becomes light" "$(val latte.mode)" "$expected_latte_mode"
eq "after light switch: two ColorScheme events" "$(val latte.events)" "2"

# --- Starship after the switches ---------------------------------------------
eq "starship palette changed with the theme" "$([[ $(starship_palette "$starship_cfg" surface0) != "$initial_surface" ]] && echo yes || echo no)" yes
eq "starship surface0 matches the new theme's lighter_background" \
  "$(starship_palette "$starship_cfg" surface0)" \
  "$(token /usr/share/omarchy/themes/catppuccin-latte/colors.toml lighter_background)"
eq "rendered Neovim palette follows the switch" "$(palette_bg "$palette")" "$expected_latte_bg"

##############################################################################
echo "== non-Omarchy sandbox (fallback path unchanged)"
##############################################################################
plain="$work/plain"
mkdir -p "$plain/.config"
cp -a "$repo/.config/nvim" "$plain/.config/nvim"
copy_nvim_data "$plain"

cat >"$work/plain-probe.lua" <<'LUA'
local lines = {}
lines[#lines + 1] = "colors_name=" .. tostring(vim.g.colors_name)
lines[#lines + 1] = "errmsg=" .. vim.v.errmsg
lines[#lines + 1] = "omarchy_setup=" .. tostring(require("avokad.utils.omarchy").setup())
local ok, res = pcall(vim.api.nvim_exec2, "messages", { output = true })
lines[#lines + 1] = "messages=" .. ((ok and res.output or ""):gsub("%z", " | "))
vim.fn.writefile(lines, vim.env.OUT)
vim.cmd("qa!")
LUA

HOME="$plain" OUT="$work/plain.out" timeout 300 \
  nvim --headless -c "luafile $work/plain-probe.lua" </dev/null >"$work/plain.log" 2>&1 || true

eq "non-Omarchy: nvim starts without errors" "$(sed -n 's/^errmsg=//p' "$work/plain.out" | head -n 1)" ""
eq "non-Omarchy: omarchy bridge returns false" "$(sed -n 's/^omarchy_setup=//p' "$work/plain.out" | head -n 1)" "false"
eq "non-Omarchy: saved-colorscheme fallback (catppuccin-macchiato)" \
  "$(sed -n 's/^colors_name=//p' "$work/plain.out" | head -n 1)" "catppuccin-macchiato"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
(( fail == 0 ))
