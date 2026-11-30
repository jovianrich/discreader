# How to test Phase 4

Phase 4 makes an MP4 version of the video, which opens in QuickTime and plays
on phones and TVs. You do not need the disc or the drive. Allow about 10
minutes.

## Part A: get the new version

1. In your **Downloads** folder, drag the old
   `discreader-claude-confident-edison-v5wjac` folder and its ZIP file to the
   Trash. (Your videos are in Movies, not here, so they are safe.)
2. In Safari, open:
   https://github.com/jovianrich/discreader/tree/claude/confident-edison-v5wjac
3. Click the green **Code** button, then **Download ZIP**.
4. In **Downloads**, double-click the ZIP file and open the folder that
   appears. You should now see a fifth tool, **Convert to MP4**.

## Part B: run Convert to MP4

1. Open Terminal (press Command+Space, type `Terminal`, press Return).
2. Type `bash` and a space, drag **Convert to MP4** into the window, and press
   Return.
3. If it lists more than one disc, type the number next to `peppermintcreek`
   and press Return.
4. Wait a minute or two. A counter on one line keeps updating; `time=` shows
   how far through the video it has got.

## What you should see

- Three numbered steps.
- `RESULT: Converted to MP4 without errors.`
- One line describing `Video 1.mp4`: about 15 min 30 s, "same as the
  original", and somewhere around 50 to 120 MB.
- A Finder window opens on the **MP4** folder, with `Video 1.mp4` inside.

## Part C: watch it

1. Double-click `Video 1.mp4`. It should open in QuickTime Player, with no
   need for VLC.
2. Check four things:
   - the picture looks the same as the original did in VLC;
   - people and objects are the right shape, not stretched or squashed;
   - there is sound, and it stays in step with the picture;
   - it plays through to the end. Drag the slider to check the middle and
     the last minute.

The picture is small, as on the disc. It looks best in a small window.

## Tell Claude what happened

Send the `RESULT:` line and say how the MP4 looked and sounded. If anything is
wrong, open **Convert report.txt** in the `peppermintcreek` folder, select all
the text, copy it, and paste it to Claude.
