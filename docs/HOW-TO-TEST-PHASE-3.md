# How to test Phase 3

Phase 3 pulls the video out of the disc copy you made in Phase 2. You do not
need the disc or the drive. Allow about 10 minutes.

## Part A: get the new version

1. In your **Downloads** folder, drag the old
   `discreader-claude-confident-edison-v5wjac` folder and its ZIP file to the
   Trash. (Your disc copy is in Movies, not here, so it is safe.)
2. In Safari, open:
   https://github.com/jovianrich/discreader/tree/claude/confident-edison-v5wjac
3. Click the green **Code** button, then **Download ZIP**.
4. In **Downloads**, double-click the ZIP file and open the folder that
   appears. You should now see a fourth tool, **Extract Video**.

## Part B: run Extract Video

1. Open Terminal (press Command+Space, type `Terminal`, press Return).
2. Type `bash` and a space, drag **Extract Video** into the window, and press
   Return.
3. If it lists more than one disc copy, type the number next to
   `peppermintcreek` and press Return. (The failed `Peppermint Creek` folder
   from the first try is not listed, because it has no finished copy.)
4. Wait about a minute.

## What you should see

- Four numbered steps. Step 2 should say there are 2 tracks, and that track 2
  is video of about 15 min 35 s. Step 3 takes about a minute.
- Step 4 will probably say the standard tool could not handle this disc and
  the video blocks were taken out directly instead. That is expected for this
  disc and is not an error.
- `RESULT: Video pulled out without errors.`
- One line describing `Video 1.mpg`: about 15 minutes long, picture 352x240,
  roughly 160 MB.
- A Finder window opens on **Original video**, with `Video 1.mpg` inside.

## Part C: watch it

1. Hold **Control** and click `Video 1.mpg`, then choose **Open With > VLC**.
2. Check three things: the picture looks right, there is sound, and it plays
   through to the end. You can drag the slider to skip ahead and check the
   middle and the end.

The picture will look small and soft. That is how VCDs are, not a fault.

## Tell Claude what happened

Send the `RESULT:` line and say how the video looked and sounded. If anything
is wrong, open the newest **Extract report** file in the `peppermintcreek`
folder (after a second run its name ends with a date and time), select all the
text, copy it, and paste it to Claude.
