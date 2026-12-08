#!/bin/bash
# Homebrew Shelf v0.10.0 - Batocera "Ports" launcher.
#
# Install (see README.md):
#   /userdata/roms/ports/HomebrewShelf.sh                          <- this file
#   /userdata/roms/ports/.data/HomebrewShelf/HomebrewShelf.x86_64  <- the app
# Then in Batocera: Main Menu > Game Settings > Update Gamelists.
#
# Games are installed into /userdata/roms/<system>/ and added to Batocera's
# game lists through EmulationStation's local service. Quit with Hotkey + Start.

DIR="$(dirname "$(readlink -f "$0")")"
GAMEDIR="${DIR}/.data/HomebrewShelf"

cd "${GAMEDIR}" || { echo "Homebrew Shelf: app folder not found at ${GAMEDIR}"; exit 1; }
chmod +x ./HomebrewShelf.x86_64 2>/dev/null

# Keep the app's settings, cache and install records inside its own folder.
export XDG_DATA_HOME="${GAMEDIR}/userdata"
mkdir -p "${XDG_DATA_HOME}"

# After Homebrew Shelf updates itself it quits with code 42 ("Restart"), and is
# started again here so the new version opens straight away. Any other exit
# (including Hotkey + Start) goes back to Batocera.
export HBS_CAN_RESTART=1
while true; do
  chmod +x ./HomebrewShelf.x86_64 2>/dev/null
  ./HomebrewShelf.x86_64 --fullscreen -- --batocera
  status=$?
  [ "${status}" -eq 42 ] || exit "${status}"
done
