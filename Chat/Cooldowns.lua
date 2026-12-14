-- Did I messed up? -- Cooldowns: simple timestamp registry
--
-- kinds: "global" (any answer), "req" (per asker), "third" (per asker,
-- questions about other people), "target" (per judged person), "announce"
local _, ns = ...

local Cooldowns = {}
ns.Cooldowns = Cooldowns

local stamps = {}

local function Key(kind, key)
	return kind .. ":" .. (key or "")
end

-- Returns ok, remainingSeconds
function Cooldowns.Check(kind, key, seconds)
	seconds = tonumber(seconds) or 0
	if seconds <= 0 then return true, 0 end
	local last = stamps[Key(kind, key)]
	if not last then return true, 0 end
	local elapsed = GetTime() - last
	if elapsed < seconds then
		return false, math.ceil(seconds - elapsed)
	end
	return true, 0
end

function Cooldowns.Stamp(kind, key)
	stamps[Key(kind, key)] = GetTime()
end

function Cooldowns.Reset()
	stamps = {}
end
