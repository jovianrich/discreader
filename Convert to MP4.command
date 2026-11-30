#!/bin/bash
# Convert to MP4
#
# Double-click this after "Extract Video". It makes an .mp4 version of
# each original video, which plays on any modern Mac, phone or TV.
#
# The picture stays the same size and is not "enhanced". The original
# .mpg files are only read, never changed, and nothing is overwritten
# or deleted.

cd "$(dirname "$0")" || exit 1
. "lib/common.sh"
. "lib/disc-image.sh"

require_mac
use_homebrew_tools

rips_dir="$HOME/Movies/VCD Rips"
work_dir=""
mp4_dir=""
finished="no"

# If the tool is stopped half way, the unfinished MP4 folder is renamed
# so it cannot be mistaken for a finished one. Nothing is deleted.
tidy_up() {
  [ -n "$work_dir" ] && rm -rf "$work_dir"
  if [ "$finished" != "yes" ] && [ -n "$mp4_dir" ] && [ -d "$mp4_dir" ]; then
    mv "$mp4_dir" "$mp4_dir (INCOMPLETE $(date '+%Y-%m-%d %H-%M-%S'))" 2>/dev/null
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

# probe FILE: asks ffprobe what is inside a video file.
probe() {
  ffprobe -v error \
    -show_entries stream=codec_type,codec_name,width,height,display_aspect_ratio:format=duration \
    -of default=noprint_wrappers=1 "$1" 2>&1
}
# whole_seconds PROBE_TEXT: the length in whole seconds, or nothing.
whole_seconds() {
  printf '%s\n' "$1" | sed -n 's/^duration=\([0-9][0-9]*\).*/\1/p' | head -1
}

start_screen
rule
say "  Convert original video to MP4"
rule
gap

# ---- Step 1: tools ------------------------------------------------------
if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  stop_with "The converting tool (ffmpeg) is not installed." \
            "What to do: double-click \"Setup\" first, then try again."
fi

# H.264 is the kind of video every modern device plays. ffmpeg normally
# makes it with a part called libx264. If this copy of ffmpeg lacks it,
# the Mac's own built-in H.264 maker is used instead.
encoders="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
if printf '%s\n' "$encoders" | grep -q ' libx264 '; then
  video_maker="libx264"
elif printf '%s\n' "$encoders" | grep -q ' h264_videotoolbox '; then
  video_maker="h264_videotoolbox"
else
  stop_with "This copy of ffmpeg cannot make H.264 video, which MP4 needs." \
            "What to do: tell Claude you saw this message."
fi

# ---- Step 2: choose a disc ------------------------------------------------
say "Step 1 of 3: looking for original videos in Movies > VCD Rips..."
gap
if [ -n "${VCD_DISC_NAME:-}" ]; then
  # "Rip VCD" is running this and has already chosen the disc.
  disc_name="$VCD_DISC_NAME"
  if [ ! -s "$rips_dir/$disc_name/Original video/Video 1.mpg" ] || [ -e "$rips_dir/$disc_name/MP4" ]; then
    stop_with "The disc \"$disc_name\" is not ready for this step." \
              "Nothing was done."
  fi
  say "  Using: $disc_name"
else
  choose_disc_folder "$rips_dir" "Original video/Video 1.mpg" "MP4"
  case $? in
    1) stop_with "No original videos were found in Movies > VCD Rips." \
                 "What to do: run \"Copy Disc\" and then \"Extract Video\" first." ;;
    2) stop_with "Every disc in Movies > VCD Rips already has its MP4" \
                 "($DONE_COUNT found). Nothing to do." \
                 "This tool never overwrites. To do one again, first rename or" \
                 "move its \"MP4\" folder yourself." ;;
    3) stop_with "No usable number was given. Nothing was done." ;;
  esac
  disc_name="$CHOSEN_DISC"
fi
disc_dir="$rips_dir/$disc_name"
source_dir="$disc_dir/Original video"
log_file="$disc_dir/Convert report.txt"
if [ -e "$log_file" ]; then
  log_file="$disc_dir/Convert report $(date '+%Y-%m-%d %H-%M-%S').txt"
fi

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/vcdconvert.XXXXXX")" ||
  stop_with "Could not create a temporary work folder." \
            "What to do: restart the Mac and try again."

video_count=0
source_kb=0
for f in "$source_dir"/Video\ *.mpg; do
  [ -s "$f" ] || continue
  video_count=$((video_count + 1))
  source_kb=$((source_kb + $(file_bytes "$f") / 1024))
done
say "  Videos to convert: $video_count"

# An MP4 is smaller than its original, so room for the same again is plenty.
free_kb="$(df -k "$disc_dir" 2>/dev/null | awk 'NR==2 {print $4}')"
if [ -n "$free_kb" ] && [ "$free_kb" -lt "$source_kb" ]; then
  stop_with "There is not enough free space on this Mac for this step." \
            "It needs about $((source_kb / 1024)) MB free. Nothing was converted." \
            "What to do: free up some space, then try again."
fi

{
  say "VCD convert report"
  say "Made: $(date)"
  say "Disc name: $disc_name"
  say "H.264 made with: $video_maker"
  gap
  say "===== Tool version ====="
  ffmpeg -hide_banner -version 2>&1 | head -1
} >"$log_file" 2>&1

if ! mkdir "$disc_dir/MP4" 2>/dev/null; then
  stop_with "Could not create the MP4 folder. Nothing was converted." \
            "What to do: check you can save files in Movies, then try again."
