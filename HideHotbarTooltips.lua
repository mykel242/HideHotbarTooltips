-- HideHotbarTooltips
-- Hides the tooltip that appears when you mouse over an action bar button,
-- and nothing else. Bag items, equipped gear, spellbook, quest tracker, unit
-- frames, etc. all keep their tooltips.
--
-- How it works: action bar buttons populate their mouseover tooltip by calling
-- GameTooltip:SetAction(slot). Bags use SetBagItem, gear uses SetInventoryItem,
-- spellbook uses SetSpellBookItem, and so on -- so hooking SetAction lets us
-- target hotbar tooltips exclusively without collateral damage.

local ADDON_NAME = ...

-- Runtime state. Defaults to enabled until SavedVariables load in.
local enabled = true

-- Post-hook: fires after the tooltip has been filled with the action's info,
-- then immediately hides it. hooksecurefunc can't taint the secure path, so
-- this is safe in and out of combat.
hooksecurefunc(GameTooltip, "SetAction", function(self)
    if enabled then
        self:Hide()
    end
end)

-- Persist the on/off choice across sessions.
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, name)
    if name ~= ADDON_NAME then return end
    HideHotbarTooltipsDB = HideHotbarTooltipsDB or {}
    if HideHotbarTooltipsDB.enabled == nil then
        HideHotbarTooltipsDB.enabled = true
    end
    enabled = HideHotbarTooltipsDB.enabled
    loader:UnregisterEvent("ADDON_LOADED")
end)

-- /hht to toggle hotbar tooltips on or off without disabling the addon.
SLASH_HIDEHOTBARTOOLTIPS1 = "/hht"
SlashCmdList["HIDEHOTBARTOOLTIPS"] = function()
    enabled = not enabled
    HideHotbarTooltipsDB.enabled = enabled
    print("|cff33ff99Hide Hotbar Tooltips:|r action bar tooltips are now "
        .. (enabled and "|cffff5555hidden|r" or "|cff55ff55shown|r") .. ".")
end
