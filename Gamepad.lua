-- TidyPack – Gamepad.lua
-- Makes the controller cursor easy in Tidy Pack's groups.
--
-- The game's cursor (SmartNavigation) is built for the game's own grid, where all buttons stand in
-- even rows and the bags come last. With Tidy Pack's groups three things went wrong:
--   1. The cursor started on the backpack's bag button, which Tidy Pack hides.
--   2. LB and RB jump between the bags, that is to the hidden bag buttons. Pressing A
--      there picks up a bag you are wearing.
--   3. The D-pad follows a grid (columns by exact position, rows counted from the bottom) that
--      doesn't fit groups side by side, and doesn't follow when Tidy Pack moves the
--      buttons. After selling, the cursor could stay on a hidden button. The game's free navigation
--      (the nearest button within 45°) jumped too: diagonally, up a row, over a row, or nowhere.
-- Tidy Pack fixes it like this:
--   1. The cursor starts on what you just got (the group New), otherwise on the first button.
--   2. LB and RB do nothing in the bag window (the owner's wish 2026-11-28): the game still moves the
--      cursor to a hidden bag button, and Tidy Pack puts it back where it was one frame later. Before,
--      they jumped to the previous or next group, but the bag button lit up its bag's items for a moment,
--      and when the group couldn't be shown (e.g. in the Bank tab) the cursor stayed on the hidden
--      button and the D-pad stopped working until the bags were closed.
--   3. The D-pad goes by rows, like reading a page (the owner's wish 2026-11-28, sketch
--      .design/sketch-dpad.html). Right and left go to the next or previous slot in the same row, and
--      at the end of a row on to the next row (back to the previous). Down and up go to the row right
--      below or above, to the slot nearest across. Right on the very last slot and left on the very
--      first do nothing. Up from the top row and down from the bottom row are left to the game's free
--      navigation, which reaches the tabs, the gear and the buttons at the bottom. Right from the Bank
--      tab goes to the gear, and down from Bags or Bank to the first item. The group headings are hidden
--      from the cursor (Layout.lua, acquireHeader). Tidy Pack tells the
--      game each slot's neighbours with the game's own function for that
--      (SmartNavigation_AddJumpNavigationOverride, also used by the game's quest tracker and mailbox),
--      after every layout. If the button under the cursor is hidden, the cursor moves to the nearest
--      visible one.
-- Also, locked items at a merchant are blocked for the cursor (see ns.SetGamepadClickBlocked), a tab
-- shows when the cursor is on it (Tabs.lua), and the Quests tab is hidden (Tabs.lua).
--
-- The game lets addons call exactly these functions (SetUseGridNavigation,
-- SetTargetButtonForFrame and SmartNavigation_*), but only outside combat. Tidy Pack never
-- changes the game's tables: it listens with hooksecurefunc, which runs our code after the game's,
-- and makes the fix one frame later.
-- ⚠️ In combat the game blocks the functions. Tidy Pack then waits until combat is over, and
--    meanwhile the cursor works as without Tidy Pack. If the bags are laid out again in combat (e.g. after
--    looting), the D-pad follows the old rows until combat is over.
-- ⚠️ A only clicks in the bag window where the game's own bindings allow it (ContainerFrame.lua,
--    SetupGamepad): on items and bags. Tidy Pack's own buttons have no A, and Tidy Pack writes no
--    fields for the cursor on them (removed 2026-11-28): the game's button hints and bindings read
--    such fields (buttonContext, isBag), and with them the game blocked the controller's interact
--    target (SetPreferredGamepadInteractTarget in Logs/taint.log, 2026-11-28). Instead the tabs change
--    when the cursor moves onto them (Tabs.lua, ns.OnCursorOnTab), and the options are on Tidy Pack's
--    page in the game's options, which the game's own menu opens (Options.lua).
-- ⚠️ With a controller Tidy Pack opens no game menu and not the game's options: the game hooks its
--    cursor into a new menu or window with functions only its own code may call. For a menu Tidy Pack
--    opened they were blocked when it closed (taint.log 2026-11-28, Menu.lua). The gear's menu is for
--    the mouse (Marks.lua).
-- ⚠️ Tidy Pack never enables or disables the button under the cursor: the cursor reacts to OnEnable and
--    OnDisable on that button (SmartNavigation:TrackButtonEnabledState), and the game's code then runs
--    in Tidy Pack's name. The game disables the selected tab (TabSystem), so with a controller the tab
--    row shows the new tab when the cursor has left the tabs (Tabs.lua).
-- ⚠️ The game's LB and RB can't be turned off by an addon (its bindings in ContainerFrame.lua, SetupGamepad):
--    for one frame the cursor stands on the hidden bag button.

local _, ns = ...

local bagFrame
local fixScheduled = false
local wantFreeNavigation = false -- the game has turned on its grid for the bag window
local jumpFrom                   -- LB/RB: the visible button the cursor came from
local previousButton             -- the button the cursor was on before the last move
local waitingForCombat = false   -- something had to wait until combat is over
local updateSelectionMarker      -- further down: hides the game's arrow in the bag window
local applyRowNavigation         -- further down: the D-pad by rows

-- Buttons the cursor may not click (locked items at a merchant).
local blockedButtons = setmetatable({}, { __mode = "k" })

-- The neighbours Tidy Pack has told the game, per button and direction: a button, or true for "do
-- nothing". Kept here, so only what changed is sent again (each change is a call to the game).
local sentNeighbours = setmetatable({}, { __mode = "k" })

-- True when addons may call the cursor's functions. The same check as the game's code does
-- (SecureHelper in Blizzard_GamepadSmartNavigation). In combat the game would block the call
-- and show an error message.
local function canUseNavigation()
    if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive then
        return not C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat)
    end
    return not InCombatLockdown()
