#!/bin/zsh
# Snapshots of every page in light and dark.
# Usage: tools/verify/snap.sh            all pages
#        APP_SNAPSHOT_PAGES=bar-playing,settings tools/verify/snap.sh
set -u
app=~/Applications/Lyrify.app/Contents/MacOS/Lyrify
shots=/tmp/Lyrify-shots
# A crashed run leaves saved window state, and the next launch would wait on a "reopen windows?" alert.
rm -rf ~/Library/Saved\ Application\ State/com.frenzysx.lyrify.savedState
rm -rf $shots
APP_SNAPSHOT=$shots $app "$@"
