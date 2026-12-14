-- Did I messed up? -- Roster: group snapshot with stable numbering
--
-- Numbering used for "Did #n mess up?":
--   party: #1 = you, #2..#5 = party1..party4
--   raid:  #n = raid member n (raid frames order)
local _, ns = ...

local Roster = {}
ns.Roster = Roster

local function UnitEntry(unit, index)
	if not ns.PlainBool(UnitExists(unit), false) then return nil end
	local guid = ns.PlainString(UnitGUID(unit))
	local full, short = ns.UnitFullName(unit)
	if not guid or not full then return nil end
	local _, classFile = UnitClass(unit)
	classFile = ns.PlainString(classFile)
	local role = "NONE"
	if type(UnitGroupRolesAssigned) == "function" then
		local ok, r = pcall(UnitGroupRolesAssigned, unit)
		if ok then role = ns.PlainString(r) or "NONE" end
	end
	return {
		unit = unit,
		guid = guid,
		name = full,
		short = short,
		class = classFile or "UNKNOWN",
		role = role,
		index = index,
		isPlayer = (guid == ns.playerGUID),
	}
end

function Roster.Snapshot()
	local list = {}
	if IsInRaid() then
		local n = GetNumGroupMembers() or 0
		for i = 1, n do
			local e = UnitEntry("raid" .. i, i)
			if e then list[#list + 1] = e end
		end
	else
		local me = UnitEntry("player", 1)
		if me then list[1] = me end
		for i = 1, 4 do
			local p = UnitEntry("party" .. i, i + 1)
			if p then list[#list + 1] = p end
		end
	end

	local byGUID, byName = {}, {}
	for _, e in ipairs(list) do
		byGUID[e.guid] = e
		local full = ns.NormalizeName(e.name)
		if full then byName[full] = e end
		local short = ns.NormalizeName(e.short)
		if short and not byName[short] then byName[short] = e end
	end
	return { list = list, byGUID = byGUID, byName = byName, size = #list }
end

-- Finds a roster entry by "#n", full name, first name or unique prefix.
function Roster.Find(roster, query)
	if not roster or not query then return nil end
	local q = ns.Trim(query)
	local idx = q:match("^#(%d+)$")
	if idx then
		return roster.list[tonumber(idx)]
	end
	q = ns.NormalizeName(q)
	if not q then return nil end
	if roster.byName[q] then return roster.byName[q] end
	local hit
	for _, e in ipairs(roster.list) do
		local full = ns.NormalizeName(e.name) or ""
		local short = ns.NormalizeName(e.short) or ""
		if full:sub(1, #q) == q or short:sub(1, #q) == q then
			if hit and hit ~= e then return nil end -- ambiguous
			hit = e
		end
	end
	return hit
end
