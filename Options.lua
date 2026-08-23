-- HideHotbarTooltips -- settings panel and addon compartment
--
-- Uses the Settings API added in 10.0: a vertical layout category, which
-- Blizzard lays out for us, so the panel looks like the rest of the game's
-- options rather than like an addon's idea of them.
--
-- Settings objects are bound directly to the saved-variables tables, so the
-- panel writes straight to disk. The runtime copies the core keeps for the
-- mouseover path are refreshed through the change callbacks below.

local ADDON_NAME, ns = ...
local L = ns.L

local category
local modeSetting

-- Registered from the core's ADDON_LOADED handler, which is the first moment
-- ns.db exists -- the settings below bind to that table by reference, so it
-- has to be the real saved-variables table and not a placeholder.
function ns.RegisterOptions()
    -- Classic clients and anything predating 10.0 have no Settings API. The
    -- addon is fully usable from slash commands without a panel, so degrade
    -- rather than error.
    if not (Settings and Settings.RegisterVerticalLayoutCategory) then
        return
    end

    category = Settings.RegisterVerticalLayoutCategory(L.PREFIX)
    Settings.RegisterAddOnCategory(category)

    -- When to hide.
    modeSetting = Settings.RegisterAddOnSetting(
        category,
        ADDON_NAME .. "_mode",  -- must be unique across every loaded addon
        "mode",
        ns.db,
        "string",
        L.OPT_MODE_NAME,
        ns.ON
    )

    local function modeOptions()
        local container = Settings.CreateControlTextContainer()
        container:Add(ns.ON,   L.OPT_MODE_ON,   L.OPT_MODE_ON_TIP)
        container:Add(ns.AUTO, L.OPT_MODE_AUTO, L.OPT_MODE_AUTO_TIP)
        container:Add(ns.OFF,  L.OPT_MODE_OFF,  L.OPT_MODE_OFF_TIP)
        return container:GetData()
    end

    Settings.CreateDropdown(category, modeSetting, modeOptions, L.OPT_MODE_TIP)
    modeSetting:SetValueChangedCallback(function(setting)
        -- fromOptions: the Settings object already holds the value, so the
        -- core must not push it back and re-enter this callback.
        ns.SetMode(setting:GetValue(), true)
    end)

    -- Which bars it applies to.
    local labels = {
        action = { L.OPT_ACTION_NAME, L.OPT_ACTION_TIP },
        pet    = { L.OPT_PET_NAME,    L.OPT_PET_TIP },
        stance = { L.OPT_STANCE_NAME, L.OPT_STANCE_TIP },
    }

    for _, bar in ipairs(ns.BARS) do
        local key = bar.key
        local setting = Settings.RegisterAddOnSetting(
            category,
            ADDON_NAME .. "_bar_" .. key,
            key,
            ns.db.bars,
            "boolean",
            labels[key][1],
            true
        )
        Settings.CreateCheckbox(category, setting, labels[key][2])
        setting:SetValueChangedCallback(function(s)
            ns.SetCovered(key, s:GetValue())
        end)
    end
end

-- Called by the core when a slash command changes the mode, so the panel
-- doesn't sit there showing a stale value.
function ns.PushMode(newMode)
    if modeSetting and modeSetting:GetValue() ~= newMode then
        modeSetting:SetValue(newMode)
    end
end

function ns.OpenOptions()
    if not (category and Settings and Settings.OpenToCategory) then
        return false
    end
    -- OpenToCategory has been documented taking both a category table and a
    -- category ID; GetID exists on the modern object, so prefer it and fall
    -- back rather than betting on one shape.
    Settings.OpenToCategory(category.GetID and category:GetID() or category)
    return true
end

--------------------------------------------------------------------------
-- Addon compartment (the addon button list on the minimap)
--------------------------------------------------------------------------

-- The compartment passes its arguments differently across patches -- the
-- click handler's second argument has been both a button-name string and a
-- table carrying it as .buttonName, and the frame to anchor a tooltip to has
-- moved position. Rather than betting on one shape, pick the arguments out
-- by what they look like.

local function buttonName(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "string" then
            return value
        elseif type(value) == "table" and type(value.buttonName) == "string" then
            return value.buttonName
        end
    end
end

local function anchorFrame(...)
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if type(value) == "table" and type(value.IsObjectType) == "function" then
            local ok, isFrame = pcall(value.IsObjectType, value, "Frame")
            if ok and isFrame then
                return value
            end
        end
    end
    return UIParent
end

function HideHotbarTooltips_OnAddonCompartmentClick(...)
    if buttonName(select(2, ...)) == "RightButton" then
        ns.OpenOptions()
    else
        ns.CycleMode()
    end
end

function HideHotbarTooltips_OnAddonCompartmentEnter(...)
    GameTooltip:SetOwner(anchorFrame(select(2, ...)), "ANCHOR_LEFT")
    GameTooltip:AddLine(L.PREFIX)
    GameTooltip:AddLine(ns.Describe(), 1, 1, 1, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.COMPARTMENT_LEFT)
    GameTooltip:AddLine(L.COMPARTMENT_RIGHT)
    GameTooltip:Show()
end

function HideHotbarTooltips_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
