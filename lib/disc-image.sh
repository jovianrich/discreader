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
