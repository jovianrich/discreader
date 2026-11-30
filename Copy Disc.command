#!/bin/bash
# Copy Disc
#
# Double-click this with a VCD in the drive. It copies the whole raw disc
# into one "disc image" file in Movies/VCD Rips/<name you choose>.
#
# It never overwrites or deletes anything. If a copy fails, what was read
# so far is kept and clearly labelled as incomplete.

cd "$(dirname "$0")" || exit 1
. "lib/common.sh"
. "lib/disc-check.sh"
. "lib/disc-image.sh"

require_mac
use_homebrew_tools

rips_dir="$HOME/Movies/VCD Rips"
work_dir=""
disc_released="no"
DISC_DEVICE=""

# Whatever happens, hand the disc back to the Mac so its icon returns
# and it can be ejected in the normal way.
give_disc_back() {
  if [ "$disc_released" = "yes" ] && [ -n "$DISC_DEVICE" ]; then
    diskutil mountDisk "$DISC_DEVICE" >/dev/null 2>&1
    disc_released="no"
  fi
}
tidy_up() {
  give_disc_back
  [ -n "$work_dir" ] && rm -rf "$work_dir"
}
trap tidy_up EXIT
trap 'gap; say "Stopped by you before finishing."; exit 130' INT

stop_with() { # prints the lines given, then waits and quits
  gap
  while [ $# -gt 0 ]; do say "$1"; shift; done
  pause_before_close
  exit 1
}

start_screen
rule
say "  Copy a VCD to this Mac"
rule
gap

# ---- Step 1: are the tools installed? --------------------------------
if ! command -v cdrdao >/dev/null 2>&1; then
  stop_with "The copying tool (cdrdao) is not installed." \
            "What to do: double-click \"Setup\" first, then try again."
fi

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/vcdcopy.XXXXXX")" ||
  stop_with "Could not create a temporary work folder." \
            "What to do: restart the Mac and try again."

# ---- Step 2: check the disc ------------------------------------------
say "Step 1 of 4: checking the disc..."
gap
run_limited 30 "$work_dir/drutil.txt" drutil status
drutil_text="$(cat "$work_dir/drutil.txt")"
interpret_disc "$drutil_text" "" ""
diskutil_text=""
if [ -n "$DISC_DEVICE" ]; then
  run_limited 30 "$work_dir/diskutil.txt" diskutil list "$DISC_DEVICE"
  diskutil_text="$(cat "$work_dir/diskutil.txt")"
fi
interpret_disc "$drutil_text" "$diskutil_text" ""

if [ "$VERDICT" != "VCD" ]; then
  explain_verdict
  stop_with "Nothing was copied." \
            "If you are sure this is a VCD, run \"Check Disc\" and send" \
            "Claude the report it makes."
fi
say "  Drive: $DRIVE_NAME"
say "  Disc:  $DISC_TYPE, laid out like a Video CD, $TRACK_COUNT track(s)"

minutes=""
if [ -n "$USED_BLOCKS" ] && [ "$USED_BLOCKS" -gt 0 ]; then
  minutes=$((USED_BLOCKS / 75 / 60))
  say "  Length: about $minutes minute(s) of video"
fi

# ---- Step 3: ask for a name ------------------------------------------
gap
say "Step 2 of 4: name this disc."
say "  The copy goes in a folder with this name inside Movies > VCD Rips."
say "  Example: Family slideshow 2006"
gap
disc_name=""
tries=0
while [ -z "$disc_name" ]; do
  tries=$((tries + 1))
  if [ "$tries" -gt 5 ]; then
    stop_with "No usable name was given. Nothing was copied."
  fi
  if ! read -r -p "  Type a name and press Return: " answer; then
    stop_with "No name was given. Nothing was copied."
  fi
  # Trim spaces from both ends.
  answer="$(printf '%s' "$answer" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  if [ -z "$answer" ]; then
    say "  The name cannot be empty. Please try again."
    continue
  fi
  case "$answer" in
    */*|*:*)
      say "  The name cannot contain / or : because the Mac does not allow"
      say "  them in folder names. Please try again."
      continue ;;
    .*)
      say "  The name cannot start with a full stop. Please try again."
      continue ;;
  esac
  if [ -e "$rips_dir/$answer" ]; then
    say "  There is already a folder called \"$answer\" in Movies > VCD Rips."
    say "  This tool never overwrites. Please type a different name, for"
    say "  example \"$answer 2\"."
    continue
  fi
  disc_name="$answer"
done

disc_dir="$rips_dir/$disc_name"
image_dir="$disc_dir/Disc image"
# Tell "Rip VCD" (if it is running this) which name was chosen.
[ -n "${VCD_NAME_FILE:-}" ] && printf '%s\n' "$disc_name" >"$VCD_NAME_FILE"

# Is there room? A full CD copied raw is under 900 MB; ask for 1 GB.
mkdir -p "$rips_dir" 2>/dev/null ||
  stop_with "Could not create the folder Movies > VCD Rips." \
            "What to do: check that your Movies folder exists and that" \
            "you can save files in it, then try again."
free_kb="$(df -k "$rips_dir" 2>/dev/null | awk 'NR==2 {print $4}')"
if [ -n "$free_kb" ] && [ "$free_kb" -lt 1048576 ]; then
  stop_with "There is less than 1 GB of free space on this Mac." \
            "Nothing was copied." \
            "What to do: free up some space, then try again."
fi
mkdir -p "$image_dir" ||
  stop_with "Could not create the folder for this disc. Nothing was copied."

log_file="$disc_dir/Copy report.txt"
{
  say "VCD copy report"
  say "Made: $(date)"
  say "Disc name: $disc_name"
  gap
  say "===== Mac version ====="
  sw_vers 2>&1
  gap
  say "===== drutil status ====="
  say "$drutil_text"
  gap
  say "===== diskutil list $DISC_DEVICE ====="
  say "$diskutil_text"
  gap
} >"$log_file" 2>&1

# ---- Step 4: ask the Mac to let go of the disc ------------------------
# The Mac grabs the disc again by itself whenever the copying tool stops,
# so this is done before every copy attempt, not just once.
release_disc() {
  {
    gap
    say "===== diskutil unmountDisk $DISC_DEVICE ====="
  } >>"$log_file"
  if diskutil unmountDisk "$DISC_DEVICE" >>"$log_file" 2>&1; then
    disc_released="yes"
    # Give the drive a moment to settle after being released.
    [ -z "${VCD_TEST_MODE:-}" ] && sleep 3
    return 0
  fi
  return 1
}

gap
say "Step 3 of 4: asking the Mac to let go of the disc..."
say "  The disc icon will disappear from Finder. The disc stays in the"
say "  drive. This is expected, and the icon comes back at the end."
if ! release_disc; then
  say "INCOMPLETE: the disc was never released, so nothing was copied." \
    >"$disc_dir/COPY FAILED - read me.txt"
  stop_with "The Mac would not let go of the disc, so it cannot be copied yet." \
            "Nothing was copied." \
            "What to try:" \
            "  1. Close any Finder window showing the disc, and quit VLC or" \
            "     any other app that might be using it." \
            "  2. Run Copy Disc again and use a different name, because the" \
            "     folder \"$disc_name\" now exists (it holds only a report)." \
            "  3. If it fails again, send Claude the file \"Copy report.txt\"" \
            "     from Movies > VCD Rips > $disc_name."
fi
{
  gap
  say "===== cdrdao scanbus (after the disc was released) ====="
  run_limited 30 "$work_dir/scanbus.txt" cdrdao scanbus
  cat "$work_dir/scanbus.txt"
} >>"$log_file" 2>&1

# ---- Step 5: copy ------------------------------------------------------
# attempt_copy LABEL extra cdrdao options...
# Runs the copy inside the image folder. Leaves disc.bin and disc.toc.
attempt_copy() {
  local label="$1" status
  shift
  COPY_OPTIONS="$*"
  {
    gap
    say "===== Copy attempt: $label ====="
    say "Command: cdrdao read-cd $* --datafile disc.bin -v 2 disc.toc"
  } >>"$log_file"
  (
    cd "$image_dir" || exit 1
    cdrdao read-cd "$@" --datafile disc.bin -v 2 disc.toc 2>&1
  ) | tee "$work_dir/attempt-raw.txt"
  status="${PIPESTATUS[0]}"
  # Keep the report short: drop the hundreds of progress-counter lines,
  # but note the last position reached.
  tr '\r' '\n' <"$work_dir/attempt-raw.txt" >"$work_dir/attempt-lines.txt"
  grep -v -E '^[0-9]+:[0-9][0-9]:00$' "$work_dir/attempt-lines.txt" >"$work_dir/attempt.txt"
  cp "$work_dir/attempt.txt" "$work_dir/attempt-$ATTEMPT_NUMBER.txt"
  {
    cat "$work_dir/attempt.txt"
    say "Last progress counter shown: $(grep -E '^[0-9]+:[0-9][0-9]:00$' "$work_dir/attempt-lines.txt" | tail -1)"
    say "Finished with code: $status"
  } >>"$log_file"
  if [ "$status" -eq 0 ] && [ -s "$image_dir/disc.bin" ] && [ -s "$image_dir/disc.toc" ]; then
    return 0
  fi
  return 1
}

# Rename what a failed attempt left behind so it cannot be mistaken for
# a good copy. Nothing is deleted.
label_incomplete() {
  local n="$1" f
  for f in disc.bin disc.toc; do
    [ -e "$image_dir/$f" ] && mv "$image_dir/$f" "$image_dir/INCOMPLETE attempt $n - $f"
  done
}

gap
say "Step 4 of 4: copying the disc. Please do not unplug the drive."
if [ -n "$minutes" ]; then
  say "  This usually takes a few minutes. The drive will be noisy."
fi
say "  The lines below come from the copying tool itself."
gap

# Which settings to try depends on the kind of disc.
#
# A home-burned disc (CD-R or CD-RW) has a few unreadable "link" blocks
# where the burner stopped and restarted between tracks. They hold no
# video. The option --tao-source tells the copying tool to step over
# them (2 blocks by default). The wider setting steps over 45 blocks at
# the end of each track, which is still inside the empty margin that
# every VCD track ends with.
#
# A factory-pressed disc (CD-ROM) has no such blocks, so it is first
# copied straight through.
case "$DISC_TYPE" in
  CD-R|CD-RW)
    first_label="for a home-burned disc"
    first_options="--read-raw --tao-source"
    first_stepped=2
    second_label="for a home-burned disc, stepping over a wider gap"
    second_options="--read-raw --tao-source --tao-source-adjust 45"
    second_stepped=45
    ;;
  *)
    first_label="for a factory-made disc"
    first_options="--read-raw"
    first_stepped="none"
    second_label="for a home-burned disc"
    second_options="--read-raw --tao-source"
    second_stepped=2
    ;;
esac

copy_ok="no"
copy_attempt=""
ATTEMPT_NUMBER=1
# The options are deliberately split into separate words here.
# shellcheck disable=SC2086
if attempt_copy "$first_label" $first_options; then
  copy_ok="yes"
  copy_attempt="first"
else
  label_incomplete 1
  gap
  say "  The first way of copying did not work. Trying a second way..."
  gap
  ATTEMPT_NUMBER=2
  # shellcheck disable=SC2086
  if release_disc && attempt_copy "$second_label" $second_options; then
    copy_ok="yes"
    copy_attempt="second"
  else
    label_incomplete 2
  fi
fi

give_disc_back

# ---- Step 6: check the copy and report ---------------------------------
gap
rule
partial="no"
if [ "$copy_ok" != "yes" ]; then
  # Both ways failed. See whether enough was read to be worth rescuing:
  # take whichever attempt got further, and try to write a map for it.
  best=""; best_blocks=0; best_stepped=""
  for attempt in 1 2; do
    f="$image_dir/INCOMPLETE attempt $attempt - disc.bin"
    [ -s "$f" ] || continue
    blocks=$(( $(file_bytes "$f") / BLOCK_BYTES ))
    if [ "$blocks" -gt "$best_blocks" ]; then
      best="$attempt"; best_blocks="$blocks"
      if [ "$attempt" -eq 1 ]; then best_stepped="$first_stepped"; else best_stepped="$second_stepped"; fi
    fi
  done
  rescue_possible="no"
  if [ -n "$best" ] && [ -s "$work_dir/attempt-$best.txt" ] &&
     rescue_map "$work_dir/attempt-$best.txt" "$best_stepped" "$best_blocks" >"$work_dir/rescue.toc"; then
    rescue_possible="yes"
  fi

  say "RESULT: The copy did NOT finish."
  gap
  say "Both ways of copying stopped before the end of the disc."
  if [ "$rescue_possible" = "yes" ]; then
    read_toc_layout "$work_dir/rescue.toc" >"$work_dir/rescue-layout.txt"
    rescued_seconds="$(awk 'NR > 1 { b += $4 } END { print int(b / 75) }' "$work_dir/rescue-layout.txt")"
    gap
    say "Some of the disc was read before it stopped: roughly the first"
    say "$(seconds_to_words "$rescued_seconds") of video. That part can be rescued. It would be"
    say "clearly labelled as a partial copy, and it would end early."
    gap
    answer=""
    read -r -p "Rescue the part that was read? Type y or n and press Return: " answer
    case "$answer" in
      y|Y|yes|Yes|YES)
        mv "$image_dir/INCOMPLETE attempt $best - disc.bin" "$image_dir/disc.bin" &&
          cp "$work_dir/rescue.toc" "$image_dir/disc.toc" && partial="yes"
        ;;
    esac
  fi

  if [ "$partial" != "yes" ]; then
    say "INCOMPLETE: both ways of copying this disc failed. See Copy report.txt." \
      >"$disc_dir/COPY FAILED - read me.txt"
    gap
    say "Nothing was deleted: anything that was read is in the folder,"
    say "labelled INCOMPLETE."
    gap
    say "What to try:"
    say "  1. Wipe the shiny side of the disc gently with a soft cloth, from"
    say "     the centre straight out to the edge, and run this again with"
    say "     a different name."
    say "  2. If it fails again, send Claude the file \"Copy report.txt\"."
    say "     It is here:"
    say "       $log_file"
    show_in_finder --reveal "$log_file"
    pause_before_close
    exit 1
  fi

  {
    say "This disc could only be partly copied on $(date)."
    say "The copying stopped before the end of the disc, so the video"
    say "made from this copy ends early. Roughly the first"
    say "$(seconds_to_words "$rescued_seconds") of video was read."
  } >"$disc_dir/$PARTIAL_NOTE"
  {
    gap
    say "===== Partial copy rescued from attempt $best ($best_blocks blocks) ====="
    say "Map written for it:"
    cat "$image_dir/disc.toc"
  } >>"$log_file"
  if [ "$best" -eq 1 ]; then COPY_OPTIONS="$first_options"; else COPY_OPTIONS="$second_options"; fi
  copy_attempt="rescued"
  gap
  rule
fi

bin_file="$image_dir/disc.bin"
bin_bytes="$(wc -c <"$bin_file" | tr -d ' ')"
bin_mb=$((bin_bytes / 1000000))
copied_blocks=$((bin_bytes / 2352))
# Count trouble only in the attempt that worked, not in an earlier
# attempt that was abandoned.
if [ "$partial" = "yes" ]; then
  : >"$work_dir/attempt.txt"
  USED_BLOCKS=""
fi
bad_spots="$(grep -c 'L-EC error' "$work_dir/attempt.txt")"
read_errors="$(grep -ci 'read error' "$work_dir/attempt.txt")"

# Work out where any damaged spots fall, in plain words.
damage_file="$disc_dir/Damaged spots.txt"
if [ "$bad_spots" -gt 0 ] && read_toc_layout "$image_dir/disc.toc" >"$work_dir/layout.txt" 2>/dev/null; then
  sed -n 's/.*L-EC error at sector \([0-9][0-9]*\).*/\1/p' "$work_dir/attempt.txt" |
    describe_damage "$work_dir/layout.txt" >"$work_dir/damage.txt"
fi

# Record how the image was made. Later steps need to know this.
{
  say "kind=raw"
  say "bytes_per_block=2352"
  say "cdrdao_options=$COPY_OPTIONS"
  say "blocks_copied=$copied_blocks"
  say "blocks_expected=${USED_BLOCKS:-unknown}"
  say "partial=$partial"
} >"$image_dir/image-info.txt"

# Compare with what the drive said was on the disc. A small shortfall is
# normal: a burned CD ends with a few blank "run-out" blocks.
size_note="matches what the drive reported"
size_ok="yes"
if [ -n "$USED_BLOCKS" ] && [ "$USED_BLOCKS" -gt 0 ]; then
  shortfall=$((USED_BLOCKS - copied_blocks))
  allowed=$((USED_BLOCKS / 50 + 300))
  if [ "$shortfall" -gt "$allowed" ]; then
    size_ok="no"
    size_note="SMALLER than expected: $copied_blocks of $USED_BLOCKS blocks"
  fi
else
  size_note="could not be compared (the drive did not report a size)"
fi

{
  gap
  say "===== Result ====="
  say "Copy settings: $COPY_OPTIONS ($copy_attempt attempt)"
  say "File size: $bin_bytes bytes ($copied_blocks blocks)"
  say "Expected blocks: ${USED_BLOCKS:-unknown}"
  say "Size check: $size_note"
  say "Damaged spots reported (L-EC): $bad_spots"
  say "Read errors reported: $read_errors"
} >>"$log_file"

if [ "$partial" = "yes" ]; then
  size_note="not compared (this is a partial copy)"
  say "RESULT: Only PART of the disc was copied. That part was rescued."
  gap
  say "  The video made from this copy will end early."
  say "  A note saying so has been left in the folder."
  final=0
elif [ "$size_ok" = "yes" ] && [ "$bad_spots" -eq 0 ] && [ "$read_errors" -eq 0 ]; then
  say "RESULT: Copy finished without errors."
  final=0
elif [ "$size_ok" = "yes" ]; then
  say "RESULT: Copy finished, but the drive struggled with parts of the disc."
  gap
  say "  Damaged blocks reported: $((bad_spots + read_errors))"
  if [ -s "$work_dir/damage.txt" ]; then
    {
      say "Where the drive could not read this disc properly ($(date)):"
      cat "$work_dir/damage.txt"
      gap
      say "Expect a brief glitch in picture or sound at those points."
    } >"$damage_file"
    {
      gap
      say "===== Damaged spots ====="
      cat "$work_dir/damage.txt"
    } >>"$log_file"
    say "  Where they are:"
    head -12 "$work_dir/damage.txt" | sed 's/^/  /'
    if [ "$(grep -c '' "$work_dir/damage.txt")" -gt 12 ]; then
      say "    ...and more. The full list is in \"Damaged spots.txt\"."
    fi
    say "  Expect a brief glitch in picture or sound at those points."
  else
    say "  The video may still be fine, or may have glitches at those spots."
  fi
  final=0
else
  say "RESULT: A copy was made, but it is smaller than it should be."
  gap
  say "  Part of the disc may be missing from the copy."
  say "  Please send Claude the file \"Copy report.txt\"."
  final=1
fi
gap
say "  Disc image: about $bin_mb MB"
say "  Size check: $size_note"
if [ "$copy_attempt" = "second" ]; then
  say "  Note: the second way of copying was used."
fi
gap
say "Saved in: Movies > VCD Rips > $disc_name"
say "  Disc image > disc.bin   the copy of the disc"
say "  Disc image > disc.toc   a small map of what is on the disc"
say "  Copy report.txt         the technical details"
if [ -z "${VCD_PIPELINE:-}" ]; then
  gap
  say "You cannot play the disc image yet. Next, run \"Extract Video\" to"
  say "pull the video out of it."
  gap
  say "The disc icon is back in Finder. You can eject the disc now."
fi
show_in_finder "$disc_dir"
pause_before_close
exit "$final"
