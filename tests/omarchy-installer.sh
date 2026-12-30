#!/bin/bash
# Tests for the Omarchy installer plumbing: the `omarchy` profile resolves to the
# right package list and links, `--check` writes nothing, and link() adopts only
# untouched Omarchy stock. Run on an Omarchy host (`tests/omarchy-installer.sh`);
# nothing is installed and the desktop state is never touched.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v omarchy >/dev/null 2>&1; then
  echo "SKIP: not an Omarchy host"
  exit 0
fi

pass=0
fail=0

ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL %s\n' "$1" >&2; }

has() { # has <label> <needle> <haystack>
  if [[ $3 == *"$2"* ]]; then ok "$1"; else bad "$1 (missing: $2)"; fi
}

lacks() { # lacks <label> <needle> <haystack>
  if [[ $3 == *"$2"* ]]; then bad "$1 (found: $2)"; else ok "$1"; fi
}

work="$(mktemp -d "${TMPDIR:-/tmp}/omarchy-installer.XXXXXX")"
trap 'rm -rf "$work"' EXIT

##############################################################################
echo "== --check in a sandbox HOME"
##############################################################################
home="$work/home"
mkdir -p "$home"

if HOME="$home" "$repo/install-omarchy.sh" --check >"$work/check.out" 2>&1; then
  ok "install-omarchy.sh --check exits 0"
else
  bad "install-omarchy.sh --check failed: $(tail -n 3 "$work/check.out")"
fi
check="$(cat "$work/check.out")"

has "--check reports the omarchy profile" "profile: omarchy" "$check"
has "--check reports pacman" "manager: pacman" "$check"
has "--check lists the profile blocks" "blocks:  neovim starship omarchy-theme 1password keyd" "$check"
lacks "--check names no apt packages on Omarchy" "apt 0" "$check"

pacman_line="$(sed -n 's/^  pacman:  //p' "$work/check.out" | head -n 1)"
for pkg in neovim npm nodejs luacheck 1password 1password-cli keyd; do
  case " $pacman_line " in
  *" $pkg "*) ok "pacman list has $pkg" ;;
  *) bad "pacman list is missing $pkg ($pacman_line)" ;;
  esac
done

if grep -qE '^  omarchy-theme +pacman 0 +mason 0 +parsers 0 +links 2 +steps 2' "$work/check.out"; then
  ok "omarchy-theme block contributes 2 links and 2 steps"
else
  bad "omarchy-theme block counts: $(grep '^  omarchy-theme ' "$work/check.out")"
fi

if grep -qE '^  1password +pacman 2 +mason 0 +parsers 0 +links 0 +steps 1' "$work/check.out"; then
  ok "1password block contributes app and CLI packages and its rc step"
else
  bad "1password block counts: $(grep '^  1password ' "$work/check.out")"
fi

if grep -qE '^  keyd +pacman 1 +mason 0 +parsers 0 +links 0 +steps 3' "$work/check.out"; then
  ok "keyd block contributes its package, config validation, link and enable steps"
else
  bad "keyd block counts: $(grep '^  keyd ' "$work/check.out")"
fi

if [[ -z "$(ls -A "$home")" ]]; then
  ok "--check wrote nothing into the sandbox HOME"
else
  bad "--check wrote into the sandbox HOME: $(ls -A "$home")"
fi

if HOME="$home" "$repo/install-omarchy.sh" --profile nope --check >/dev/null 2>&1; then
  bad "an unknown profile was accepted"
else
  ok "an unknown profile is rejected"
fi

if HOME="$home" "$repo/install-omarchy.sh" --help >/dev/null 2>&1; then
  ok "--help exits 0"
else
  bad "--help failed"
fi

if HOME="$home" "$repo/install.sh" --check >"$work/dispatch.out" 2>&1 &&
  grep -q '^profile: omarchy$' "$work/dispatch.out"; then
  ok "install.sh detects Omarchy and dispatches to install-omarchy.sh"
else
  bad "install.sh dispatch: $(tail -n 2 "$work/dispatch.out" 2>/dev/null)"
fi

##############################################################################
echo "== profile resolution"
##############################################################################
res="$work/resolve.out"
HOME="$home" bash -c '
  set -euo pipefail
  DOTFILES_DIR="$1"
  source "$DOTFILES_DIR/lib.sh"
  resolve_profile omarchy >/dev/null
  printf "links=%s\n" "$(IFS=";"; printf "%s" "${PROFILE_LINKS[*]}")"
  printf "pacman=%s\n" "${PROFILE_PACMAN[*]}"
' _ "$repo" >"$res"

