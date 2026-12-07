# companion-module-cockos-reaper

See HELP.md and LICENSE

## Installation in Companion (5.x, e.g. 5.1.4)

This fork is not in the official module store, so it is loaded as a developer/extra module:

1. Clone or download this repository and build it (requires Node.js + yarn, e.g. `brew install yarn`):

   ```bash
   git clone git@github.com:timwaclawek-alt/companion-module-cockos-reaper-0726.git ~/companion-module-dev/companion-module-cockos-reaper-0726
   cd ~/companion-module-dev/companion-module-cockos-reaper-0726
   yarn install
   yarn build        # creates dist/ — without it Companion cannot load the module
   ```

   (If yarn complains about the node engine, use `yarn install --ignore-engines` and `yarn --ignore-engines build`.)

2. In the Companion app: **Settings (gear, top right) → Server configuration → "Paths & developer options" → "Extra module path"** and select the folder that *contains* the module folder, e.g. `~/companion-module-dev`.
   (Alternative: environment variable `COMPANION_DEV_MODULES=~/companion-module-dev` or CLI flag `--extra-module-path ~/companion-module-dev`.)
3. Restart Companion.
4. Add a connection: **Add connection → Cockos: REAPER → choose the "dev" version** of your fork. The new action **"Go To Marker by ID (GUID)"** is available there.

## Go To Marker (stable ID) — Marker-Nummer eingeben, immer den richtigen Marker treffen

Die Aktion **Go To Marker (stable ID)** nimmt die **angezeigte Marker-Nummer** (z. B. 41).
Damit dabei auch nach dem Einfuegen neuer Marker immer derselbe Marker getroffen wird,
legt das Lua-Script `reaper-scripts/companion_goto_marker_by_id.lua` **einmalig pro
Projekt** eine Zuordnung `Nummer -> GUID` an (Snapshot, gespeichert neben der Projektdatei
als `<Projekt>.companion-markers.txt`). Jeder Sprung loest die Nummer ueber diese Zuordnung
auf. Fallback: Live-Aufloesung ueber die aktuell angezeigte Nummer.

**Ablauf:**
1. Installer ausfuehren (installiert die Lua-Scripts + OSC-Bindings, siehe unten).
2. REAPER neu starten, dann **einmalig** die Action **„Companion: Go to marker by stable ID"**
   in REAPER manuell ausfuehren (Actions -> suchen), um den Snapshot fuer das aktuelle Projekt
   zu erstellen. Bei neuen Projekten jeweils einmal wiederholen.
3. Optional fuer vollautomatischen Betrieb: Action **„Companion: Marker-ID watcher"** starten
   (laeuft per defer im Hintergrund und traegt neu erstellte Marker automatisch in die
   Zuordnung ein, ohne bestehende Eintraege zu veraendern). Alternativ bei jedem Sprung:
   Das Script uebernimmt neue Nummern sowieso automatisch (Merge bei jedem Aufruf).
4. In Companion die Aktion **„Go To Marker (stable ID)"** verwenden und die Marker-Nummer
   eingeben.

## Go To Marker by ID (GUID)

The stock action **Go To Marker** sends the OSC message `/marker/<n>`, which REAPER
interprets as the *chronological* marker number (counted from the start of the
project). As soon as a new marker is inserted somewhere in the middle, all numbers
after it shift and the wrong marker is jumped to.

This fork adds a second action, **Go To Marker by ID (GUID)**, which jumps to a marker
by its *stable GUID* instead. The GUID never changes, no matter how many markers are
added, moved or deleted. The marker GUID can be seen in REAPER's marker list
(Marker window / right-click a marker) and can also be passed via Companion variables.

### How it works

The Companion action sends the custom OSC message

```
/companion/goto_marker_guid  s  "{GUID-OF-THE-MARKER}"
```

REAPER has no built-in OSC handler for GUID-based marker jumps, so a **single** Lua
script (`reaper-scripts/companion_goto_marker_by_guid.lua`) is bound to that OSC
address. The script receives the GUID as its OSC string argument
(via `reaper.get_action_context()`), looks up the matching marker GUID with
`reaper.GetSetProjectInfo_String(proj, 'MARKER_GUID:<idx>')` and moves the edit cursor
to that marker with `reaper.SetEditCurPos()`.

So instead of one script per marker ID, you only need **one** script in total.

### Setup in REAPER (one time) — via installer (recommended)

The `installer/` folder contains a ready-to-use installer that copies the script and
adds both config entries automatically (idempotent, safe to run multiple times):

- **macOS:** double-click `installer/install-macos.command` (or run `installer/install.sh`
  in a terminal). Uses `~/Library/Application Support/REAPER`.
- **Windows:** double-click `installer/install.bat` (or run `installer/install.ps1`
  in PowerShell). Uses `%APPDATA%\REAPER`.

Both honor the `REAPER_RESOURCE_PATH` environment variable if REAPER is installed in a
custom location.

### Manual setup in REAPER

1. Copy `reaper-scripts/companion_goto_marker_by_guid.lua` into your REAPER scripts
   folder, e.g. `~/Library/Application Support/REAPER/Scripts/` (macOS) or
   `%APPDATA%\REAPER\Scripts\` (Windows).
2. Register it as a custom action in `reaper-kb.ini` (same folder as the Scripts
   folder), add this line:

   ```
   SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"
   ```

3. Bind the OSC address to that action in `reaper-osc-actions.ini` (same folder), add
   this line:

   ```
   "/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID
   ```

   (Alternatively: Actions dialog → select the action → "Add" → "Listen..." and send
   the OSC message once.)
4. In REAPER: **Preferences → Control/OSC/web → Edit** your OSC control surface and
   enable **"Allow binding messages to REAPER actions and FX learn"**.
5. Restart REAPER, then use the Companion action **Go To Marker by ID (GUID)** and
   enter the marker's GUID.
