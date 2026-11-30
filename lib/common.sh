#!/bin/bash
# Shared helpers used by every tool in this project.
# Written for the old version of bash that ships with macOS (3.2).

say()  { printf '%s\n' "$*"; }
gap()  { printf '\n'; }
rule() { say "------------------------------------------------------------"; }

# Wait for the owner to press Return so the window does not vanish.
pause_before_close() {
  [ -n "${VCD_TEST_MODE:-}" ] && return 0
  # When "Rip VCD" is running this tool as one stage of several, it
  # does the waiting itself at the very end.
  [ -n "${VCD_PIPELINE:-}" ] && return 0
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

# choose_disc_folder RIPS_DIR NEEDS_FILE DONE_NAME WHAT_IS_NEEDED
#
# Finds the disc folders in RIPS_DIR that contain NEEDS_FILE (a path
# inside the disc folder) and do not yet contain DONE_NAME. If there is
# one, picks it; if several, shows a numbered list and asks.
#
# Sets CHOSEN_DISC to the folder's name and returns 0, or returns:
#   1  no disc folder has NEEDS_FILE at all
#   2  every folder that has it is already done
#   3  the owner gave no usable answer
# Also sets DONE_COUNT.
choose_disc_folder() {
  local rips="$1" needs="$2" done_name="$3" list folder name count answer tries=0
  CHOSEN_DISC=""
  DONE_COUNT=0
  list="$(mktemp "${TMPDIR:-/tmp}/vcdlist.XXXXXX")" || return 3
  if [ -d "$rips" ]; then
    for folder in "$rips"/*/; do
      [ -s "${folder}${needs}" ] || continue
      name="$(basename "$folder")"
      if [ -e "${folder}${done_name}" ]; then
        DONE_COUNT=$((DONE_COUNT + 1))
      else
        printf '%s\n' "$name" >>"$list"
      fi
    done
  fi
  count="$(grep -c '' "$list")"
  if [ "$count" -eq 0 ]; then
    rm -f "$list"
    [ "$DONE_COUNT" -gt 0 ] && return 2
    return 1
  fi
  if [ "$count" -eq 1 ]; then
    CHOSEN_DISC="$(cat "$list")"
    rm -f "$list"
    say "  Found one: $CHOSEN_DISC"
    return 0
  fi
  say "  Found $count:"
  gap
  awk '{ printf "    %d. %s\n", NR, $0 }' "$list"
  gap
  while [ -z "$CHOSEN_DISC" ]; do
    tries=$((tries + 1))
    if [ "$tries" -gt 5 ] ||
       ! read -r -p "  Type the number of the one to do and press Return: " answer; then
      rm -f "$list"
      return 3
    fi
    case "$answer" in
      ''|*[!0-9]*) say "  Please type just a number from the list."; continue ;;
    esac
    if [ "$answer" -lt 1 ] || [ "$answer" -gt "$count" ]; then
      say "  Please type a number between 1 and $count."
      continue
    fi
    CHOSEN_DISC="$(sed -n "${answer}p" "$list")"
  done
  rm -f "$list"
  return 0
}

# Clears the window at the start of a tool, unless it is running as one
# stage inside "Rip VCD", where the earlier stages should stay visible.
start_screen() {
  [ -n "${VCD_PIPELINE:-}" ] && { gap; return 0; }
  clear 2>/dev/null
}

# Shows a file or folder in Finder. Does nothing during tests, or when
# running as one stage inside "Rip VCD" (which opens the final folder).
#   show_in_finder PATH          opens a folder
#   show_in_finder --reveal PATH highlights a file in its folder
show_in_finder() {
  [ -n "${VCD_TEST_MODE:-}" ] && return 0
  [ -n "${VCD_PIPELINE:-}" ] && return 0
  if [ "$1" = "--reveal" ]; then
    open -R "$2" 2>/dev/null
  else
    open "$1" 2>/dev/null
  fi
}

# A disc that could only be partly copied has this note in its folder.
PARTIAL_NOTE="PARTIAL COPY - read me.txt"
