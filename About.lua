-- Did I messed up? -- About: the front page of the settings, like the other Maldö addons
--
-- Icon, title and a short how-to, a button to the settings, and Maldö's links.
-- The game cannot open a browser, so a click on a link shows it in a box to copy.
-- Config.lua registers this page as the addon's category, with the settings
-- list as its subcategory.
local _, ns = ...

-- Maldö's links, the same as in the Inc Caller and Scribe
ns.Links = {
	{ id = "paypal", name = "PayPal", donate = true, url = "https://www.paypal.com/donate/?hosted_button_id=SVZHLRTQ6H4VL" },
	{ id = "discord", name = "Discord", url = "https://discord.gg/GbvU9sns5z" },
	{ id = "twitch", name = "Twitch", url = "https://www.twitch.tv/maldoe" },
	{ id = "youtube", name = "YouTube", url = "https://www.youtube.com/@dermaldoe" },
}

local LEFT = 16

local function Hex(hex)
	return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- The link in a box to copy, in a small window of our own. Not Blizzard's
-- StaticPopup: addon code there taints the popup system, and the game then
-- blocks its own UI (the game menu on Escape) with "blocked from an action".
local linkDialog

local function Edge(frame, point1, point2, horizontal)
	local t = frame:CreateTexture(nil, "BORDER")
	t:SetColorTexture(Hex(ns.colors.amber))
	t:SetPoint(point1)
	t:SetPoint(point2)
	if horizontal then t:SetHeight(1) else t:SetWidth(1) end
end

local function LinkDialog()
	if linkDialog then return linkDialog end
	local C = ns.colors
	local dialog = CreateFrame("Frame", "MaldoesDidIMessUpLinkDialog", UIParent)
	dialog:SetSize(380, 96)
	dialog:SetPoint("CENTER", 0, 120)
	dialog:SetFrameStrata("FULLSCREEN_DIALOG")
	dialog:EnableMouse(true)
	dialog:Hide()

	local bg = dialog:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	local r, g, b = Hex(C.espresso)
	bg:SetColorTexture(r, g, b, 0.97)
	Edge(dialog, "TOPLEFT", "TOPRIGHT", true)
	Edge(dialog, "BOTTOMLEFT", "BOTTOMRIGHT", true)
	Edge(dialog, "TOPLEFT", "BOTTOMLEFT", false)
	Edge(dialog, "TOPRIGHT", "BOTTOMRIGHT", false)

	dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	dialog.title:SetPoint("TOPLEFT", 12, -10)
	dialog.title:SetTextColor(Hex(C.amberText))

	dialog.hint = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	dialog.hint:SetPoint("BOTTOMLEFT", 12, 10)
	dialog.hint:SetPoint("BOTTOMRIGHT", -12, 10)
	dialog.hint:SetJustifyH("LEFT")
	dialog.hint:SetTextColor(Hex(C.textDim))

	local close = CreateFrame("Button", nil, dialog, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() dialog:Hide() end)

	local box = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
	box:SetAutoFocus(false)
	box:SetSize(350, 20)
	box:SetPoint("TOPLEFT", 18, -34)
	box:SetScript("OnEscapePressed", function() dialog:Hide() end)
	box:SetScript("OnEnterPressed", function() dialog:Hide() end)
	box:SetScript("OnTextChanged", function(self, userInput)
		-- the link is only there to be copied: undo anything typed into it
		if userInput and dialog.url then
			self:SetText(dialog.url)
			self:HighlightText()
		end
	end)
	box:SetScript("OnKeyDown", function(_, key)
		if key == "C" and IsControlKeyDown and IsControlKeyDown() then
			ns.After(0.2, function() dialog:Hide() end)
		end
	end)
	dialog.box = box
	linkDialog = dialog
	return dialog
end

function ns.ShowLink(link)
	local dialog = LinkDialog()
	dialog.url = link.url
	dialog.title:SetText(link.name)
	dialog.hint:SetText(ns.L.LINK_COPY_HINT)
	dialog.box:SetText(link.url)
	dialog:Show()
	dialog.box:SetFocus()
	dialog.box:HighlightText()
