# Rules for working on this project

The full plan is in `docs/PLAN.md`. Read it at the start of every session,
then read `docs/PROGRESS.md` to see where things stand.

## What this is

A small tool for a Mac with an external DVD drive. The owner puts in an old
Video CD (VCD), starts the tool, and it saves the video as ordinary video
files. Modern macOS can no longer show these discs in Finder, so the tool
copies the disc's raw contents itself and pulls the video out of the copy.

It is for one person using their own Mac and their own discs.

It is not for DVDs, Blu-rays or audio CDs, not for breaking copy protection,
not a video editor or player, and not an app with windows and buttons. It
runs in the Terminal window and prints plain messages.

## The owner is not a programmer

- Explain everything in plain language. No jargon without a short
  explanation.
- Give test instructions as exact steps: what to click, what to expect to
  see.
- When something fails, ask the owner to copy the messages from the window
  and paste them back.

## Decisions already made

Ask the owner before changing any of these.

1. Mac only.
2. Use free, well-known tools installed through Homebrew: `cdrdao` copies
   the raw disc, `vcdimager` pulls the video out, `ffmpeg` converts to MP4.
3. Copy the disc first into one disc image file, then do all later work from
   that file, not the disc.
4. Keep two versions of each video: the original `.mpg` exactly as on the
   disc, and an `.mp4` for playback.
5. No enlarging or "enhancing". The MP4 looks the same as the original.
6. Each tool is started by double-clicking a file in Finder. No typed
   commands.
7. Files go in `Movies/VCD Rips`, one folder per disc, and the tool asks for
   a name for each disc.
8. Never overwrite or delete. If a folder with that name exists, stop and
   say so.
9. Every message says what is happening, and every error says what to try
   next, in plain language.
10. Written as shell scripts.

## How to work

- Work on one phase at a time. Never start a later phase early.
- Stop at each phase's checkpoint and wait for the owner to test on their
  Mac and say it passed.
- Before starting a phase, show the step-by-step plan for it and wait for
  approval.
- Update `docs/PROGRESS.md` at the end of every session.
- Commit after each working step.
- The code is written on a computer with no disc drive. Say clearly which
  parts were tested here and which can only be tested on the owner's Mac.
