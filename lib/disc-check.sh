#!/bin/bash
# Works out what kind of disc is in the drive from what macOS reports.
#
# Kept separate from "Check Disc.command" so the decision-making can be
# tested with sample readings on a computer that has no disc drive.

# interpret_disc DRUTIL_TEXT DISKUTIL_TEXT VCDINFO_TEXT
#
# DRUTIL_TEXT   what "drutil status" printed (the Mac's disc drive report)
# DISKUTIL_TEXT what "diskutil list <disc>" printed (the list of tracks)
# VCDINFO_TEXT  what "vcd-info" printed, or empty if it was not run
#
# Sets these:
#   VERDICT       NO_DRIVE, NO_DISC, NOT_A_CD, AUDIO_CD, DATA_CD, VCD,
#                 or CD_UNKNOWN
#   VCD_CONFIRMED yes if vcd-info itself recognised a Video CD
#   VCD_FORMAT    for example "VCD 2.0" (only when confirmed)
#   DRIVE_NAME    maker and model of the drive
#   DISC_TYPE     for example "CD-ROM" or "DVD-R"
#   DISC_DEVICE   the Mac's internal name for the disc, e.g. /dev/disk4
#   TRACK_COUNT   number of tracks on the disc
#   VIDEO_TRACKS  number of video tracks (tracks minus the index track)
#   USED_BLOCKS   how much is on the disc, counted in "blocks" (a block
#                 is the small unit a CD is divided into, 75 per second)
interpret_disc() {
  local drutil_text="$1" diskutil_text="$2" vcdinfo_text="$3"
  local mode2 mode1 audio

  VERDICT="" VCD_CONFIRMED="no" VCD_FORMAT="" DRIVE_NAME="" DISC_TYPE=""
  DISC_DEVICE="" TRACK_COUNT="" VIDEO_TRACKS="" USED_BLOCKS=""

  # The drive's name is on the line after the "Vendor Product Rev" heading.
  DRIVE_NAME="$(printf '%s\n' "$drutil_text" | awk '
    seen && NF { gsub(/^[ \t]+|[ \t]+$/, ""); gsub(/[ \t]+/, " "); print; exit }
    /Vendor/ && /Product/ { seen = 1 }')"

  if [ -z "$DRIVE_NAME" ]; then
    VERDICT="NO_DRIVE"
    return 0
  fi

  DISC_TYPE="$(printf '%s\n' "$drutil_text" | awk '
    /Type:/ { sub(/.*Type:[ \t]*/, ""); sub(/[ \t]*Name:.*/, "");
              gsub(/[ \t]+$/, ""); print; exit }')"
  DISC_DEVICE="$(printf '%s\n' "$drutil_text" | awk '
    /Name:/ { sub(/.*Name:[ \t]*/, ""); gsub(/[ \t].*$/, ""); print; exit }')"
  TRACK_COUNT="$(printf '%s\n' "$drutil_text" | awk '
    /Tracks:/ { sub(/.*Tracks:[ \t]*/, ""); gsub(/[^0-9].*$/, ""); print; exit }')"

  USED_BLOCKS="$(printf '%s\n' "$drutil_text" | awk '
    /Space Used:/ { sub(/.*blocks:[ \t]*/, ""); gsub(/[^0-9].*$/, ""); print; exit }')"

  case "$DISC_TYPE" in
    ""|*"No Media"*) VERDICT="NO_DISC"; return 0 ;;
    CD*) ;;
    *) VERDICT="NOT_A_CD"; return 0 ;;
  esac

  if [ -n "$TRACK_COUNT" ] && [ "$TRACK_COUNT" -gt 1 ]; then
    VIDEO_TRACKS=$((TRACK_COUNT - 1))
  fi

  # Best evidence: the VCD tool itself says it found a Video CD.
  VCD_FORMAT="$(printf '%s\n' "$vcdinfo_text" | awk '
    /VCD/ && / detected/ { sub(/[ \t]*detected.*/, ""); print; exit }')"
  if [ -n "$VCD_FORMAT" ]; then
    VCD_CONFIRMED="yes"
    VERDICT="VCD"
    return 0
  fi

  # Otherwise judge by the kinds of tracks macOS lists. Video CDs use a
  # layout called "Mode 2"; ordinary data CDs use "Mode 1"; music CDs
  # use "CD_DA".
  mode2="$(printf '%s\n' "$diskutil_text" | grep -c 'CD_ROM_Mode_2')"
  mode1="$(printf '%s\n' "$diskutil_text" | grep -c 'CD_ROM_Mode_1')"
  audio="$(printf '%s\n' "$diskutil_text" | grep -c 'CD_DA')"

  if [ "$mode2" -gt 0 ]; then
    VERDICT="VCD"
  elif [ "$audio" -gt 0 ] && [ "$mode1" -eq 0 ]; then
    VERDICT="AUDIO_CD"
  elif [ "$mode1" -gt 0 ]; then
    VERDICT="DATA_CD"
  else
    VERDICT="CD_UNKNOWN"
  fi
  return 0
}

