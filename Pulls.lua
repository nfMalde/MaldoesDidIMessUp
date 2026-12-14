-- Maldö's Did I messed up? -- Pulls: who pulled, who brought adds, who tanked
--
-- Without a combat log the addon watches two things the game still shows:
--   * UNIT_FLAGS + UnitAffectingCombat on group members: who entered combat first
--   * UNIT_THREAT_LIST_UPDATE on mobs (nameplate/target/boss tokens) and
--     UnitThreatSituation(member, mob): who held a mob's aggro when it was
--     first engaged. A mob engaged ADD_DELAY seconds after the pull is an add.
-- Member tokens are never identity restricted, and ally-vs-mob threat queries
-- are documented as not secret. Every value is guarded anyway.
local _, ns = ...

local Pulls = {}
ns.Pulls = Pulls

local ADD_DELAY = 8       -- seconds after the pull before a newly engaged mob counts as an add
local ENTRY_GAP = 0.5     -- seconds the first member must be alone in combat to count as puller

local episode = nil       -- the fight being watched, see Begin()
local lastEpisode = nil   -- the last finished one, until the collector takes it
local inCombat = {}       -- guid -> bool, as last seen

local function MemberUnits()
	local units = {}
	if IsInRaid() then
		for i = 1, (GetNumGroupMembers() or 0) do units[#units + 1] = "raid" .. i end
	else
		units[1] = "player"
		for i = 1, 4 do units[#units + 1] = "party" .. i end
	end
	return units
end

local function IsMemberToken(unit)
	return unit == "player" or unit:match("^party%d$") ~= nil or unit:match("^raid%d+$") ~= nil
end

local function IsMobToken(unit)
	return unit:match("^nameplate%d+$") ~= nil or unit == "target" or unit == "focus" or unit:match("^boss%d$") ~= nil
end

local function Begin(now)
	if episode then return episode end
	episode = {
		start = now,
		entries = {},       -- guid -> time of entering combat
		order = {},         -- guids in order of entering combat
		engagements = {},   -- { t, guid, status, token } per mob, first aggro holder
		tanking = {},       -- guid -> number of threat updates with "tanking" status
		engaged = {},       -- mob token -> true while that token is in the fight
	}
	return episode
end

local function AnyMemberInCombat()
	for _, unit in ipairs(MemberUnits()) do
		if ns.PlainBool(UnitExists(unit), false) and ns.PlainBool(UnitAffectingCombat(unit), false) then
			return true
		end
	end
	return false
end

local function Finish()
	if not episode then return end
	lastEpisode = episode
	episode = nil
end

-- Combat entry and exit per member
local function OnFlags(unit)
	unit = ns.PlainString(unit)
	if not unit or not IsMemberToken(unit) then return end
	if not ns.PlainBool(UnitExists(unit), false) then return end
	local guid = ns.PlainString(UnitGUID(unit))
	if not guid then return end
	local now = ns.PlainBool(UnitAffectingCombat(unit), false)
	local was = inCombat[guid] or false
	inCombat[guid] = now
	if now and not was then
		local ep = Begin(GetTime())
		if not ep.entries[guid] then
			ep.entries[guid] = GetTime()
			ep.order[#ep.order + 1] = guid
		end
	elseif was and not now and episode and not AnyMemberInCombat() then
		Finish()
	end
end

-- A mob's threat list changed: which member holds it?
local function OnThreatList(mob)
	mob = ns.PlainString(mob)
	if not mob or not IsMobToken(mob) then return end
	local ep = episode or Begin(GetTime())
	local best, bestStatus
	for _, unit in ipairs(MemberUnits()) do
		if ns.PlainBool(UnitExists(unit), false) then
			local ok, status = pcall(UnitThreatSituation, unit, mob)
			status = ok and ns.PlainNumber(status) or nil
			if status and status >= 1 then
				local guid = ns.PlainString(UnitGUID(unit))
				if guid then
					if status == 3 then ep.tanking[guid] = (ep.tanking[guid] or 0) + 1 end
					if not bestStatus or status > bestStatus then best, bestStatus = guid, status end
				end
			end
		end
	end
	if best and not ep.engaged[mob] then
		ep.engaged[mob] = true
		ep.engagements[#ep.engagements + 1] = { t = GetTime(), guid = best, status = bestStatus, token = mob }
	end
end

local function OnNameplateRemoved(unit)
	unit = ns.PlainString(unit)
	if episode and unit then episode.engaged[unit] = nil end
end

ns.RegisterEvent("UNIT_FLAGS", OnFlags)
ns.RegisterEvent("UNIT_THREAT_LIST_UPDATE", OnThreatList)
ns.RegisterEvent("NAME_PLATE_UNIT_REMOVED", OnNameplateRemoved)
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() OnFlags("player") end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() OnFlags("player") end)

-- The summary for the fight that just ended: puller, how we know, adds per
-- member, tanking scores. Takes the running or the last finished episode.
function Pulls.Take()
	local ep = episode or lastEpisode
	episode, lastEpisode = nil, nil
	if not ep then return nil end
	local result = { start = ep.start, tanking = ep.tanking, adds = {}, addCount = 0 }
	local first = ep.engagements[1]
	if first then
		result.puller, result.how, result.pullTime = first.guid, "threat", first.t
	elseif ep.order[1] then
		-- entering combat first only counts when the member was clearly alone
		local second = ep.order[2]
		if not second or ep.entries[second] - ep.entries[ep.order[1]] >= ENTRY_GAP then
			result.puller, result.how, result.pullTime = ep.order[1], "combat", ep.entries[ep.order[1]]
		end
	end
	local base = result.pullTime or ep.start
	for i = (first and 2 or 1), #ep.engagements do
		local e = ep.engagements[i]
		if e.t - base >= ADD_DELAY then
			result.adds[e.guid] = (result.adds[e.guid] or 0) + 1
			result.addCount = result.addCount + 1
		end
	end
	return result
end

function Pulls.Reset()
	episode, lastEpisode = nil, nil
	inCombat = {}
end
