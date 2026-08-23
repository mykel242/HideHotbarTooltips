-- HideBarTooltips
-- Hides the tooltips that appear when you mouse over an action, pet or stance
-- bar button, and nothing else. Bag items, equipped gear, spellbook, quest
-- tracker, unit frames, etc. all keep their tooltips.
--
-- How it works: each bar populates its mouseover tooltip through a distinct
-- GameTooltip method -- SetAction for the action bars, SetPetAction for the
-- pet bar, SetShapeshift for the stance bar. Bags use SetBagItem, gear uses
-- SetInventoryItem, the spellbook uses SetSpellBookItem. Hooking only the
-- three bar methods therefore targets those bars exclusively, with no
-- filtering and no collateral damage.

local ADDON_NAME, ns = ...
local L = ns.L

local PREFIX = "|cff33ff99" .. L.PREFIX .. ":|r "

-- The three whens, stored verbatim in SavedVariables.
local ON, OFF, AUTO = "on", "off", "auto"
ns.ON, ns.OFF, ns.AUTO = ON, OFF, AUTO

-- The three whats. Each entry maps a bar to the GameTooltip method that
-- fills its tooltip, and to the call that rebuilds one we hid. The rebuild
-- takes the id straight from the hook's own arguments rather than digging it
-- back out of the button, which is both simpler and immune to whatever any
-- given bar addon stores on its frames.
local BARS = {
    {
        key = "action",
        method = "SetAction",
        rebuild = function(id) GameTooltip:SetAction(id) end,
        label = L.BAR_ACTION,
    },
    {
        key = "pet",
        method = "SetPetAction",
        rebuild = function(id) GameTooltip:SetPetAction(id) end,
        label = L.BAR_PET,
    },
    {
        key = "stance",
        method = "SetShapeshift",
        rebuild = function(id) GameTooltip:SetShapeshift(id) end,
        label = L.BAR_STANCE,
    },
}
ns.BARS = BARS

-- Runtime state, kept as plain locals because shouldHide runs on every
-- bar mouseover. `mode` defaults to ON so tooltips are already suppressed
-- in the window between this file running and SavedVariables arriving at
-- ADDON_LOADED. `inCombat` is driven by the regen events below rather than
-- polled, so the mouseover path and the combat-transition path can never
-- disagree about what combat state we are in.
local mode = ON
local covered = { action = true, pet = true, stance = true }
local inCombat = false

-- What the tooltip is currently showing, when it belongs to one of our bars:
-- { bar, id, owner, hidden }. Remembered so a combat transition can act on
-- the button the cursor is already parked on -- the hooks only fire when a
-- tooltip is built, and hovering in place never rebuilds one.
local tracked

-- Set while we are the ones calling Hide(), so the OnHide hook below can
-- tell our suppression apart from the tooltip genuinely going away.
local muting = false

local function shouldHide(barKey)
    if not covered[barKey] then return false end
    if mode == ON then return true end
    if mode == AUTO then return inCombat end
    return false
end

local function hideTooltip()
    muting = true
    GameTooltip:Hide()
    muting = false
end

-- Post-hooks: each fires after the tooltip has been filled with the button's
-- info. hooksecurefunc can't taint the secure path, so this is safe in and
-- out of combat.
for _, bar in ipairs(BARS) do
    local barKey = bar.key
    hooksecurefunc(GameTooltip, bar.method, function(self, id)
        local hide = shouldHide(barKey)
        if hide then
            hideTooltip()
        end
        -- Recorded after the Hide so the OnHide hook doesn't immediately
        -- clear what we just wrote.
        tracked = { bar = bar, id = id, owner = self:GetOwner(), hidden = hide }
    end)
end

-- The tooltip moving off a button, or being taken over by a bag slot or unit
-- frame, invalidates everything we remembered about it.
GameTooltip:HookScript("OnHide", function()
    if not muting then
        tracked = nil
    end
end)

-- Combat starting or ending while the cursor is already sitting on a button
-- is the one case the hooks cannot see for themselves.
local function onCombatChanged()
    if not tracked then return end

    local hide = shouldHide(tracked.bar.key)

    if hide and not tracked.hidden then
        -- A tooltip is up and nothing is going to rebuild it.
        hideTooltip()
        tracked.hidden = true
    elseif not hide and tracked.hidden then
        -- Combat ended and the cursor never left, so rebuild what we hid
        -- instead of making the player jiggle the mouse to get the tooltip
        -- back. Best effort: if anything about the button changed meanwhile,
        -- the next real mouseover corrects it.
        local owner = tracked.owner
        if owner and owner.IsMouseOver and owner:IsMouseOver() then
            GameTooltip_SetDefaultAnchor(GameTooltip, owner)
            -- Re-enters the hook above, which refreshes `tracked` for us.
            tracked.bar.rebuild(tracked.id)
        end
    end
end

