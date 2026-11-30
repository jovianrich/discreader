# VCD reader for Mac

Saves the video from old Video CDs (VCDs) as ordinary video files on your Mac.

Modern Macs can show a VCD in Finder but cannot read the video on it. This
tool copies the disc's raw contents itself, pulls the video out of the copy,
and makes an MP4 that plays anywhere.

It works with VCDs only. It is not for DVDs, Blu-rays or music CDs.

## First time only

1. **Get the files.** On the project page on GitHub, click the green **Code**
   button, then **Download ZIP**. In your Downloads folder, double-click the
   ZIP file. A folder appears. You can move that folder anywhere you like,
   for example to Documents.

2. **Let your Mac run the tools.** A Mac blocks tools downloaded from the
   internet. To allow these ones:
   1. Open **Terminal** (press Command+Space, type `Terminal`, press Return).
   2. Type `xattr -dr com.apple.quarantine` followed by a space. Do not
      press Return yet.
   3. Drag the whole project folder into the Terminal window.
   4. Press Return. Nothing is printed if it worked.

   After that, the tools open with a normal double-click. If you skip this,
   you can still run any tool by typing `bash` and a space in Terminal,
   dragging the tool into the window, and pressing Return.

3. **Double-click Setup.** It installs three free tools the project relies
   on. If it says Homebrew is missing, follow the numbered steps it shows,
   then double-click Setup again. Wait for `Everything is ready.`

You only do this once. If you download a newer version of the project
later, repeat step 2 for the new folder.

## Every time: rip a disc

1. Plug in the drive and put a VCD in. Wait about 20 seconds.
2. Double-click **Rip VCD**.
3. Type a name for the disc, for example `Family slideshow 2006`, and press
   Return.
4. Wait several minutes. It works through three
   stages: copy the disc, pull out the video, make the MP4. The disc is
   ejected after the first stage.
5. At the end it shows one line for the disc, such as
   `DISC 1, "Family slideshow 2006": finished without errors.`
   and opens the folder holding your MP4.
6. It asks **Do another disc?** Type `y` and press Return to carry on with
   the next disc, or `n` to finish.

While it copies, the disc icon disappears from Finder. That is expected.

## Where everything goes

Everything is in **Movies > VCD Rips**, one folder per disc:

| Inside the disc's folder | What it is | Size for a 20-minute disc |
|---|---|---|
| **MP4** | The video to watch and share. Opens with a double-click. | about 85 MB |
| **Original video** | The video exactly as it was on the disc. Opens in VLC. Keep this as your master copy. | about 160 MB |
| **Disc image** | The raw copy of the whole disc. | about 220 MB |
| Report files | Technical details, useful if something went wrong. | tiny |

The tools never delete anything. To save space, you can drag the **Disc
image** folder to the Trash yourself once you have watched the MP4 and are
happy with it. Keep **Original video**: it is the untouched original, and a
better MP4 could be made from it in future.

If a disc also has ordinary files on it, such as photos, drag those from the
disc to your Mac in Finder before you start. This tool only saves the video.

## What the picture will look like

VCD video is small (352 by 240 dots) and soft by today's standards. The tool
does not enlarge or "enhance" it, so the MP4 looks just like the original.
It looks best in a small window.

## The messages you might see

**"The standard tool could not handle this disc, so the video blocks were
taken out directly instead."** This is normal for home-burned discs and is
not an error. The video is the same either way.

**"Copy finished, but the drive struggled with parts of the disc."** The disc
has scratches or wear. The tool carried on and lists roughly where in the
video the bad spots are. Expect a brief glitch there. The list is also saved
as `Damaged spots.txt`.

**"Only PART of the disc was copied."** The drive could not read past a
certain point. If you answered `y` to the rescue question, you have the video
up to that point, and a note in the folder says so. Cleaning the disc and
trying again under a different name may get more.

**"There is already a folder called..."** The tool never overwrites. Type a
different name, or move the old folder out of the way yourself.

**"The Mac cannot find a disc drive" or "does not see a disc".** Follow the
steps it lists. If no VCD is recognised at all, the drive cannot read them,
and no software can fix that.

## If a disc will not copy

1. Wipe the shiny side gently with a soft cloth, from the centre straight
   out to the edge, not in circles.
2. Run **Rip VCD** again and give it a different name.
3. Try the disc again after ejecting and reinserting it.

## The other tools

**Rip VCD** runs these for you. They are there for doing one stage by itself:

- **Check Disc** looks at the drive and disc and says what it sees. Nothing
  is copied. Use it when a disc is not being recognised.
- **Copy Disc** does stage 1 only.
- **Extract Video** does stage 2 only, for a disc already copied.
- **Convert to MP4** does stage 3 only, for a disc already extracted.

## Getting help

Every stage saves a report in the disc's folder (`Copy report.txt`,
`Extract report.txt`, `Convert report.txt`). If something goes wrong, open
the report for the stage that failed, select all the text, copy it, and send
it along with the `RESULT:` line you saw.
