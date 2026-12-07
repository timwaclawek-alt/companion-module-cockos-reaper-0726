-- companion_marker_watch.lua
--
-- Optionaler Hintergrund-Watcher: ueberwacht das Projekt im Sekundentakt und traegt
-- neu erstellte Marker automatisch in die Zuordnung Nummer -> GUID ein
-- (<Projekt>.companion-markers.txt), ohne bestehende Eintraege zu veraendern.
--
-- Start: Actions -> "Companion: Marker-ID watcher" ausfuehren (laeuft per reaper.defer
-- endlos). Beenden: Action "Companion: Marker-ID watcher stoppen" oder REAPER neu starten.
-- Alternativ laesst sich das Script auch ueber "Run on startup" automatisch starten.

local SECTION = 'companion_marker_watch'

local function map_file_path()
	local _, _, projfn = reaper.EnumProjects(-1, '')
	if projfn and projfn ~= '' then
		return projfn .. '.companion-markers.txt'
	end
	return reaper.GetResourcePath() .. '/companion-markers.txt'
end

local function read_map()
	local f = io.open(map_file_path(), 'r')
	if not f then
		return {}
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
	local f = io.open(map_file_path(), 'w')
	if not f then
		return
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
end

local function merge_new_markers()
	local map = read_map()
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
end

local function loop()
	if reaper.GetExtState(SECTION, 'stop') == '1' then
		reaper.DeleteExtState(SECTION, 'stop', true)
		return
	end
	merge_new_markers()
	reaper.defer(loop)
end

reaper.SetExtState(SECTION, 'stop', '', true)
reaper.ShowConsoleMsg('companion_marker_watch gestartet\n')
loop()
