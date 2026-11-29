# How to test Phase 2

Phase 2 copies the whole raw disc into one file on your Mac. You cannot play
that file yet; turning it into video is Phase 3. Allow about 15 minutes.

## Part A: get the new version

The new tool is not in the folder you downloaded before, so download again.

1. In your **Downloads** folder, drag the old
   `discreader-claude-confident-edison-v5wjac` folder and its ZIP file to the
   Trash. (Your tools and Homebrew stay installed. This only removes the old
   copy of the project files.)
2. In Safari, open:
   https://github.com/jovianrich/discreader/tree/claude/confident-edison-v5wjac
3. Click the green **Code** button, then **Download ZIP**.
4. In **Downloads**, double-click the ZIP file and open the folder that
   appears. You should now see a third tool, **Copy Disc**.

## Part B: run Copy Disc

If an earlier attempt failed, its folder is still in **Movies > VCD Rips**.
Either type a different name this time, or drag that old folder to the Trash
yourself first so you can use the same name again.

1. Put the same VCD in the drive and wait about 20 seconds.
2. Close any Finder window that is showing the disc, and quit VLC if it is
   open.
3. Open Terminal (press Command+Space, type `Terminal`, press Return).
4. Type `bash` and a space, drag **Copy Disc** into the window, and press
   Return. (A normal double-click also works if your Mac allows it.)
5. When it asks, type a name for the disc, for example
   `Family slideshow 2006`, and press Return.
6. Wait. The disc icon disappears from Finder while it copies. That is
   expected. The drive will be noisy for a few minutes.

## What you should see

- Four numbered steps, then a line starting with `RESULT:`.
- For a good copy: `RESULT: Copy finished without errors.`
- A Finder window opens on **Movies > VCD Rips > (your name)**. Inside,
  **Disc image** holds `disc.bin`, which should be about 220 MB for this disc.
- The disc icon comes back in Finder, and you can eject the disc.

## Tell Claude what happened

Send the `RESULT:` line. If it says anything other than "finished without
errors", also open **Copy report.txt** in that folder, select all the text,
copy it, and paste it to Claude.

If a copy fails and you want to try again, use a different name. The tool
never overwrites or deletes, so the first folder stays as it is.
