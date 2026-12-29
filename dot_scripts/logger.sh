# shellcheck shell=bash
# Colored logger for shell scripts (bash 3.2+ and zsh).
#
# Format: [yyyy-mm-dd HH:MM:SS] [<level>] <message>
#
# Usage:
#   source /path/to/logger.sh
#   logDebug "Loading config"
#   logInfo  "Service started"
#   logWarn  "Disk usage is high"
#   logError "Connection failed"
#
# Settings (environment variables):
#   LOG_LEVEL   Lowest level to print: DEBUG, INFO (default), WARN, ERROR
#   LOG_COLOR   auto (default; only when stderr is a terminal), always, never
#   NO_COLOR    Any non-empty value turns colors off in auto mode
#
# Logs go to stderr, so they never mix with output captured by $(...).

_logPriority() {
  case "$1" in
    DEBUG|debug) echo 0 ;;
    WARN|warn)   echo 2 ;;
    ERROR|error) echo 3 ;;
    *)           echo 1 ;;  # INFO, and the fallback for unknown values
  esac
}

_logUseColor() {
  case "${LOG_COLOR:-auto}" in
    always) return 0 ;;
    never)  return 1 ;;
    *)      [ -t 2 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-}" != "dumb" ] ;;
  esac
}

# _log <level> <ANSI color code> <message...>
_log() {
  local level="$1" color="$2" timestamp
  shift 2

  if [ "$(_logPriority "$level")" -lt "$(_logPriority "${LOG_LEVEL:-INFO}")" ]; then
    return 0
  fi

  timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
  if _logUseColor; then
    printf '[%s] [\033[%sm%s\033[0m] %s\n' "$timestamp" "$color" "$level" "$*" >&2
  else
    printf '[%s] [%s] %s\n' "$timestamp" "$level" "$*" >&2
  fi
}

logDebug() { _log DEBUG '36'   "$@"; }  # cyan
logInfo()  { _log INFO  '32'   "$@"; }  # green
logWarn()  { _log WARN  '33'   "$@"; }  # yellow
logError() { _log ERROR '1;31' "$@"; }  # bold red