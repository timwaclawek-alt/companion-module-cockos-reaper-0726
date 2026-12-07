-- companion_goto_marker_by_id.lua
--
-- Springt zu einem Marker anhand der angezeigten Marker-NUMMER (z.B. 41) – aber stabil:
-- Einmalig pro Projekt wird eine Zuordnung Nummer -> GUID gespeichert (Snapshot).
-- Danach wird die Nummer ueber diese Zuordnung aufgeloest, sodass neu eingefuegte
-- Marker die Nummerierung nicht mehr verschieben.
--
-- OSC: "/companion/goto_marker_id" mit FLOAT-Argument (die Marker-Nummer).
--      Ohne OSC-Argument (manueller Lauf aus den Actions) wird der Snapshot neu erstellt.
--
-- Ablage der Zuordnung: <Projektdatei>.companion-markers.txt (neben der .rpp)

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

local function project_path()
	local _, _, projfn = reaper.EnumProjects(-1, '')
	return projfn
end

local function map_file_path()
	local projfn = project_path()
	if projfn and projfn ~= '' then
		return projfn .. '.companion-markers.txt'
	end
	-- Fallback: Resource-Pfad
	local _, resource = reaper.get_action_context()
	local rpath = reaper.GetResourcePath()
	return rpath .. '/companion-markers.txt'
end

local function read_map()
	local path = map_file_path()
	local f = io.open(path, 'r')
	if not f then
		return nil
	end
	local map = {}
	for line in f:lines() do
		local nr, guid = line:match('^(%d+)%s+(.+)$')
		if nr and guid then
			map[tonumber(nr)] = guid
		end
	end
	f:close()
	return map
end

local function write_map(map)
	local path = map_file_path()
	local f = io.open(path, 'w')
	if not f then
		return false
	end
	local nrs = {}
	for nr in pairs(map) do
		table.insert(nrs, nr)
	end
	table.sort(nrs)
	for _, nr in ipairs(nrs) do
		f:write(string.format('%d\t%s\n', nr, map[nr]))
	end
	f:close()
	return true
end

local function build_snapshot()
	local map = {}
	local i = 0
	while true do
		local retval, isrgn, pos, rgnend, name, markrgnindex = reaper.EnumProjectMarkers3(0, i)
		if retval == 0 then
			break
		end
		if not isrgn then
			local guid = reaper.GetSetProjectInfo_String(0, 'MARKER_GUID:' .. i, '', false)
			if guid ~= '' then
				map[markrgnindex] = guid
			end
		end
		i = i + 1
	end
	if write_map(map) then
		reaper.ShowMessageBox('Marker-Snapshot erstellt: ' .. #map .. ' Marker -> ' .. map_file_path(), 'Companion Marker-ID', 0)
	else
		reaper.ShowMessageBox('Fehler: Snapshot-Datei nicht beschreibbar: ' .. map_file_path(), 'Companion Marker-ID', 0)
	end
end

local function jump_to_guid(target)
	target = target:gsub('^%s+', ''):gsub('%s+$', ''):lower():gsub('^%{', ''):gsub('%}$', '')
	local i = 0
	while true do
		local retval, isrgn, pos = reaper.EnumProjectMarkers3(0, i)
		if retval == 0 then
			break
		end
		if not isrgn then
			local guid = reaper.GetSetProjectInfo_String(0, 'MARKER_GUID:' .. i, '', false)
			local g = guid:gsub('^%s+', ''):gsub('%s+$', ''):lower():gsub('^%{', ''):gsub('%}$', '')
			if g == target then
				reaper.SetEditCurPos(pos, true, true)
				return true
			end
		end
		i = i + 1
	end
	return false
end

local function jump_to_number_live(nr)
	local i = 0
	while true do
		local retval, isrgn, pos, rgnend, name, markrgnindex = reaper.EnumProjectMarkers3(0, i)
		if retval == 0 then
			break
		end
		if not isrgn and markrgnindex == nr then
			reaper.SetEditCurPos(pos, true, true)
			return true
		end
		i = i + 1
	end
	return false
end

-- Neue Marker (z.B. live erstellte) in die Zuordnung aufnehmen, ohne bestehende
-- Eintraege zu ueberschreiben. So bleiben alte Nummern stabil, neue Nummern werden
-- an ihre GUID gebunden.
local function merge_new_markers(map)
	local changed = false
	local i = 0
	while true do
		local retval, isrgn, pos, rgnend, name, markrgnindex = reaper.EnumProjectMarkers3(0, i)
		if retval == 0 then
			break
		end
		if not isrgn then
			local guid = reaper.GetSetProjectInfo_String(0, 'MARKER_GUID:' .. i, '', false)
			if guid ~= '' and map[markrgnindex] == nil then
				map[markrgnindex] = guid
				changed = true
			end
		end
		i = i + 1
	end
	if changed then
		write_map(map)
	end
	return map
end

local arg = get_osc_float_arg()

if arg == nil then
	-- manueller Lauf ohne OSC-Argument: Snapshot neu erstellen
	build_snapshot()
	return
end

local map = read_map() or {}
map = merge_new_markers(map)
if map[arg] then
	if jump_to_guid(map[arg]) then
		return
	end
	-- GUID nicht mehr vorhanden (Marker geloescht): Snapshot aktualisieren
	build_snapshot()
end

-- Fallback: live ueber die angezeigte Nummer
if jump_to_number_live(arg) then
	return
end

reaper.ShowMessageBox('Companion: Marker Nr. ' .. tostring(arg) .. ' nicht gefunden.', 'Go to marker by ID', 0)
