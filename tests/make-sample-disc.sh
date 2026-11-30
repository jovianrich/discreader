#!/bin/bash
# Makes a small but real VCD disc copy for testing, laid out the same
# way as the owner's real disc: two tracks, with the 152-block join
# before track 2 described in the map but left out of the file.
#
# Usage: make-sample-disc.sh FOLDER [odd-start | no-video]
#   odd-start  the first five blocks of the video track are not marked
#              "Form 2". The owner's real disc is like this in some way,
#              and it makes the standard extraction tool give up at once.
#   no-video   the video track is entirely blank.
# Creates FOLDER/Disc image/disc.bin and disc.toc, and FOLDER/source.mpg,
# which is the video that went in and so is what should come back out.
#
# Needs ffmpeg and vcdimager. Exits with code 2 if they are missing.
command -v ffmpeg >/dev/null 2>&1 && command -v vcdimager >/dev/null 2>&1 || exit 2
out="$1"
tmp="$(mktemp -d)" || exit 1
mkdir -p "$out/Disc image" || exit 1

# Seven seconds of test pattern with a tone, in VCD format.
ffmpeg -loglevel error -f lavfi -i "testsrc=d=7:s=352x240:r=30000/1001" \
       -f lavfi -i "sine=d=7" -target ntsc-vcd -y "$tmp/source.mpg" || exit 1
( cd "$tmp" && vcdimager -t vcd2 -c full.cue -b full.bin source.mpg >/dev/null 2>&1 ) || exit 1

# Where track 2 starts in the full image, in blocks (from its cue map).
start="$(awk '$1 == "INDEX" && $2 == "01" { t = $3 } END {
  split(t, p, ":"); print (p[1] * 60 + p[2]) * 75 + p[3] }' "$tmp/full.cue")"
total=$(( $(wc -c <"$tmp/full.bin") / 2352 ))
len1=$((start - 152))
len2=$((total - start - 2))
msf() { printf '%02d:%02d:%02d' $(($1 / 75 / 60)) $(($1 / 75 % 60)) $(($1 % 75)); }

dd if="$tmp/full.bin" bs=2352 count="$len1" 2>/dev/null >"$out/Disc image/disc.bin"
dd if="$tmp/full.bin" bs=2352 skip="$start" count="$len2" 2>/dev/null >>"$out/Disc image/disc.bin"
cat >"$out/Disc image/disc.toc" <<TOC
CD_ROM_XA


// Track 1
TRACK MODE2_RAW
NO COPY
DATAFILE "disc.bin" $(msf "$len1") // length in bytes: $((len1 * 2352))


// Track 2
TRACK MODE2_RAW
NO COPY
ZERO MODE2_RAW 00:02:02
DATAFILE "disc.bin" #$((len1 * 2352)) $(msf "$len2") // length in bytes: $((len2 * 2352))
START 00:02:02
TOC
case "$2" in
  odd-start)
    for i in 0 1 2 3 4; do
      dd if=/dev/zero of="$out/Disc image/disc.bin" bs=1 count=8 conv=notrunc \
         seek=$(( (len1 + i) * 2352 + 16 )) 2>/dev/null
    done ;;
  no-video)
    dd if=/dev/zero of="$out/Disc image/disc.bin" bs=2352 count="$len2" conv=notrunc \
       seek="$len1" 2>/dev/null ;;
esac
cp "$tmp/source.mpg" "$out/source.mpg"
rm -rf "$tmp"
