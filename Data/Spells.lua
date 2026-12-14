-- Did I messed up? -- Spell data: defensive abilities and healing consumables
--
-- WoW Forever uses Classic era spell ranks, so most abilities have several
-- spell IDs. The lists below are from Classic era data (Wowhead Classic spell
-- tooltips, classicdb) and need to be verified in game: /dimu spells prints
-- every spell you cast with its ID.
-- cd = cooldown in seconds (0 = none). key = internal name, display name is
-- looked up through C_Spell.GetSpellInfo at runtime.
--
-- tags say when an ability helps (Rules.lua weighs them against the death):
--   big     strong cooldown, fits almost any death
--   melee   against physical hits
--   many    against several attackers
--   cc      stops one attacker
--   slow    needs time: heals and self-sustain for a slow death
--   escape  gets out of the fight
--   kite    slows the enemy so you can walk away
--   magic   against spells: wards, interrupts, spell absorbs
--   threat  drops threat; only helps in a group, where somebody else takes over
-- soft = part of the normal rotation: casting it does not count as having
-- reacted, so it never excuses an unused cooldown.
-- lock = lockout group: an ability of the group used within lockSecs makes
-- the others unavailable (Forbearance for the paladin immunities).
-- reagent = item ID the ability needs in the bags (Flash Powder for Vanish).
--
-- Left out on purpose: traps and Wyvern Sting (out of combat only, so never
-- "ready" in a fight), Piercing Howl (the guides call it a trap: it extends the
-- leash), pet abilities like Voidwalker Sacrifice or Felhunter Spell Lock (the
-- cast log and IsSpellKnown only see the player's own spells).
--
-- WoW Forever is not plain Classic Era: Blizzard reworked talents and some
-- spells (Barkskin works in forms, Nature's Grasp is baseline). IsSpellKnown
-- filters talents and racials the character does not have.
local _, ns = ...

local FORBEARANCE = 60

ns.Defensives = {
	WARRIOR = {
		{ key = "ShieldWall",        ids = { 871 },                                       cd = 1800, tags = "big melee" },
		{ key = "LastStand",         ids = { 12975 },                                     cd = 600,  tags = "big" },
		{ key = "Retaliation",       ids = { 20230 },                                     cd = 1800, tags = "melee many" },
		{ key = "Disarm",            ids = { 676 },                                       cd = 60,   tags = "melee cc" },
		{ key = "IntimidatingShout", ids = { 5246 },                                      cd = 180,  tags = "many escape" },
		{ key = "ConcussionBlow",    ids = { 12809 },                                     cd = 45,   tags = "cc" },
		{ key = "ShieldBash",        ids = { 72, 1671, 1672 },                            cd = 12,   tags = "magic cc" },
		{ key = "Pummel",            ids = { 6552, 6554 },                                cd = 10,   tags = "magic cc" },
		{ key = "ShieldBlock",       ids = { 2565 },                                      cd = 5,    tags = "melee", soft = true },
		{ key = "ThunderClap",       ids = { 6343, 8198, 8204, 8205, 11580, 11581 },      cd = 4,    tags = "melee many", soft = true },
		{ key = "DemoralizingShout", ids = { 1160, 6190, 11554, 11555, 11556 },           cd = 0,    tags = "melee many", soft = true },
		{ key = "Hamstring",         ids = { 1715, 7372, 7373 },                          cd = 0,    tags = "kite", soft = true },
	},
	PALADIN = {
		{ key = "DivineShield",         ids = { 642, 1020 },                cd = 300,  tags = "big escape", lock = "forbearance", lockSecs = FORBEARANCE },
		{ key = "DivineProtection",     ids = { 498, 5573 },                cd = 300,  tags = "big",        lock = "forbearance", lockSecs = FORBEARANCE },
		{ key = "BlessingOfProtection", ids = { 1022, 5599, 10278 },        cd = 300,  tags = "melee",      lock = "forbearance", lockSecs = FORBEARANCE },
		{ key = "LayOnHands",           ids = { 633, 2800, 10310 },         cd = 3600, tags = "big slow" },
		{ key = "HammerOfJustice",      ids = { 853, 5588, 5589, 10308 },   cd = 60,   tags = "cc magic" },
		{ key = "Repentance",           ids = { 20066 },                    cd = 60,   tags = "cc" },
		{ key = "HolyLight",            ids = { 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 }, cd = 0, tags = "slow" },
		{ key = "FlashOfLight",         ids = { 19750, 19939, 19940, 19941, 19942, 19943 }, cd = 0, tags = "slow" },
	},
	HUNTER = {
		{ key = "FeignDeath",     ids = { 5384 },                cd = 30,  tags = "escape many threat" },
		{ key = "Deterrence",     ids = { 19263 },               cd = 300, tags = "big melee" },
		{ key = "ScatterShot",    ids = { 19503 },               cd = 30,  tags = "cc" },
		{ key = "Intimidation",   ids = { 19577 },               cd = 60,  tags = "cc magic" },
		{ key = "ConcussiveShot", ids = { 5116 },                cd = 12,  tags = "kite", soft = true },
		{ key = "WingClip",       ids = { 2974, 14267, 14268 },  cd = 0,   tags = "kite", soft = true },
		{ key = "Disengage",      ids = { 781, 14272, 14273 },   cd = 5,   tags = "threat", soft = true },
	},
	ROGUE = {
		{ key = "Evasion",      ids = { 5277 },                           cd = 300, tags = "big melee" },
		{ key = "Vanish",       ids = { 1856, 1857 },                     cd = 300, tags = "big escape many", reagent = 5140 },
		{ key = "Preparation",  ids = { 14185 },                          cd = 600, tags = "big" },
		{ key = "Blind",        ids = { 2094 },                           cd = 300, tags = "cc" },
		{ key = "Sprint",       ids = { 2983, 8696, 11305 },              cd = 300, tags = "escape kite" },
		{ key = "GhostlyStrike", ids = { 14278 },                         cd = 20,  tags = "melee", soft = true },
		{ key = "Gouge",        ids = { 1776, 1777, 8629, 11285, 11286 }, cd = 10,  tags = "cc", soft = true },
		{ key = "KidneyShot",   ids = { 408, 8643 },                      cd = 20,  tags = "cc", soft = true },
		{ key = "Kick",         ids = { 1766, 1767, 1768, 1769 },         cd = 10,  tags = "magic cc", soft = true },
		{ key = "Feint",        ids = { 1966, 6768, 8637, 11303, 25302 }, cd = 10,  tags = "threat", soft = true },
	},
	PRIEST = {
		{ key = "PowerWordShield", ids = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, cd = 15,  tags = "big" },
		{ key = "DesperatePrayer", ids = { 13908, 19236, 19238, 19240, 19241, 19242, 19243 },          cd = 600, tags = "big slow" },
		{ key = "EluneGrace",      ids = { 2651, 19289, 19291, 19292, 19293 },                          cd = 300, tags = "big melee" },
		{ key = "PsychicScream",   ids = { 8122, 8124, 10888, 10890 },                                 cd = 30,  tags = "many escape" },
		{ key = "InnerFocus",      ids = { 14751 },                                                    cd = 180, tags = "slow" },
		{ key = "Silence",         ids = { 15487 },                                                    cd = 45,  tags = "magic cc" },
		{ key = "Fade",            ids = { 586, 9578, 9579, 9592, 10941, 10942 },                      cd = 30,  tags = "threat" },
		{ key = "FlashHeal",       ids = { 2061, 9472, 9473, 9474, 10915, 10916, 10917 },              cd = 0,   tags = "slow" },
		{ key = "Renew",           ids = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 }, cd = 0, tags = "slow" },
	},
	MAGE = {
		{ key = "IceBlock",     ids = { 11958 },                                    cd = 300, tags = "big escape" },
		{ key = "IceBarrier",   ids = { 11426, 13031, 13032, 13033 },               cd = 30,  tags = "big" },
		{ key = "ColdSnap",     ids = { 12472 },                                    cd = 600, tags = "big" },
		{ key = "FrostNova",    ids = { 122, 865, 6131, 10230 },                    cd = 25,  tags = "melee many kite" },
		{ key = "Blink",        ids = { 1953 },                                     cd = 15,  tags = "escape kite" },
		{ key = "Counterspell", ids = { 2139 },                                     cd = 30,  tags = "magic cc" },
		{ key = "FireWard",     ids = { 543, 8457, 8458, 10223, 10225 },            cd = 30,  tags = "magic" },
		{ key = "FrostWard",    ids = { 6143, 8461, 8462, 10177, 28609 },           cd = 30,  tags = "magic" },
		{ key = "Polymorph",    ids = { 118, 12824, 12825, 12826, 28271, 28272 },   cd = 0,   tags = "cc" },
		{ key = "Evocation",    ids = { 12051 },                                    cd = 480, tags = "slow" },
		{ key = "ManaShield",   ids = { 1463, 8494, 8495, 10191, 10192, 10193 },    cd = 0,   tags = "slow" },
		{ key = "ConeOfCold",   ids = { 120, 8492, 10159, 10160, 10161 },           cd = 10,  tags = "kite", soft = true },
	},
	WARLOCK = {
		{ key = "DeathCoil",    ids = { 6789, 17925, 17926 },                     cd = 120, tags = "cc escape" },
		{ key = "HowlOfTerror", ids = { 5484, 17928 },                            cd = 40,  tags = "many escape" },
		{ key = "Fear",         ids = { 5782, 6213, 6215 },                       cd = 0,   tags = "cc" },
		{ key = "ShadowWard",   ids = { 6229, 11739, 11740, 28610 },              cd = 30,  tags = "magic" },
		{ key = "DrainLife",    ids = { 689, 699, 709, 7651, 11699, 11700 },      cd = 0,   tags = "slow", soft = true },
	},
	DRUID = {
		{ key = "Barkskin",             ids = { 22812 },                                                 cd = 60,  tags = "big melee" },
		{ key = "FrenziedRegeneration", ids = { 22842, 22895, 22896 },                                   cd = 180, tags = "big slow" },
		{ key = "NaturesSwiftness",     ids = { 17116 },                                                 cd = 180, tags = "big slow" },
		{ key = "Bash",                 ids = { 5211, 6798, 8983 },                                      cd = 60,  tags = "cc melee magic" },
		{ key = "BearForm",             ids = { 5487, 9634 },                                            cd = 0,   tags = "melee" },
		{ key = "NaturesGrasp",         ids = { 16689, 16810, 16811, 16812, 16813, 17329 },              cd = 60,  tags = "melee kite" },
		{ key = "EntanglingRoots",      ids = { 339, 1062, 5195, 5196, 9852, 9853 },                     cd = 0,   tags = "cc kite" },
		{ key = "Dash",                 ids = { 1850, 9821 },                                            cd = 300, tags = "escape kite" },
		{ key = "Swiftmend",            ids = { 18562 },                                                 cd = 15,  tags = "slow" },
		{ key = "Regrowth",             ids = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 },  cd = 0,   tags = "slow" },
		{ key = "HealingTouch",         ids = { 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 }, cd = 0, tags = "slow" },
	},
	SHAMAN = {
		{ key = "NaturesSwiftness",  ids = { 16188 },                                                    cd = 180, tags = "big slow" },
		{ key = "StoneclawTotem",    ids = { 5730, 6390, 6391, 6392, 10427, 10428 },                     cd = 30,  tags = "melee many" },
		{ key = "EarthbindTotem",    ids = { 2484 },                                                     cd = 15,  tags = "kite many" },
		{ key = "GroundingTotem",    ids = { 8177 },                                                     cd = 15,  tags = "magic" },
		{ key = "GhostWolf",         ids = { 2645 },                                                     cd = 0,   tags = "escape" },
		{ key = "LesserHealingWave", ids = { 8004, 8008, 8010, 10466, 10467, 10468 },                    cd = 0,   tags = "slow" },
		{ key = "HealingWave",       ids = { 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 },  cd = 0,   tags = "slow" },
		{ key = "EarthShock",        ids = { 8042, 8044, 8045, 8046, 10412, 10413, 10414 },              cd = 6,   tags = "magic cc", soft = true },
		{ key = "FrostShock",        ids = { 8056, 8058, 10472, 10473 },                                 cd = 6,   tags = "kite", soft = true },
	},
}

