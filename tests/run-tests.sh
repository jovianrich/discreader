#!/bin/bash
# Checks the decision-making and wording without needing a disc drive.
cd "$(dirname "$0")/.." || exit 1
. lib/common.sh
. lib/disc-check.sh

failures=0
check() { # description, expected, actual
  if [ "$2" = "$3" ]; then
    printf 'ok    %s\n' "$1"
  else
    printf 'FAIL  %s (expected "%s", got "%s")\n' "$1" "$2" "$3"
    failures=$((failures + 1))
  fi
}
sample() { [ -f "tests/samples/$1" ] && cat "tests/samples/$1"; }

# Part 1: does each sample reading lead to the right verdict?
while read -r name want; do
  interpret_disc "$(sample "$name.drutil.txt")" "$(sample "$name.diskutil.txt")" ""
  check "verdict for sample '$name'" "$want" "$VERDICT"
done <<'CASES'
no-drive NO_DRIVE
no-disc NO_DISC
vcd VCD
real-vcd VCD
audio AUDIO_CD
data DATA_CD
dvd NOT_A_CD
unknown CD_UNKNOWN
CASES

interpret_disc "$(sample vcd.drutil.txt)" "$(sample vcd.diskutil.txt)" ""
check "drive name"          "HL-DT-ST DVDRW GX50N RP09" "$DRIVE_NAME"
check "disc type"           "CD-ROM"     "$DISC_TYPE"
check "disc device"         "/dev/disk4" "$DISC_DEVICE"
check "track count"         "3"          "$TRACK_COUNT"
check "video tracks"        "2"          "$VIDEO_TRACKS"
check "not confirmed yet"   "no"         "$VCD_CONFIRMED"

interpret_disc "$(sample vcd.drutil.txt)" "" "$(sample vcd.vcdinfo.txt)"
check "VCD tool alone is enough" "VCD"     "$VERDICT"
check "confirmed by VCD tool"    "yes"     "$VCD_CONFIRMED"
check "format name"              "VCD 2.0" "$VCD_FORMAT"

interpret_disc "$(sample vcd.drutil.txt)" "$(sample vcd.diskutil.txt)" \
  "Error opening requested Video CD object /dev/rdisk4
Perhaps this is not a Video CD"
check "VCD tool error does not count as confirmed" "no" "$VCD_CONFIRMED"

# Part 2: run the real Check Disc tool start to finish with stand-in
# drive commands, and look for the key sentence in what it prints.
while IFS='|' read -r name phrase; do
  fake_home="$(mktemp -d)"
  out="$(HOME="$fake_home" VCD_TEST_MODE=1 VCD_SAMPLE="$name" \
        VCD_SAMPLE_DIR="$PWD/tests/samples" TERM=dumb \
        PATH="$PWD/tests/fakebin:$PATH" bash "./Check Disc.command" 2>&1)"
  case "$out" in
    *"$phrase"*) found=yes ;;
    *) found=no ;;
  esac
  check "Check Disc says '$phrase' for '$name'" "yes" "$found"
  reports="$(find "$fake_home" -name 'Disc check *.txt' | wc -l | tr -d ' ')"
  check "Check Disc saves one report for '$name'" "1" "$reports"
  rm -rf "$fake_home"
done <<'CASES'
no-drive|cannot find a disc drive
no-disc|does not see a disc
vcd|ready to copy
real-vcd|ready to copy
audio|music CD
data|ordinary data CD
dvd|not a VCD
unknown|could not tell
CASES

# Part 3: Setup explains what to do when Homebrew is missing.
out="$(VCD_TEST_MODE=1 TERM=dumb PATH="/usr/bin:/bin" bash ./Setup.command 2>&1)"
case "$out" in *"Homebrew is not on this Mac yet"*) found=yes ;; *) found=no ;; esac
check "Setup explains missing Homebrew" "yes" "$found"

echo
if [ "$failures" -eq 0 ]; then
  echo "All tests passed."
else
  echo "$failures test(s) FAILED."
  exit 1
fi
