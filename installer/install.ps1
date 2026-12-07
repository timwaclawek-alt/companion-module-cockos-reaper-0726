# Installer (Windows, PowerShell) fuer die Companion-Aktion "Go To Marker by ID (GUID)".
#
# Installiert:
#   1. companion_goto_marker_by_guid.lua nach <REAPER>\Scripts\
#   2. Custom-Action-Eintrag in <REAPER>\reaper-kb.ini (falls noch nicht vorhanden)
#   3. OSC-Binding in <REAPER>\reaper-osc-actions.ini (falls noch nicht vorhanden)
#
# Idempotent: mehrfaches Ausfuehren schadet nicht.
# Ausfuehren: Rechtsklick -> "Mit PowerShell ausfuehren" (oder: powershell -ExecutionPolicy Bypass -File install.ps1)
# REAPER muss danach neu gestartet werden, und in den OSC-Control-Surface-Einstellungen
# muss "Allow binding messages to REAPER actions and FX learn" aktiviert sein.

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$LuaSrc = Join-Path $ScriptDir '..\reaper-scripts\companion_goto_marker_by_guid.lua'
$LuaSrc2 = Join-Path $ScriptDir '..\reaper-scripts\companion_goto_marker_by_id.lua'
$LuaSrc3 = Join-Path $ScriptDir '..\reaper-scripts\companion_marker_watch.lua'

if (-not ((Test-Path $LuaSrc) -and (Test-Path $LuaSrc2) -and (Test-Path $LuaSrc3))) {
    Write-Error "FEHLER: Lua-Scripts nicht gefunden. Bitte das komplette Repository verwenden."
    exit 1
}

# REAPER Resource Path (Windows: %APPDATA%\REAPER)
$ReaperDir = if ($env:REAPER_RESOURCE_PATH) { $env:REAPER_RESOURCE_PATH }
             elseif (Test-Path "$env:APPDATA\REAPER") { "$env:APPDATA\REAPER" }
             else { $null }

if (-not $ReaperDir) {
    Write-Error "FEHLER: REAPER-Verzeichnis nicht gefunden. Bitte REAPER einmal gestartet haben oder REAPER_RESOURCE_PATH setzen."
    exit 1
}

Write-Host "REAPER-Verzeichnis: $ReaperDir"

# 1. Lua-Script kopieren
$ScriptsDir = Join-Path $ReaperDir 'Scripts'
New-Item -ItemType Directory -Force -Path $ScriptsDir | Out-Null
Copy-Item $LuaSrc (Join-Path $ScriptsDir 'companion_goto_marker_by_guid.lua') -Force
Copy-Item $LuaSrc2 (Join-Path $ScriptsDir 'companion_goto_marker_by_id.lua') -Force
Copy-Item $LuaSrc3 (Join-Path $ScriptsDir 'companion_marker_watch.lua') -Force
Write-Host "OK: Scripts installiert -> $ScriptsDir\companion_*.lua"

# 2. Custom Actions in reaper-kb.ini registrieren
$KbIni = Join-Path $ReaperDir 'reaper-kb.ini'
if (-not (Test-Path $KbIni)) { New-Item -ItemType File -Path $KbIni | Out-Null }
$KbContent = Get-Content $KbIni -Raw -ErrorAction SilentlyContinue
$KbEntries = @(
    @{ Key = 'COMPANION_GOTO_MARKER_BY_GUID'; Line = 'SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"' },
    @{ Key = 'COMPANION_GOTO_MARKER_BY_ID';   Line = 'SCR 4 0 COMPANION_GOTO_MARKER_BY_ID "Companion: Go to marker by stable ID" "companion_goto_marker_by_id.lua"' },
    @{ Key = 'COMPANION_MARKER_WATCH';         Line = 'SCR 4 0 COMPANION_MARKER_WATCH "Companion: Marker-ID watcher" "companion_marker_watch.lua"' }
)
foreach ($e in $KbEntries) {
    if ($KbContent -match $e.Key) {
        Write-Host "OK: Custom Action $($e.Key) bereits in reaper-kb.ini registriert."
    } else {
        Add-Content -Path $KbIni -Value $e.Line
        Write-Host "OK: Custom Action $($e.Key) zu reaper-kb.ini hinzugefuegt."
    }
}

# 3. OSC-Adressen an die Actions binden
$OscIni = Join-Path $ReaperDir 'reaper-osc-actions.ini'
if (-not (Test-Path $OscIni)) { New-Item -ItemType File -Path $OscIni | Out-Null }
$OscContent = Get-Content $OscIni -Raw -ErrorAction SilentlyContinue
$OscEntries = @(
    @{ Key = '/companion/goto_marker_guid'; Line = '"/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID' },
    @{ Key = '/companion/goto_marker_id';   Line = '"/companion/goto_marker_id" 0 0 _COMPANION_GOTO_MARKER_BY_ID' }
)
foreach ($e in $OscEntries) {
    if ($OscContent -match [regex]::Escape('"' + $e.Key + '"')) {
        Write-Host "OK: OSC-Binding $($e.Key) bereits in reaper-osc-actions.ini vorhanden."
    } else {
        Add-Content -Path $OscIni -Value $e.Line
        Write-Host "OK: OSC-Binding $($e.Key) zu reaper-osc-actions.ini hinzugefuegt."
    }
}

Write-Host ""
Write-Host "Installation abgeschlossen."
Write-Host 'WICHTIG: In REAPER unter Preferences -> Control/OSC/web -> Edit die Option'
Write-Host '"Allow binding messages to REAPER actions and FX learn" aktivieren und REAPER neu starten.'
