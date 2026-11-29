# How to test Phase 1

Phase 1 does not copy anything. It installs the free tools and checks
whether your Mac can see a VCD. Allow about 30 minutes, most of it waiting.

## Part A: get the files onto your Mac

1. Plug in the DVD drive.
2. In Safari, open:
   https://github.com/jovianrich/discreader/tree/claude/confident-edison-v5wjac
3. Click the green **Code** button, then **Download ZIP**.
4. Open your **Downloads** folder and double-click the ZIP file. A folder
   named `discreader-claude-confident-edison-v5wjac` appears. Open it.

You should see `Setup.command` and `Check Disc.command`. Finder may hide the
`.command` ending and show just "Setup" and "Check Disc".

## Part B: the one-time security prompt

Your Mac blocks downloaded tools the first time. This is normal. You do this
once for each of the two files.

1. Double-click **Setup**. A warning says it cannot be opened. Click
   **Done** (or **OK**). Do not click "Move to Trash".
2. Open the Apple menu, then **System Settings**, then **Privacy &
   Security**.
3. Scroll down to the Security section. You should see a line about
   "Setup.command" being blocked, with an **Open Anyway** button. Click it.
4. Type your Mac password if asked, then click **Open Anyway** again.

On older versions of macOS there is a shortcut: hold the Control key, click
the file, choose **Open**, then click **Open** in the warning.

## Part C: run Setup

After Part B, a Terminal window opens with white or black background and
plain text. That is the tool running.

- If it says **"Homebrew is not on this Mac yet"**, follow the numbered steps
  it shows, then double-click Setup again.
- Otherwise it installs three tools. Lots of text scrolls past for several
  minutes. That is normal.

**What you should see at the end:** `Everything is ready.`

## Part D: run Check Disc

1. Put a VCD in the drive. Wait about 20 seconds, until the drive goes quiet.
2. If the Mac shows a message about the disc not being readable, click
   **Ignore**. Do not click Eject or Initialize.
3. Double-click **Check Disc**, and repeat Part B for it the first time.

**What you should see:** a few lines naming your drive and the disc, then a
line starting with `RESULT:`. For a working VCD it says the disc "looks like
a VCD" and "is ready to copy". A Finder window also opens showing a report
file.

If you have more than one VCD, try two or three.

## Part E: tell Claude what happened

Send either of these:

- the `RESULT:` line for each disc you tried, or
- the report file. It is in **Movies > VCD Rips > Check reports**. Open it,
  select all the text, copy it and paste it to Claude.

If anything goes wrong at any point, select all the text in the Terminal
window (Command+A), copy it (Command+C), and paste it to Claude.

One message to watch for: if a file "could not be executed because you do not
have appropriate access privileges", tell Claude. It is a quick fix.