end
ns.CanUseNavigation = canUseNavigation -- also used by MakeRoom.lua

local function isGamepadMode()
    return SmartNavigation ~= nil and InputUtil.IsGamepadUIEnabled()
end

-- The game's bag buttons for the controller are in GamepadBagBar, which Tidy Pack hides.
local function isBagBarButton(button)
    return GamepadBagBar ~= nil and button:GetParent() == GamepadBagBar
end

-- The bag window's own buttons and bag buttons.
local function isBagFrameButton(button)
    return button:GetParent() == bagFrame or isBagBarButton(button)
end

-- The button the cursor should go to when it is on a button that isn't shown.
local function chooseTarget(current, from)
    if from and from:IsVisible() then
        return from -- LB or RB: back where it was
    end
    if isBagBarButton(current) then
        local start = ns.GetStartButton() -- the bags were opened
        if start and start:IsVisible() then
            return start
        end
    end
    local x, y = current:GetCenter()
    -- The button is hidden, e.g. when the item was sold: the nearest to where it was. Otherwise any shown
    -- button, so the cursor never stays on a hidden one.
    return (x and ns.GetNearestShownButton(x, y)) or ns.GetNearestShownButton(0, 0)
end

-- The fix itself. Runs one frame after something happened, so the game's and Tidy Pack's
-- layout is done.
local function fixCursor()
    fixScheduled = false
    local from = jumpFrom
    jumpFrom = nil
    if not (bagFrame:IsShown() and isGamepadMode()) then
        wantFreeNavigation = false
        return
    end
    updateSelectionMarker(SmartNavigation:GetCurrentButton())
    if not canUseNavigation() then
        waitingForCombat = true
        return
    end

    -- The game's free navigation instead of the grid.
    if wantFreeNavigation then
        wantFreeNavigation = false
        SmartNavigation:SetUseGridNavigation(bagFrame, false)
    end

    -- The D-pad by rows (see the top of the file).
    if ns.GetNavigationRows then
        applyRowNavigation()
    end

    -- The cursor must never stand on a button that isn't shown.
    local current = SmartNavigation:GetCurrentButton()
    if current and isBagFrameButton(current) and not current:IsVisible() then
        local target = chooseTarget(current, from)
        if target and target:IsVisible() then
            -- Selects the button directly, because the bag window has the cursor.
            SmartNavigation:SetTargetButtonForFrame(bagFrame, target)
        end
    end
end

---------------------------------------------------------------------------
-- The D-pad by rows
---------------------------------------------------------------------------

local wantedNeighbours = {} -- reused each time: button → { up =, down =, left =, right = }
local spareTables = {}

-- The slot in the row nearest across to x.
local function nearestInRow(row, centerX, x)
    local best, bestDistance
    for _, button in ipairs(row) do
        local distance = math.abs(centerX[button] - x)
        if not bestDistance or distance < bestDistance then
            best, bestDistance = button, distance
        end
    end
    return best
end

