-- TidyPack – Options.lua
-- The options are on Tidy Pack's page in the game's options (Esc → Options → AddOns → Tidy Pack), which
-- also works with a controller. Since 2026-11-28 the bag window has no options of its own (the owner's
-- wish: cleaner); with the mouse the gear opens this page (Marks.lua), as do a right-click on the logo,
-- /tidypack and the addon menu. ns.optionMenus below becomes the page's checkboxes under its headings.
-- At the top of the page: the junk list and the groups, which open in the bag window (Panels.lua); at the
-- bottom: Forget a Character. Under the page is a page about Tidy Pack: who made it, how to use it and
-- where to find it (CurseForge).
-- ⚠️ With a controller Tidy Pack doesn't open the game's options (Gamepad.lua): a line in the chat and the
--    gear's tooltip tell where they are. The junk list, the groups and Forget a Character don't show on the
--    page then: the lists are for the mouse, and Forget asks with Tidy Pack's own question.

local addonName, ns = ...
local L = ns.L

local WEBSITE_FALLBACK = "https://www.curseforge.com/wow/addons/tidy-pack"

local function refresh()
    if ns.Refresh then
        ns.Refresh()
    end
end

---------------------------------------------------------------------------
-- The options
---------------------------------------------------------------------------
-- key is the key in ns.db (Core.lua has the defaults). onChange runs after a change.
-- enabled (a function) greys out the line when it can't be changed. A line with only section is a
-- small heading (Show has eight options in three groups; review 2026-11-15).
-- parent: on the page in the game's options the line is indented under that option and follows it.

-- Built once the language is chosen (ns.OnLoad below), because this file loads before Tidy Pack
-- knows which language the player picked (Locales.lua).
local function buildOptionMenus()
    return {
        {
            title = L["Show"],
            options = {
                { section = L["On items"] },
                { key = "itemLevelAndBoE", name = L["Item level and BoE"],
                    tooltip = L["On uncommon or better weapons and armor."], onChange = refresh },
                { key = "upgradeArrows", name = L["Upgrade arrows"],
                    tooltip = L["A green arrow on weapons and armor you can use that have a higher item level than what you wear in that slot."],
                    onChange = refresh },
                { key = "questHints", name = L["Marks for later quests"],
                    tooltip = L["Requires the addon Questie. Items needed for quests you can take now or within 5 levels get a yellow exclamation mark and a line in their tooltip."],
                    onChange = function()
                        if ns.QuestHintsChanged then
                            ns.QuestHintsChanged()
                        end
                    end,
                    enabled = function()
                        return ns.HasQuestie ~= nil and ns.HasQuestie()
                    end },
                { section = L["In tooltips"] },
                { key = "showCounts", name = L["Bag and bank counts"],
                    tooltip = L["Item tooltips show how many you have in your bags and in your bank, and the total. Only for items in your bank or on your other characters."] },
                { key = "showOtherCharacters", name = L["Other characters"], parent = "showCounts",
                    tooltip = L["Item tooltips and the money's tooltip also show your other characters on this realm, as it was when you last played them. A character shows up after you log in with it once, and its bank after a visit to a banker."],
                    enabled = function()
                        return ns.db.showCounts ~= false
                    end },
                { key = "tooltipLines", name = L["Group line"],
                    tooltip = L["The line \"Tidy Pack group: ...\" in the tooltip of items in your own groups. Lines about quests and locks always show."] },
                { section = L["In the window"] },
                { key = "showQuestItemsInBags", name = L["Quest items in Bags"],
                    tooltip = L["Turn off to keep quest items in the Quests tab only. The Bags tab then shows a line saying how many slots they use."],
                    onChange = refresh },
                { key = "junkValue", name = L["Junk value in the header"],
                    tooltip = L["What your junk sells for, next to the Junk header."], onChange = refresh },
                { key = "showSearchBox", name = L["Search box"],
                    tooltip = L["Show the search box in the title bar on the Bags and Bank tabs. Matches glow in blue and everything else dims."],
                    onChange = refresh },
                { key = "groupByBag", name = L["Show by bag"],
                    tooltip = L["Show each bag (and bank tab) in slot order with its empty slots, instead of grouping everything by type. Favorites and your own groups stay at the top."],
                    onChange = refresh },
            },
        },
        {
            title = L["Merchants and loot"],
            options = {
                { key = "lockAtMerchant", name = L["Lock items at merchants"],
                    tooltip = L["At merchants, items your quests need and items in your equipment sets get a lock and can't be clicked, so you can't sell them by mistake. The merchant's own Sell All Junk button doesn't know about these locks."],
                    onChange = refresh },
                { key = "suggestOnLoot", name = L["Ask to delete junk list loot"],
                    tooltip = L["When you loot an item on your junk list, Tidy Pack asks right away whether to delete it. Nothing is deleted until you press Delete."] },
                { key = "suggestWhenFull", name = L["Suggest a deletion when full"],
                    tooltip = L["When your bags are full and something can't be looted, a panel under the loot window suggests an item to delete: your junk list first, then your cheapest grey item if the new loot is worth more. Nothing is deleted until you press Delete."] },
            },
        },
        {
            title = L["Bag and bank"],
            options = {
                { key = "replaceBagBar", name = L["Replace the game's bag buttons"],
                    tooltip = L["Shows the Tidy Pack logo instead of the game's backpack and bag buttons at the bottom right. Click it to open your bags; swap bags in the bag row at the bottom of the bag window. Turn off to get the game's buttons back."],
                    onChange = function()
                        if ns.ApplyBagBarSetting then
                            ns.ApplyBagBarSetting()
                        end
                    end },
                { key = "bankTab", name = L["Use the Bank tab at bankers"],
                    tooltip = L["At a banker, your bank is shown sorted in the Bank tab, and the game's bank window is hidden. Turn off to use the game's bank window; the Bank tab still shows what's in your bank."],
                    onChange = function()
                        if ns.ApplyBankSetting then
                            ns.ApplyBankSetting()
                        end
                        refresh()
                    end },
            },
        },
    }
