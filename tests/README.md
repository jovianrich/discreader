# Tests

`run-tests.sh` checks the parts of the tools that do not need a disc drive.
It needs ffmpeg and vcdimager installed to run the extraction, conversion
and Rip VCD checks; without them those are skipped.

The files in `samples/` are made-up examples of what a Mac reports for
different discs. They were written from memory of the format, not captured
from the owner's Mac, so passing these tests does not prove the tools read a
real drive correctly. Only the owner's checkpoint test can show that.

`fakebin/` holds stand-ins for the Mac's `drutil` and `diskutil` commands that
replay those samples, so `Check Disc.command` can be run start to finish on a
computer with no drive.

The two `real-vcd` files are the exception: they are the actual readings from
the owner's Mac (Apple SuperDrive, macOS 27.2, a home-burned VCD), taken from
the first check report on 2026-11-29.

Run from the project folder: `bash tests/run-tests.sh`

`make-sample-disc.sh` builds a small real VCD disc copy, laid out like the
owner's disc, for the extraction, conversion and Rip VCD checks. With
`VCD_FAKE_IMAGE_DIR` set, the stand-in `cdrdao` hands over that sample as if
it had read it from a drive.
