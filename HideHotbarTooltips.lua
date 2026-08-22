-- HideHotbarTooltips
-- Hides the tooltip that appears when you mouse over an action bar button,
-- and nothing else. Bag items, equipped gear, spellbook, quest tracker, unit
-- frames, etc. all keep their tooltips.
--
-- How it works: action bar buttons populate their mouseover tooltip by calling
-- GameTooltip:SetAction(slot). Bags use SetBagItem, gear uses SetInventoryItem,
-- spellbook uses SetSpellBookItem, and so on -- so hooking SetAction lets us
-- target hotbar tooltips exclusively without collateral damage.

local ADDON_NAME, ns = ...
local L = ns.L

local PREFIX = "|cff33ff99" .. L.PREFIX .. ":|r "

-- The three settings, stored verbatim in SavedVariables.
local ON, OFF, AUTO = "on", "off", "auto"

-- Runtime state. `mode` defaults to ON so tooltips are already suppressed in
-- the window between this file running and SavedVariables arriving at
-- ADDON_LOADED. `inCombat` is driven by the regen events below rather than
-- polled, so the mouseover path and the combat-transition path can never
-- disagree about what combat state we are in.
local mode = ON
local inCombat = false

-- The action button whose tooltip we most recently suppressed. Remembered so
-- a combat transition can act on the button the cursor is already parked on;
-- the hook only fires when a tooltip is first built, and hovering in place
-- never rebuilds one.
local suppressed

local function shouldHide()
    if mode == ON then return true end
    if mode == AUTO then return inCombat end
    return false
end

-- Post-hook: fires after the tooltip has been filled with the action's info,
-- then immediately hides it. hooksecurefunc can't taint the secure path, so
-- this is safe in and out of combat.
hooksecurefunc(GameTooltip, "SetAction", function(self)
    if shouldHide() then
        suppressed = self:GetOwner()
        self:Hide()
    else
        suppressed = nil
    end
end)

-- Auto mode only: react to combat starting or ending while the cursor is
-- already sitting on a button, which is the one case the hook above cannot
-- see.
local function onCombatChanged()
    if mode ~= AUTO then return end

    if inCombat then
        -- A tooltip is up and nothing is going to rebuild it. Every action
        -- button, Blizzard's and every major bar addon's alike, records the
        -- slot it drives in `owner.action`, and that is what tells us this
        -- tooltip belongs to a hotbar rather than to a bag slot or unit
        -- frame that happens to be showing one.
        local owner = GameTooltip:GetOwner()
        if GameTooltip:IsShown() and owner and owner.action then
            suppressed = owner
            GameTooltip:Hide()
        end
    elseif suppressed and suppressed.action and suppressed:IsMouseOver() then
        -- Combat ended and the cursor never left the button, so rebuild what
        -- we hid instead of making the player jiggle the mouse to get the
        -- tooltip back. Best effort: if anything about the button changed in
        -- the meantime, the next real mouseover corrects it.
        GameTooltip_SetDefaultAnchor(GameTooltip, suppressed)
        GameTooltip:SetAction(suppressed.action)
        suppressed = nil
    end
end

local function describeMode()
    if mode == ON then return L.STATUS_ON end
    if mode == OFF then return L.STATUS_OFF end
    return L.STATUS_AUTO:format(inCombat and L.AUTO_IN_COMBAT or L.AUTO_OUT_OF_COMBAT)
end

local function setMode(newMode)
    mode = newMode
    -- Defensive: the slash command is reachable before ADDON_LOADED only in
    -- odd cases, but an indexing error is a rotten way to find that out.
    HideHotbarTooltipsDB = HideHotbarTooltipsDB or {}
    HideHotbarTooltipsDB.mode = newMode
    if newMode ~= AUTO then
        suppressed = nil
    end
    print(PREFIX .. describeMode())
end

local function printUsage()
    print(PREFIX .. L.USAGE_HEADER)
    local rows = {
        { "/hht",        L.USAGE_TOGGLE },
        { "/hht on",     L.USAGE_ON },
        { "/hht off",    L.USAGE_OFF },
        { "/hht auto",   L.USAGE_AUTO },
        { "/hht status", L.USAGE_STATUS },
        { "/hht help",   L.USAGE_HELP },
    }
    for _, row in ipairs(rows) do
        print(("  |cffffd100%-12s|r %s"):format(row[1], row[2]))
    end
end

-- Fold the 1.0.x boolean setting into the three-state one so players who
-- upgrade keep the choice they had instead of being silently reset.
local function loadSettings()
    HideHotbarTooltipsDB = HideHotbarTooltipsDB or {}
    local db = HideHotbarTooltipsDB

    if db.mode == nil then
        if db.enabled == nil then
            db.mode = ON
        else
            db.mode = db.enabled and ON or OFF
        end
        db.enabled = nil
    end

    -- A hand-edited or corrupted SavedVariables file shouldn't wedge the
    -- addon into a mode it can't describe.
    if db.mode ~= ON and db.mode ~= OFF and db.mode ~= AUTO then
        db.mode = ON
    end

    mode = db.mode
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_REGEN_DISABLED")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
loader:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        loadSettings()
        -- Catch a /reload issued mid-fight, which produces no regen event.
        inCombat = UnitAffectingCombat("player") and true or false
        loader:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
        onCombatChanged()
    else
        inCombat = false
        onCombatChanged()
    end
end)

-- /hht with no argument keeps the 1.0.x behaviour of flipping tooltips on and
-- off, which also gives auto mode a one-word exit.
SLASH_HIDEHOTBARTOOLTIPS1 = "/hht"
SLASH_HIDEHOTBARTOOLTIPS2 = "/hidehotbartooltips"
SlashCmdList["HIDEHOTBARTOOLTIPS"] = function(msg)
    local cmd = strtrim(msg or ""):lower()

    if cmd == "" then
        setMode(mode == OFF and ON or OFF)
    elseif cmd == ON or cmd == OFF or cmd == AUTO then
        setMode(cmd)
    elseif cmd == "status" then
        print(PREFIX .. describeMode())
    elseif cmd == "help" or cmd == "?" then
        printUsage()
    else
        print(PREFIX .. L.UNKNOWN_ARG:format(cmd))
        printUsage()
    end
end
