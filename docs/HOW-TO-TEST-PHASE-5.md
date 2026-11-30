# How to test Phase 5

This is the last test. The aim is to rip two or three discs from start to
finish using only the instruction page, `README.md`, and to notice anywhere
it is unclear.

## Part A: get the new version

1. In your **Downloads** folder, drag the old
   `discreader-claude-confident-edison-v5wjac` folder and its ZIP file to the
   Trash.
2. In Safari, open:
   https://github.com/jovianrich/discreader/tree/claude/confident-edison-v5wjac
3. Click the green **Code** button, then **Download ZIP**, and double-click
   the ZIP in Downloads.

## Part B: follow the instruction page

On that same web page, scroll down. The instruction page is shown below the
list of files. Follow it:

1. Do step 2 of "First time only" (the one-line Terminal step) for the new
   folder, so the tools open with a double-click. You can skip steps 1 and
   3; you have already downloaded the files and run Setup.
2. Follow "Every time: rip a disc" for two or three discs, answering `y` to
   "Do another disc?" between them.

`peppermintcreek` is already done, so use a different name if you put that
disc in again.

## What to check

- Does **Rip VCD** open with a double-click now?
- Does each disc end with a `DISC ...: finished without errors.` line?
- Does each MP4 open and play properly?
- Was any step in the instruction page unclear, missing or wrong?

## Tell Claude what happened

Send the `DISC` line for each disc, and anything in the instructions that
tripped you up. If a disc did not finish, also paste the report for the stage
that failed, from that disc's folder in **Movies > VCD Rips**.
