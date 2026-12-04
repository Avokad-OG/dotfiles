# shellcheck shell=bash
# Logging for every installer: one function per level, and colour that disappears when
# stdout is not a terminal or NO_COLOR is set.

# --- logging ------------------------------------------------------------------
# Every message goes through these, so a run reads as a list of levels and a
# problem is visible without reading the sentence. Colour is dropped when stdout
# is not a terminal or NO_COLOR is set, so redirected logs stay plain text.
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  LOG_RESET=$'\033[0m'
  LOG_C_INFO=$'\033[36m'
  LOG_C_OK=$'\033[32m'
  LOG_C_SKIP=$'\033[90m'
  LOG_C_WARN=$'\033[33m'
  LOG_C_ERROR=$'\033[1;31m'
else
  LOG_RESET=""
  LOG_C_INFO=""
  LOG_C_OK=""
  LOG_C_SKIP=""
  LOG_C_WARN=""
  LOG_C_ERROR=""
fi

# _log <LEVEL> <colour> <stream> <message...>
_log() {
  local level="$1" colour="$2" stream="$3"
  shift 3
  printf '%s[%s]%s %s\n' "$colour" "$level" "$LOG_RESET" "$*" >&"$stream"
}

log_info() { _log INFO "$LOG_C_INFO" 1 "$@"; }

log_ok() { _log OK "$LOG_C_OK" 1 "$@"; }

log_skip() { _log SKIP "$LOG_C_SKIP" 1 "$@"; }

log_warn() { _log WARN "$LOG_C_WARN" 2 "$@"; }

log_error() { _log ERROR "$LOG_C_ERROR" 2 "$@"; }
