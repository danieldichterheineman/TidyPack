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

-- The same text sizes as the rest of Tidy Pack (the owner's wish 2026-11-17): GameFontNormal for
-- headings, as the groups' headings in the bags; GameFontHighlight for the options, as the group rows
-- in Groups; GameFontDisableSmall only for the small headings inside a section.
local ROW = 27             -- a checkbox or radio line
local HEADING = 28         -- a section's heading
local SUB = 20             -- a small heading inside a section

local pools = {}           -- kind → frames, reused between layouts
local used = {}            -- kind → how many are shown now
local heldItemID           -- the item that was on the cursor when the gear was pressed (controller)
local page = "main"        -- "main", or "language": the languages on their own page (the owner's wish 2026-11-17)
local topRow = {}          -- the buttons at the top (Junk List first), for the controller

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
    check:SetSize(24, 24)
    check.Text:SetFontObject(GameFontHighlight)
    check:SetScript("OnClick", onCheckClick)
    check:SetScript("OnEnter", showTooltip)
    check:SetScript("OnLeave", GameTooltip_Hide)
    return check
end

local function newRadio(parent)
    local radio = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
    radio.text:SetFontObject(GameFontHighlight)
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
    button:SetHeight(24)
    button:SetScript("OnClick", onButtonClick)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function newCharacter(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetHeight(ROW)
    frame.text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.text:SetPoint("LEFT", 6, 0)
    frame.forget = newButton(frame)
    frame.forget:SetPoint("RIGHT", -2, 0)
    return frame
end

---------------------------------------------------------------------------
-- The panel's content
---------------------------------------------------------------------------

-- Builds the rows in child (the panel's scrolling list), as wide as width, and returns the height of
-- the content. Panels.lua calls it when the view is "options"; the panel then has no heading line of
-- its own (the owner's wish 2026-11-17, sketch .design/sketch-options-panel-2.html, version B): the
-- buttons Junk List, Groups, Language and Show Tips Again stand at the top, and under them the options
-- in two columns – Show on the left, the other sections on the right – or in one column when the texts
-- don't fit side by side (a narrow window or long translations). Close the bags or pick a tab to leave.
local COL_GAP = 24
local measurer
local function textWidth(text)
    measurer:SetText(text)
    return measurer:GetStringWidth()
end

function ns.BuildOptionsRows(child, width)
    if not measurer then
        measurer = child:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        measurer:SetAlpha(0)
    end

    -- A column: where it starts (x), how far down it has come (y) and how wide it is.
    local full = { x = 0, y = 2, w = width }
    local function place(col, frame, indent, height)
        frame:SetPoint("TOPLEFT", col.x + (indent or 0), -col.y)
        if not frame:IsObjectType("Button") then
            frame:SetWidth(col.w - (indent or 0))
        end
        col.y = col.y + (height or ROW)
    end
    local function heading(col, text)
        local frame = acquire("heading", child, newHeading)
        frame.text:SetText(text)
        frame.line:Hide()
        place(col, frame, 0, HEADING - 4)
    end
    local function sub(col, text)
        local frame = acquire("sub", child, newSub)
        frame.text:SetText(text)
        place(col, frame, 0, SUB)
    end
    local function check(col, text, checked, onToggle, tooltipText, enabled)
        local box = acquire("check", child, newCheck)
        box.Text:SetText(text)
        box:SetChecked(checked)
        box.onToggle = onToggle
        box.tooltipTitle, box.tooltipText = text, tooltipText
        local isEnabled = enabled == nil or enabled
        box:SetEnabled(isEnabled)
        box.Text:SetTextColor((isEnabled and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR):GetRGB())
        place(col, box, 4, ROW)
    end
    -- Buttons side by side on one line, centered (the owner's wish 2026-11-17). Returns the buttons.
    local function buttons(list)
        local made, total = {}, 0
        for _, item in ipairs(list) do
            local button = acquire("button", child, newButton)
            button:SetText(item.text)
            ns.FitButtonText(button, 90)
            button.onClick = item.onClick
            button.tooltipTitle, button.tooltipText = item.tooltipTitle, item.tooltipText
            made[#made + 1] = button
            total = total + button:GetWidth()
        end
        total = total + 10 * (#made - 1)
        local x = math.max(0, math.floor((width - total) / 2))
        for _, button in ipairs(made) do
            button:SetPoint("TOPLEFT", x, -(full.y + 2))
            x = x + button:GetWidth() + 10
        end
        full.y = full.y + ROW + 12
        return made
    end

    -- With an item on the cursor when the gear was pressed: the item's own options, as in the menu.
    if heldItemID and page == "main" then
        local itemID = heldItemID
        heading(full, C_Item.GetItemNameByID(itemID) or L["Item"])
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
            check(full, group.name or "", group.items and group.items[itemID] == true, function(inGroup)
                ns.SetItemInGroup(index, itemID, inGroup)
            end)
        end
        full.y = full.y + 6
    end

    -- The four buttons at the top. On the language page the third one goes back to the options.
    local topButtons = {
        { text = L["Junk List"], onClick = function()
            ns.OpenPanel("junk")
        end },
        { text = L["Groups"], onClick = function()
            ns.OpenPanel("groups")
        end },
    }
    if ns.LANGUAGES and ns.ChooseLanguage then
        topButtons[#topButtons + 1] = { text = page == "language" and L["Options"] or L["Language"], onClick = function()
            page = page == "language" and "main" or "language"
            refresh()
        end }
    end
    topButtons[#topButtons + 1] = { text = L["Show Tips Again"], onClick = function()
        if ns.ResetTour then
            ns.ResetTour()
            ns.Print(L["The tips show the next time you open your bags."])
        end
    end }
    topRow = buttons(topButtons)

    -- The languages on their own page (Marks.lua): Automatic and the game's eleven languages.
    if page == "language" then
        heading(full, L["Language"])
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
            place(full, radio, 8, ROW - 2)
        end
        return full.y + 6
    end

    -- Two columns if every text fits in half the width, otherwise one.
    local characters = ns.GetOtherCharacters and ns.GetOtherCharacters() or {}
    local half = math.floor((width - COL_GAP) / 2)
    local widest = 0
    for _, menu in ipairs(ns.optionMenus or {}) do
        widest = math.max(widest, textWidth(menu.title))
        for _, option in ipairs(menu.options) do
            widest = math.max(widest, textWidth(option.section or option.name) + 36)
        end
    end
    widest = math.max(widest, textWidth(L["Show the game's bank window"]) + 36)
    for _, entry in ipairs(characters) do
        widest = math.max(widest, textWidth(entry.label) + 90)
    end
    local twoColumns = widest <= half
    local left = { x = 0, y = full.y, w = twoColumns and half or width }
    local right = twoColumns and { x = half + COL_GAP, y = full.y, w = half } or left

    -- The options, as in the gear menu (Options.lua): the first menu (Show) on the left, the rest right.
    for index, menu in ipairs(ns.optionMenus or {}) do
        local col = index == 1 and left or right
        if col.y > full.y then
            col.y = col.y + 4
        end
        heading(col, menu.title)
        local hasBankTab = false
        for _, option in ipairs(menu.options) do
            if option.section then
                sub(col, option.section)
            else
                hasBankTab = hasBankTab or option.key == "bankTab"
                check(col, option.name, ns.db[option.key] ~= false, function()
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
                check(col, L["Show the game's bank window"], ns.IsGameBankFrameShown(), function()
                    ns.ToggleGameBankFrame()
                end)
            end
            if #characters > 0 then
                sub(col, L["Forget a Character"])
                for _, entry in ipairs(characters) do
                    local row = acquire("character", child, newCharacter)
                    row.text:SetText(entry.label)
                    row.forget:SetText(L["Forget"])
                    ns.FitButtonText(row.forget, 60)
                    row.forget.onClick = function()
                        ns.AskForgetCharacter(entry, refresh)
                    end
                    place(col, row, 0, ROW)
                end
            end
        end
    end

    return math.max(left.y, right.y) + 6
end

-- The buttons at the top, Junk List first, for the controller: D-pad down from the gear goes to the
-- first, and left and right go along the row (Gamepad.lua).
function ns.GetOptionsTopButtons()
    return topRow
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