fi
mp4_dir="$disc_dir/MP4"

# ---- Step 3: convert --------------------------------------------------------
gap
say "Step 2 of 3: converting. The counter below comes from the converting"
say "tool. \"time=\" shows how far through the video it has got."
problems=0
summary="$work_dir/summary.txt"
: >"$summary"
for f in "$source_dir"/Video\ *.mpg; do
  [ -s "$f" ] || continue
  base="$(basename "$f" .mpg)"
  target="$mp4_dir/$base.mp4"
  gap
  say "  $base..."

  before="$(probe "$f")"
  before_seconds="$(whole_seconds "$before")"
  {
    gap
    say "===== Original: $base.mpg ($(file_bytes "$f") bytes) ====="
    say "$before"
  } >>"$log_file"

  # What the settings mean:
  #   -map ...            take the first picture track, and the first
  #                       sound track if there is one
  #   quality             visually indistinguishable from the original
  #   -pix_fmt yuv420p    the colour layout every player understands
  #   -aspect 4:3         VCD stores a slightly squeezed picture that is
  #                       shown at normal TV shape. This writes that same
  #                       instruction into the MP4. No pixels are added.
  #   -c:a aac -b:a 192k  sound in the standard MP4 format
  #   -movflags +faststart  lets the file start playing straight away
  if [ "$video_maker" = "libx264" ]; then
    quality="-c:v libx264 -preset slow -crf 17"
  else
    quality="-c:v h264_videotoolbox -b:v 2500k"
  fi
  # The quality settings are deliberately split into separate words.
  # shellcheck disable=SC2086
  ffmpeg -nostdin -hide_banner -loglevel error -stats -i "$f" \
         -map 0:v:0 -map '0:a:0?' $quality -pix_fmt yuv420p -aspect 4:3 \
         -c:a aac -b:a 192k -movflags +faststart "$target" 2>&1 |
    tee "$work_dir/convert-raw.txt"
  status="${PIPESTATUS[0]}"
  gap
  {
    say "===== ffmpeg: $base ====="
    tr '\r' '\n' <"$work_dir/convert-raw.txt" | grep -v '^frame=' | grep -v '^[[:space:]]*$'
    say "Last progress line: $(tr '\r' '\n' <"$work_dir/convert-raw.txt" | grep '^frame=' | tail -1)"
    say "Finished with code: $status"
  } >>"$log_file"

  if [ "$status" -ne 0 ] || [ ! -s "$target" ]; then
    problems=$((problems + 1))
    printf '  %s.mp4: COULD NOT BE MADE.\n' "$base" >>"$summary"
    [ -e "$target" ] && mv "$target" "$mp4_dir/INCOMPLETE - $base.mp4"
    continue
  fi

  after="$(probe "$target")"
  after_seconds="$(whole_seconds "$after")"
  {
    say "===== Result: $base.mp4 ($(file_bytes "$target") bytes) ====="
    say "$after"
  } >>"$log_file"

  note=""
  if ! printf '%s\n' "$after" | grep -q '^codec_type=video'; then
    note="$note NO PICTURE."
    problems=$((problems + 1))
  fi
  had_sound="$(printf '%s\n' "$before" | grep -c '^codec_type=audio')"
  has_sound="$(printf '%s\n' "$after" | grep -c '^codec_type=audio')"
  if [ "$had_sound" -gt 0 ] && [ "$has_sound" -eq 0 ]; then
    note="$note SOUND IS MISSING."
    problems=$((problems + 1))
  elif [ "$had_sound" -eq 0 ]; then
    note="$note (The original has no sound either.)"
  fi
  length_words="length unknown"
  if [ -n "$after_seconds" ]; then
    length_words="$(seconds_to_words "$after_seconds")"
    if [ -n "$before_seconds" ]; then
      difference=$((after_seconds - before_seconds))
      [ "$difference" -lt 0 ] && difference=$((0 - difference))
      if [ "$difference" -gt 2 ]; then
        note="$note LENGTH DIFFERS from the original ($(seconds_to_words "$before_seconds"))."
        problems=$((problems + 1))
      else
        length_words="$length_words, same as the original"
      fi
    fi
  fi
  printf '  %s.mp4: %s, %d MB.%s\n' "$base" "$length_words" \
    $(( $(file_bytes "$target") / 1000000 )) "$note" >>"$summary"
done

finished="yes"
{
  gap
  say "===== Result ====="
  cat "$summary"
  say "Problems: $problems"
} >>"$log_file"

# ---- Step 4: report ---------------------------------------------------------
say "Step 3 of 3: checking the results..."
gap
rule
if [ "$problems" -eq 0 ]; then
  say "RESULT: Converted to MP4 without errors."
  final=0
else
  say "RESULT: Converting finished, but something looks wrong."
  gap
  say "  Please send Claude the file \"$(basename "$log_file")\" from"
  say "  Movies > VCD Rips > $disc_name."
  final=1
fi
gap
cat "$summary"
gap
say "Saved in: Movies > VCD Rips > $disc_name > MP4"
if [ -e "$disc_dir/$PARTIAL_NOTE" ]; then
  gap
  say "Remember: this disc could only be partly copied, so the video"
  say "ends early."
fi
gap
say "Double-click an .mp4 to watch it. The picture is the same small"
say "size as on the disc, so it looks best in a small window."
say "The originals are still in the \"Original video\" folder."
show_in_finder "$mp4_dir"
pause_before_close
exit "$final"
