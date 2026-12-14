-- Did I messed up? -- Config: defaults, SavedVariables, settings panel
local ADDON_NAME, ns = ...

ns.defaults = {
	enabled = true,
	locale = "auto",            -- auto | enUS | deDE
	humor = "snarky",           -- serious | normal | snarky (the addon is meant to be cheeky)
	chatPrefix = "[DIMU]",      -- in front of every line posted to group chat or whispered; "" = none
	answerInGroup = true,       -- post answers to party/raid chat when allowed
	answerWhispers = true,      -- answer whispered questions by whisper (strangers get a joke)
	allowThirdParty = true,     -- answer "Did <Name> mess up?"
	announce = true,            -- announce in new groups
	announceWhen = "join",      -- join | full | ready: when the first announcement comes
	announceGrow = true,        -- again when the group reaches 5, 10, 20, 40
	announceCooldown = 20,
	cooldownGlobal = 10,        -- one answer per X seconds (any asker)
	cooldownRequester = 30,     -- per asker, all questions
	cooldownThirdParty = 120,   -- per asker, questions about other people
	cooldownTarget = 60,        -- per judged person
	replyWhenThrottled = true,  -- whisper other askers when a cooldown blocks their question
	optOut = false,             -- forbid other DIMU users to judge me in public
	keepFights = 10,
	minFightSeconds = 5,
	autoReportSelf = true,      -- show my own verdict locally when I died
	autoReportDeaths = false,   -- post a verdict to the group after deaths
	autoReportChance = 50,      -- percent
	wipeOffer = true,           -- after a wipe, ask the group whether they want to know who messed up
	wipeOfferCooldown = 300,    -- seconds between two offers
	runOffer = true,            -- after leaving an instance, offer the scoreboard of the run
	printSpells = false,        -- debug: print own spell casts
	meterReminder = true,       -- dialog when the built-in Damage Meter is off
	debug = false,
}

function ns.SetupDB()
	MaldoesDidIMessUpDB = MaldoesDidIMessUpDB or {}
	for k, v in pairs(ns.defaults) do
		if MaldoesDidIMessUpDB[k] == nil then MaldoesDidIMessUpDB[k] = v end
	end
	ns.db = MaldoesDidIMessUpDB

	MaldoesDidIMessUpCharDB = MaldoesDidIMessUpCharDB or {}
	MaldoesDidIMessUpCharDB.fights = MaldoesDidIMessUpCharDB.fights or {}
	MaldoesDidIMessUpCharDB.nextFightID = MaldoesDidIMessUpCharDB.nextFightID or 1
	ns.cdb = MaldoesDidIMessUpCharDB
	ns.lastFight = ns.cdb.fights[1]
end

