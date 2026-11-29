#!/bin/bash
# Shared helpers used by every tool in this project.
# Written for the old version of bash that ships with macOS (3.2).

say()  { printf '%s\n' "$*"; }
gap()  { printf '\n'; }
rule() { say "------------------------------------------------------------"; }

# Wait for the owner to press Return so the window does not vanish.
pause_before_close() {
  [ -n "${VCD_TEST_MODE:-}" ] && return 0
  gap
  read -r -p "Press Return to close this window. " _
}

# These tools only work on a Mac. Stop politely anywhere else.
require_mac() {
  [ -n "${VCD_TEST_MODE:-}" ] && return 0
  if [ "$(uname -s)" != "Darwin" ]; then
    say "This tool only works on a Mac, and this computer is not a Mac."
    exit 1
  fi
}

# Homebrew lives in one of two places depending on the kind of Mac.
# Prints the path to it, or nothing if it is not installed.
find_homebrew() {
  local candidate
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  command -v brew 2>/dev/null
}

# Make the Homebrew-installed tools findable from a double-clicked file.
use_homebrew_tools() {
  local brew_path
  brew_path="$(find_homebrew)"
  if [ -n "$brew_path" ]; then
    eval "$("$brew_path" shellenv 2>/dev/null)"
  fi
}

# Run a command but give up after a number of seconds, so a stuck drive
# cannot freeze the tool.  Usage: run_limited SECONDS OUTPUT_FILE command...
run_limited() {
  local limit="$1" out="$2" pid waited=0
  shift 2
  "$@" >"$out" 2>&1 &
  pid=$!
  # Most commands answer almost at once, so look quickly a few times
  # before settling into checking once a second.
  for _ in 1 2 3 4 5; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge "$limit" ]; then
      kill "$pid" 2>/dev/null
      wait "$pid" 2>/dev/null
      printf '(stopped: no answer after %s seconds)\n' "$limit" >>"$out"
      return 1
    fi
    sleep 1
    waited=$((waited + 1))
  done
  wait "$pid"
}
