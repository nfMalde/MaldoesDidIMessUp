-- Did I messed up? -- Comm: addon messages between DIMU users in a group
--
-- Purpose: exactly one addon instance (the "speaker") posts in chat, even in a
-- 40 player raid where everybody runs the addon, and players can opt out of
-- being judged by other people's addons.
--
-- Protocol (tab separated, prefix DIMU):
--   HELLO <version> <prio> <optOut>   I am here. Sent on joining, as a delayed
--                                     reply to unknown peers, every 5 minutes.
--   BYE                               leaving (logout)
--   OPTOUT <0|1>                      opt-out changed
--   CLAIM <key> <prio>                I am about to post the answer for <key>.
--                                     Whoever has the best key wins, the rest
--                                     yield within the claim window.
-- The peer with the lowest (prio, name) is the speaker. prio is random per
-- session, so the role is not tied to the group leader.
local _, ns = ...

local Comm = {}
ns.Comm = Comm

local PREFIX = ns.PREFIX
local HELLO_THROTTLE = 5       -- seconds between two HELLOs of our own
local PERIODIC_HELLO = 300     -- seconds; safety net against lost messages
local CLAIM_WINDOW = 0.6       -- seconds to wait for a better claim

local peers = {}               -- normalized name -> { version, prio, optOut, seen }
local myPrio = math.random(1, 1000000)
local lastHello = 0
local replyPending = false
local claims = {}              -- key -> { fn }

function Comm.GroupChatType()
	if IsInRaid() then return "RAID" end
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInGroup() then return "PARTY" end
	return nil
end
ns.GroupChatType = Comm.GroupChatType

-- True inside dungeons/raids/encounters/PvP: addon chat is blocked there
function Comm.InLockdown()
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
		local ok, v = pcall(C_ChatInfo.InChatMessagingLockdown)
		if ok and v == true then return true end
	end
	if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive and Enum.AddOnRestrictionType then
		local ok, v = pcall(C_RestrictedActions.IsAddOnRestrictionActive, Enum.AddOnRestrictionType.Chat)
		if ok and v == true then return true end
	end
	return false
end

local function Send(msg)
	local chatType = Comm.GroupChatType()
	if not chatType or Comm.InLockdown() then return false end
	if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
	local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, chatType)
	if not ok then return false end
	local success = Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success or 0
	return result == success or result == 0 or result == true
end

local function MyName()
	return ns.NormalizeName(ns.playerName) or "?"
end

function Comm.SortKey(prio, name)
	return ("%010d|%s"):format(tonumber(prio) or 0, name or "")
end

local function MyKey()
	return Comm.SortKey(myPrio, MyName())
end

local function AddSelf()
	peers[MyName()] = { version = ns.VERSION, prio = myPrio, optOut = ns.db.optOut == true, seen = GetTime() }
end

function Comm.Hello(force)
	local now = GetTime()
	if not force and now - lastHello < HELLO_THROTTLE then return end
	lastHello = now
	AddSelf()
	Send(("HELLO\t%s\t%d\t%d"):format(ns.VERSION, myPrio, ns.db.optOut and 1 or 0))
end

-- Reply to newcomers a little later and only once per window, so that 40
-- people joining at once cause one reply per addon instead of 40.
local function ScheduleReply()
	if replyPending then return end
	replyPending = true
	ns.After(1 + math.random() * 2, function()
		replyPending = false
		lastHello = 0
		Comm.Hello(false)
	end)
end
Comm.ScheduleReply = ScheduleReply

function Comm.BroadcastOptOut()
	AddSelf()
	Send(("OPTOUT\t%d"):format(ns.db.optOut and 1 or 0))
end

-- Drop peers that left the group
function Comm.Prune()
	if not IsInGroup() then
		peers = {}
		AddSelf()
		return
	end
	local roster = ns.Roster.Snapshot()
	for name in pairs(peers) do
		if not roster.byName[name] and name ~= MyName() then peers[name] = nil end
	end
end

function Comm.Speaker()
	Comm.Prune()
	local best, bestKey
	for name, p in pairs(peers) do
		local key = Comm.SortKey(p.prio, name)
		if not bestKey or key < bestKey then best, bestKey = name, key end
	end
	return best
