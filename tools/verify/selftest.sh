#!/bin/zsh
# Runs the in-app self-test. Exit code 0 when every check passed.
set -u
rm -rf ~/Library/Saved\ Application\ State/com.frenzysx.lyrify.savedState
~/Applications/Lyrify.app/Contents/MacOS/Lyrify --selftest
