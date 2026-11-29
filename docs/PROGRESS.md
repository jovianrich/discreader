# Progress

Last updated: 2026-11-29

| Phase | What it is | Status |
|-------|------------|--------|
| 1 | Set up and check the disc | Passed (owner confirmed 2026-11-29) |
| 2 | Copy the disc to the Mac | Not started |
| 3 | Pull the video out of the copy | Not started |
| 4 | Convert to MP4 | Not started |
| 5 | One step, many discs, damaged discs | Not started |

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

Next: the owner approves the Phase 2 plan. Phase 2 is not started.
