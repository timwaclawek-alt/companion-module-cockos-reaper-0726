-- companion_goto_marker_by_id.lua
--
-- Springt zu einem Marker anhand der angezeigten Marker-NUMMER.
-- Die Nummer wird von Companion als OSC-FLOAT-Argument an "/companion/goto_marker_id"
-- uebergeben. Das Script durchsucht die Markerliste live und springt zum Marker mit
-- genau dieser Nummer (analog zu den frueheren Einzel-Scripts goto_marker_00XX.lua,
-- aber mit variabler Nummer statt fest kodierter ID).
--
-- Hinweis: Die angezeigte Nummer ist chronologisch. Wird ein Marker davorgesetzt,
-- verschieben sich die Nummern – fuer eine stabile, von der Position unabhaengige
-- Adresse siehe stattdessen companion_goto_marker_by_guid.lua (GUID).

local function get_osc_float_arg()
	local _, _, _, _, _, _, _, ctx = reaper.get_action_context()
	if not ctx or ctx == '' then
		return nil
	end
	local v = ctx:match(':f=([^%]]+)')
	if v then
		return tonumber(v)
	end
	return nil
end

local nr = get_osc_float_arg()
if not nr then
	reaper.ShowMessageBox('Companion: Keine Marker-Nummer empfangen.', 'Go to marker by ID', 0)
	return
end

local i = 0
while true do
	local retval, isrgn, pos, rgnend, name, markrgnindex = reaper.EnumProjectMarkers3(0, i)
	if retval == 0 then
		break
	end
	if not isrgn and markrgnindex == nr then
		reaper.SetEditCurPos(pos, true, true)
		return
	end
	i = i + 1
end

reaper.ShowMessageBox('Companion: Marker Nr. ' .. tostring(nr) .. ' nicht gefunden.', 'Go to marker by ID', 0)
