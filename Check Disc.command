#!/bin/bash
# Check Disc
#
# Double-click this with a VCD in the drive. It looks at the drive and the
# disc and says in plain language what it found. It does not copy anything
# and does not change anything on the disc or the Mac, apart from saving
# one small report file.

cd "$(dirname "$0")" || exit 1
. "lib/common.sh"
. "lib/disc-check.sh"

require_mac
use_homebrew_tools

clear 2>/dev/null
rule
say "  VCD disc check"
rule
gap
say "Looking at the disc drive. This takes up to a minute..."
gap

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/vcdcheck.XXXXXX")" || {
  say "Could not create a temporary work folder. Restart the Mac and try again."
  pause_before_close
  exit 1
}

# 1. Ask the Mac about the drive and the disc in it.
run_limited 30 "$work_dir/drutil.txt" drutil status
drutil_text="$(cat "$work_dir/drutil.txt")"

# 2. Find the Mac's internal name for the disc, then list its tracks.
interpret_disc "$drutil_text" "" ""
diskutil_text=""
vcdinfo_text=""
if [ -n "$DISC_DEVICE" ]; then
  run_limited 30 "$work_dir/diskutil.txt" diskutil list "$DISC_DEVICE"
  diskutil_text="$(cat "$work_dir/diskutil.txt")"

  # 3. If the VCD tool is installed, ask it too. This is a bonus check:
  #    it also shows early whether that tool can talk to this drive.
  if command -v vcd-info >/dev/null 2>&1; then
    raw_device="/dev/r${DISC_DEVICE#/dev/}"
    run_limited 45 "$work_dir/vcdinfo.txt" \
      vcd-info --no-banner --show-format --show-tracks \
      --cdrom-device="$raw_device"
    vcdinfo_text="$(cat "$work_dir/vcdinfo.txt")"
  fi
fi

# 4. Decide what it all means and say so.
interpret_disc "$drutil_text" "$diskutil_text" "$vcdinfo_text"
explain_verdict

# 5. Save the technical details so they can be sent to Claude.
report_dir="$HOME/Movies/VCD Rips/Check reports"
report_file="$report_dir/Disc check $(date '+%Y-%m-%d %H-%M-%S').txt"
if mkdir -p "$report_dir" 2>/dev/null; then
  {
    say "VCD disc check report"
    say "Made: $(date)"
    say "Verdict: $VERDICT (confirmed by VCD tool: $VCD_CONFIRMED)"
    gap
    say "===== What the owner was told ====="
    explain_verdict
    gap
    say "===== Mac version ====="
    sw_vers 2>&1
    uname -m 2>&1
    gap
    say "===== drutil status ====="
    say "$drutil_text"
    gap
    say "===== diskutil list ${DISC_DEVICE:-(no disc)} ====="
    say "${diskutil_text:-(not run)}"
    gap
    say "===== vcd-info ====="
    say "${vcdinfo_text:-(not run: tool not installed, or no disc)}"
    gap
    say "===== Installed tools ====="
    for tool in cdrdao vcdxrip vcd-info ffmpeg; do
      say "$tool: $(command -v "$tool" 2>/dev/null || echo 'not installed')"
    done
    gap
    say "===== cdrdao scanbus (drives the copying tool can see) ====="
    if command -v cdrdao >/dev/null 2>&1; then
      run_limited 30 "$work_dir/scanbus.txt" cdrdao scanbus
      cat "$work_dir/scanbus.txt"
    else
      say "(not run: cdrdao not installed)"
    fi
    gap
    say "===== All disks the Mac can see ====="
    run_limited 30 "$work_dir/alldisks.txt" diskutil list
    cat "$work_dir/alldisks.txt"
  } >"$report_file" 2>&1

  gap
  rule
  say "A report with the technical details was saved here:"
  say "  $report_file"
  say "If anything above looks wrong, send that file to Claude."
  if [ -z "${VCD_TEST_MODE:-}" ]; then
    # Show the report file in a Finder window so it is easy to find.
    open -R "$report_file" 2>/dev/null
  fi
else
  gap
  say "Note: could not save a report file in Movies/VCD Rips."
  say "Instead, select all the text in this window, copy it, and paste"
  say "it to Claude."
fi

rm -rf "$work_dir"
pause_before_close
