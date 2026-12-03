# Debian packages bat as batcat, which does not clash with bacula's bat.
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
  alias bat='batcat'
fi
