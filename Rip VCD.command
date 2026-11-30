#!/bin/bash
# Rip VCD
#
# The everyday tool. Put a VCD in the drive and double-click this. It
# asks for a name, then does everything in a row:
#   1. copies the disc to this Mac
#   2. pulls the video out of the copy
#   3. makes an MP4 that plays anywhere
# When a disc is finished it ejects it and offers to do another.
#
# It never overwrites or deletes anything. If a stage fails it stops
# there and keeps everything done so far.

cd "$(dirname "$0")" || exit 1
tool_dir="$PWD"
. "lib/common.sh"
. "lib/disc-check.sh"

require_mac
use_homebrew_tools

rips_dir="$HOME/Movies/VCD Rips"
name_file="$(mktemp "${TMPDIR:-/tmp}/vcdname.XXXXXX")" || {
  say "Could not create a temporary file. Restart the Mac and try again."
  pause_before_close
  exit 1
}
trap 'rm -f "$name_file"' EXIT
trap 'gap; say "Stopped by you before finishing."; exit 130' INT

# Waits up to a minute for the drive to notice a disc. A drive needs a
# little while to spin up after a disc goes in.
wait_for_disc() {
  local waited=0 text
  while [ "$waited" -lt 60 ]; do
    text="$(drutil status 2>/dev/null)"
    interpret_disc "$text" "" ""
    case "$VERDICT" in
      NO_DRIVE|NO_DISC) ;;
      *) return 0 ;;
    esac
    [ -n "${VCD_TEST_MODE:-}" ] && return 1
    [ "$waited" -eq 0 ] && say "Waiting for the drive to read the disc..."
    sleep 3
    waited=$((waited + 3))
  done
  return 1
}

# run_stage SCRIPT: runs one of the other tools as a stage of this one.
run_stage() {
  VCD_PIPELINE=1 VCD_NAME_FILE="$name_file" bash "$tool_dir/$1"
}

start_screen
rule
say "  Rip a VCD: copy it, pull out the video, make an MP4"
rule

# Check everything is installed before starting, not half way through.
missing=""
for tool in cdrdao vcdxrip ffmpeg ffprobe; do
  command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
if [ -n "$missing" ]; then
  gap
  say "Some of the tools this needs are not installed:$missing"
  say "What to do: double-click \"Setup\" first, then try again."
  pause_before_close
  exit 1
fi

done_list=""    # one line per disc: how it went
disc_number=0
while :; do
  disc_number=$((disc_number + 1))
  : >"$name_file"
  wait_for_disc

  # ---- Stage 1: copy ----------------------------------------------------
  gap
  say "=========== Stage 1 of 3: copy the disc ==========="
  run_stage "Copy Disc.command"
  copy_status=$?
  disc_name="$(cat "$name_file")"

  outcome=""
  if [ "$copy_status" -ne 0 ] || [ -z "$disc_name" ]; then
    outcome="stopped at stage 1 (copying the disc)"
  else
    disc_dir="$rips_dir/$disc_name"

    # The disc is not needed any more. Let it go so the next one can be
    # got ready while this one is finished off.
    drutil eject >/dev/null 2>&1
    gap
    say "The disc has been ejected. It is not needed for the rest."

    # ---- Stage 2: extract -------------------------------------------------
    gap
    say "=========== Stage 2 of 3: pull out the video ==========="
    VCD_DISC_NAME="$disc_name" run_stage "Extract Video.command"
    extract_status=$?
    if [ ! -s "$disc_dir/Original video/Video 1.mpg" ]; then
      outcome="stopped at stage 2 (pulling out the video)"
    else
      # ---- Stage 3: convert -----------------------------------------------
      gap
      say "=========== Stage 3 of 3: make the MP4 ==========="
      VCD_DISC_NAME="$disc_name" run_stage "Convert to MP4.command"
      convert_status=$?
      if [ ! -s "$disc_dir/MP4/Video 1.mp4" ]; then
        outcome="stopped at stage 3 (making the MP4)"
      elif [ -e "$disc_dir/$PARTIAL_NOTE" ]; then
        outcome="PARTIAL: only part of the disc could be read. The video ends early"
      elif [ "$extract_status" -ne 0 ] || [ "$convert_status" -ne 0 ]; then
        outcome="finished, but a stage reported a problem. See the reports in its folder"
      elif [ -e "$disc_dir/Damaged spots.txt" ]; then
        outcome="finished, with damaged spots. See \"Damaged spots.txt\" in its folder"
      else
        outcome="finished without errors"
      fi
    fi
  fi

  # ---- Summary for this disc ----------------------------------------------
  gap
  rule
  if [ -n "$disc_name" ]; then
    say "DISC $disc_number, \"$disc_name\": $outcome."
    done_list="$done_list
  $disc_name: $outcome."
    if [ -s "$rips_dir/$disc_name/MP4/Video 1.mp4" ]; then
      say "  Your video: Movies > VCD Rips > $disc_name > MP4"
      if [ -z "${VCD_TEST_MODE:-}" ]; then open "$rips_dir/$disc_name/MP4" 2>/dev/null; fi
    else
      say "  Everything done so far is kept in Movies > VCD Rips > $disc_name."
      say "  The messages above say what went wrong and what to try."
    fi
  else
    say "DISC $disc_number: $outcome."
    say "  The messages above say what went wrong and what to try."
    done_list="$done_list
  (disc $disc_number, no name): $outcome."
  fi
  rule

  # ---- Another? -------------------------------------------------------------
  gap
  answer=""
  read -r -p "Do another disc? Type y or n and press Return: " answer || break
  case "$answer" in
    y|Y|yes|Yes|YES) ;;
    *) break ;;
  esac
  drutil eject >/dev/null 2>&1
  gap
  say "Take out the old disc if it is still in the drive, and put in the"
  say "next one."
  read -r -p "Then press Return. " _ || break
done

gap
rule
say "All done. Discs handled this time:"
say "$done_list"
rule
pause_before_close
