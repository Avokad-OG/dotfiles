#!/bin/bash
# Tests for the remote clipboard module: which clipboard provider is selected by
# environment, and that a `<leader>y` copy arrives as OSC 52. The OSC 52 part
# uses a private tmux server only as a terminal stand-in that accepts clipboard
# escapes; nvim inside it runs with $TMUX unset, so it takes the headless path.
# Run from anywhere: `tests/nvim-clipboard.sh`.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
sock="nvim-clipboard-test-$$"
cleanup() {
  tmux -L "$sock" kill-server 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

pass=0
fail=0
ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL %s\n' "$1" >&2; }
eq() { # eq <label> <got> <want>
  if [[ $2 == "$3" ]]; then
    ok "$1: $2"
  else
    bad "$1: got '$2', want '$3'"
  fi
}

if ! command -v nvim >/dev/null; then
  echo "SKIP: nvim not installed"
  exit 0
fi

# probe <label> <expected g:clipboard> [ENV=VAL ...]
# Headless run of the repo config; reads the provider choice back from a file.
probe() {
  local label=$1 expect=$2
  shift 2
  local out="$work/probe.out"
  rm -f "$out"
  env -u DISPLAY -u WAYLAND_DISPLAY -u TMUX -u SSH_TTY -u SSH_CONNECTION \
    XDG_CONFIG_HOME="$repo/.config" "$@" \
    nvim --headless -i NONE \
    +"lua vim.fn.writefile({ tostring(vim.g.clipboard), vim.o.clipboard, vim.fn[\"provider#clipboard#Error\"]() }, '$out')" \
    +qa >/dev/null 2>&1 || true
  local got clip err
  got=$(sed -n 1p "$out" 2>/dev/null || echo missing)
  clip=$(sed -n 2p "$out" 2>/dev/null || echo missing)
  err=$(sed -n 3p "$out" 2>/dev/null || echo missing)
  eq "$label g:clipboard" "$got" "$expect"
  eq "$label clipboard option" "$clip" ""
  if [[ $expect == osc52 ]]; then
    eq "$label provider error" "$err" ""
  fi
}

echo "provider selection"
if [[ $(uname -s) == Darwin ]]; then
  probe "macOS desktop" nil
else
  probe "headless linux" osc52
fi
probe "ssh, no display" osc52 SSH_CONNECTION="192.0.2.1 12345 192.0.2.2 22"
if [[ $(uname -s) == Darwin ]]; then
  probe "display session" nil
else
  probe "wayland display" nil WAYLAND_DISPLAY=wayland-test
fi
if command -v tmux >/dev/null; then
  probe "ssh inside tmux" nil SSH_CONNECTION="192.0.2.1 12345 192.0.2.2 22" TMUX="/tmp/tmux-test,1,0"
else
  echo "  skip tmux provider (tmux not installed)"
fi

if ! command -v tmux >/dev/null; then
  echo "SKIP: OSC 52 end-to-end needs tmux as terminal stand-in"
else
  echo "OSC 52 copy"
  printf 'alpha\nbeta\ngamma\n' > "$work/file.txt"
  printf 'set -g set-clipboard on\n' > "$work/tmux.conf"
  tmux -L "$sock" -f "$work/tmux.conf" new-session -d -x 140 -y 35 \
    "env -u TMUX -u DISPLAY -u WAYLAND_DISPLAY XDG_CONFIG_HOME='$repo/.config' nvim -i NONE '$work/file.txt'"
  ready=0
  for _ in $(seq 1 60); do
    if tmux -L "$sock" capture-pane -p 2>/dev/null | grep -q 'NORMAL'; then
      ready=1
      break
    fi
    sleep 0.5
  done
  if [[ $ready == 1 ]]; then ok "nvim TUI ready"; else bad "nvim TUI did not reach NORMAL"; fi
  tmux -L "$sock" send-keys -l 'yy'
  sleep 0.5
  plain=$(tmux -L "$sock" show-buffer 2>/dev/null || true)
  eq "plain yy leaves the clipboard alone" "$plain" ""
  tmux -L "$sock" send-keys -l ' yy'
  sleep 0.8
  got=$(tmux -L "$sock" show-buffer 2>/dev/null || true)
  eq "OSC 52 copy reaches terminal clipboard" "$got" "alpha"
  tmux -L "$sock" kill-server 2>/dev/null || true
fi

echo
echo "$pass passed, $fail failed"
[[ $fail == 0 ]]
