-- TidyPack – Tabs.lua
-- The tabs above the bag window (Bags, Bank, Quests) and the switch between the views, also the
-- panel views "junk" and "groups" (Panels.lua). Moved out of Layout.lua unchanged 2026-11-17 (the
-- split of Layout.lua, step 1). Layout.lua reads the view with ns.GetView and lays it out in
-- ns.Refresh; this file must load right after Layout.lua, so its start runs after the bag window's.
-- With a controller a tab shows as soon as the cursor is on it (ns.OnCursorOnTab, 2026-11-28),
-- because A only clicks items in the bag window (Gamepad.lua), and the Quests tab is hidden.

local _, ns = ...
local L = ns.L

local TAB_WIDTH = 90
local TAB_LEFT = 14
local TAB_OVERLAP = 2
local TAB_GAP = 2

local view = "bags"
local tabSystem
local pendingTab -- with a controller: the tab to mark when the cursor has left the tabs (SetView)

local TAB_OF = { bags = 1, bank = 2, quests = 3 }
local VIEW_OF = { "bags", "bank", "quests" }
local PANEL_VIEWS = { junk = true, groups = true }

-- The tab's button (1 Bags, 2 Bank, 3 Quests), for the guide in Tour.lua.
function ns.GetTabButton(tabID)
    return tabSystem and tabSystem:GetTabButton(tabID)
end

-- Which view shows: "bags", "bank", "quests", "junk" or "groups".
function ns.GetView()
    return view
end

-- The view of a tab's button, or nil for any other button.
local function tabViewOf(button)
    if tabSystem and button then
        for tabID, tabView in ipairs(VIEW_OF) do
            if tabSystem:GetTabButton(tabID) == button then
                return tabView
            end
        end
    end
    return nil
end

-- True when the controller's cursor is on one of the tabs.
local function cursorOnTab()
    return SmartNavigation ~= nil and InputUtil.IsGamepadUIEnabled()
        and tabViewOf(SmartNavigation:GetCurrentButton()) ~= nil
end

-- Draws the tab row as if tabID were selected: the raised art, the font and the text's place – the same
-- as the game's TabSystemButtonArtMixin:SetTabSelected, but without SetEnabled. Used while the
-- controller's cursor is on a tab, where Tidy Pack may not enable or disable buttons (see SetView), so
-- the tab you moved to lights up at once (the owner's test 2026-11-28: Bags stayed gold on the Bank tab).
-- The disabled font follows too, because the tab that was selected stays disabled until the cursor
-- leaves the tabs. Changes only Tidy Pack's own tab buttons' textures and fonts, nothing the cursor reads.
local function drawTabs(tabID)
    for id = 1, #VIEW_OF do
        local tab = tabSystem:GetTabButton(id)
        local isSelected = id == tabID
        tab.Left:SetShown(not isSelected)
        tab.Middle:SetShown(not isSelected)
        tab.Right:SetShown(not isSelected)
        tab.LeftActive:SetShown(isSelected)
        tab.MiddleActive:SetShown(isSelected)
        tab.RightActive:SetShown(isSelected)
        local font = isSelected and tab.selectedFontObject or tab.unselectedFontObject
        tab:SetNormalFontObject(font)
        tab:SetDisabledFontObject(font)
        tab.Text:SetPoint("CENTER", tab, "CENTER", 0, tab:GetTextYOffset(isSelected))
    end
end

-- Selects the tab in the game's tab system (which also enables and disables the tabs), and sets the
-- fonts to match.
local function selectTab(tabID)
    tabSystem:SetTabVisuallySelected(tabID)
    drawTabs(tabID)
end

-- Marks the tab that waited (see SetView).
local function markPendingTab()
    if pendingTab then
        local tabID = pendingTab
        pendingTab = nil
        selectTab(tabID)
    end
end

-- The dot on the Quests tab lights up when at least one quest with items is ready to turn in.
function ns.UpdateQuestsNotice()
    if tabSystem then
        tabSystem:SetTabNotification(TAB_OF.quests, ns.HasReadyQuest ~= nil and ns.HasReadyQuest())
    end
end

-- Switches between "bags", "bank" and "quests", or the panel views "junk" and "groups".
-- instant: no fade between the tabs (the Bank tab when the bank opens, Bank.lua).
function ns.SetView(newView, instant)
    local oldView = view
    view = (TAB_OF[newView] or PANEL_VIEWS[newView]) and newView or "bags"
    if view ~= oldView then
        if PANEL_VIEWS[view] and not PANEL_VIEWS[oldView] then
            PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
        elseif PANEL_VIEWS[oldView] and not PANEL_VIEWS[view] then
            PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
        end
        if ns.PlayViewTransition and not instant then
            ns.PlayViewTransition()
        end
    end
    if tabSystem then
        -- The game disables the selected tab and enables the others (TabSystemButtonArtMixin:SetTabSelected),
        -- and Tidy Pack must never enable or disable the button under the controller's cursor
        -- (Gamepad.lua). So while the cursor is on a tab, only the art changes (drawTabs), and the game's
        -- selection waits until the cursor leaves the tabs.
        if cursorOnTab() then
            pendingTab = TAB_OF[view] or 0
            drawTabs(pendingTab)
        else
            pendingTab = nil
            selectTab(TAB_OF[view] or 0)
        end
    end
    if ns.Refresh then
        ns.Refresh()
    end
end

-- Gamepad.lua calls this after every move of the controller's cursor, in every window. On a tab: that
-- tab shows, one frame later and only if the cursor is still there, so the game's own code for the
-- cursor has finished. Off the tabs: the tab row marks the tab that waited.
function ns.OnCursorOnTab(button)
    local tabView = tabViewOf(button)
    if not tabView then
        markPendingTab()
        return
    end
    if tabView ~= view then
        C_Timer.After(0, function()
            if view ~= tabView and ns.bagFrame:IsShown() and SmartNavigation:GetCurrentButton() == button then
                PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) -- the same sound as a click on a tab
                ns.SetView(tabView)
            end
        end)
    end