-- Sends one direction to the game if it changed. wanted is a button, true (do nothing) or nil (the
-- game's free navigation decides).
local function sendNeighbour(button, dirKey, wanted)
    local sent = sentNeighbours[button]
    if (sent and sent[dirKey]) == wanted then
        return
    end
    local direction = SMART_NAV_INPUT_DIRECTION[dirKey:upper()]
    if wanted == nil then
        SmartNavigation_ClearJumpNavigationOverridesInDirection(button, direction)
    else
        SmartNavigation_AddJumpNavigationOverride(button, direction, wanted)
    end
    if not sent then
        sent = {}
        sentNeighbours[button] = sent
    end
    sent[dirKey] = wanted
end

local DIR_KEYS = { "up", "down", "left", "right" }

-- Works out every slot's neighbours from the rows (Layout.lua) and tells the game what changed.
-- Only out of combat (checked by the caller).
applyRowNavigation = function()
    local rows, centerX = ns.GetNavigationRows()
    for button, neighbours in pairs(wantedNeighbours) do
        wipe(neighbours)
        spareTables[#spareTables + 1] = neighbours
        wantedNeighbours[button] = nil
    end
    for r, row in ipairs(rows) do
        local above, below = rows[r - 1], rows[r + 1]
        for i, button in ipairs(row) do
            local neighbours = table.remove(spareTables) or {}
            neighbours.right = row[i + 1] or (below and below[1]) or true
            neighbours.left = row[i - 1] or (above and above[#above]) or true
            neighbours.down = below and nearestInRow(below, centerX, centerX[button]) or nil
            neighbours.up = above and nearestInRow(above, centerX, centerX[button]) or nil
            wantedNeighbours[button] = neighbours
        end
    end
    -- Right from the last tab goes to the gear (the owner's wish 2026-11-28): the game's free navigation
    -- found an item first, since the gear is far to the right. With a controller the Quests tab is hidden
    -- (Tabs.lua), so Bank is the last tab.
    local bankTab = ns.GetTabButton and ns.GetTabButton(2)
    if bankTab and ns.gearButton and ns.gearButton:IsVisible() then
        local neighbours = table.remove(spareTables) or {}
        neighbours.right = ns.gearButton
        wantedNeighbours[bankTab] = neighbours
    end
    -- Down from a tab goes to the first item (the owner's wish 2026-11-28), not to the nearest below.
    local first = rows[1] and rows[1][1]
    for tabID = 1, 2 do
        local tab = ns.GetTabButton and ns.GetTabButton(tabID)
        if tab and first then
            local neighbours = wantedNeighbours[tab] or table.remove(spareTables) or {}
            neighbours.down = first
            wantedNeighbours[tab] = neighbours
        end
    end
    -- Buttons that had neighbours but aren't in the rows any more (hidden, or a panel shows) get theirs
    -- removed, so no old jump stays behind.
    for button in pairs(sentNeighbours) do
        if not wantedNeighbours[button] then
            for _, dirKey in ipairs(DIR_KEYS) do
                sendNeighbour(button, dirKey, nil)
            end
            sentNeighbours[button] = nil
        end
    end
    for button, neighbours in pairs(wantedNeighbours) do
        for _, dirKey in ipairs(DIR_KEYS) do
            sendNeighbour(button, dirKey, neighbours[dirKey])
        end
    end
end

local function scheduleFix()
    if not fixScheduled then
        fixScheduled = true
        C_Timer.After(0, fixCursor)
    end
end

-- Runs after every cursor move, in every window. Does something only when the cursor has landed on
-- a hidden button in the bag window.
-- In the bag window the game's arrow is hidden, and the selected button keeps only the game's own glow
-- (the owner's wish 2026-11-28: the same look as under the mouse, the tabs light up in gold). The cursor
-- locks the button's highlight itself (SetHighlightLocked in SmartNavigation:SelectButton); its arrow is
-- SmartNavigation.Pointer. Outside the bag window the arrow shows as usual. (A yellow frame of Tidy
-- Pack's own, 2026-11-17, is removed: it turned off the glow, so the tabs didn't light up.)
-- ⚠️ Changes only the arrow's alpha, never the cursor's data.
local function isInBagWindow(frame)
    while frame do
        if frame == bagFrame then
            return true
        end
        frame = frame:GetParent()
    end
    return false
end

updateSelectionMarker = function(current)
    local inBags = current ~= nil and current:IsVisible() and bagFrame:IsShown() and isGamepadMode()
        and isInBagWindow(current)
    local pointer = SmartNavigation and SmartNavigation.Pointer
    if pointer and not (pointer:IsProtected() and InCombatLockdown()) then
        pointer:SetAlpha(inBags and 0 or 1)
    end
end

local function onButtonSelected(navigation)
    local current = navigation:GetCurrentButton()
    updateSelectionMarker(current)
    if ns.OnCursorOnTab then
        ns.OnCursorOnTab(current) -- a tab shows when the cursor is on it (Tabs.lua)
    end
    local previous = previousButton
    previousButton = current
    if not current or current:IsVisible() or not isBagFrameButton(current) then
        return
    end
    -- If the cursor came from a visible button in the bag window to a hidden bag button, it was LB or RB.
    if isBagBarButton(current) and previous and previous ~= current and previous:IsVisible()
        and isInBagWindow(previous) and not isBagBarButton(previous) then
        jumpFrom = previous
    end
    scheduleFix()
end

-- Layout.lua calls this after every layout, because buttons may have been hidden.
function ns.OnLayoutChanged()
    if bagFrame and isGamepadMode() then
        scheduleFix()
    end
end

---------------------------------------------------------------------------
-- Locked items at a merchant
---------------------------------------------------------------------------
-- With the mouse Layout.lua disables locked buttons. With a controller that can't be done: when a
-- button under the cursor is disabled, the game runs its button-hint code at the bottom in Tidy
-- Pack's name, and then the game can block Use and Sell ("Interface action failed because of an
-- AddOn"). Instead Tidy Pack tells the cursor not to click the button, with the game's own
-- function for that (SmartNavigation_MarkFrameBlockingSmartNavClick). Then both A and X do
-- nothing on the item.

-- Blocks (true) or releases (false) the cursor's click on a button. Returns false if it
-- had to wait until combat is over.
function ns.SetGamepadClickBlocked(button, block)
    if (blockedButtons[button] == true) == block then
        return true
    end
    if not canUseNavigation() then
        waitingForCombat = true
        return false
    end
    if block then
        SmartNavigation_MarkFrameBlockingSmartNavClick(button)
        blockedButtons[button] = true
    else
        -- The game has only one function that releases the block: the one that removes everything
        -- Tidy Pack and the game have set for the cursor on the button.
        SmartNavigation_ResetData(button)
        blockedButtons[button] = nil
        -- ResetData also removed the button's neighbours: send them again at the next fix.
        sentNeighbours[button] = nil
        scheduleFix()
    end
    return true
end

-- Releases all blocks, e.g. when trading is over. A quest item must be usable in combat
-- even if the bags were closed when trading ended.
local function unblockAll()
    for button in pairs(blockedButtons) do
        ns.SetGamepadClickBlocked(button, false)
    end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------

ns.OnLoad(function()
    bagFrame = ns.bagFrame
    if not bagFrame or not SmartNavigation then
        return
    end

    -- The game turns on its grid every time the bag window gets the cursor.
    hooksecurefunc(SmartNavigation, "SetUseGridNavigation", function(_, frame, useGrid)
        if frame == bagFrame and useGrid then
            wantFreeNavigation = true
            scheduleFix()
        end
    end)

    hooksecurefunc(SmartNavigation, "SelectButton", onButtonSelected)

    -- The arrow shows again when the bags close.
    bagFrame:HookScript("OnHide", function()
        updateSelectionMarker(nil)
    end)

    ns.RegisterEvent("MERCHANT_CLOSED", unblockAll)

    -- Combat is over: do what had to wait. ADDON_RESTRICTION_STATE_CHANGED comes when the
    -- game's restriction for addons turns on or off, PLAYER_REGEN_ENABLED when combat ends.
    local function onCombatEnded()
        if not waitingForCombat or not canUseNavigation() then
            return
        end
        waitingForCombat = false
        if not ns.IsAtMerchant() then
            unblockAll()
        end
        if ns.Refresh then
            ns.Refresh() -- lays out everything again, with the blocks and the cursor
        end
        scheduleFix()
    end
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", onCombatEnded)
    ns.RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function(restrictionType)
        if restrictionType == Enum.AddOnRestrictionType.Combat then
            -- During the event itself the game always answers that no restriction applies, so the
            -- check is made one frame later.
            C_Timer.After(0, onCombatEnded)
        end
    end)
end)
