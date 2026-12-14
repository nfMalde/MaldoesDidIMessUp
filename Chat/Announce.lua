-- Did I messed up? -- Announce: tells a new group that the addon is active
--
-- Once per group, at the moment db.announceWhen names:
--   join  - a few seconds after joining (the speaker election has settled)
--   full  - once the group has five members (a full party; raids count too)
--   ready - at the first ready check
-- and, with db.announceGrow, again when the group reaches 5, 10, 20 or 40.
-- Only the speaker posts, through a claim, and an announcement seen from
-- another player's addon counts as done. Respects the announce cooldown; an
-- announcement blocked by the chat lockdown is posted once the lock lifts.
local _, ns = ...

local Announce = {}
ns.Announce = Announce

local THRESHOLDS = { 5, 10, 20, 40 }
local FULL = 5                       -- a full party
local MARKER = "Did I messed up?"   -- part of every announcement in every language
local state = { first = false, pending = false, sizes = {} }

local function Reset()
	state = { first = false, pending = false, sizes = {} }
end

function Announce.Mode()
	local m = ns.db.announceWhen
	if m == "full" or m == "ready" then return m end
	return "join"
end

local function MarkSizes()
	local size = GetNumGroupMembers() or 0
	for _, th in ipairs(THRESHOLDS) do
		if size >= th then state.sizes[th] = true end
	end
end

function Announce.Text()
	local _, count, size = ns.Comm.PeerList()
	return ns.Text("ANNOUNCE", { name = ns.playerShort, count = count, size = size })
end

function Announce.Try(reason)
	if not ns.db.enabled or not ns.db.announce or ns.InPvP() then return false end
	if not IsInGroup() then return false end
	if ns.Comm.InLockdown() then
		state.owed = reason          -- posted once the lock lifts
		return false
	end
	if not ns.Comm.IsSpeaker() then return false end
	if not ns.Cooldowns.Check("announce", "", ns.db.announceCooldown) then return false end
	ns.Comm.Claim("announce:" .. tostring(reason), function()
		if not IsInGroup() or ns.Comm.InLockdown() then return end
		if not ns.Cooldowns.Check("announce", "", ns.db.announceCooldown) then return end
		if ns.Output.Group(Announce.Text(), "GROUP", false) then
			ns.Cooldowns.Stamp("announce", "")
			state.first = true
			state.owed = nil
		end
	end)
	return true
end

-- "/dimu up": the owner posts the announcement by hand. A slash command is a
-- hardware event, so this works regardless of the speaker role and the
-- cooldown; the automatic announcement then stays quiet.
function Announce.Post()
	local L = ns.L
	local text = Announce.Text()
	local ok, why, channel = ns.Output.Group(text, "GROUP", true)
	if ok then
		ns.Cooldowns.Stamp("announce", "")
		state.first = true
		state.owed = nil
		MarkSizes()
		ns.Print(ns.Fmt(L.POSTED, { channel = channel }))
	else
		ns.Print(ns.Fmt(L.NOT_POSTED, { why = why }))
		ns.Output.Local(text)
	end
	return ok
end

local function FirstAnnounce()
	if state.first or state.pending then return end
	state.pending = true
	ns.After(4, function()
		state.pending = false
		if not IsInGroup() or state.first then return end
		Announce.Try("first")
		MarkSizes()
	end)
end

-- An announcement from another player's addon: ours is not needed any more
local function OnGroupChat(text, sender)
	text = ns.PlainString(text)
	sender = ns.PlainString(sender)
	if not text or not sender then return end
	if ns.NormalizeName(sender) == ns.NormalizeName(ns.playerName) then return end
	if not text:find(MARKER, 1, true) then return end
	if not (text:find("active", 1, true) or text:find("aktiv", 1, true)) then return end
	state.first = true
	state.owed = nil
	MarkSizes()
	ns.Cooldowns.Stamp("announce", "")
	ns.Comm.ScheduleReply()
end

-- Has the moment for the first announcement come?
local function FirstDue()
	local mode = Announce.Mode()
	if mode == "join" then return true end
	if mode == "full" then return (GetNumGroupMembers() or 0) >= FULL end
	return false                 -- ready: only the ready check starts it
end

ns.OnLogin(function()
	ns.RegisterEvent("GROUP_JOINED", function()
		Reset()
		if FirstDue() then FirstAnnounce() end
	end)
	ns.RegisterEvent("GROUP_LEFT", Reset)
	ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
		if not IsInGroup() then Reset() return end
		if not state.first then
			if FirstDue() then FirstAnnounce() end
			return
		end
		if not ns.db.announceGrow then return end
		local size = GetNumGroupMembers() or 0
		for _, th in ipairs(THRESHOLDS) do
			if size >= th and not state.sizes[th] then
				state.sizes[th] = true
				Announce.Try("size" .. th)
				break
			end
		end
	end)
	ns.RegisterEvent("READY_CHECK", function()
		if state.first or not IsInGroup() or Announce.Mode() ~= "ready" then return end
		Announce.Try("ready")
		MarkSizes()
	end)
	-- The chat lock lifted (left the instance, encounter over): post what is owed
	ns.RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
		if not state.owed then return end
		ns.After(2, function()
			local reason = state.owed
			if not reason or not IsInGroup() or ns.Comm.InLockdown() then return end
			state.owed = nil
			if state.first and reason == "first" then return end
			Announce.Try(reason)
		end)
	end)
	for _, event in ipairs({ "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" }) do
		ns.RegisterEvent(event, OnGroupChat)
	end
	if IsInGroup() then
		-- logged in while grouped: count as announced, do not spam after a reload
		state.first = true
		MarkSizes()
	end
end)
