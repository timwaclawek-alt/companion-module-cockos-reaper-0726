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

if (-not (Test-Path $LuaSrc)) {
    Write-Error "FEHLER: $LuaSrc nicht gefunden. Bitte das komplette Repository verwenden."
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
Write-Host "OK: Script installiert -> $ScriptsDir\companion_goto_marker_by_guid.lua"

# 2. Custom Action in reaper-kb.ini registrieren
$KbIni = Join-Path $ReaperDir 'reaper-kb.ini'
$KbLine = 'SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"'
if (-not (Test-Path $KbIni)) { New-Item -ItemType File -Path $KbIni | Out-Null }
$KbContent = Get-Content $KbIni -Raw -ErrorAction SilentlyContinue
if ($KbContent -match 'COMPANION_GOTO_MARKER_BY_GUID') {
    Write-Host "OK: Custom Action bereits in reaper-kb.ini registriert."
} else {
    Add-Content -Path $KbIni -Value $KbLine
    Write-Host "OK: Custom Action zu reaper-kb.ini hinzugefuegt."
}

# 3. OSC-Adresse an die Action binden
$OscIni = Join-Path $ReaperDir 'reaper-osc-actions.ini'
$OscLine = '"/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID'
if (-not (Test-Path $OscIni)) { New-Item -ItemType File -Path $OscIni | Out-Null }
$OscContent = Get-Content $OscIni -Raw -ErrorAction SilentlyContinue
if ($OscContent -match [regex]::Escape('"/companion/goto_marker_guid"')) {
    Write-Host "OK: OSC-Binding bereits in reaper-osc-actions.ini vorhanden."
} else {
    Add-Content -Path $OscIni -Value $OscLine
    Write-Host "OK: OSC-Binding zu reaper-osc-actions.ini hinzugefuegt."
}

Write-Host ""
Write-Host "Installation abgeschlossen."
Write-Host 'WICHTIG: In REAPER unter Preferences -> Control/OSC/web -> Edit die Option'
Write-Host '"Allow binding messages to REAPER actions and FX learn" aktivieren und REAPER neu starten.'