links="$(sed -n 's/^links=//p' "$res")"
has "profile links the Neovim config" ".config/nvim|" "$links"
has "profile links the nvim palette template" ".config/omarchy/themed/avokad-nvim.lua.tpl|" "$links"
has "profile links the starship template" ".config/omarchy/themed/starship.toml.tpl|" "$links"
lacks "profile does not link the static starship.toml on Omarchy" ".config/starship.toml|" "$links"

pacman="$(sed -n 's/^pacman=//p' "$res")"
has "profile resolves npm" "npm" "$pacman"
has "profile resolves keyd" "keyd" "$pacman"
lacks "profile resolves no Debian-only package name" "python3-venv" "$pacman"
lacks "profile resolves no Debian-only lua package name" "lua5.4" "$pacman"

##############################################################################
echo "== link(): Omarchy stock adoption"
##############################################################################
run_link() { # run_link <home> <src> <dst>
  HOME="$1" bash -c '
    set -euo pipefail
    DOTFILES_DIR="$1"
    source "$DOTFILES_DIR/lib.sh"
    link "$2" "$3"
  ' _ "$repo" "$2" "$3"
}

stock_starship=/usr/share/omarchy/config/starship.toml
stock_nvim=/etc/skel/.config/nvim

if [[ -f $stock_starship ]]; then
  # Untouched stock -> moved aside to .omarchy-stock, then linked.
  a="$work/adopt-file"
  mkdir -p "$a/.config"
  cp "$stock_starship" "$a/.config/starship.toml"
  run_link "$a" "$repo/.config/starship.toml" "$a/.config/starship.toml" >/dev/null 2>&1 || true
  if [[ -L $a/.config/starship.toml && $(readlink "$a/.config/starship.toml") == "$repo/.config/starship.toml" ]]; then
    ok "untouched stock file is linked"
  else
    bad "untouched stock file was not linked"
  fi
  if cmp -s "$a/.config/starship.toml.omarchy-stock" "$stock_starship"; then
    ok "the stock file is kept at .omarchy-stock"
  else
    bad "the stock backup is missing or differs"
  fi

  # A second run reports it already linked and changes nothing.
  second="$(run_link "$a" "$repo/.config/starship.toml" "$a/.config/starship.toml" 2>&1 || true)"
  has "a re-run reports already linked" "already linked" "$second"

  # A user-edited file is never replaced.
  b="$work/edited-file"
  mkdir -p "$b/.config"
  cp "$stock_starship" "$b/.config/starship.toml"
  printf '\n# local edit\n' >>"$b/.config/starship.toml"
  edited="$(run_link "$b" "$repo/.config/starship.toml" "$b/.config/starship.toml" 2>&1 || true)"
  if [[ ! -L $b/.config/starship.toml && ! -e $b/.config/starship.toml.omarchy-stock ]]; then
    ok "a file that differs from stock is left alone"
  else
    bad "a file that differs from stock was touched"
  fi
  has "the skip is reported" "exists and is not a symlink" "$edited"
else
  echo "  skip: no stock starship.toml at $stock_starship"
fi

if [[ -d $stock_nvim ]]; then
  # Stock directory (lazy-lock.json may drift after a first run) -> adopted.
  c="$work/adopt-dir"
  mkdir -p "$c/.config"
  cp -a "$stock_nvim" "$c/.config/nvim"
  printf '{}\n' >"$c/.config/nvim/lazy-lock.json"
  run_link "$c" "$repo/.config/nvim" "$c/.config/nvim" >/dev/null 2>&1 || true
  if [[ -L $c/.config/nvim && $(readlink "$c/.config/nvim") == "$repo/.config/nvim" ]]; then
    ok "untouched stock directory (lazy-lock drift only) is linked"
  else
    bad "stock directory was not linked"
  fi
  if [[ -d $c/.config/nvim.omarchy-stock ]]; then
    ok "the stock directory is kept at .omarchy-stock"
  else
    bad "the stock directory backup is missing"
  fi

  # A directory with an edited file is the user's -> left alone.
  d="$work/edited-dir"
  mkdir -p "$d/.config"
  cp -a "$stock_nvim" "$d/.config/nvim"
  printf '\n-- local edit\n' >>"$d/.config/nvim/init.lua"
  run_link "$d" "$repo/.config/nvim" "$d/.config/nvim" >/dev/null 2>&1 || true
  if [[ ! -L $d/.config/nvim && ! -e $d/.config/nvim.omarchy-stock ]]; then
    ok "a directory that differs from stock is left alone"
  else
    bad "a directory that differs from stock was touched"
  fi
else
  echo "  skip: no stock nvim dir at $stock_nvim"
fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
(( fail == 0 ))
