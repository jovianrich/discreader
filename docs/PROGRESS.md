# Progress

Last updated: 2026-11-29

| Phase | What it is | Status |
|-------|------------|--------|
| 1 | Set up and check the disc | Built, waiting for the owner's test |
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
