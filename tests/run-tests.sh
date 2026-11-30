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

# Part 4: Copy Disc, start to finish, with stand-ins for the drive and
# for the copying tool.
run_copy() { # sample, how the pretend copying tool behaves, typed answers
  HOME="$fake_home" VCD_TEST_MODE=1 VCD_SAMPLE="$1" VCD_FAKE_CDRDAO="$2" \
    VCD_SAMPLE_DIR="$PWD/tests/samples" TERM=dumb \
    PATH="$PWD/tests/fakebin:$PATH" bash "./Copy Disc.command" 2>&1 <<<"$3"
}
has() { case "$1" in *"$2"*) echo yes ;; *) echo no ;; esac; }
exists() { [ -e "$1" ] && echo yes || echo no; }

fake_home="$(mktemp -d)"
rips="$fake_home/Movies/VCD Rips"

out="$(run_copy real-vcd ok "Family 2006")"
check "copy: good copy reports no errors" "yes" "$(has "$out" "Copy finished without errors")"
check "copy: disc image is saved" "yes" "$(exists "$rips/Family 2006/Disc image/disc.bin")"
check "copy: disc map is saved" "yes" "$(exists "$rips/Family 2006/Disc image/disc.toc")"
check "copy: report is saved" "yes" "$(exists "$rips/Family 2006/Copy report.txt")"
check "copy: home-burned disc uses the home-burned setting" "cdrdao_options=--read-raw --tao-source" "$(sed -n 3p "$rips/Family 2006/Disc image/image-info.txt")"
check "copy: progress counters kept out of the report" "0" "$(grep -c '^00:01:00' "$rips/Family 2006/Copy report.txt")"
check "copy: says disc can be ejected" "yes" "$(has "$out" "You can eject the disc now")"

before="$(wc -c <"$rips/Family 2006/Disc image/disc.bin")"
out="$(run_copy real-vcd ok "Family 2006
Family 2006 second")"
check "copy: refuses a name already used" "yes" "$(has "$out" "already a folder called")"
check "copy: first copy left untouched" "$before" "$(wc -c <"$rips/Family 2006/Disc image/disc.bin")"
check "copy: carries on with the new name" "yes" "$(exists "$rips/Family 2006 second/Disc image/disc.bin")"

out="$(run_copy real-vcd ok "bad/name

  Trimmed name  ")"
check "copy: refuses a name with a slash" "yes" "$(has "$out" "cannot contain / or :")"
check "copy: refuses an empty name" "yes" "$(has "$out" "cannot be empty")"
check "copy: trims spaces around the name" "yes" "$(exists "$rips/Trimmed name/Disc image/disc.bin")"

out="$(run_copy real-vcd needs-wide "Second way")"
check "copy: falls back to the second way" "yes" "$(has "$out" "Trying a second way")"
check "copy: second way succeeds" "yes" "$(has "$out" "Copy finished without errors")"
check "copy: disc is released again before the second way" "2" "$(grep -c 'diskutil unmountDisk' "$rips/Second way/Copy report.txt")"
check "copy: failed attempt is kept and labelled" "yes" "$(exists "$rips/Second way/Disc image/INCOMPLETE attempt 1 - disc.bin")"
check "copy: records the wider setting" "cdrdao_options=--read-raw --tao-source --tao-source-adjust 45" "$(sed -n 3p "$rips/Second way/Disc image/image-info.txt")"

out="$(run_copy vcd ok "Factory disc")"
check "copy: factory-made disc is copied straight through" "cdrdao_options=--read-raw" "$(sed -n 3p "$rips/Factory disc/Disc image/image-info.txt")"

out="$(run_copy vcd needs-tao "Factory fallback")"
check "copy: factory-made disc falls back to the home-burned setting" "cdrdao_options=--read-raw --tao-source" "$(sed -n 3p "$rips/Factory fallback/Disc image/image-info.txt")"

out="$(run_copy real-vcd fail "Total failure")"
check "copy: total failure is reported" "yes" "$(has "$out" "The copy did NOT finish")"
check "copy: failure note is left in the folder" "yes" "$(exists "$rips/Total failure/COPY FAILED - read me.txt")"
check "copy: no disc image claimed after failure" "no" "$(exists "$rips/Total failure/Disc image/disc.bin")"

out="$(run_copy real-vcd short "Short copy")"
check "copy: a too-small copy is flagged" "yes" "$(has "$out" "smaller than it should be")"

out="$(run_copy real-vcd damaged "Scratched")"
check "copy: damaged spots are reported" "yes" "$(has "$out" "drive struggled")"

out="$(run_copy audio ok "Music")"
check "copy: refuses a music CD" "yes" "$(has "$out" "Nothing was copied")"
check "copy: no folder made for a refused disc" "no" "$(exists "$rips/Music")"