end

local function LinkLabel(link)
	local L = ns.L
	if link.donate then return L.LINK_DONATE .. " (" .. link.name .. ")" end
	return link.name
end

local function LinkTooltip(link)
	local L = ns.L
	return (link.donate and L.LINK_DONATE_TIP or L.LINK_FOLLOW_TIP):format(link.name)
end

-- Builds the page; openSettings opens the settings list
function ns.BuildAboutPanel(openSettings)
	local C = ns.colors
	local panel = CreateFrame("Frame")
	panel.name = ns.L.TITLE

	local function Text(font, color, width)
		local fs = panel:CreateFontString(nil, "OVERLAY", font)
		fs:SetJustifyH("LEFT")
		if width then fs:SetWidth(width) end
		if color then fs:SetTextColor(Hex(color)) end
		return fs
	end

	local icon = panel:CreateTexture(nil, "ARTWORK")
	icon:SetSize(36, 36)
	icon:SetPoint("TOPLEFT", LEFT, -16)
	icon:SetTexture(ns.mediaPath .. "dimu-icon")

	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
	title:SetText("|cff" .. C.amberText .. "Maldö's|r Did I messed up?")

	local subtitle = Text("GameFontHighlightSmall", C.textDim)
	subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)

	local howto = Text("GameFontHighlight", C.text, 560)
	howto:SetPoint("TOPLEFT", LEFT, -70)
	howto:SetSpacing(4)

	local settings = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	settings:SetSize(180, 24)
	settings:SetPoint("TOPLEFT", howto, "BOTTOMLEFT", 0, -16)
	settings:SetScript("OnClick", function() if openSettings then openSettings() end end)

	local supportHeader = Text("GameFontNormal", C.amberText)
	supportHeader:SetPoint("TOPLEFT", settings, "BOTTOMLEFT", 0, -28)
	local supportHint = Text("GameFontHighlightSmall", C.textDim, 560)
	supportHint:SetPoint("TOPLEFT", supportHeader, "BOTTOMLEFT", 0, -6)

	-- Maldö's avatar in front of the links, as in the other Maldö addons
	local avatar = panel:CreateTexture(nil, "ARTWORK")
	avatar:SetSize(24, 24)
	avatar:SetPoint("TOPLEFT", supportHint, "BOTTOMLEFT", 0, -10)
	avatar:SetTexture(ns.mediaPath .. "maldoe")

	local buttons = {}
	local previous = avatar
	for _, link in ipairs(ns.Links) do
		local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
		button:SetSize(link.donate and 130 or 84, 24)
		button:SetPoint("LEFT", previous, "RIGHT", previous == avatar and 6 or 4, 0)
		button.link = link
		button:SetScript("OnClick", function(self) ns.ShowLink(self.link) end)
		button:SetScript("OnEnter", function(self)
			if not GameTooltip then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(LinkTooltip(self.link))
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		buttons[#buttons + 1] = button
		previous = button
	end

	function panel:Relabel()
		local L = ns.L
		subtitle:SetText(L.ABOUT_SUBTITLE)
		howto:SetText(L.ABOUT_HOWTO)
		supportHeader:SetText(L.OPT_SUPPORT)
		supportHint:SetText(L.OPT_SUPPORT_HINT)
		settings:SetText(L.ABOUT_OPEN_SETTINGS)
		for _, button in ipairs(buttons) do button:SetText(LinkLabel(button.link)) end
	end
	panel.title, panel.settingsButton, panel.linkButtons = title, settings, buttons
	panel:Relabel()
	ns.On("LOCALE_CHANGED", function() panel:Relabel() end)
	return panel
end

-- The entry in the game's addon compartment (the button at the minimap)
function MaldoesDidIMessUp_OnAddonCompartmentClick()
	local ok, err = pcall(function()
		if not ns.OpenSettings() and SlashCmdList and SlashCmdList.MALDOESDIMU then SlashCmdList.MALDOESDIMU("help") end
	end)
	if not ok then ns.ReportError("compartment", err) end
end
