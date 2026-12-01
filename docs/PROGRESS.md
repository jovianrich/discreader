# Progress

Last updated: 2026-11-29

| Phase | What it is | Status |
|-------|------------|--------|
| 1 | Set up and check the disc | Passed (owner confirmed 2026-11-29) |
| 2 | Copy the disc to the Mac | Passed (owner confirmed 2026-11-30) |
| 3 | Pull the video out of the copy | Passed (owner approved moving on, 2026-11-30) |
| 4 | Convert to MP4 | Passed (owner confirmed 2026-11-30) |
| 5 | One step, many discs, damaged discs | Built, waiting for the owner's test |

## Session notes

### 2026-11-29

- Plan written and approved by the owner (`docs/PLAN.md`).
- Project rules written (`CLAUDE.md`).
- Phase 1 plan approved and built:
  - `Setup.command` installs the three tools through Homebrew.
  - `Check Disc.command` reports what drive and disc the Mac sees and saves
    a report in `Movies/VCD Rips/Check reports`.
  - `docs/HOW-TO-TEST-PHASE-1.md` has the owner's test steps.
- Tested here (no disc drive): code check with shellcheck, and
  `tests/run-tests.sh` (32 checks pass) using made-up sample readings.
- Not tested, only possible on the owner's Mac: Homebrew installing the
  tools, reading the real drive, the security prompt, and whether the
  sample readings match what the Mac really reports.
- Next: the owner runs the Phase 1 checkpoint. Do not start Phase 2 until
  they say it passed.

## Open questions for the checkpoint

- Does the Mac see the disc at all (`drutil status`)?
- What track types does `diskutil list` show for a real VCD? The check
  assumes names starting `CD_ROM_Mode_2`.
- Can `vcd-info` and `cdrdao scanbus` talk to the drive? Both results are
  in the report file and decide how Phase 2 copies the disc.

## Phase 1 checkpoint result (2026-11-29)

The owner ran Setup and Check Disc on their Mac and sent the report.

- Mac: Apple silicon, macOS 27.2.1. Drive: Apple SuperDrive.
- Both tools were blocked by the Mac's security check on double-click. The
  owner ran them by typing `bash ` in Terminal and dragging the file in.
- Homebrew was missing; the owner installed it. All three tools installed.
- The Mac sees the disc: a home-burned CD-R, 2 tracks, about 21 minutes,
  194 MB, named PHOTODEX_VCD. Check Disc reported it correctly as a VCD.
- The real readings are now saved as the `real-vcd` test samples.

What this means for Phase 2:

- `cdrdao` refused with "Device already in use, please use diskutil to
  unmount the disc first", and `vcd-info` could not read the disc either.
  The Mac is holding on to the disc. Phase 2 must tell the Mac to let go
  of it (unmount, not eject) before copying.
- Still unknown: whether `cdrdao` can copy from the SuperDrive once the
  disc is unmounted. That is the first thing Phase 2 has to find out.
- `diskutil` lists only one track although the disc has two. Count tracks
  from `drutil`, not `diskutil`.

After the checkpoint the owner confirmed Phase 1 passed and sent a Finder
screenshot. The disc does appear in Finder as PHOTODEX_VCD, with folders
CDI, EXT, MPEGAV, SEGMENT, SHOW_1 and VCD (dated Aug 19, 2006). So the Mac
can list the disc; the open question is whether the video file inside
MPEGAV can be opened or copied. SHOW_1 is not a standard VCD folder and may
hold extra files from the Photodex software.

The owner then tried dragging `MPEGAV/AVSEQ01.DAT` to the Desktop. Finder
failed with error code -36 ("some data can't be read or written"). So there
is no shortcut through Finder and decision 3 (raw disc copy) stands.
SHOW_1 holds JPEG photos, which the owner can drag off the disc directly.

## Phase 2 (built 2026-11-29, waiting for the owner's test)

Plan approved by the owner, then built:

