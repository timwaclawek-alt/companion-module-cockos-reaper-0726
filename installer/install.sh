#!/bin/bash
# Installer (macOS / Linux) fuer die Companion-Aktion "Go To Marker by ID (GUID)".
#
# Installiert:
#   1. companion_goto_marker_by_guid.lua nach <REAPER>/Scripts/
#   2. Custom-Action-Eintrag in <REAPER>/reaper-kb.ini (falls noch nicht vorhanden)
#   3. OSC-Binding in <REAPER>/reaper-osc-actions.ini (falls noch nicht vorhanden)
#
# Idempotent: mehrfaches Ausfuehren schadet nicht.
# REAPER muss danach neu gestartet werden, und in den OSC-Control-Surface-Einstellungen
# muss "Allow binding messages to REAPER actions and FX learn" aktiviert sein.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LUA_SRC="$SCRIPT_DIR/../reaper-scripts/companion_goto_marker_by_guid.lua"

if [[ ! -f "$LUA_SRC" ]]; then
	echo "FEHLER: $LUA_SRC nicht gefunden. Bitte das komplette Repository verwenden." >&2
	exit 1
fi

# REAPER Resource Path (macOS)
if [[ -n "${REAPER_RESOURCE_PATH:-}" ]]; then
	REAPER_DIR="$REAPER_RESOURCE_PATH"
elif [[ -d "$HOME/Library/Application Support/REAPER" ]]; then
	REAPER_DIR="$HOME/Library/Application Support/REAPER"
else
	echo "FEHLER: REAPER-Verzeichnis nicht gefunden." >&2
	echo "Bitte REAPER einmal gestartet haben oder REAPER_RESOURCE_PATH setzen." >&2
	exit 1
fi

echo "REAPER-Verzeichnis: $REAPER_DIR"

# 1. Lua-Script kopieren
mkdir -p "$REAPER_DIR/Scripts"
cp "$LUA_SRC" "$REAPER_DIR/Scripts/companion_goto_marker_by_guid.lua"
echo "OK: Script installiert -> $REAPER_DIR/Scripts/companion_goto_marker_by_guid.lua"

# 2. Custom Action in reaper-kb.ini registrieren
KB_INI="$REAPER_DIR/reaper-kb.ini"
KB_LINE='SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"'
touch "$KB_INI"
if grep -qF 'COMPANION_GOTO_MARKER_BY_GUID' "$KB_INI"; then
	echo "OK: Custom Action bereits in reaper-kb.ini registriert."
else
	echo "$KB_LINE" >> "$KB_INI"
	echo "OK: Custom Action zu reaper-kb.ini hinzugefuegt."
fi

# 3. OSC-Adresse an die Action binden
OSC_INI="$REAPER_DIR/reaper-osc-actions.ini"
OSC_LINE='"/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID'
touch "$OSC_INI"
if grep -qF '"/companion/goto_marker_guid"' "$OSC_INI"; then
	echo "OK: OSC-Binding bereits in reaper-osc-actions.ini vorhanden."
else
	echo "$OSC_LINE" >> "$OSC_INI"
	echo "OK: OSC-Binding zu reaper-osc-actions.ini hinzugefuegt."
fi

echo
echo "Installation abgeschlossen."
echo "WICHTIG: In REAPER unter Preferences -> Control/OSC/web -> Edit die Option"
echo "\"Allow binding messages to REAPER actions and FX learn\" aktivieren und REAPER neu starten."