-- Racials: added to every class; IsSpellKnown keeps only the character's own
ns.RacialDefensives = {
	{ key = "Stoneform",         ids = { 20594 }, cd = 180, tags = "melee" },       -- Dwarf
	{ key = "WarStomp",          ids = { 20549 }, cd = 120, tags = "many cc" },     -- Tauren
	{ key = "EscapeArtist",      ids = { 20589 }, cd = 60,  tags = "kite" },        -- Gnome
	{ key = "WillOfTheForsaken", ids = { 7744 },  cd = 120, tags = "escape" },      -- Undead
}

for _, list in pairs(ns.Defensives) do
	for _, racial in ipairs(ns.RacialDefensives) do
		local copy = {}
		for k, v in pairs(racial) do copy[k] = v end
		copy.racial = true
		list[#list + 1] = copy
	end
end

-- "big melee" -> { big = true, melee = true }
for _, list in pairs(ns.Defensives) do
	for _, def in ipairs(list) do
		local set = {}
		for tag in (def.tags or ""):gmatch("%a+") do set[tag] = true end
		def.tagSet = set
	end
end

-- Spell IDs triggered by using healing and survival consumables
ns.Consumables = {
	-- healing potions, Limited Invulnerability, Greater Stoneshield, Whipper Root, Night Dragon's Breath
	potions      = { 439, 440, 441, 2024, 4042, 17534, 3169, 17540, 15700, 15701 },
	bandages     = { 746, 1159, 3267, 3268, 7926, 7927, 10838, 10839, 18608, 18610 },
	healthstones = { 6262, 6263, 5720, 5723, 11732, 23468, 23469, 23470, 23471, 23472, 23473, 23474, 23475, 23476, 23477 },
}

-- Reverse lookups --------------------------------------------------------
local defensiveByID = {}
for class, list in pairs(ns.Defensives) do
	defensiveByID[class] = {}
	for _, def in ipairs(list) do
		for _, id in ipairs(def.ids) do
			defensiveByID[class][id] = def
		end
	end
end

local consumableIDs = {}
for _, list in pairs(ns.Consumables) do
	for _, id in ipairs(list) do consumableIDs[id] = true end
end

function ns.DefensiveFor(class, spellID)
	local map = class and defensiveByID[class]
	return map and spellID and map[spellID] or nil
end

function ns.DefensiveByKey(class, key)
	for _, def in ipairs((class and ns.Defensives[class]) or {}) do
		if def.key == key then return def end
	end
	return nil
end

function ns.IsConsumable(spellID)
	return spellID ~= nil and consumableIDs[spellID] == true
end

-- Display name of a defensive: highest rank's name via the spell API
function ns.DefensiveName(def)
	for i = #def.ids, 1, -1 do
		local name = ns.SpellName(def.ids[i])
		if name then return name end
	end
	return def.key
end

-- Does the local player know any rank of this ability? Returns nil when the
-- client offers no way to tell.
function ns.DefensiveKnown(def)
	local checker
	if type(IsSpellKnown) == "function" then
		checker = IsSpellKnown
	elseif type(IsPlayerSpell) == "function" then
		checker = IsPlayerSpell
	end
	if not checker then return nil end
	for _, id in ipairs(def.ids) do
		local ok, known = pcall(checker, id)
		if ok and known == true then return true end
	end
	return false
end

-- Is the reagent in the bags? nil when the client cannot tell.
function ns.HasReagent(itemID)
	local count
	if C_Item and C_Item.GetItemCount then
		local ok, n = pcall(C_Item.GetItemCount, itemID)
		if ok then count = ns.PlainNumber(n) end
	elseif type(GetItemCount) == "function" then
		local ok, n = pcall(GetItemCount, itemID)
		if ok then count = ns.PlainNumber(n) end
	end
	if count == nil then return nil end
	return count > 0
end