- `Copy Disc.command`: checks the disc, asks for a name, asks the Mac to
  let go of the disc (`diskutil unmountDisk`), copies it with
  `cdrdao read-cd --read-raw`, checks the size, and hands the disc back.
- If the raw copy fails it tries once more without `--read-raw`. A failed
  attempt's files are renamed "INCOMPLETE attempt N - ...", never deleted.
- Output: `Movies/VCD Rips/<name>/Disc image/disc.bin` and `disc.toc`,
  plus `image-info.txt` (raw or standard copy, block size) and
  `Copy report.txt`. Phase 3 should read `image-info.txt`.
- No drive is named on the cdrdao command line. Reading cdrdao's source
  showed it picks the first disc drive itself on a Mac.
- `docs/HOW-TO-TEST-PHASE-2.md` has the owner's test steps.

Tested here (no disc drive): shellcheck, and `tests/run-tests.sh` (61 checks
pass) using a stand-in for cdrdao.

Not tested, only possible on the owner's Mac: whether cdrdao can get hold
of the SuperDrive after the unmount, whether it can read this disc, how its
progress looks on screen, and whether the size check tolerance is right.

Next: the owner runs the Phase 2 checkpoint. Do not start Phase 3 until
they say it passed.

## Phase 2, first test on the owner's Mac (2026-11-29): failed, then fixed

Good news from the report: `cdrdao` can take hold of the SuperDrive once the
disc is unmounted, picks the drive by itself, and read 5 minutes 28 seconds
of track 1 without trouble. The disc layout is: track 1 blocks 0 to 24871,
track 2 blocks 24872 to 95017.

Why it failed:

1. Just before the end of track 1 the drive answered "ILLEGAL REQUEST,
   code 0x26". Working back from cdrdao's progress counter and its
   26-block read size, the failing read was somewhere in blocks 24674 to
   24725. That is the join between the two tracks. A home-burned disc has
   a few unreadable "link" blocks there, with no video in them. cdrdao
   treats code 0x26 as fatal instead of skipping the block.
2. The second attempt never ran: "Device already in use". The Mac had
   grabbed the disc again as soon as the first attempt stopped.

What was changed in `Copy Disc.command`:

- Home-burned discs (CD-R, CD-RW) are now copied with `--read-raw
  --tao-source`, which makes cdrdao stop 2 blocks before the end of each
  track and so step over the link blocks. Second attempt adds
  `--tao-source-adjust 45` for a wider gap.
- Factory-pressed discs (CD-ROM) are copied with plain `--read-raw`
  first, then `--tao-source` as the second attempt.
- The non-raw second attempt was removed. It was not useful.
- The disc is unmounted again before every attempt.
- The report no longer lists hundreds of progress-counter lines.

Still a prediction, not proven: that `--tao-source` gets past the join, and
that the end of track 2 reads cleanly. Only the owner's Mac can show it.

Note for Phase 3: with `--tao-source` the gap before track 2 (152 blocks)
is described in `disc.toc` but is not stored in `disc.bin`. So positions in
`disc.bin` after track 1 are 152 blocks earlier than on the disc. Read the
layout from `disc.toc`; do not assume the file is one unbroken run.

Tested here: shellcheck and `tests/run-tests.sh` (65 checks pass). The
stand-in cdrdao now copies the real behaviour seen in the report: it
refuses unless the disc is released, and fails at the track join unless
`--tao-source` is given.

The owner's failed attempt is in `Movies/VCD Rips/Peppermint Creek`. The
tool will not reuse that name while the folder exists.

## Phase 2, second test on the owner's Mac: worked

The owner reported "RESULT: Copy finished without errors", a disc image of
about 223 MB, and "Size check: matches what the drive reported". The copy is
in `Movies/VCD Rips/peppermintcreek`. So `--read-raw --tao-source` on the
first attempt gets past the track join on this disc and drive.