-- Comma-joined list of the bars currently selected, for status output.
local function coveredList()
    local names = {}
    for _, bar in ipairs(BARS) do
        if covered[bar.key] then
            names[#names + 1] = bar.label
        end
    end
    if #names == 0 then return nil end
    return table.concat(names, ", ")
end

function ns.Describe()
    local when
    if mode == ON then
        when = L.STATUS_ON
    elseif mode == OFF then
        when = L.STATUS_OFF
    else
        when = L.STATUS_AUTO:format(inCombat and L.AUTO_IN_COMBAT or L.AUTO_OUT_OF_COMBAT)
    end

    local list = coveredList()
    if mode == OFF then
        return when
    elseif list then
        return when .. " " .. L.STATUS_BARS:format(list)
    end
    return when .. " " .. L.STATUS_BARS_NONE
end

function ns.GetMode()
    return mode
end

-- Every write goes through here. The slash command and the compartment are
-- reachable before ADDON_LOADED only in odd cases, but an indexing error is
-- a rotten way to find that out.
local function saved()
    HideBarTooltipsDB = HideBarTooltipsDB or {}
    HideBarTooltipsDB.bars = HideBarTooltipsDB.bars or {}
    ns.db = HideBarTooltipsDB
    return HideBarTooltipsDB
end

-- Applied by the settings panel and the slash command alike. `fromOptions`
-- tells us the Settings object already holds the new value, so we must not
-- write it back and re-enter its change callback.
function ns.SetMode(newMode, fromOptions)
    if newMode ~= ON and newMode ~= OFF and newMode ~= AUTO then return end
    mode = newMode
    saved().mode = newMode
    if not fromOptions and ns.PushMode then
        ns.PushMode(newMode)
    end
    onCombatChanged()
end

function ns.IsCovered(barKey)
    return covered[barKey] and true or false
end

function ns.SetCovered(barKey, value)
    if covered[barKey] == nil then return end
    covered[barKey] = value and true or false
    saved().bars[barKey] = covered[barKey]
    onCombatChanged()
end

-- Left-clicking the addon compartment walks the three modes in the order a
-- player is most likely to want them.
function ns.CycleMode()
    local next_ = (mode == ON and AUTO) or (mode == AUTO and OFF) or ON
    ns.SetMode(next_)
    print(PREFIX .. ns.Describe())
end

local function printUsage()
    print(PREFIX .. L.USAGE_HEADER)
    local rows = {
        { "/hbt",        L.USAGE_TOGGLE },
        { "/hbt on",     L.USAGE_ON },
        { "/hbt off",    L.USAGE_OFF },
        { "/hbt auto",   L.USAGE_AUTO },
        { "/hbt status", L.USAGE_STATUS },
        { "/hbt config", L.USAGE_CONFIG },
        { "/hbt help",   L.USAGE_HELP },
    }
    for _, row in ipairs(rows) do
        print(("  |cffffd100%-12s|r %s"):format(row[1], row[2]))
    end
end

-- Fold older layouts forward so players who upgrade keep what they had
-- instead of being silently reset: 1.0.x stored a boolean `enabled`, and
-- 1.1.x stored `mode` with no per-bar selection.
local function loadSettings()
    HideBarTooltipsDB = HideBarTooltipsDB or {}
    local db = HideBarTooltipsDB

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

    -- Upgrading from 1.1.x: that version only ever hid the action bars, but
    -- covering the pet and stance bars is what someone installing this addon
    -- asked for, so new bars default on rather than off.
    db.bars = db.bars or {}
    for _, bar in ipairs(BARS) do
        if db.bars[bar.key] == nil then
            db.bars[bar.key] = true
        end
        covered[bar.key] = db.bars[bar.key] and true or false
    end

    mode = db.mode
    ns.db = db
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
        -- Options.lua loads after this file, so its registrar exists by the
        -- time the event fires -- but it needs the saved variables that were
        -- only just read above.
        if ns.RegisterOptions then
            ns.RegisterOptions()
        end
        loader:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
        onCombatChanged()
    else
        inCombat = false
        onCombatChanged()
    end
end)

-- /hbt with no argument keeps the 1.0.x behaviour of flipping tooltips on and
-- off, which also gives auto mode a one-word exit.
SLASH_HIDEBARTOOLTIPS1 = "/hbt"
SLASH_HIDEBARTOOLTIPS2 = "/hidebartooltips"
-- Kept from the HideHotbarTooltips name this addon shipped under through
-- 1.2.0, so the handful of people who already had muscle memory for it are
-- not left typing at nothing.
SLASH_HIDEBARTOOLTIPS3 = "/hht"
SlashCmdList["HIDEBARTOOLTIPS"] = function(msg)
    local cmd = strtrim(msg or ""):lower()

    if cmd == "" then
        ns.SetMode(mode == OFF and ON or OFF)
        print(PREFIX .. ns.Describe())
    elseif cmd == ON or cmd == OFF or cmd == AUTO then
        ns.SetMode(cmd)
        print(PREFIX .. ns.Describe())
    elseif cmd == "status" then
        print(PREFIX .. ns.Describe())
    elseif cmd == "config" or cmd == "options" or cmd == "opts" then
        if not (ns.OpenOptions and ns.OpenOptions()) then
            print(PREFIX .. L.OPTIONS_UNAVAILABLE)
        end
    elseif cmd == "help" or cmd == "?" then
        printUsage()
    else
        print(PREFIX .. L.UNKNOWN_ARG:format(cmd))
        printUsage()
    end
end