end

-- With a controller the Quests tab is hidden (the owner's choice 2026-11-28): A can't open its parts,
-- and the list can't scroll smoothly with the cursor. Quest items then always show in Bags (Layout.lua).
local function updateQuestsTab()
    local shown = not InputUtil.IsGamepadUIEnabled()
    if tabSystem:GetTabButton(TAB_OF.quests):IsShown() ~= shown then
        tabSystem:SetTabShown(TAB_OF.quests, shown)
    end
    if not shown and view == "quests" then
        ns.SetView("bags")
    elseif ns.Refresh then
        ns.Refresh() -- the quest items move between Bags and Quests
    end
end

ns.OnLoad(function()
    local bagFrame = ns.bagFrame
    if not bagFrame then
        return
    end
    tabSystem = CreateFrame("Frame", nil, bagFrame, "TabSystemTemplate")
    tabSystem.tabTemplate = "TabSystemTopButtonTemplate"
    tabSystem.tabPool = CreateFramePool("BUTTON", tabSystem, tabSystem.tabTemplate)
    tabSystem.minTabWidth, tabSystem.maxTabWidth = TAB_WIDTH, TAB_WIDTH
    tabSystem.spacing = TAB_GAP
    tabSystem.tabSelectSound = SOUNDKIT.IG_CHARACTER_INFO_TAB
    tabSystem:SetPoint("BOTTOMLEFT", bagFrame, "TOPLEFT", TAB_LEFT, -TAB_OVERLAP)
    tabSystem:SetTabSelectedCallback(function(tabID)
        ns.SetView(VIEW_OF[tabID] or "bags")
        return true
    end)
    for _, label in ipairs({ L["Bags"], L["Bank"], L["Quests"] }) do
        local tabID = tabSystem:AddTab(label)
        local tab = tabSystem:GetTabButton(tabID)
        tab.selectedFontObject, tab.unselectedFontObject = GameFontHighlight, GameFontNormal
        tab:UpdateTabWidth()
    end
    selectTab(1)
    updateQuestsTab()
    -- Mouse or controller changes in the game's settings (the same event as LogoButton.lua).
    ns.RegisterEvent("CVAR_UPDATE", function(name)
        if name == "InputDeviceInterfaceStyle" then
            updateQuestsTab()
        end
    end)

    -- An item dragged over a tab with the mouse opens the tab. With a controller ns.OnCursorOnTab does
    -- it for every move, with or without an item.
    for tabID, tabView in ipairs(VIEW_OF) do
        tabSystem:GetTabButton(tabID):HookScript("OnEnter", function()
            local kind = GetCursorInfo()
            if view ~= tabView and kind == "item" and not InputUtil.IsGamepadUIEnabled() then
                ns.SetView(tabView)
            end
        end)
    end

    -- A tab that waited is marked when the bags open again, e.g. after they closed with the cursor on a
    -- tab, or when you have switched to the mouse.
    bagFrame:HookScript("OnShow", function()
        if not cursorOnTab() then
            markPendingTab()
        end
    end)
    bagFrame:HookScript("OnHide", function()
        if view ~= "bags" then
            ns.SetView("bags")
        end
    end)
end)