end

function Comm.IsSpeaker()
	if not IsInGroup() then return true end
	local speaker = Comm.Speaker()
	return speaker == nil or speaker == MyName()
end

function Comm.IsOptedOut(normalizedName)
	if not normalizedName then return false end
	if normalizedName == MyName() then return ns.db.optOut == true end
	local p = peers[normalizedName]
	return p ~= nil and p.optOut == true
end

function Comm.PeerCount()
	Comm.Prune()
	local n = 0
	for _ in pairs(peers) do n = n + 1 end
	return n
end

-- Display names of everyone in the group who runs the addon, plus group size
function Comm.PeerList()
	Comm.Prune()
	local roster = ns.Roster.Snapshot()
	local names = {}
	for name in pairs(peers) do
		local entry = roster.byName[name]
		names[#names + 1] = entry and entry.short or name
	end
	table.sort(names)
	local size = IsInGroup() and (GetNumGroupMembers() or #names) or 1
	if size < #names then size = #names end
	return names, #names, size
end

function Comm.Peers()
	return peers
end

-- Runs fn after the claim window unless a better placed instance claimed the
-- same key meanwhile. Outside a group or in lockdown fn runs at once.
function Comm.Claim(key, fn)
	if not IsInGroup() or Comm.InLockdown() then
		fn()
		return
	end
	claims[key] = { fn = fn }
	Send(("CLAIM\t%s\t%d"):format(key, myPrio))
	ns.After(CLAIM_WINDOW, function()
		local claim = claims[key]
		claims[key] = nil
		if claim then claim.fn() end
	end)
end

-- A peer we only know from an OPTOUT or CLAIM message has no priority yet; it
-- must not outrank anybody until its HELLO arrives.
local UNKNOWN_PRIO = 2000000000

local function LearnPeer(name, prio, version, optOut)
	local p = peers[name]
	if not p then
		peers[name] = { version = version or "?", prio = tonumber(prio) or UNKNOWN_PRIO, optOut = optOut == true, seen = GetTime() }
		ns.Fire("PEERS_CHANGED")
		return true
	end
	p.seen = GetTime()
	if prio then p.prio = tonumber(prio) or p.prio end
	if version then p.version = version end
	if optOut ~= nil then p.optOut = optOut end
	return false
end

ns.RegisterEvent("CHAT_MSG_ADDON", function(prefix, text, _, sender)
	prefix = ns.PlainString(prefix)
	text = ns.PlainString(text)
	sender = ns.PlainString(sender)
	if prefix ~= PREFIX or not text or not sender then return end
	local name = ns.NormalizeName(sender)
	if not name or name == MyName() then return end

	local cmd, a, b, c = strsplit("\t", text)
	if cmd == "HELLO" then
		local isNew = LearnPeer(name, b, a, c == "1")
		if isNew then ScheduleReply() end
	elseif cmd == "BYE" then
		peers[name] = nil
		ns.Fire("PEERS_CHANGED")
	elseif cmd == "OPTOUT" then
		LearnPeer(name, nil, nil, a == "1")
	elseif cmd == "CLAIM" then
		LearnPeer(name, b, nil, nil)
		local claim = a and claims[a]
		if claim and Comm.SortKey(b, name) < MyKey() then
			claims[a] = nil   -- the other instance answers
		end
	end
end)

ns.OnLogin(function()
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
	end
	AddSelf()
	ns.RegisterEvent("GROUP_JOINED", function() Comm.Hello(true) end)
	ns.RegisterEvent("GROUP_LEFT", function() peers = {} AddSelf() end)
	ns.RegisterEvent("GROUP_ROSTER_UPDATE", function() Comm.Prune() end)
	ns.RegisterEvent("PLAYER_LOGOUT", function() if IsInGroup() then Send("BYE") end end)
	if IsInGroup() then Comm.Hello(true) end
	if C_Timer and C_Timer.NewTicker then
		C_Timer.NewTicker(PERIODIC_HELLO, function()
			if IsInGroup() then Comm.Hello(false) end
		end)
	end
end)