end

ns.OnLoad(function()
    ns.optionMenus = buildOptionMenus()
end)

---------------------------------------------------------------------------
-- Open the options: the page in the game's options
---------------------------------------------------------------------------

local settingsCategory -- Tidy Pack's page in the game's options

-- Where the options are, for the chat and the gear's tooltip with a controller. In the game's own words
-- for its menu (GAMEMENU_OPTIONS and SETTINGS_TAB_ADDONS), so they match the buttons in every language.
function ns.OptionsHintText()
    return L["Tidy Pack's options are in the game's menu: %s, then the %s tab at the top of that window, then Tidy Pack."]:format(
        GAMEMENU_OPTIONS or "Options", SETTINGS_TAB_ADDONS or "AddOns")
end

-- Tidy Pack's page in the game's options (the gear, /tidypack, the addon menu and the logo's
-- right-click). With a controller or in combat a line in the chat about where it is instead.
-- ⚠️ The bags are never opened from here with OpenAllBags: opened from addon code, the game then
-- blocks e.g. disenchanting the items in them (LogoButton.lua). A secure "Open Bags" button must not
-- be on the page either: it makes the whole page protected in combat (issue #2) and can't be anchored
-- to text lines. The logo opens the bags safely instead.
function ns.OpenSettings()
    if settingsCategory and not InputUtil.IsGamepadUIEnabled() and not InCombatLockdown() then
        Settings.OpenToCategory(settingsCategory:GetID())
    else
        ns.Print(ns.OptionsHintText())
    end
end

---------------------------------------------------------------------------
-- The page in the game's options: every option and the language
---------------------------------------------------------------------------
-- The game's own checkboxes and list (Settings.RegisterAddOnSetting). The game makes them through its
-- secure path for addons (SettingsInbound in Blizzard_Settings_Shared) and saves the values straight in
-- TidyPackDB, so they work with the mouse and with the controller's A like the game's own options.
-- The options come from ns.optionMenus, with their small headings as headings.
-- ⚠️ Not tried in the game (written 2026-11-28 from the game's code, build 1.60.1.71139).

-- The setting's name in the game's list of all settings: unique, with the addon's name first.
local function settingName(key)
    return addonName .. "_" .. key
end

-- A new language shows only after the interface is reloaded (Locales.lua).
local function reloadNeeded()
    return ns.ResolveLanguage(ns.db.language) ~= ns.language
end

-- The languages: Automatic first, then the game's languages in their own names (Locales.lua).
local function languageOptions()
    local container = Settings.CreateControlTextContainer()
    container:Add("auto", L["Automatic (%s)"]:format(ns.LanguageName(ns.ResolveLanguage("auto"))))
    for _, language in ipairs(ns.LANGUAGES) do
        container:Add(language.code, language.name)
    end
    return container:GetData()
end

-- The language list and Reload Now under it. The choice is saved at once and shows after a reload;
-- Reload Now can only be pressed while the chosen language doesn't show. As the list's child, the game
-- updates the button when the choice changes.
local function addLanguage(category, layout)
    local setting = Settings.RegisterAddOnSetting(category, settingName("language"), "language", ns.db,
        Settings.VarType.String, L["Language"], ns.defaults.language)
    setting:SetValueChangedCallback(function()
        if reloadNeeded() then
            ns.Print(L["Tidy Pack shows in %s after the interface is reloaded."]:format(
                ns.LanguageName(ns.ResolveLanguage(ns.db.language))))
        end
    end)
    local list = Settings.CreateDropdown(category, setting, languageOptions,
        L["Automatic follows the game's language. A new language shows after the interface is reloaded."])
    -- The name " " (not "") puts the button in the controls' column, right under the language list, with an
    -- empty label to its left (SettingsButtonControlMixin:Init; with "" it stood under the word Language,
    -- the owner's wish 2026-11-28). The game's rows always have the label to the left of the control, so the
    -- list itself can't stand under the word without a frame of Tidy Pack's own in the game's shared rows.
    local reload = CreateSettingsButtonInitializer(" ", L["Reload Now"], function()
        C_UI.Reload()
    end, nil, false)
    reload:SetParentInitializer(list, reloadNeeded)
    layout:AddInitializer(reload)
end

-- A checkbox for an option in ns.optionMenus. onChange runs after every change, as in the gear menu.
local function addCheckbox(category, option)
    local setting = Settings.RegisterAddOnSetting(category, settingName(option.key), option.key, ns.db,
        Settings.VarType.Boolean, option.name, ns.defaults[option.key] ~= false)
    setting:SetValueChangedCallback(function()
        if option.onChange then
            option.onChange()
        end
    end)
    return Settings.CreateCheckbox(category, setting, option.tooltip)
end

-- Rows only for the mouse (see the top of the file). The game asks again each time the page shows.
local function withMouse()
    return not InputUtil.IsGamepadUIEnabled()
end

-- The junk list and the groups, at the top. They open in the bag window, which shows when the options
-- close. Tidy Pack doesn't close the game's options itself: SettingsPanelMixin:Close saves every changed
-- setting and the key bindings, which would then run in Tidy Pack's name.
local function addLists(layout)
    for _, list in ipairs({ { view = "junk", text = L["Junk List..."] }, { view = "groups", text = L["Groups..."] } }) do
        local button = CreateSettingsButtonInitializer("", list.text, function()
            if ns.OpenPanel then
                ns.OpenPanel(list.view)
            end
            ns.Print(L["The list shows in your bag window. Close the options, and open your bags (B) if they're closed."])
        end, nil, false)
        button:AddShownPredicate(withMouse)
        layout:AddInitializer(button)
    end
end

-- Forget a Character, at the bottom: one row per other character, the one played most recently first,
-- with Forget. It asks first (Characters.lua). Added at login, when Tidy Pack knows who you play.
local function addForgetCharacters(layout)
    local list = ns.GetOtherCharacters and ns.GetOtherCharacters() or {}
    if #list == 0 then
        return
    end
    local header = CreateSettingsListSectionHeaderInitializer(L["Forget a Character"])
    header:AddShownPredicate(withMouse)
    layout:AddInitializer(header)
    for _, entry in ipairs(list) do
        local row = CreateSettingsButtonInitializer(entry.label, L["Forget"], function()
            ns.AskForgetCharacter(entry)
        end, nil, false)
        row:AddShownPredicate(function()
            return withMouse() and ns.db.characters ~= nil and ns.db.characters[entry.key] ~= nil
        end)
        layout:AddInitializer(row)
    end
end

local settingsLayout -- the page's list of rows, for Forget a Character at login

-- The page: the lists and the language at the top, then the options under their headings.
local function createSettingsPage()
    local category, layout = Settings.RegisterVerticalLayoutCategory(L["Tidy Pack"])
    settingsLayout = layout
    addLists(layout)
    if ns.LANGUAGES then
        addLanguage(category, layout)
    end
    local checkboxes = {} -- key → the checkbox, for the lines that follow another (parent)
    for _, menu in ipairs(ns.optionMenus) do
        -- The menu's title as the heading, unless the menu starts with small headings of its own (Show).
        if not (menu.options[1] and menu.options[1].section) then
            layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(menu.title))
        end
        for _, option in ipairs(menu.options) do
            if option.section then
                layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(option.section))
            else
                local checkbox = addCheckbox(category, option)
                if option.parent and checkboxes[option.parent] then
                    checkbox:SetParentInitializer(checkboxes[option.parent], option.enabled)
                elseif option.enabled then
                    checkbox:AddModifyPredicate(option.enabled)
                end
                checkboxes[option.key] = checkbox
            end
        end
    end
    return category
end

---------------------------------------------------------------------------
-- The page about Tidy Pack, under Tidy Pack's page
---------------------------------------------------------------------------

local function metadata(field)
    local get = C_AddOns and C_AddOns.GetAddOnMetadata
    return get and get(addonName, field) or nil
end

local function createAboutPage()
    local page = CreateFrame("Frame")

    local logo = page:CreateTexture(nil, "ARTWORK")
    logo:SetSize(56, 56)
    logo:SetPoint("TOPLEFT", 14, -16)
    logo:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Media\\Logo")

    local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -4)
    title:SetText(L["Tidy Pack"])
    local version = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 2)
    version:SetTextColor(GRAY_FONT_COLOR:GetRGB())
    version:SetText(metadata("Version") or "")
    local author = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    author:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    author:SetText(L["By %s"]:format(metadata("Author") or ""))

    local howTitle = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    howTitle:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -20)
    howTitle:SetText(L["How to use it"])
    local how = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    how:SetPoint("TOPLEFT", howTitle, "BOTTOMLEFT", 0, -8)
    how:SetPoint("RIGHT", page, "RIGHT", -20, 0)
    how:SetJustifyH("LEFT")
    how:SetSpacing(4)
    how:SetText(ns.KeyText(table.concat({
        L["• Open your bags (B): your items are sorted into groups."],
        L["• Alt-click an item: favorite, junk list or group."],
        L["• The gear button at the top of the bag window opens these options, with your junk list and your groups."],
        L["• The tabs above the bags: Bank (sorted at a banker) and Quests."],
    }, "\n")))

    local linkTitle = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    linkTitle:SetPoint("TOPLEFT", how, "BOTTOMLEFT", 0, -20)
    linkTitle:SetText(L["Updates and feedback"])
    -- An addon can't open the browser, so the address stands highlighted in a box to copy.
    local website = metadata("X-Website") or WEBSITE_FALLBACK
    local link = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    link:SetSize(380, 22)
    link:SetAutoFocus(false)
    link:SetPoint("TOPLEFT", linkTitle, "BOTTOMLEFT", 6, -8)
    link:SetText(website)
    link:SetCursorPosition(0)
    -- The box can't be typed in: every change is put back.
    link:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(website)
            self:HighlightText()
        end
    end)
    link:SetScript("OnEditFocusGained", link.HighlightText)
    link:SetScript("OnMouseUp", function(self)
        self:SetFocus()
        self:HighlightText()
    end)
    link:SetScript("OnEscapePressed", link.ClearFocus)
    local copyHint = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    copyHint:SetPoint("TOPLEFT", link, "BOTTOMLEFT", -6, -6)
    copyHint:SetTextColor(GRAY_FONT_COLOR:GetRGB())
    copyHint:SetText((IsMacClient and IsMacClient()) and L["Click the link and press Cmd+C to copy it."]
        or L["Click the link and press Ctrl+C to copy it."])

    -- No secure "Open Bags" button here: the game shows and moves this page in
    -- SettingsPanelMixin:DisplayLayout, and a secure button makes the whole page protected in combat
    -- (issue #2) and fails when anchored to text or to frames anchored to text.
    local tips = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    tips:SetSize(150, 22)
    tips:SetPoint("TOPLEFT", copyHint, "BOTTOMLEFT", 0, -20)
    tips:SetText(L["Show Tips Again"])
    ns.FitButtonText(tips, 150)
    tips:SetScript("OnClick", function()
        if ns.ResetTour then
            ns.ResetTour()
            ns.Print(L["The tips show the next time you open your bags."])
        end
    end)

    page:SetScript("OnHide", function()
        link:ClearFocus()
    end)
    return page
end

ns.OnLoad(function()
    settingsCategory = createSettingsPage()
    Settings.RegisterCanvasLayoutSubcategory(settingsCategory, createAboutPage(), L["About"])
    Settings.RegisterAddOnCategory(settingsCategory)
    -- After Characters.lua's PLAYER_LOGIN (registered earlier), so it knows which character you play.
    ns.RegisterEvent("PLAYER_LOGIN", function()
        addForgetCharacters(settingsLayout)
    end)
end)

---------------------------------------------------------------------------
-- /tidypack and the addon menu at the minimap
---------------------------------------------------------------------------

SLASH_TIDYPACK1 = "/tidypack"
-- "/tidypack equip <name>" was in the sets' macros ("TP <name>") in 1.1.0 and earlier, before the Sets tab was removed.
-- Such a macro on an action bar now says what happened, instead of opening the options.
SlashCmdList.TIDYPACK = function(message)
    local command = (message or ""):match("^%s*(%S+)")
    if command and command:lower() == "equip" then
        ns.Print(L["Tidy Pack no longer has sets. Use the game's Equipment Manager in the character window (C), and delete the old \"TP\" macro (Esc → Macros)."])
        return
    end
    ns.OpenSettings()
end

-- The addon menu at the minimap calls this (## AddonCompartmentFunc in the TOC file).
function TidyPack_OnAddonCompartmentClick()
    ns.OpenSettings()
end