out="$(run_copy no-disc ok "Nothing")"
check "copy: refuses when there is no disc" "yes" "$(has "$out" "does not see a disc")"

out="$(VCD_FAKE_UNMOUNT=fail run_copy real-vcd ok "Busy disc")"
check "copy: explains when the Mac will not release the disc" "yes" "$(has "$out" "would not let go of the disc")"
check "copy: no disc image when the disc was not released" "no" "$(exists "$rips/Busy disc/Disc image/disc.bin")"
rm -rf "$fake_home"

# Part 5: reading the disc's map.
. lib/disc-image.sh
check "map: owner's real disc is read correctly" "1 0 0 24720 0|2 152 24720 70144 152|" \
  "$(read_toc_layout tests/samples/real-vcd.disc.toc | tr '\n' '|')"
odd_map="$(mktemp)"
printf 'CD_DA\n\nTRACK AUDIO\nFILE "disc.bin" 0 03:00:00\n' >"$odd_map"
read_toc_layout "$odd_map" >/dev/null 2>&1
check "map: an unfamiliar layout is refused, not guessed" "1" "$?"
rm -f "$odd_map"
check "map: block count to disc time" "05:31:47" "$(blocks_to_msf 24872)"

# Part 6: Extract Video, start to finish, on a small real VCD disc copy
# built on the spot. This uses the real extraction tool, not a stand-in.
run_extract() { # typed answers
  HOME="$fake_home" VCD_TEST_MODE=1 TERM=dumb bash "./Extract Video.command" 2>&1 <<<"$1"
}
fake_home="$(mktemp -d)"
rips="$fake_home/Movies/VCD Rips"

out="$(HOME="$fake_home" VCD_TEST_MODE=1 TERM=dumb bash "./Convert to MP4.command" 2>&1 </dev/null)"
check "convert: says so when there are no original videos" "yes" "$(has "$out" "No original videos were found")"

out="$(run_extract "")"
check "extract: says so when there are no disc copies" "yes" "$(has "$out" "No disc copies were found")"

bash tests/make-sample-disc.sh "$rips/Sample one"
made=$?
if [ "$made" -eq 2 ] || ! command -v vcdxrip >/dev/null 2>&1; then
  echo "skip  extract tests (ffmpeg or vcdimager is not installed here)"
else
  check "extract: sample disc copy was built" "0" "$made"
  before="$(cksum <"$rips/Sample one/Disc image/disc.bin")"

  out="$(run_extract "")"
  check "extract: reports success" "yes" "$(has "$out" "Video pulled out without errors")"
  check "extract: video file is saved" "yes" "$(exists "$rips/Sample one/Original video/Video 1.mpg")"
  cmp -s "$rips/Sample one/Original video/Video 1.mpg" "$rips/Sample one/source.mpg"
  check "extract: video is identical to what was put on the disc" "0" "$?"
  check "extract: disc copy is left unchanged" "$before" "$(cksum <"$rips/Sample one/Disc image/disc.bin")"
  check "extract: reports picture size" "yes" "$(has "$out" "picture 352x240")"
  check "extract: report is saved" "yes" "$(exists "$rips/Sample one/Extract report.txt")"
  check "extract: used the standard tool on an ordinary disc" "1" "$(grep -c '^1 standard tool' "$rips/Sample one/Extract report.txt")"
  check "extract: no temporary files left in the disc folder" "4" "$(find "$rips/Sample one" -mindepth 1 -maxdepth 1 | grep -c '')"

  # Part 7: Convert to MP4, using the video just pulled out. This uses
  # the real ffmpeg, not a stand-in.
  run_convert() { # typed answers
    HOME="$fake_home" VCD_TEST_MODE=1 TERM=dumb bash "./Convert to MP4.command" 2>&1 <<<"$1"
  }
  mpg="$rips/Sample one/Original video/Video 1.mpg"
  mp4="$rips/Sample one/MP4/Video 1.mp4"
  before_mpg="$(cksum <"$mpg")"
  out="$(run_convert "")"
  check "convert: reports success" "yes" "$(has "$out" "Converted to MP4 without errors")"
  check "convert: MP4 is saved" "yes" "$(exists "$mp4")"
  check "convert: original is left unchanged" "$before_mpg" "$(cksum <"$mpg")"
  facts="$(ffprobe -v error -show_entries stream=codec_name,width,height,display_aspect_ratio:format=duration -of default=noprint_wrappers=1 "$mp4" 2>&1)"
  check "convert: picture is H.264" "yes" "$(has "$facts" "codec_name=h264")"
  check "convert: sound is AAC" "yes" "$(has "$facts" "codec_name=aac")"
  check "convert: picture size is not changed" "yes" "$(has "$facts" "width=352
