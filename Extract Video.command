#!/bin/bash
# Extract Video
#
# Double-click this after "Copy Disc". It reads a disc image in
# Movies/VCD Rips and saves each video on it as an original .mpg file,
# exactly as it was on the disc.
#
# The disc itself is not needed. The disc image is only read, never
# changed, and nothing is overwritten or deleted.

cd "$(dirname "$0")" || exit 1
. "lib/common.sh"
. "lib/disc-image.sh"

require_mac
use_homebrew_tools

rips_dir="$HOME/Movies/VCD Rips"
work_dir=""
video_dir=""
finished="no"

# The temporary work folder is always removed. If the tool is stopped
# half way, the unfinished video folder is renamed so it cannot be
# mistaken for a finished one. Nothing of the owner's is deleted.
tidy_up() {
  [ -n "$work_dir" ] && rm -rf "$work_dir"
  if [ "$finished" != "yes" ] && [ -n "$video_dir" ] && [ -d "$video_dir" ]; then
    mv "$video_dir" "$video_dir (INCOMPLETE $(date '+%Y-%m-%d %H-%M-%S'))" 2>/dev/null
  fi
}
trap tidy_up EXIT
trap 'gap; say "Stopped by you before finishing."; exit 130' INT

stop_with() { # prints the lines given, then waits and quits
  gap
  while [ $# -gt 0 ]; do say "$1"; shift; done
  pause_before_close
  exit 1
}

clear 2>/dev/null
rule
say "  Pull the video out of a disc copy"
rule
gap

# ---- Step 1: tools ------------------------------------------------------
if ! command -v vcdxrip >/dev/null 2>&1; then
  stop_with "The extraction tool (vcdimager) is not installed." \
            "What to do: double-click \"Setup\" first, then try again."
fi

# ---- Step 2: choose a disc copy -----------------------------------------
say "Step 1 of 4: looking for disc copies in Movies > VCD Rips..."
gap
ready_list="$(mktemp "${TMPDIR:-/tmp}/vcdlist.XXXXXX")" ||
  stop_with "Could not create a temporary file. Restart the Mac and try again."
done_count=0
if [ -d "$rips_dir" ]; then
  for folder in "$rips_dir"/*/; do
    [ -s "${folder}Disc image/disc.bin" ] || continue
    [ -s "${folder}Disc image/disc.toc" ] || continue
    name="$(basename "$folder")"
    if [ -e "${folder}Original video" ]; then
      done_count=$((done_count + 1))
    else
      printf '%s\n' "$name" >>"$ready_list"
    fi
  done
fi
ready_count="$(grep -c '' "$ready_list")"

if [ "$ready_count" -eq 0 ]; then
  rm -f "$ready_list"
  if [ "$done_count" -gt 0 ]; then
    stop_with "Every disc copy in Movies > VCD Rips already has its video" \
              "pulled out ($done_count found). Nothing to do." \
              "This tool never overwrites. To do one again, first rename or" \
              "move its \"Original video\" folder yourself."
  fi
  stop_with "No disc copies were found in Movies > VCD Rips." \
            "What to do: run \"Copy Disc\" first, then try again."
fi

if [ "$ready_count" -eq 1 ]; then
  disc_name="$(cat "$ready_list")"
  say "  Found one disc copy: $disc_name"
else
  say "  Found $ready_count disc copies without video yet:"
  gap
  awk '{ printf "    %d. %s\n", NR, $0 }' "$ready_list"
  gap
  disc_name=""
  tries=0
  while [ -z "$disc_name" ]; do
    tries=$((tries + 1))
    if [ "$tries" -gt 5 ]; then
      rm -f "$ready_list"
      stop_with "No usable number was given. Nothing was done."
    fi
    if ! read -r -p "  Type the number of the one to do and press Return: " answer; then
      rm -f "$ready_list"
      stop_with "No number was given. Nothing was done."
    fi
    case "$answer" in
      ''|*[!0-9]*) say "  Please type just a number from the list."; continue ;;
    esac
    if [ "$answer" -lt 1 ] || [ "$answer" -gt "$ready_count" ]; then
      say "  Please type a number between 1 and $ready_count."
      continue
    fi
    disc_name="$(sed -n "${answer}p" "$ready_list")"
  done
fi
rm -f "$ready_list"

disc_dir="$rips_dir/$disc_name"
image_dir="$disc_dir/Disc image"
bin_file="$image_dir/disc.bin"
toc_file="$image_dir/disc.toc"
video_dir="$disc_dir/Original video"
log_file="$disc_dir/Extract report.txt"
video_dir_claimed="$video_dir"
video_dir=""   # not ours to rename until we have created it

if [ -e "$log_file" ]; then
  log_file="$disc_dir/Extract report $(date '+%Y-%m-%d %H-%M-%S').txt"
fi

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/vcdextract.XXXXXX")" ||
  stop_with "Could not create a temporary work folder." \
            "What to do: restart the Mac and try again."

{
  say "VCD extract report"
  say "Made: $(date)"
  say "Disc name: $disc_name"
  gap
  say "===== Tool versions ====="
  vcdxrip --version 2>&1 | head -1
  gap
  say "===== disc.toc (the disc's map) ====="
  cat "$toc_file"
  gap
  say "===== image-info.txt ====="
  cat "$image_dir/image-info.txt" 2>/dev/null || say "(none)"
  gap
  say "disc.bin size in bytes: $(file_bytes "$bin_file")"
} >"$log_file" 2>&1

# ---- Step 3: read the map ------------------------------------------------
gap
say "Step 2 of 4: reading the disc's map..."
layout_file="$work_dir/layout.txt"
if ! read_toc_layout "$toc_file" >"$layout_file" 2>>"$log_file"; then
  say "The map could not be understood. Nothing was extracted." >>"$log_file"
  stop_with "This disc copy has a layout the tool does not understand yet." \
            "Nothing was extracted, and the disc copy is untouched." \
            "What to do: send Claude the file \"$(basename "$log_file")\" from" \
            "Movies > VCD Rips > $disc_name."
fi
{
  gap
  say "===== Layout worked out from the map ====="
  say "(track, gap blocks, offset, length, content start)"
  cat "$layout_file"
} >>"$log_file"

track_count="$(grep -c '' "$layout_file")"
whole_blocks="$(awk '{ t += $2 + $4 } END { print t + 0 }' "$layout_file")"
stored_blocks="$(awk '{ if ($3 + $4 > m) m = $3 + $4 } END { print m + 0 }' "$layout_file")"
gap_blocks="$(awk '{ t += $2 } END { print t + 0 }' "$layout_file")"
video_tracks=$((track_count - 1))

if [ "$video_tracks" -lt 1 ]; then
  stop_with "The map shows only one track, so there is no video track on" \
            "this disc copy. Nothing was extracted." \
            "What to do: send Claude the file \"$(basename "$log_file")\"."
fi
if [ "$(file_bytes "$bin_file")" -lt $((stored_blocks * BLOCK_BYTES)) ]; then
  stop_with "The disc copy (disc.bin) is smaller than its map says it" \
            "should be, so part of it is missing. Nothing was extracted." \
            "What to do: run \"Copy Disc\" again with a new name, and send" \
            "Claude the file \"$(basename "$log_file")\"."
fi

say "  Tracks on the disc: $track_count"
say "    Track 1: the index (menus and files, not video)"
awk -v per="$VIDEO_BYTES_PER_BLOCK" 'NR > 1 {
  s = int(($4 - $5 + $2) / 75)
  printf "    Track %d: video, about %d min %d s\n", $1, s / 60, s % 60
}' "$layout_file"

# Room needed: a temporary whole image plus the videos, about twice the
# size of the disc copy.
need_kb=$((whole_blocks * BLOCK_BYTES / 512))
free_kb="$(df -k "$disc_dir" 2>/dev/null | awk 'NR==2 {print $4}')"
if [ -n "$free_kb" ] && [ "$free_kb" -lt "$need_kb" ]; then
  stop_with "There is not enough free space on this Mac for this step." \
            "It needs about $((need_kb / 1024)) MB free. Nothing was extracted." \
            "What to do: free up some space, then try again."
fi

# ---- Step 4: rebuild a whole image and extract ----------------------------
gap
say "Step 3 of 4: preparing a temporary working copy..."
if [ "$gap_blocks" -gt 0 ]; then
  say "  Putting blank filler back where the stepped-over joins were"
  say "  ($gap_blocks blocks), so everything lines up as it did on the disc."
fi
if ! build_whole_image "$bin_file" "$layout_file" "$work_dir/whole.bin" "$work_dir/whole.cue"; then
  say "build_whole_image failed" >>"$log_file"
  stop_with "The temporary working copy could not be made." \
            "Nothing was extracted, and the disc copy is untouched." \
            "What to do: check there is free space, try again, and if it" \
            "fails again send Claude the file \"$(basename "$log_file")\"."
fi
{
  gap
  say "===== Map of the temporary whole image ====="
  cat "$work_dir/whole.cue"
} >>"$log_file"

gap
say "Step 4 of 4: pulling out the video..."
say "  The lines below come from the extraction tool itself. Any that"
say "  start with ++ WARN are routine notes and can be ignored."
gap
mkdir "$work_dir/out" || stop_with "Could not create a work folder."
{
  gap
  say "===== vcdxrip ====="
} >>"$log_file"
(
  cd "$work_dir/out" || exit 1
  vcdxrip --bin-file=../whole.bin --cue-file=../whole.cue \
          --nofiles --nosegments --progress 2>&1
) | tee "$work_dir/rip-raw.txt"
rip_status="${PIPESTATUS[0]}"
gap
{
  tr '\r' '\n' <"$work_dir/rip-raw.txt" | grep -v '^#extract' | grep -v '^[[:space:]]*$'
  say "Finished with code: $rip_status"
  say "Files produced:"
  ls -l "$work_dir/out"
} >>"$log_file" 2>&1

found=0
for f in "$work_dir/out"/avseq*.mpg; do
  [ -s "$f" ] && found=$((found + 1))
done

if [ "$rip_status" -ne 0 ] || [ "$found" -eq 0 ]; then
  rule
  say "RESULT: The video could NOT be pulled out."
  gap
  say "Nothing was saved, and the disc copy is untouched."
  say "What to do: send Claude the file \"$(basename "$log_file")\". It is here:"
  say "  $log_file"
  [ -z "${VCD_TEST_MODE:-}" ] && open -R "$log_file" 2>/dev/null
  pause_before_close
  exit 1
fi

# ---- Step 5: save and check each video -----------------------------------
if ! mkdir "$video_dir_claimed" 2>/dev/null; then
  stop_with "The folder \"Original video\" appeared while this was running," \
            "so nothing was saved. This tool never overwrites." \
            "What to do: look in Movies > VCD Rips > $disc_name."
fi
video_dir="$video_dir_claimed"

problems=0
summary="$work_dir/summary.txt"
: >"$summary"
number=0
for f in "$work_dir/out"/avseq*.mpg; do
  [ -s "$f" ] || continue
  number=$((number + 1))
  target="$video_dir/Video $number.mpg"
  if ! mv "$f" "$target"; then
    problems=$((problems + 1))
    printf '  Video %d: COULD NOT BE SAVED\n' "$number" >>"$summary"
    continue
  fi

  size_bytes="$(file_bytes "$target")"
  size_mb=$((size_bytes / 1000000))
  note=""

  # Compare with the size of the matching track. A video fills its track
  # apart from a short blank margin at each end.
  track_blocks="$(awk -v t=$((number + 1)) '$1 == t { print $4 - $5 + $2 }' "$layout_file")"
  if [ -n "$track_blocks" ]; then
    video_blocks=$((size_bytes / VIDEO_BYTES_PER_BLOCK))
    if [ $((video_blocks + 400)) -lt $((track_blocks * 9 / 10)) ]; then
      note="$note SHORTER THAN ITS TRACK."
      problems=$((problems + 1))
    fi
  fi

  # Ask ffprobe (part of ffmpeg) what is inside the file.
  length_words="length unknown"
  if command -v ffprobe >/dev/null 2>&1; then
    probe="$(ffprobe -v error -show_entries stream=codec_type,codec_name,width,height:format=duration \
             -of default=noprint_wrappers=1 "$target" 2>&1)"
    {
      gap
      say "===== ffprobe: Video $number.mpg ($size_bytes bytes) ====="
      say "$probe"
    } >>"$log_file"
    has_video="$(printf '%s\n' "$probe" | grep -c '^codec_type=video')"
    has_audio="$(printf '%s\n' "$probe" | grep -c '^codec_type=audio')"
    width="$(printf '%s\n' "$probe" | sed -n 's/^width=//p' | head -1)"
    height="$(printf '%s\n' "$probe" | sed -n 's/^height=//p' | head -1)"
    seconds="$(printf '%s\n' "$probe" | sed -n 's/^duration=\([0-9]*\).*/\1/p' | head -1)"
    [ -n "$seconds" ] && length_words="$(seconds_to_words "$seconds")"
    if [ "$has_video" -eq 0 ]; then
      note="$note NO PICTURE FOUND."
      problems=$((problems + 1))
    fi
    if [ "$has_audio" -eq 0 ]; then
      note="$note No sound track found (some discs have none)."
    fi
    [ -n "$width" ] && length_words="$length_words, picture ${width}x${height}"
  fi
  printf '  Video %d.mpg: %s, %d MB.%s\n' "$number" "$length_words" "$size_mb" "$note" >>"$summary"
done

finished="yes"
{
  gap
  say "===== Result ====="
  cat "$summary"
  say "Problems: $problems"
} >>"$log_file"

rule
if [ "$problems" -eq 0 ]; then
  say "RESULT: Video pulled out without errors."
  final=0
else
  say "RESULT: Video was pulled out, but something looks wrong."
  gap
  say "  Please send Claude the file \"$(basename "$log_file")\"."
  final=1
fi
gap
cat "$summary"
gap
say "Saved in: Movies > VCD Rips > $disc_name > Original video"
gap
say "These are the videos exactly as they were on the disc. To watch one,"
say "hold Control and click it, then choose Open With > VLC."
say "(The Mac's own player cannot open this old kind of file. Making a"
say "version that plays everywhere is the next step of the project.)"
[ -z "${VCD_TEST_MODE:-}" ] && open "$video_dir" 2>/dev/null
pause_before_close
exit "$final"
