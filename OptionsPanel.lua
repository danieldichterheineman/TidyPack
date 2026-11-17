-- TidyPack – OptionsPanel.lua
-- The options as a panel in the bag window, for the controller (the owner's wish 2026-11-17, sketch
-- .design/sketch-options-panel.html). With a controller the gear opens this panel instead of the game's
-- menu: a menu opened through the controller's A on Tidy Pack's gear was blocked by the game ("TidyPack
-- has been blocked from an action"), because the game hooks its cursor into a new menu with functions
-- only its own code may call. The panel is Tidy Pack's own buttons and checkboxes in the same panel as
-- the junk list and groups (Panels.lua), so the cursor and A work as there.
-- Everything in the gear menu is here, in the same order and with the same words: the junk list, the
-- groups and Show Tips Again; the options in ns.optionMenus (Options.lua); the game's bank window at a
-- banker; Forget a Character (Characters.lua); and the language (Marks.lua) on its own page. With an item on the cursor
-- when the gear is pressed, the panel starts with that item: favorite, junk list and own groups.
-- With the mouse the gear keeps its menu.
-- ⚠️ Not tried in the game. Tidy Pack's question (Groups.lua) is outside the bag window; whether the
--    controller's cursor reaches it must be tried.

local _, ns = ...
local L = ns.L

local ROW = 24             -- a checkbox or radio line
local HEADING = 26         -- a section's heading with the line above
local SUB = 18             -- a small heading inside a section
local GEAR_ATLAS = "questlog-icon-setting"

local pools = {}           -- kind → frames, reused between layouts
local used = {}            -- kind → how many are shown now
local heldItemID           -- the item that was on the cursor when the gear was pressed (controller)
local page = "main"        -- "main", or "language": the languages on their own page (the owner's wish 2026-11-17)

local function acquire(kind, parent, create)
    pools[kind] = pools[kind] or {}
    used[kind] = (used[kind] or 0) + 1
    local frame = pools[kind][used[kind]]
    if not frame then
        frame = create(parent)
        pools[kind][used[kind]] = frame
    end
    frame:ClearAllPoints()
    frame:Show()
    return frame
end

-- Panels.lua hides the rows before each layout and when the panel closes.
function ns.HideOptionsRows()
    for _, list in pairs(pools) do
        for _, frame in ipairs(list) do
            frame:Hide()
        end
    end
    wipe(used)
end

local function refresh()
    if ns.RefreshOptionsPanel then
        ns.RefreshOptionsPanel()
    end
end

local function showTooltip(self)
    if not self.tooltipTitle then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip_SetTitle(GameTooltip, self.tooltipTitle)
    if self.tooltipText then
        GameTooltip_AddNormalLine(GameTooltip, self.tooltipText)
    end
    GameTooltip:Show()
end

---------------------------------------------------------------------------
-- The kinds of rows
---------------------------------------------------------------------------

local function newHeading(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetHeight(HEADING)
    frame.line = frame:CreateTexture(nil, "ARTWORK")
    frame.line:SetColorTexture(1, 0.82, 0, 0.18)
    frame.line:SetHeight(1)
    frame.line:SetPoint("TOPLEFT", 0, -2)
    frame.line:SetPoint("TOPRIGHT", 0, -2)
    frame.text = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.text:SetPoint("BOTTOMLEFT", 2, 2)
    return frame
end

local function newSub(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetHeight(SUB)
    frame.text = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.text:SetPoint("BOTTOMLEFT", 4, 1)
    return frame
end

local function onCheckClick(self)
    if self.onToggle then
        self.onToggle(self:GetChecked() and true or false)
    end
    refresh()
end

local function newCheck(parent)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(22, 22)
    check.Text:SetFontObject(GameFontHighlightSmall)
    check:SetScript("OnClick", onCheckClick)
    check:SetScript("OnEnter", showTooltip)
    check:SetScript("OnLeave", GameTooltip_Hide)
    return check
end

local function newRadio(parent)
    local radio = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
    radio.text:SetFontObject(GameFontHighlightSmall)
    radio:SetScript("OnClick", onCheckClick)
    return radio
end

local function onButtonClick(self)
    if self.onClick then
        self.onClick()
    end
end

local function newButton(parent)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetHeight(22)
    button:SetScript("OnClick", onButtonClick)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function newCharacter(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetHeight(ROW)
    frame.text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.text:SetPoint("LEFT", 6, 0)
    frame.forget = newButton(frame)
    frame.forget:SetPoint("RIGHT", -2, 0)
    return frame
end

---------------------------------------------------------------------------
-- The panel's content
---------------------------------------------------------------------------

-- Builds the rows in child (the panel's scrolling list), as wide as width, and sets the panel's
-- heading. Returns the height of the content. Panels.lua calls it when the view is "options".
function ns.BuildOptionsRows(child, width, head)
    head.icon:SetAtlas(GEAR_ATLAS)
    head.title:SetText(page == "language" and L["Language"] or L["Options"])
    head.count:SetText("")

    local y = 4
    local function place(frame, x, height)
        frame:SetPoint("TOPLEFT", x or 0, -y)
        if frame.SetWidth and not frame:IsObjectType("CheckButton") and not frame:IsObjectType("Button") then
            frame:SetWidth(width - (x or 0))
        end
        y = y + (height or ROW)
    end
    local function heading(text)
        local frame = acquire("heading", child, newHeading)
        frame.text:SetText(text)
        place(frame, 0, HEADING)
    end
    local function sub(text)
        local frame = acquire("sub", child, newSub)
        frame.text:SetText(text)
        place(frame, 0, SUB)
    end
    local function check(text, checked, onToggle, tooltipText, enabled)
        local box = acquire("check", child, newCheck)
        box.Text:SetText(text)
        box:SetChecked(checked)
        box.onToggle = onToggle
        box.tooltipTitle, box.tooltipText = text, tooltipText
        local isEnabled = enabled == nil or enabled
        box:SetEnabled(isEnabled)
        box.Text:SetTextColor((isEnabled and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR):GetRGB())
        place(box, 4, ROW)
    end
    -- Buttons side by side on one line.
    local function buttons(list)
        local x = 0
        for _, item in ipairs(list) do
            local button = acquire("button", child, newButton)
            button:SetText(item.text)
            ns.FitButtonText(button, 80)
            button.onClick = item.onClick
            button.tooltipTitle, button.tooltipText = item.tooltipTitle, item.tooltipText
            button:SetPoint("TOPLEFT", x, -y)
            x = x + button:GetWidth() + 8
        end
        y = y + ROW + 6
    end

    -- The languages on their own page (Marks.lua): Automatic and the game's eleven languages. Done goes
    -- back to the options (ns.OptionsPanelBack).
    if page == "language" then
        local current = ns.db.language or "auto"
        local choices = { { code = "auto", name = L["Automatic (%s)"]:format(ns.LanguageName(ns.ResolveLanguage("auto"))) } }
        for _, language in ipairs(ns.LANGUAGES or {}) do
            choices[#choices + 1] = language
        end
        for _, language in ipairs(choices) do
            local radio = acquire("radio", child, newRadio)
            radio.text:SetText(language.name)
            radio:SetChecked(current == language.code)
            radio.onToggle = function()
                ns.ChooseLanguage(language.code)
            end
            place(radio, 8, ROW - 2)
        end
        return y + 6
    end

    -- With an item on the cursor when the gear was pressed: the item's own options, as in the menu.
    if heldItemID then
        local itemID = heldItemID
        heading(C_Item.GetItemNameByID(itemID) or L["Item"])
        buttons({
            { text = ns.IsFavorite(itemID) and L["Remove from Favorites"] or L["Add to Favorites"],
                onClick = function()
                    ns.ToggleFavorite(itemID)
                    refresh()
                end },
            { text = ns.IsJunkMarked(itemID) and L["Remove from Junk List"] or L["Add to Junk List"],
                onClick = function()
                    ns.ToggleJunk(itemID)
                    refresh()
                end },
        })
        for index, group in ipairs(ns.db.groups or {}) do
            check(group.name or "", group.items and group.items[itemID] == true, function(inGroup)
                ns.SetItemInGroup(index, itemID, inGroup)
            end)
        end
        y = y + 4
    end

    -- The junk list, the groups, the languages and the guide.
    heading(L["Tidy Pack"])
    local topButtons = {
        { text = L["Junk List"], onClick = function()
            ns.OpenPanel("junk")
        end },
        { text = L["Groups"], onClick = function()
            ns.OpenPanel("groups")
        end },
    }
    if ns.LANGUAGES and ns.ChooseLanguage then
        topButtons[#topButtons + 1] = { text = L["Language"], onClick = function()
            page = "language"
            refresh()
        end }
    end
    topButtons[#topButtons + 1] = { text = L["Show Tips Again"], onClick = function()
            if ns.ResetTour then
                ns.ResetTour()
                ns.Print(L["The tips show the next time you open your bags."])
            end
        end }
    buttons(topButtons)

    -- The options, as in the gear menu (Options.lua).
    for _, menu in ipairs(ns.optionMenus or {}) do
        heading(menu.title)
        local hasBankTab = false
        for _, option in ipairs(menu.options) do
            if option.section then
                sub(option.section)
            else
                hasBankTab = hasBankTab or option.key == "bankTab"
                check(option.name, ns.db[option.key] ~= false, function()
                    ns.db[option.key] = ns.db[option.key] == false
                    if option.onChange then
                        option.onChange()
                    end
                end, option.tooltip, not option.enabled or option.enabled())
            end
        end
        -- Bag and bank: the game's own bank window at a banker, and Forget a Character.
        if hasBankTab then
            if ns.IsAtBank and ns.IsAtBank() and ns.TakesOverBank and ns.TakesOverBank() then
                check(L["Show the game's bank window"], ns.IsGameBankFrameShown(), function()
                    ns.ToggleGameBankFrame()
                end)
            end
            local characters = ns.GetOtherCharacters and ns.GetOtherCharacters() or {}
            if #characters > 0 then
                sub(L["Forget a Character"])
                for _, entry in ipairs(characters) do
                    local row = acquire("character", child, newCharacter)
                    row.text:SetText(entry.label)
                    row.forget:SetText(L["Forget"])
                    ns.FitButtonText(row.forget, 60)
                    row.forget.onClick = function()
                        ns.AskForgetCharacter(entry, refresh)
                    end
                    place(row, 0, ROW)
                end
            end
        end
    end

    return y + 6
end

-- The gear with a controller (Marks.lua): the panel, with the item on the cursor if there is one.
-- The item goes back to its place; its options are at the top of the panel.
function ns.OpenOptionsPanel()
    page = "main"
    local kind, itemID = GetCursorInfo()
    heldItemID = kind == "item" and itemID or nil
    if heldItemID then
        ClearCursor()
    end
    ns.OpenPanel("options")
end

-- Panels.lua: the panel closed, so the item no longer belongs to it.
function ns.ForgetOptionsItem()
    heldItemID = nil
    page = "main"
end

-- Done on the language page goes back to the options (Panels.lua); true when it did.
function ns.OptionsPanelBack()
    if page ~= "main" then
        page = "main"
        refresh()
        return true
    end
    return false
end
