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
4. Add a connection: **Add connection → Cockos: REAPER → choose the "dev" version** of your fork. The new actions **"Go To Marker by ID"** and **"Go To Marker by ID (GUID)"** are available there.

## Go To Marker by ID — enter the marker number, resolved live by ID

The action **Go To Marker by ID** takes the **marker number** (e.g. 41). Companion sends
the number as an OSC float to `/companion/goto_marker_id`. The Lua script
`reaper-scripts/companion_goto_marker_by_id.lua` scans the marker list **live** and jumps
to the marker with exactly that ID number (`markrgnindexnumber`) — not by chronological
position. This is the same logic as the old per-ID scripts (`goto_marker_00XX.lua`), but
with a variable number passed from Companion instead of a hardcoded ID, so a single
script covers all markers.

**Note:** the number is REAPER's displayed marker ID. Unlike `/marker/<n>` (which counts
chronologically from the start of the timeline), this action matches the marker **ID**,
so it jumps to the marker that carries this ID regardless of its position in the
timeline.

**Workflow:**
1. Run the installer (installs the Lua scripts + OSC bindings, see below).
2. Restart REAPER.
3. In Companion, use the action **"Go To Marker by ID"** and enter the marker number.

## Go To Marker by ID (GUID) — stable, position-independent addressing

The stock action **Go To Marker** sends the OSC message `/marker/<n>`, which REAPER
interprets as the *chronological* marker number (counted from the start of the
project). As soon as a new marker is inserted somewhere in the middle, all numbers
after it shift and the wrong marker is jumped to.

The action **Go To Marker by ID (GUID)** jumps to a marker by its *stable GUID* instead.
The GUID never changes, no matter how many markers are added, moved or deleted — ideal
when you create new markers live during a session. The marker GUID can be passed as a
Companion variable.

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

## Setup in REAPER (one time) — via installer (recommended)

The `installer/` folder contains a ready-to-use installer that copies the Lua scripts
and adds the config entries automatically (idempotent, safe to run multiple times):

- **macOS:** double-click `installer/install-macos.command` (or run `installer/install.sh`
  in a terminal). Uses `~/Library/Application Support/REAPER`.
- **Windows:** double-click `installer/install.bat` (or run `installer/install.ps1`
  in PowerShell). Uses `%APPDATA%\REAPER`.

Both honor the `REAPER_RESOURCE_PATH` environment variable if REAPER is installed in a
custom location.

After running the installer:
1. In REAPER: **Preferences → Control/OSC/web → Edit** your OSC control surface and
   enable **"Allow binding messages to REAPER actions and FX learn"**.
2. Restart REAPER.
3. If an OSC address is not triggering its action, bind it via the Actions dialog:
   **Actions → select the action (e.g. "Companion: Go to marker by ID") → Add →
   "Listen..." → press the Companion button once → OK**.

### Manual setup in REAPER

1. Copy the scripts from `reaper-scripts/` into your REAPER scripts folder, e.g.
   `~/Library/Application Support/REAPER/Scripts/` (macOS) or
   `%APPDATA%\REAPER\Scripts\` (Windows).
2. Register them as custom actions in `reaper-kb.ini` (in the REAPER resource folder):

   ```
   SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"
   SCR 4 0 COMPANION_GOTO_MARKER_BY_ID "Companion: Go to marker by ID" "companion_goto_marker_by_id.lua"
   ```

3. Bind the OSC addresses to those actions in `reaper-osc-actions.ini` (same folder):

   ```
   "/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID
   "/companion/goto_marker_id" 0 0 _COMPANION_GOTO_MARKER_BY_ID
   ```

4. Enable **"Allow binding messages to REAPER actions and FX learn"** in the OSC control
   surface settings and restart REAPER.
