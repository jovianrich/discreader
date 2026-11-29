#!/bin/bash
# Setup
#
# Double-click this once. It installs the three free tools this project
# needs, using Homebrew (a standard free installer for Mac tools).
# It is safe to run again: anything already installed is left alone.

cd "$(dirname "$0")" || exit 1
. "lib/common.sh"

require_mac

HOMEBREW_INSTALL_LINE='/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'

clear 2>/dev/null
rule
say "  VCD reader setup"
rule
gap

# Step 1: Homebrew itself.
say "Step 1 of 2: checking for Homebrew, the installer for Mac tools..."
brew_path="$(find_homebrew)"
if [ -z "$brew_path" ]; then
  gap
  say "Homebrew is not on this Mac yet. It needs installing first, and"
  say "that is something you start yourself so nothing is installed"
  say "without you knowing. It is free and widely used."
  gap
  say "How to install it:"
  say "  1. Press Command+N to open a fresh Terminal window."
  say "  2. Press Command+V to paste. (The line you need has already"
  say "     been copied for you. It is also shown below.)"
  say "  3. Press Return."
  say "  4. When it asks for a password, type your Mac login password"
  say "     and press Return. Nothing shows while you type. That is"
  say "     normal."
  say "  5. Press Return again if it asks you to confirm."
  say "  6. Wait until it finishes. This can take 5 to 15 minutes."
  say "  7. Double-click Setup again."
  gap
  say "The line to paste:"
  gap
  say "$HOMEBREW_INSTALL_LINE"
  if [ -z "${VCD_TEST_MODE:-}" ]; then
    printf '%s' "$HOMEBREW_INSTALL_LINE" | pbcopy 2>/dev/null
  fi
  pause_before_close
  exit 1
fi
say "  Found it."
use_homebrew_tools
gap

# Step 2: the three tools. Each line is: package name, a command that
# proves it is installed, and what it is for.
say "Step 2 of 2: checking the three tools..."
gap
missing=""
while IFS='|' read -r package proof purpose; do
  if command -v "$proof" >/dev/null 2>&1; then
    say "  $package: already installed ($purpose)."
    continue
  fi
  say "  $package: installing now ($purpose)."
  say "  This can take several minutes. Lots of text will scroll past."
  gap
  if "$brew_path" install "$package" </dev/null && command -v "$proof" >/dev/null 2>&1; then
    gap
    say "  $package: installed."
  else
    gap
    say "  $package: COULD NOT BE INSTALLED."
    missing="$missing $package"
  fi
done <<'TOOLS'
cdrdao|cdrdao|copies the raw disc
vcdimager|vcdxrip|pulls the video out of the copy
ffmpeg|ffmpeg|converts video to MP4
TOOLS

gap
rule
if [ -z "$missing" ]; then
  say "Everything is ready."
  gap
  say "Next: put a VCD in the drive and double-click \"Check Disc\"."
  result=0
else
  say "Setup did not finish. Could not install:$missing"
  gap
  say "What to try:"
  say "  1. Check the Mac is connected to the internet."
  say "  2. Double-click Setup again. It carries on where it stopped."
  say "  3. If it fails again, select all the text in this window,"
  say "     copy it, and paste it to Claude."
  result=1
fi
pause_before_close
exit "$result"
