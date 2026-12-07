#!/bin/bash
# Doppelklick-faehiger Installer fuer macOS: installiert das Companion-Marker-GUID-Script
# in das lokale REAPER-Verzeichnis. Terminal oeffnet sich automatisch.
cd "$(dirname "$0")"
./install.sh
echo
echo "Fertig. Taste druecken zum Schliessen..."
read -r
