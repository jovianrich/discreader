# Plan: VCD disc reader for Mac

Status: Approved by the owner on 2026-11-29.

## What this is

A small tool for a Mac with an external DVD drive. You put in an old Video CD
(VCD), start the tool, and it saves the video from the disc as ordinary video
files on the Mac.

Why it is needed: the drive can physically read these discs, but modern macOS
no longer understands how the video is laid out on them, so the disc never
appears in Finder. The tool goes around that by copying the disc's raw
contents itself and then pulling the video out of the copy.

Who it is for: one person, not a programmer, using their own Mac and their own
discs. Everything must be usable without knowing any programming.

What it is not:

- Not for DVDs, Blu-rays or audio CDs.
- Not for breaking copy protection. VCDs have none.
- Not a video editor or a player.
- Not an app with windows and buttons. It runs in the Mac's Terminal window
  and prints plain messages about what it is doing.

## Decisions already made

Ask before changing any of these.

1. **Mac only.** It only needs to work on the owner's Mac.
2. **Uses free, well-known tools rather than reinventing them.** These are
   installed through Homebrew, a standard free installer for Mac tools:
   - `cdrdao` copies the raw disc.
   - `vcdimager` pulls the video out of the copy.
   - `ffmpeg` converts the video to MP4.
3. **Copy the disc first, then work from the copy.** Old discs are fragile.
   The disc is read once into a single "disc image" file, and every later
   step uses that file, not the disc.
4. **Keep two versions of each video.**
   - The original `.mpg` file, exactly as it was on the disc. This is the
     keeper: nothing is lost or changed.
   - An `.mp4` file, which plays on any modern phone, TV or computer.
5. **No fake improvement.** VCD video is small and low quality by today's
   standards. The tool does not enlarge or "enhance" it. The MP4 looks the
   same as the original.
6. **Started by double-clicking.** Each tool is a file you double-click in
   Finder. No typing commands.
7. **Files go in `Movies/VCD Rips`**, one folder per disc. The tool asks for
   a name for each disc.
8. **Never overwrite or delete.** If a folder with that name already exists,
   the tool stops and says so. It never deletes anything by itself.
9. **Plain-language messages.** Every message says what is happening, and
   every error says what to try next.
10. **Written as shell scripts.** This is the simplest kind of program for a
    Mac and needs nothing extra installed to run.

## How the work is organised

Five phases. Each phase ends at a checkpoint where the owner tests it on the
real Mac with a real disc. The next phase does not start until the owner says
the checkpoint passed.

This matters because the code is written on a computer that has no disc
drive. Only the owner's Mac can show whether the drive steps really work.

### Phase 1: Set up and check the disc

Build two things:

- A setup tool that installs the three free tools, and says clearly if
  anything is missing.
- A check tool that looks at the drive and reports in plain language: is a
  drive connected, is there a disc in it, does it look like a VCD, and how
  many video tracks it has.

Nothing is copied in this phase.

**Checkpoint:** the owner runs setup, puts in a VCD and runs the check. It
should describe the disc correctly. If the Mac cannot see the disc at all,
the problem is the drive or the disc, not software, and the plan is reviewed
before going further.

### Phase 2: Copy the disc to the Mac

Build the tool that copies the whole raw disc into one disc image file in
`Movies/VCD Rips/<disc name>`, showing progress.

**Checkpoint:** the owner copies one disc. A large file (up to about 800 MB)
should appear, and the tool should say it finished without errors.

### Phase 3: Pull the video out of the copy

Build the step that reads the disc image and saves each video track as an
original `.mpg` file.

**Checkpoint:** the owner opens the `.mpg` files in the free VLC player and
confirms the picture and sound are right.

### Phase 4: Convert to MP4

Build the step that makes an `.mp4` from each `.mpg`.

**Checkpoint:** the owner plays the `.mp4` files in QuickTime, the Mac's
built-in player, and confirms picture, sound and length match the original.

### Phase 5: One step, many discs, damaged discs

- Join phases 2 to 4 into a single "Rip VCD" tool: insert disc, double-click,
  type a name, wait.
- Offer to do another disc when one finishes.
- For scratched discs, retry bad spots, then carry on and report which parts
  could not be read instead of giving up.
- Write a short plain-language instruction page.

**Checkpoint:** the owner rips two or three discs start to finish using only
the instruction page.

## Things not yet known

These get answered at the Phase 1 checkpoint, and could change the plan:

- Whether this particular drive can read these particular discs at all.
- Whether `cdrdao` works with this drive on this version of macOS. If not,
  the fallback is to let `vcdimager` read the disc directly.
- Whether Homebrew is already installed on the Mac.
