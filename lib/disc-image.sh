#!/bin/bash
# Understands the disc image that "Copy Disc" makes: the big file
# disc.bin and its map, disc.toc.
#
# A CD is divided into small "blocks", 75 for every second of playing
# time. In a raw copy each block takes 2352 bytes of the file.

BLOCK_BYTES=2352
# Of those 2352 bytes, this many are actual video in a video block. The
# rest is addressing and error-checking data.
VIDEO_BYTES_PER_BLOCK=2324

# read_toc_layout TOC_FILE
#
# Prints one line per track with five numbers:
#   track number
#   gap blocks: blocks that belong before this track on the disc but
#               were not stored in disc.bin (the stepped-over join)
#   offset:     where this track's data begins in disc.bin, in blocks
#   length:     how many blocks of data the track has in disc.bin
#   start:      how many blocks into the track (gap included) the real
#               content begins
#
# Fails, printing nothing useful, if the map has anything this tool
# does not understand. Better to stop than to guess.
read_toc_layout() {
  awk -v block="$BLOCK_BYTES" '
    function blocks(t,   p) { split(t, p, ":"); return (p[1] * 60 + p[2]) * 75 + p[3] }
    function emit() {
      if (!have_data) bad = 1
      printf "%d %d %d %d %d\n", n, gap, offset, len, start
    }
    { sub(/\/\/.*/, "") }                      # drop comments
    /^[ \t]*$/ { next }
    $1 == "TRACK" {
      if (n) emit()
      n++; gap = 0; len = 0; start = 0; have_data = 0
      if ($2 != "MODE2_RAW") bad = 1
      next
    }
    $1 == "CD_ROM_XA" || $1 == "CD_ROM" { next }
    $1 == "NO" || $1 == "COPY" || $1 == "PRE_EMPHASIS" { next }
    $1 == "ZERO" {
      if (!n || have_data) bad = 1
      gap += blocks($NF)
      next
    }
    $1 == "DATAFILE" {
      if (!n || have_data) bad = 1
      have_data = 1
      len = blocks($NF)
      offset = next_offset
      for (i = 2; i < NF; i++) if ($i ~ /^#[0-9]+$/) {
        bytes = substr($i, 2) + 0
        if (bytes % block) bad = 1
        offset = bytes / block
      }
      next_offset = offset + len
      next
    }
    $1 == "START" { start = blocks($2); next }
    { bad = 1 }                                # anything unexpected
    END {
      if (n) emit(); else bad = 1
      exit bad ? 1 : 0
    }
  ' "$1"
}

# Turns a count of blocks into the minutes:seconds:blocks form a disc
# map uses, for example 24872 -> 05:31:47.
blocks_to_msf() {
  printf '%02d:%02d:%02d' $(($1 / 75 / 60)) $(($1 / 75 % 60)) $(($1 % 75))
}

# Turns a count of seconds into "15 min 35 s".
seconds_to_words() {
  printf '%d min %d s' $(($1 / 60)) $(($1 % 60))
}

# build_whole_image DISC_BIN LAYOUT_FILE OUT_BIN OUT_CUE
#
# The extraction tool cannot cope with a disc image that has gaps
# missing. This writes a temporary copy with blank blocks put back where
# the gaps were, so every block sits at the same position it had on the
# disc, plus a simple map of it in the "cue" style the tool reads.
# The original disc.bin is only read, never changed.
build_whole_image() {
  local bin="$1" layout="$2" out_bin="$3" out_cue="$4"
  local n gap offset len start pos=0
  : >"$out_bin" || return 1
  printf 'FILE "%s" BINARY\n' "$(basename "$out_bin")" >"$out_cue" || return 1
  while read -r n gap offset len start; do
    printf '  TRACK %02d MODE2/2352\n' "$n" >>"$out_cue"
    if [ "$start" -gt 0 ]; then
      printf '    INDEX 00 %s\n' "$(blocks_to_msf "$pos")" >>"$out_cue"
    fi
    printf '    INDEX 01 %s\n' "$(blocks_to_msf $((pos + start)))" >>"$out_cue"
    if [ "$gap" -gt 0 ]; then
      dd if=/dev/zero bs="$BLOCK_BYTES" count="$gap" >>"$out_bin" 2>/dev/null || return 1
    fi
    dd if="$bin" bs="$BLOCK_BYTES" skip="$offset" count="$len" >>"$out_bin" 2>/dev/null || return 1
    pos=$((pos + gap + len))
  done <"$layout"
  # Make sure everything the map promised was really there to copy.
  [ "$(file_bytes "$out_bin")" -eq $((pos * BLOCK_BYTES)) ]
}

# Size of a file in bytes.
file_bytes() {
  wc -c <"$1" | tr -d ' '
}

# classify_blocks DISC_BIN OFFSET LENGTH
#
# Looks at every block of one track and prints a line for each:
#   position-in-track  kind  label
# where kind is
#   V  a video block: marked "Form 2" and starting with the four bytes
#      that begin every chunk of MPEG video (00 00 01 ba)
#   E  marked "Form 2" but empty or not video (the blank margins)
#   N  not marked "Form 2" at all
# and label is the block's 4-byte address label (its "subheader").
#
# Uses only dd, od and awk, which every Mac has.
classify_blocks() {
  dd if="$1" bs="$BLOCK_BYTES" skip="$2" count="$3" 2>/dev/null |
    od -An -v -tx1 |
    awk 'NR % 147 == 2 {
      form2 = index("2367abef", substr($3, 1, 1)) > 0
      video = form2 && $9 == "00" && $10 == "00" && $11 == "01" && $12 == "ba"
      print int(NR / 147), (video ? "V" : (form2 ? "E" : "N")), $1 $2 $3 $4
    }'
}

# strip_blocks
#
# Reads raw 2352-byte blocks and writes just the 2324 bytes of video
# from each, dropping the 24 bytes of addressing in front and the 4
# bytes of error-checking behind. There are two ways to do it and they
# give identical results; perl is used if the Mac has it, otherwise
# ffmpeg (which is told to treat each block as a one-line picture and
# crop it, which copies the bytes untouched).
strip_blocks() {
  local how="${VCD_STRIP_WITH:-}"
  if [ -z "$how" ]; then
    if command -v perl >/dev/null 2>&1; then how="perl"; else how="ffmpeg"; fi
  fi
  STRIP_METHOD="$how"
  if [ "$how" = "perl" ]; then
    perl -e 'binmode STDIN; binmode STDOUT;
             while (read(STDIN, $b, 2352) == 2352) { print substr($b, 24, 2324) }'
  else
    ffmpeg -loglevel error -f rawvideo -pixel_format gray -video_size 2352x1 -i - \
           -vf crop=2324:1:24:0 -f rawvideo -pix_fmt gray -y /dev/stdout
  fi
}

# Says which method strip_blocks will use, without running it.
strip_method_name() {
  if [ -n "${VCD_STRIP_WITH:-}" ]; then
    printf '%s' "$VCD_STRIP_WITH"
  elif command -v perl >/dev/null 2>&1; then
    printf 'perl'
  else
    printf 'ffmpeg'
  fi
}