# Prints the plain-language explanation for the verdict set above.
explain_verdict() {
  case "$VERDICT" in
    NO_DRIVE)
      say "RESULT: The Mac cannot find a disc drive."
      gap
      say "What to try:"
      say "  1. Unplug the drive's cable and plug it back in."
      say "  2. Plug the drive straight into the Mac, not through a hub"
      say "     or adapter if you can avoid it."
      say "  3. If the drive has a second cable or a power plug, connect"
      say "     that too. Some drives need more power than one socket gives."
      say "  4. Wait ten seconds, then run this check again."
      ;;
    NO_DISC)
      say "Drive found: $DRIVE_NAME"
      gap
      say "RESULT: The drive is connected, but it does not see a disc."
      gap
      say "If there is no disc in the drive: put a VCD in, wait until the"
      say "drive stops making noise (about 20 seconds), then run this"
      say "check again."
      gap
      say "If there IS a disc in the drive: the drive cannot read it."
      say "What to try:"
      say "  1. Take the disc out and check it is shiny side down."
      say "  2. Wipe the shiny side gently with a soft cloth, from the"
      say "     centre straight out to the edge."
      say "  3. Try a different VCD. If others work, that one disc is worn."
      say "  4. If no VCD works, this drive cannot read them. No software"
      say "     can fix that. Tell Claude and we will look at other drives."
      ;;
    NOT_A_CD)
      say "Drive found: $DRIVE_NAME"
      say "Disc found:  $DISC_TYPE"
      gap
      say "RESULT: This disc is not a VCD. It is a $DISC_TYPE."
      gap
      say "VCDs are always CDs. This tool is not for DVDs or Blu-rays."
      say "Put in a VCD and run this check again."
      ;;
    AUDIO_CD)
      say "Drive found: $DRIVE_NAME"
      say "Disc found:  $DISC_TYPE with $TRACK_COUNT track(s)"
      gap
      say "RESULT: This looks like a music CD, not a VCD."
      gap
      say "Put in a VCD and run this check again."
      ;;
    DATA_CD)
      say "Drive found: $DRIVE_NAME"
      say "Disc found:  $DISC_TYPE with $TRACK_COUNT track(s)"
      gap
      say "RESULT: This looks like an ordinary data CD, not a VCD."
      gap
      say "It may hold files you can open normally in Finder."
      say "If you are sure it is a VCD, send Claude the report file"
      say "mentioned below."
      ;;
    VCD)
      say "Drive found: $DRIVE_NAME"
      say "Disc found:  $DISC_TYPE with $TRACK_COUNT track(s)"
      if [ "$VCD_CONFIRMED" = "yes" ]; then
        say "Disc format: $VCD_FORMAT (confirmed by the VCD tool)"
      else
        say "Disc format: laid out like a Video CD"
      fi
      if [ -n "$VIDEO_TRACKS" ]; then
        say "Video tracks: $VIDEO_TRACKS"
        say "  (The first track on a VCD is an index, not video.)"
      fi
      gap
      say "RESULT: Good news. The Mac can see this disc and it looks"
      say "like a VCD. It is ready to copy with the \"Copy Disc\" tool."
      ;;
    *)
      say "Drive found: $DRIVE_NAME"
      say "Disc found:  $DISC_TYPE with ${TRACK_COUNT:-an unknown number of} track(s)"
      gap
      say "RESULT: The Mac can see a CD, but this check could not tell"
      say "whether it is a VCD."
      gap
      say "That is still a good sign: the drive is reading the disc."
      say "Please send Claude the report file mentioned below."
      ;;
  esac
}
