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
LUA_SRC2="$SCRIPT_DIR/../reaper-scripts/companion_goto_marker_by_id.lua"
LUA_SRC3="$SCRIPT_DIR/../reaper-scripts/companion_marker_watch.lua"

if [[ ! -f "$LUA_SRC" || ! -f "$LUA_SRC2" || ! -f "$LUA_SRC3" ]]; then
	echo "FEHLER: Lua-Scripts nicht gefunden. Bitte das komplette Repository verwenden." >&2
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
cp "$LUA_SRC2" "$REAPER_DIR/Scripts/companion_goto_marker_by_id.lua"
cp "$LUA_SRC3" "$REAPER_DIR/Scripts/companion_marker_watch.lua"
echo "OK: Scripts installiert -> $REAPER_DIR/Scripts/companion_*.lua"

# 2. Custom Actions in reaper-kb.ini registrieren
KB_INI="$REAPER_DIR/reaper-kb.ini"
touch "$KB_INI"
for ENTRY in \
	'SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"|COMPANION_GOTO_MARKER_BY_GUID' \
	'SCR 4 0 COMPANION_GOTO_MARKER_BY_ID "Companion: Go to marker by stable ID" "companion_goto_marker_by_id.lua"|COMPANION_GOTO_MARKER_BY_ID' \
	'SCR 4 0 COMPANION_MARKER_WATCH "Companion: Marker-ID watcher" "companion_marker_watch.lua"|COMPANION_MARKER_WATCH'
do
	LINE="${ENTRY%%|*}"
	KEY="${ENTRY##*|}"
	if grep -qF "$KEY" "$KB_INI"; then
		echo "OK: Custom Action $KEY bereits in reaper-kb.ini registriert."
	else
		echo "$LINE" >> "$KB_INI"
		echo "OK: Custom Action $KEY zu reaper-kb.ini hinzugefuegt."
	fi
done

# 3. OSC-Adressen an die Actions binden
OSC_INI="$REAPER_DIR/reaper-osc-actions.ini"
touch "$OSC_INI"
for ENTRY in \
	'"/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID|/companion/goto_marker_guid' \
	'"/companion/goto_marker_id" 0 0 _COMPANION_GOTO_MARKER_BY_ID|/companion/goto_marker_id'
do
	LINE="${ENTRY%%|*}"
	KEY="${ENTRY##*|}"
	if grep -qF "\"$KEY\"" "$OSC_INI"; then
		echo "OK: OSC-Binding $KEY bereits in reaper-osc-actions.ini vorhanden."
	else
		echo "$LINE" >> "$OSC_INI"
		echo "OK: OSC-Binding $KEY zu reaper-osc-actions.ini hinzugefuegt."
	fi
done

echo
echo "Installation abgeschlossen."
echo "WICHTIG: In REAPER unter Preferences -> Control/OSC/web -> Edit die Option"
echo "\"Allow binding messages to REAPER actions and FX learn\" aktivieren und REAPER neu starten."