Next: the owner confirms Phase 2 passed and approves the Phase 3 plan.
Phase 3 is not started.

The owner sent the real `disc.toc`, saved as
`tests/samples/real-vcd.disc.toc`. It matches the prediction exactly:
track 1 is 24720 blocks at the start of `disc.bin`; track 2 is 70144 blocks
(15 min 35 s) starting at byte 58141440, with a 152-block gap that is in the
map but not in the file. Still waiting for the owner's "approved" before
building Phase 3.

## Phase 3 (built 2026-11-30, waiting for the owner's test)

The owner confirmed Phase 2 passed and approved the Phase 3 plan.

Built:

- `Extract Video.command`: finds disc copies in `Movies/VCD Rips` that
  have no `Original video` folder yet (asks which if several), reads
  `disc.toc`, pulls each video out with `vcdxrip`, checks it with
  `ffprobe`, and saves `Original video/Video N.mpg` plus
  `Extract report.txt`.
- `lib/disc-image.sh`: reads the map and rebuilds a whole image.
- `tests/make-sample-disc.sh`: builds a small real VCD copy laid out like
  the owner's disc.
- `docs/HOW-TO-TEST-PHASE-3.md`: the owner's test steps.

What was found while building:

- `vcdxrip` cannot use the disc copy as it is. Given the map converted
  with `toc2cue` (which writes the gap as `PREGAP`), it ran without any
  error but produced the WRONG video: shorter and different. Given
  `disc.toc` directly, it failed outright.
- The fix: the tool first writes a temporary whole image, with blank
  blocks put back where the gap was, and its own simple cue map. From
  that, `vcdxrip` gives a video identical byte for byte to the one put on
  the sample disc. The temporary image is deleted afterwards; `disc.bin`
  is never changed. This stays within the plan's decisions (vcdimager
  does the extracting; shell scripts only).
- The tool refuses any map it does not fully understand instead of
  guessing, because a wrong guess gives wrong video silently.
- Menu stills ("segments") and the disc's plain files are not extracted,
  only the video tracks. They remain in the disc image.

Tested here: shellcheck, and `tests/run-tests.sh` (86 checks pass). Unlike
Phase 2, the extraction tests use the real `vcdxrip` and `ffprobe` on a
real sample image, including the byte-for-byte comparison.

Not tested, only possible on the owner's Mac: the real 223 MB disc copy,
the Homebrew builds of the tools, and whether the video looks and sounds
right.

Next: the owner runs the Phase 3 checkpoint. Do not start Phase 4 until
they say it passed.

## Phase 3, first test on the owner's Mac (2026-11-29 evening): failed, then fixed

The report showed `vcdxrip` printing "encountered non-form2 sector --
leaving loop" and writing a 0-byte `avseq01.mpg`. Reading its source
(`vcd_xml_rip.c`) showed why: it starts at the first block of the track and
gives up the moment a block is not marked "Form 2". So the first block of
track 2 on this disc is not marked Form 2. A standard VCD marks every block
of a video track that way; this Photodex-made disc does not. Exactly what is
there is not known yet. The next report will show it.

What was changed in `Extract Video.command`:

- It now looks at every block of each video track itself (`classify_blocks`
  in `lib/disc-image.sh`, using only dd, od and awk) and finds the run of
  real video blocks: Form 2 blocks that start with the MPEG marker
  00 00 01 ba.
- `vcdxrip` is still run first, as the plan's chosen tool. Its output is
  used only if it is exactly the size the block count says it should be.
- Otherwise the video blocks are taken out directly (`strip_blocks`): the
  2324 bytes of video from each 2352-byte block. This uses perl if the Mac
  has it, otherwise an ffmpeg crop trick. The owner approved a direct
  fallback as part of the Phase 3 plan.
- The report now lists the runs of block kinds and the commonest block
  labels for each video track.

Proof that the direct route is right: on the sample disc, the standard
tool, the perl route and the ffmpeg route all produce the same file, byte
for byte, and it equals the video that was put on the disc.

