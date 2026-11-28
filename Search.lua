-- TidyPack – Search.lua
-- The search box (options page → Search box, off by default): only in the Bags and Bank tabs, in the
-- window's title bar above the tabs. Moved out of Layout.lua unchanged 2026-11-17 (the split of
-- Layout.lua, step 5). The glow on matching items stays in Layout.lua, which owns the item buttons
-- (ns.ApplySearchHighlights); Layout.lua calls ns.SyncSearchBox and ns.PositionSearchBox here.

local _, ns = ...

local function wantSearchBox()
    if not (ns.db and ns.db.showSearchBox) then
        return false
    end
    local view = ns.GetView and ns.GetView() or "bags"
    return view == "bags" or view == "bank"
end

local function positionSearchBox(searchBox)
    local bagFrame = ns.bagFrame
    searchBox = searchBox or BagItemSearchBox
    if not (searchBox and bagFrame and wantSearchBox()) then
        return
    end
    -- As wide as the tabs that show: three (3 * 90 + 2 * 2 = 274, from x = 14 to 288), or two with a
    -- controller, where Quests is hidden (182, to 196; the owner's screenshot 2026-11-28: the box reached
    -- past Bank). SearchBoxTemplate has its left edge texture 5 units left of the frame (-5), so x = 19
    -- and the width minus 5 make the box start at the left edge of Bags and end at the last tab's right edge.
    local questsTab = ns.GetTabButton and ns.GetTabButton(3)
    local tabs = (questsTab and not questsTab:IsShown()) and 2 or 3
    searchBox:SetSize(tabs * 90 + (tabs - 1) * 2 - 5, 18)
    searchBox:SetFrameStrata(ns.gearButton and ns.gearButton:GetFrameStrata() or "HIGH")
    searchBox:SetFrameLevel(ns.gearButton and ns.gearButton:GetFrameLevel() or (bagFrame:GetFrameLevel() + 30))
    searchBox:ClearAllPoints()
    searchBox:SetPoint("TOPLEFT", bagFrame, "TOPLEFT", 19, -3)
end

local function syncSearchBox()
    local bagFrame = ns.bagFrame
    if not BagItemSearchBox then
        return
    end
    if bagFrame and bagFrame:IsShown() and wantSearchBox() then
        if BagItemSearchBox:GetParent() ~= bagFrame then
            BagItemSearchBox:SetParent(bagFrame)
        end
        positionSearchBox(BagItemSearchBox)
        BagItemSearchBox:Show()
    else
        if BagItemSearchBox:GetText() ~= "" then
            BagItemSearchBox:SetText("")
        end
        if BagItemSearchBox:GetParent() == bagFrame then
            BagItemSearchBox:Hide()
        end
    end
end

ns.WantSearchBox = wantSearchBox
ns.PositionSearchBox = positionSearchBox
ns.SyncSearchBox = syncSearchBox

ns.RegisterEvent("INVENTORY_SEARCH_UPDATE", function()
    local bagFrame = ns.bagFrame
    if bagFrame and bagFrame:IsShown() and wantSearchBox() then
        ns.ApplySearchHighlights()
    end
end)

ns.OnLoad(function()
    local bagFrame = ns.bagFrame
    if not bagFrame then
        return
    end
    -- The search box is off by default but can be turned on under the gear → Show → Search box,
    -- and then shows only in the Bags and Bank tabs (in the title bar).
    -- With a controller the game shows a button picture (the "View" button, which jumps to the search box)
    -- to the left of the search box (SearchBoxIcon in ContainerFrame.xml). Tidy Pack hides or moves the
    -- search box, so the picture stood alone above Favorites (the owner's screenshots 2026-11-28). It is
    -- made invisible; the game still shows and hides it, and the button still works.
    if bagFrame.SearchBoxIcon then
        bagFrame.SearchBoxIcon:SetAlpha(0)
    end
    if BagItemSearchBox then
        hooksecurefunc(bagFrame, "SetSearchBoxPoint", function(_, searchBox)
            positionSearchBox(searchBox)
        end)
        hooksecurefunc(BagItemSearchBox, "Show", function(self)
            if self:GetParent() == bagFrame then
                if wantSearchBox() then
                    positionSearchBox(self)
                else
                    self:Hide()
                end
            end
        end)
        syncSearchBox()
    end
end)