---------------------------------------------------------------------------
-- Settings panel (modern Settings API). Wrapped in pcall so an API change
-- never breaks the addon; the slash commands cover every option as well.
---------------------------------------------------------------------------
local function BuildSettings()
	if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting) then
		return
	end
	local L = ns.L
	-- The Maldö front page (About.lua) is the addon's entry, the settings list
	-- its subcategory. Without the canvas API the list is the entry, as before.
	local main, category
	if ns.BuildAboutPanel and Settings.RegisterCanvasLayoutCategory and Settings.RegisterVerticalLayoutSubcategory then
		local ok, panel = pcall(ns.BuildAboutPanel, function() ns.OpenSettings() end)
		if ok and panel then
			main = Settings.RegisterCanvasLayoutCategory(panel, L.TITLE)
			category = Settings.RegisterVerticalLayoutSubcategory(main, L.S_PAGE)
		else
			ns.Debug("about page: " .. tostring(panel))
		end
	end
	if not category then
		category = Settings.RegisterVerticalLayoutCategory(L.TITLE)
		main = category
	end

	local function Register(key, varType, label)
		return Settings.RegisterAddOnSetting(category, "DIMU_" .. key, key, ns.db, varType, label, ns.defaults[key])
	end

	local function AddCheckbox(key, label, tooltip)
		local setting = Register(key, Settings.VarType.Boolean, label)
		Settings.CreateCheckbox(category, setting, tooltip)
		return setting
	end

	local function AddSlider(key, label, tooltip, minValue, maxValue, step)
		local setting = Register(key, Settings.VarType.Number, label)
		local options = Settings.CreateSliderOptions(minValue, maxValue, step)
		options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
		Settings.CreateSlider(category, setting, options, tooltip)
		return setting
	end

	local function AddDropdown(key, label, tooltip, values)
		local setting = Register(key, Settings.VarType.String, label)
		local function GetOptions()
			local container = Settings.CreateControlTextContainer()
			for _, v in ipairs(values) do container:Add(v[1], v[2]) end
			return container:GetData()
		end
		Settings.CreateDropdown(category, setting, GetOptions, tooltip)
		return setting
	end

	AddCheckbox("enabled", L.S_ENABLED, L.S_ENABLED_TT)
	AddCheckbox("answerInGroup", L.S_ANSWER_GROUP, L.S_ANSWER_GROUP_TT)
	AddCheckbox("answerWhispers", L.S_WHISPERS, L.S_WHISPERS_TT)
	AddCheckbox("allowThirdParty", L.S_THIRD, L.S_THIRD_TT)
	AddCheckbox("replyWhenThrottled", L.S_THROTTLE_NOTICE, L.S_THROTTLE_NOTICE_TT)
	AddCheckbox("announce", L.S_ANNOUNCE, L.S_ANNOUNCE_TT)
	AddDropdown("announceWhen", L.S_ANNOUNCE_WHEN, L.S_ANNOUNCE_WHEN_TT, {
		{ "join", L.ANNOUNCE_WHEN_JOIN }, { "full", L.ANNOUNCE_WHEN_FULL }, { "ready", L.ANNOUNCE_WHEN_READY },
	})
	AddCheckbox("announceGrow", L.S_ANNOUNCE_GROW, L.S_ANNOUNCE_GROW_TT)
	AddCheckbox("autoReportDeaths", L.S_AUTO, L.S_AUTO_TT)
	AddCheckbox("wipeOffer", L.S_WIPE_OFFER, L.S_WIPE_OFFER_TT)
	AddCheckbox("runOffer", L.S_RUN_OFFER, L.S_RUN_OFFER_TT)
	AddCheckbox("optOut", L.S_OPTOUT, L.S_OPTOUT_TT)
	AddCheckbox("meterReminder", L.S_METER_REMINDER, L.S_METER_REMINDER_TT)

	AddDropdown("humor", L.S_HUMOR, L.S_HUMOR_TT, {
		{ "serious", L.HUMOR_SERIOUS }, { "normal", L.HUMOR_NORMAL }, { "snarky", L.HUMOR_SNARKY },
	})
	AddDropdown("locale", L.S_LANG, L.S_LANG_TT, {
		{ "auto", L.LANG_AUTO }, { "enUS", "English" }, { "deDE", "Deutsch" },
	})
	AddDropdown("chatPrefix", L.S_PREFIX, L.S_PREFIX_TT, {
		{ "[DIMU]", "[DIMU]" }, { "[Maldö's DIMU]", "[Maldö's DIMU]" }, { "", L.PREFIX_NONE },
	})
	if Settings.SetOnValueChangedCallback then
		Settings.SetOnValueChangedCallback("DIMU_locale", function() ns.SetupLocale() end)
		Settings.SetOnValueChangedCallback("DIMU_optOut", function() if ns.Comm then ns.Comm.BroadcastOptOut() end end)
	end

	AddSlider("cooldownGlobal", L.S_CD_GLOBAL, L.S_CD_GLOBAL_TT, 0, 120, 5)
	AddSlider("cooldownRequester", L.S_CD_REQ, L.S_CD_REQ_TT, 0, 300, 5)
	AddSlider("cooldownThirdParty", L.S_CD_THIRD, L.S_CD_THIRD_TT, 0, 600, 10)
	AddSlider("cooldownTarget", L.S_CD_TARGET, L.S_CD_TARGET_TT, 0, 600, 10)
	AddSlider("announceCooldown", L.S_CD_ANNOUNCE, L.S_CD_ANNOUNCE_TT, 5, 120, 5)
	AddSlider("wipeOfferCooldown", L.S_CD_WIPE, L.S_CD_WIPE_TT, 60, 900, 30)
	AddSlider("keepFights", L.S_KEEP, L.S_KEEP_TT, 1, 30, 1)

	Settings.RegisterAddOnCategory(main)
	ns.settingsCategory = category
	ns.mainCategory = main
end

ns.OnLogin(function()
	local ok, err = pcall(BuildSettings)
	if not ok then ns.Debug("settings panel: " .. tostring(err)) end
end)

function ns.OpenSettings()
	if ns.settingsCategory and Settings and Settings.OpenToCategory then
		Settings.OpenToCategory(ns.settingsCategory:GetID())
		return true
	end
	return false
end