height=240")"
  check "convert: shape is marked as 4:3" "yes" "$(has "$facts" "display_aspect_ratio=4:3")"
  check "convert: length matches the original" "yes" "$(has "$out" "same as the original")"
  check "convert: report is saved" "yes" "$(exists "$rips/Sample one/Convert report.txt")"
  out="$(run_convert "")"
  check "convert: will not redo a disc that is already done" "yes" "$(has "$out" "already has its MP4")"
  check "convert: first MP4 left alone" "1" "$(find "$rips/Sample one" -name '*.mp4' | grep -c '')"

  # A video file that is not really video.
  mkdir -p "$rips/Broken/Original video"
  head -c 50000 /dev/urandom >"$rips/Broken/Original video/Video 1.mpg"
  out="$(run_convert "")"
  check "convert: reports a file it cannot convert" "yes" "$(has "$out" "COULD NOT BE MADE")"
  check "convert: does not claim success for it" "no" "$(has "$out" "without errors")"
  mv "$rips/Broken" "$fake_home/parked-broken"

  out="$(run_extract "")"
  check "extract: will not redo a disc that is already done" "yes" "$(has "$out" "already has its video")"

  bash tests/make-sample-disc.sh "$rips/Sample two"
  bash tests/make-sample-disc.sh "$rips/Sample three"
  out="$(run_extract "9
x
2")"
  check "extract: lists the choices when there are several" "yes" "$(has "$out" "2. Sample two")"
  check "extract: rejects a number not on the list" "yes" "$(has "$out" "between 1 and 2")"
  check "extract: rejects an answer that is not a number" "yes" "$(has "$out" "just a number")"
  check "extract: does the one that was chosen" "yes" "$(exists "$rips/Sample two/Original video/Video 1.mpg")"
  check "extract: leaves the other one alone" "no" "$(exists "$rips/Sample three/Original video")"

  # Part 8: Rip VCD, the whole chain, with stand-ins for the drive and
  # the copying tool, and the real extraction and conversion tools.
  # The pretend drive holds the small sample disc.
  disc_src="$fake_home/pretend-disc"
  bash tests/make-sample-disc.sh "$disc_src"
  sample_blocks=$(( $(wc -c <"$disc_src/Disc image/disc.bin") / 2352 ))
  mkdir -p "$fake_home/samples"
  sed "s/blocks:    94864/blocks:   $sample_blocks/" tests/samples/real-vcd.drutil.txt >"$fake_home/samples/pretend.drutil.txt"
  cp tests/samples/real-vcd.diskutil.txt "$fake_home/samples/pretend.diskutil.txt"
  run_rip() { # how the pretend copying tool behaves, typed answers
    HOME="$fake_home" VCD_TEST_MODE=1 VCD_SAMPLE=pretend VCD_FAKE_CDRDAO="$1" \
      VCD_SAMPLE_DIR="$fake_home/samples" VCD_FAKE_IMAGE_DIR="$disc_src" TERM=dumb \
      PATH="$PWD/tests/fakebin:$PATH" bash "./Rip VCD.command" 2>&1 <<<"$2"
  }
  mv "$rips" "$fake_home/parked-rips"; mkdir -p "$rips"

  out="$(run_rip ok "Holiday
y

Birthday
n")"
  check "rip: first disc finishes" "yes" "$(has "$out" 'DISC 1, "Holiday": finished without errors')"
  check "rip: second disc finishes after answering y" "yes" "$(has "$out" 'DISC 2, "Birthday": finished without errors')"
  check "rip: stops after answering n" "no" "$(has "$out" 'DISC 3')"
  check "rip: first MP4 exists" "yes" "$(exists "$rips/Holiday/MP4/Video 1.mp4")"
  check "rip: second MP4 exists" "yes" "$(exists "$rips/Birthday/MP4/Video 1.mp4")"
  cmp -s "$rips/Holiday/Original video/Video 1.mpg" "$disc_src/source.mpg"
  check "rip: original video is identical to what was on the disc" "0" "$?"
  check "rip: says the disc was ejected" "yes" "$(has "$out" "The disc has been ejected")"
  check "rip: final list names both discs" "yes" "$(has "$out" "Birthday: finished without errors.")"

  out="$(run_rip scratched "Scratched
n")"
  check "rip: scratched disc still finishes" "yes" "$(has "$out" 'DISC 1, "Scratched": finished, with damaged spots')"
  check "rip: says where the damage is" "yes" "$(has "$out" "Video 1: around 0 min 2 s (3 block(s))")"
  check "rip: damage list is saved" "yes" "$(exists "$rips/Scratched/Damaged spots.txt")"
  check "rip: scratched disc still gets an MP4" "yes" "$(exists "$rips/Scratched/MP4/Video 1.mp4")"

  out="$(run_rip dies-midway "Half
