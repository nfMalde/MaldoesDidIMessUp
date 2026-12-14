-- Did I messed up? -- Output: local chat frame or group chat
--
-- Group chat rules on Forever/Midnight:
--   * inside dungeons, raids, encounters and PvP matches addon chat is in
--     lockdown; SendChatMessage from addon code is blocked there
--   * SAY/YELL need a hardware event outdoors, PARTY/RAID/INSTANCE_CHAT do not
--   * messages are limited to 255 bytes
local _, ns = ...

local Output = {}
ns.Output = Output

local MAX_LEN = 240
local RECENT_SECONDS = 30
local recent = {}   -- text -> GetTime() when we sent it

function Output.RecentlySent(text)
	local t = text and recent[text]
	return t ~= nil and GetTime() - t < RECENT_SECONDS
end

-- "[DIMU] " in front of everything that leaves the addon towards other players,
-- so nobody mistakes a verdict for the owner's own words
function Output.Prefix()
	local prefix = ns.db and ns.db.chatPrefix
	if type(prefix) ~= "string" or prefix == "" then return "" end
	return prefix .. " "
end

-- Chunks of at most MAX_LEN bytes, each carrying the prefix
local function Split(text)
	local prefix = Output.Prefix()
	local limit = MAX_LEN - #prefix
	local chunks = {}
	while #text > limit do
		local cut = text:sub(1, limit):match("^.*()%s")
		if not cut or cut < limit * 0.5 then cut = limit end
		chunks[#chunks + 1] = prefix .. ns.Trim(text:sub(1, cut))
		text = ns.Trim(text:sub(cut + 1))
	end
	if #text > 0 then chunks[#chunks + 1] = prefix .. text end
	return chunks
end

function Output.Local(lines)
	if type(lines) == "string" then lines = { lines } end
	for _, line in ipairs(lines or {}) do ns.Print(line) end
end

-- requested: "SAY", "PARTY", "RAID", "INSTANCE_CHAT" or "GROUP"
-- Returns ok, reason ("lockdown" | "solo" | "error"), channelUsed
function Output.Group(lines, requested, hasHardwareEvent)
	if type(lines) == "string" then lines = { lines } end
	if ns.Comm.InLockdown() then return false, "lockdown" end

	local group = ns.Comm.GroupChatType()
	local channel
	if requested == "SAY" then
		channel = hasHardwareEvent and "SAY" or group
	else
		channel = group
	end
	if not channel then return false, "solo" end

	for _, line in ipairs(lines or {}) do
		for _, chunk in ipairs(Split(line)) do
			recent[chunk] = GetTime()
			local ok, err = pcall(SendChatMessage, chunk, channel)
			if not ok then
				ns.Debug("SendChatMessage failed: " .. tostring(err))
				return false, "error"
			end
		end
	end
	return true, nil, channel
end

-- A short note to one player (cooldown notices). Whispers need no hardware
-- event; target is the sender string exactly as the chat event delivered it.
function Output.Whisper(target, lines)
	if type(lines) == "string" then lines = { lines } end
	if not target or target == "" or ns.Comm.InLockdown() then return false end
	for _, line in ipairs(lines or {}) do
		for _, chunk in ipairs(Split(line)) do
			recent[chunk] = GetTime()
			local ok, err = pcall(SendChatMessage, chunk, "WHISPER", nil, target)
			if not ok then
				ns.Debug("whisper failed: " .. tostring(err))
				return false
			end
		end
	end
	return true
end

-- ctx = { chatType = "LOCAL" | "SAY" | "PARTY" | ..., isSelf = bool, hw = bool }
-- Falls back to local output for the asker's own questions.
function Output.Respond(ctx, lines)
	if type(lines) == "string" then lines = { lines } end
	if ctx.chatType == "LOCAL" then
		Output.Local(lines)
		return true
	end
	-- a whispered question gets a whispered answer, nobody else sees it
	if ctx.chatType == "WHISPER" then
		local sent = Output.Whisper(ctx.requester, lines)
		if not sent then ns.Debug("whisper answer not sent") end
		return sent
	end
	local ok, why = Output.Group(lines, ctx.chatType, ctx.hw)
	if ok then return true end
	if ctx.isSelf then
		if why == "lockdown" and not ctx.quiet then Output.Local(ns.L.LOCKDOWN_LOCAL) end
		Output.Local(lines)
		return true
	end
	ns.Debug("not answered (" .. tostring(why) .. ")")
	return false
end