Tested here: shellcheck and `tests/run-tests.sh` (99 checks pass). The
sample disc builder can now imitate the owner's disc (`odd-start`), and
with it `vcdxrip` fails here with the same message and the same 0-byte
file as on the owner's Mac.

Still unknown until the owner's test: what the real disc's blocks look
like, so whether "Form 2 block starting 00 00 01 ba" finds its video.

## Phase 3, second test on the owner's Mac: worked

The owner reported "RESULT: Video pulled out without errors" and
"Video 1.mpg: 15 min 30 s, picture 352x240, 162 MB", saved in
`Movies/VCD Rips/peppermintcreek/Original video`. The length fits the
15 min 35 s track with its blank margins removed.

Not yet known: whether the owner has watched it in VLC, and what the odd
blocks at the start of the track are (the owner was asked for the newest
Extract report). Phase 4 is not started.

The owner then sent the Extract report from the successful run. It corrects
an earlier guess:

- Track 2 has NO blocks that lack the Form 2 mark. It is 30 empty blocks,
  then one unbroken run of 69769 video blocks, then 345 empty blocks. That
  is a completely standard VCD video track. 69769 x 2324 bytes is exactly
  the size of `Video 1.mpg` (162143156 bytes), so the video is complete.
- So `vcdxrip` did not trip over the first block of the track. It must
  have started reading somewhere else, most likely inside the 152 blocks
  of blank filler just before the track. Its starting place comes from
  the disc's own index data, not from the map. Unproven guess: the disc's
  index points a couple of blocks early because the burner added link
  blocks the authoring software did not allow for. That would also explain
  Finder's error -36 on AVSEQ01.DAT.
- This does not affect the result: the direct route finds video by
  content and ignores the disc's index.
- The direct route used perl, so perl is present on macOS 27.2.

Still waiting for the owner to say how the video looks and sounds in VLC,
and to approve the Phase 4 plan.

## Phase 4 (built 2026-11-30, waiting for the owner's test)

The owner replied "approved" to the request to confirm Phase 3 and approve
the Phase 4 plan. Note: they did not say in words how the video looked in
VLC. The approval was taken as confirmation; they were asked to say so if
that is wrong.

Built:

- `Convert to MP4.command`: finds discs with `Original video/Video 1.mpg`
  and no `MP4` folder (asks which if several), converts each `Video N.mpg`
  to `MP4/Video N.mp4`, checks it, and saves `Convert report.txt`.
- Settings: H.264 with libx264, `-preset slow -crf 17`, `-pix_fmt
  yuv420p`, `-aspect 4:3`, AAC sound at 192k, `-movflags +faststart`.
  Picture size and frame rate are left as they are. If this ffmpeg has no
  libx264 it falls back to the Mac's `h264_videotoolbox`; that fallback
  has not been run anywhere.
- Checks after converting: has picture, has sound if the original had it,
  length within 2 seconds of the original.
- `choose_disc_folder` in `lib/common.sh` is the disc-picking code shared
  for new tools. `Extract Video.command` still has its own older copy;
  Phase 5 should move it over.
- `docs/HOW-TO-TEST-PHASE-4.md`: the owner's test steps.

Tested here: shellcheck, and `tests/run-tests.sh` (113 checks pass) using the
real ffmpeg on a sample video: H.264 and AAC, 352x240 unchanged, shape
marked 4:3, length matches, original file unchanged.

Not tested, only possible on the owner's Mac: the real 15-minute video, the
Homebrew build of ffmpeg, and how the MP4 looks and sounds in QuickTime.

Next: the owner runs the Phase 4 checkpoint. Do not start Phase 5 until
they say it passed.

## Phase 4, test on the owner's Mac: worked first time

The owner reported "RESULT: Converted to MP4 without errors" and
"Video 1.mp4: 15 min 30 s, same as the original, 84 MB", saved in
`Movies/VCD Rips/peppermintcreek/MP4`.