y
n")"
  check "rip: offers to rescue a copy that stopped part-way" "yes" "$(has "$out" "That part can be rescued")"
  check "rip: partial disc is labelled PARTIAL" "yes" "$(has "$out" 'DISC 1, "Half": PARTIAL')"
  check "rip: partial note is left in the folder" "yes" "$(exists "$rips/Half/PARTIAL COPY - read me.txt")"
  check "rip: partial disc still gets an MP4" "yes" "$(exists "$rips/Half/MP4/Video 1.mp4")"
  half_bytes="$(wc -c <"$rips/Half/Original video/Video 1.mpg" | tr -d ' ')"
  cmp -s -n "$half_bytes" "$rips/Half/Original video/Video 1.mpg" "$disc_src/source.mpg"
  check "rip: rescued video matches the start of the real video" "0" "$?"
  check "rip: rescued video really is shorter" "yes" "$([ "$half_bytes" -lt "$(wc -c <"$disc_src/source.mpg")" ] && echo yes || echo no)"

  out="$(run_rip dies-midway "Declined
n
n")"
  check "rip: declining the rescue stops at stage 1" "yes" "$(has "$out" 'DISC 1, "Declined": stopped at stage 1')"
  check "rip: declined rescue leaves the data labelled incomplete" "yes" "$(exists "$rips/Declined/Disc image/INCOMPLETE attempt 2 - disc.bin")"
  check "rip: declined rescue makes no video" "no" "$(exists "$rips/Declined/Original video")"

  out="$(HOME="$fake_home" VCD_TEST_MODE=1 VCD_SAMPLE=no-disc VCD_SAMPLE_DIR="$PWD/tests/samples" TERM=dumb \
        PATH="$PWD/tests/fakebin:$PATH" bash "./Rip VCD.command" 2>&1 <<<"n")"
  check "rip: explains when there is no disc" "yes" "$(has "$out" "does not see a disc")"
  check "rip: no disc counts as stopped at stage 1" "yes" "$(has "$out" "DISC 1: stopped at stage 1")"

  rm -rf "$rips"; mv "$fake_home/parked-rips" "$rips"

  # A disc like the owner's, where the standard tool gives up at once.
  for how in perl ffmpeg; do
    bash tests/make-sample-disc.sh "$rips/Odd $how" odd-start
    mv "$rips/Sample three" "$fake_home/parked"
    out="$(VCD_STRIP_WITH=$how run_extract "")"
    mv "$fake_home/parked" "$rips/Sample three"
    check "extract ($how): copes when the standard tool gives up" "yes" "$(has "$out" "taken out directly")"
    check "extract ($how): still reports success" "yes" "$(has "$out" "Video pulled out without errors")"
    cmp -s "$rips/Odd $how/Original video/Video 1.mpg" "$rips/Odd $how/source.mpg"
    check "extract ($how): direct video is identical to what was put on the disc" "0" "$?"
    check "extract ($how): report records the method" "1" "$(grep -c "^1 direct ($how)" "$rips/Odd $how/Extract report.txt")"
    check "extract ($how): report shows the odd blocks" "1" "$(grep -c '^ *5 N$' "$rips/Odd $how/Extract report.txt")"
  done

  bash tests/make-sample-disc.sh "$rips/Blank" no-video
  mv "$rips/Sample three" "$fake_home/parked"
  out="$(run_extract "")"
  mv "$fake_home/parked" "$rips/Sample three"
  check "extract: says so when a track holds no video" "yes" "$(has "$out" "No video could be found")"
  check "extract: saves nothing when there is no video" "no" "$(exists "$rips/Blank/Original video")"
  mv "$rips/Blank" "$fake_home/parked-blank"

  # Damage the remaining copy in two different ways.
  bytes="$(wc -c <"$rips/Sample three/Disc image/disc.bin")"
  truncate -s $((bytes / 2)) "$rips/Sample three/Disc image/disc.bin"
  out="$(run_extract "")"
  check "extract: notices a disc copy that is cut short" "yes" "$(has "$out" "smaller than its map says")"
  check "extract: saves nothing from a cut-short copy" "no" "$(exists "$rips/Sample three/Original video")"

  printf 'CD_DA\nTRACK AUDIO\nFILE "disc.bin" 0 03:00:00\n' >"$rips/Sample three/Disc image/disc.toc"
  out="$(run_extract "")"
  check "extract: stops at a layout it does not understand" "yes" "$(has "$out" "does not understand yet")"
fi
rm -rf "$fake_home"

echo
if [ "$failures" -eq 0 ]; then
  echo "All tests passed."
else
  echo "$failures test(s) FAILED."
  exit 1
fi
