#!/bin/bash
# Tests for OS detection in install.sh: a machine carrying Omarchy reports its
# base distro in /etc/os-release (Arch Linux ARM says ID=archarm), so the
# omarchy command is the marker. /etc/os-release comes from fixtures via
# DOTFILES_OS_RELEASE; the command comes from a stub bin dir. Runs on any host.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/os-detect.XXXXXX")"
trap 'rm -rf "$work"' EXIT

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

printf 'NAME="Arch Linux ARM"\nID=archarm\nID_LIKE=arch\n' > "$work/os-archarm"
printf 'NAME="Arch Linux"\nID=arch\nID_LIKE=arch\n' > "$work/os-arch"
printf 'NAME="Omarchy"\nID=omarchy\nID_LIKE=arch\n' > "$work/os-omarchy"
printf 'NAME="Ubuntu"\nID=ubuntu\nID_LIKE=debian\nVERSION_CODENAME=resolute\n' > "$work/os-ubuntu"
printf 'NAME="Raspbian"\nID=raspbian\nID_LIKE=debian\n' > "$work/os-raspbian"

mkdir -p "$work/bin"
printf '#!/bin/sh\nexit 0\n' > "$work/bin/omarchy"
chmod +x "$work/bin/omarchy"

detect() { # detect <os-release fixture> [bin dir to prepend]
  local fixture=$1 bin=${2:-}
  PATH="${bin:+$bin:}$PATH" DOTFILES_OS_RELEASE="$fixture" \
    bash -c 'source "$1/install.sh"; detect_os' _ "$repo"
}

echo "install.sh detect_os"
eq "archarm + omarchy command" "$(detect "$work/os-archarm" "$work/bin")" omarchy
eq "arch + omarchy command" "$(detect "$work/os-arch" "$work/bin")" omarchy
eq "ubuntu + omarchy command" "$(detect "$work/os-ubuntu" "$work/bin")" omarchy
eq "ID=omarchy without the command" "$(detect "$work/os-omarchy")" omarchy

if command -v omarchy >/dev/null 2>&1; then
  echo "  skip base-distro cases: this host has the omarchy command"
else
  eq "archarm without the command" "$(detect "$work/os-archarm")" unknown
  eq "ubuntu without the command" "$(detect "$work/os-ubuntu")" debian
fi

echo "lib is_omarchy"
is_omarchy_with() { # <os-release fixture> [bin dir to prepend]
  local fixture=$1 bin=${2:-}
  PATH="${bin:+$bin:}$PATH" DOTFILES_OS_RELEASE="$fixture" \
    bash -c 'source "$1/lib/shell.sh"; if is_omarchy; then echo yes; else echo no; fi' _ "$repo"
}

eq "archarm + omarchy command" "$(is_omarchy_with "$work/os-archarm" "$work/bin")" yes
eq "ID=omarchy without the command" "$(is_omarchy_with "$work/os-omarchy")" yes
if ! command -v omarchy >/dev/null 2>&1; then
  eq "archarm without the command" "$(is_omarchy_with "$work/os-archarm")" no
fi

echo "lib is_debian"
is_debian_with() { # <os-release fixture> [bin dir to prepend]
  local fixture=$1 bin=${2:-}
  PATH="${bin:+$bin:}$PATH" DOTFILES_OS_RELEASE="$fixture" \
    bash -c 'source "$1/lib/shell.sh"; if is_debian; then echo yes; else echo no; fi' _ "$repo"
}

if command -v omarchy >/dev/null 2>&1; then
  echo "  skip Debian-family positives: this host has the omarchy command"
else
  eq "ubuntu" "$(is_debian_with "$work/os-ubuntu")" yes
  eq "raspbian" "$(is_debian_with "$work/os-raspbian")" yes
fi
eq "archarm" "$(is_debian_with "$work/os-archarm")" no
eq "arch" "$(is_debian_with "$work/os-arch")" no
eq "omarchy fixture" "$(is_debian_with "$work/os-omarchy")" no
eq "ubuntu + omarchy command" "$(is_debian_with "$work/os-ubuntu" "$work/bin")" no

echo
echo "$pass passed, $fail failed"
[[ $fail == 0 ]]