Not yet known: how the MP4 looks and sounds in QuickTime. The owner was
asked, and was shown the Phase 5 plan. Phase 5 is not started.

## Phase 5 (built 2026-11-30, waiting for the owner's test)

The owner said the MP4 is fine in QuickTime, confirmed Phase 4, and approved
the Phase 5 plan. They have 3 or 4 discs, all made the same way as the
first (home-burned Photodex slideshows).

Built:

- `Rip VCD.command`: runs Copy Disc, Extract Video and Convert to MP4 in a
  row for one disc, ejects the disc after the copy, prints one summary
  line per disc, and asks "Do another disc?". It runs the other three
  tools as they are, with `VCD_PIPELINE=1` (no pause, no Finder windows,
  no screen clearing), `VCD_NAME_FILE` (Copy Disc writes the chosen name
  there) and `VCD_DISC_NAME` (tells Extract and Convert which disc).
- Damaged discs, part 1: when cdrdao reports blocks it could not read
  properly ("L-EC error at sector N"), Copy Disc turns the block numbers
  into "Video 1: around 7 min 20 s", shows them, and saves
  `Damaged spots.txt` (`describe_damage` in `lib/disc-image.sh`).
- Damaged discs, part 2: when both copy attempts stop part-way, Copy Disc
  works out a map for the data that was read, from the track list cdrdao
  printed (`rescue_map`), and offers to rescue it. A rescued disc gets
  `PARTIAL COPY - read me.txt` in its folder and every later stage
  mentions it. Check: `rescue_map` given the owner's real track list and
  full block count reproduces the owner's real `disc.toc` exactly.
- `README.md`: the plain-language instruction page.
- Tidying: `Extract Video.command` now uses the shared
  `choose_disc_folder`; all tools use `start_screen` and `show_in_finder`.
- `docs/HOW-TO-TEST-PHASE-5.md`: the owner's test steps.

Tested here: shellcheck, and `tests/run-tests.sh` (136 checks pass). The
Rip VCD tests run the whole chain with stand-ins for the drive and cdrdao
and the real extraction and conversion tools: two discs in a row, a
scratched disc, a copy that stops half way (rescued, and declined), and no
disc.

Not tested, only possible on the owner's Mac:

- The whole chain on real discs, and `drutil eject` followed by a second
  disc.
- Whether the one-line `xattr` step in the README makes double-clicking
  work on macOS 27. The owner tried it once before; the result was never
  reported.
- Anything about real damaged discs. The damage handling has only met
  imitation faults. In particular it is a guess that a scratch shows up
  as an "L-EC error" line and not as a hard stop. The first real stop on
  this drive (at the track join) was a hard one.

Next: the owner runs the Phase 5 checkpoint. This is the last phase.

## Phase 5, first disc on the owner's Mac (2026-12-01): worked

The owner ran `Rip VCD` on a second, different disc and reported
`DISC 1, "miscvids": finished without errors.` So the whole chain works on
a real disc in one go, on a disc other than the one it was developed
against.

Still to hear from the owner before Phase 5 can be called passed:

- whether the tools now open with a double-click after the `xattr` step;
- whether the MP4 plays properly;
- the remaining one or two discs, including whether "Do another disc?"
  and the eject worked between discs;
- anything unclear in `README.md`.

Side question, not part of this project: the owner asked about home video
DVDs. The tool stays VCD-only. They chose to use the free HandBrake app
for DVDs, with step-by-step guidance given in chat.

Owner's answers for the "miscvids" disc: the MP4 plays properly; the disc
was ejected after stage 1; nothing in the instructions was unclear.
Double-clicking Rip VCD did NOT work, so they ran it with `bash` in
Terminal. Not yet known: what the Mac says on double-click, and whether the
`xattr` step was run on the new folder. This is the one open problem with
decision 6 (start by double-clicking). Asked the owner for the exact
message.
