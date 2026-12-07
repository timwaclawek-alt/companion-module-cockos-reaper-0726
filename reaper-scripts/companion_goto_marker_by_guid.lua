-- companion_goto_marker_by_guid.lua
--
-- Springt zu einem Projekt-Marker anhand seiner stabilen GUID (nicht anhand der
-- chronologischen Marker-Nummer). Das ist die REAPER-Seite der Companion-Aktion
-- "Go To Marker by ID (GUID)" aus dem companion-module-cockos-reaper-0726 Fork.
--
-- Das Script erwartet eine OSC-Nachricht "/companion/goto_marker_guid" mit der
-- Marker-GUID als String-Argument und liest das Argument ueber den Action-Kontext.
--
-- Einrichtung (einmalig, siehe README.md):
--   1. Script als Custom Action registrieren (reaper-kb.ini):
--        SCR 4 0 COMPANION_GOTO_MARKER_BY_GUID "Companion: Go to marker by GUID" "companion_goto_marker_by_guid.lua"
--   2. OSC-Adresse an die Action binden (reaper-osc-actions.ini):
--        "/companion/goto_marker_guid" 0 0 _COMPANION_GOTO_MARKER_BY_GUID
--   3. In REAPER unter Preferences -> Control/OSC/web -> Edit die Option
--      "Allow binding messages to REAPER actions and FX learn" aktivieren.
--   4. REAPER neu starten.

local function get_osc_string_arg()
	local _, _, _, _, _, _, _, ctx = reaper.get_action_context()
	if not ctx or ctx == '' then
		return nil
	end
	-- ctx hat z.B. das Format: osc:/companion/goto_marker_guid:s={GUID...}]
	local value = ctx:match(':s=([^%]]+)')
	if value then
		value = value:gsub('^%s+', ''):gsub('%s+$', '')
	end
	return value
end

local guid = get_osc_string_arg()
if not guid or guid == '' then
	reaper.ShowMessageBox('Companion: Keine Marker-GUID empfangen.', 'Go to marker by GUID', 0)
	return
end

-- GUIDs robust vergleichen (Gross-/Kleinschreibung, optionale geschweifte Klammern)
local function normalize(g)
	g = g:gsub('^%s+', ''):gsub('%s+$', '')
	g = g:gsub('^%{', ''):gsub('%}$', '')
	return g:lower()
end

local target = normalize(guid)
local proj = 0 -- aktives Projekt

local count = reaper.CountProjectMarkers(proj)
for i = 0, count - 1 do
	local retval, isrgn, pos = reaper.EnumProjectMarkers3(proj, i)
	if retval == 0 then
		break
	end
	if not isrgn then -- nur Marker, keine Regionen
		local marker_guid = reaper.GetSetProjectInfo_String(proj, 'MARKER_GUID:' .. i, '', false)
		if marker_guid ~= '' and normalize(marker_guid) == target then
			-- Edit-Cursor auf den Marker setzen, View mitscrollen, Play-Position seeked
			reaper.SetEditCurPos(pos, true, true)
			return
		end
	end
end

reaper.ShowMessageBox('Companion: Marker mit GUID "' .. guid .. '" nicht gefunden.', 'Go to marker by GUID', 0)
