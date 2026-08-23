-- luacheck configuration for a World of Warcraft addon.
--
-- The client runs Lua 5.1 with a large set of injected globals and no
-- filesystem, so the stock standard libraries are the wrong baseline on both
-- counts. `std` below starts from Lua 5.1 minus the pieces WoW removes, and
-- `read_globals` lists the client API this addon actually touches.

std = "lua51"

-- WoW strips these from the sandbox; referencing one is a bug, not a warning
-- we want to suppress.
not_globals = {
    "collectgarbage",
    "dofile",
    "load",
    "loadfile",
    "require",
}

-- Globals the addon defines on purpose. SavedVariables and the slash command
-- registration are global by necessity -- that is the interface the client
-- reads them through.
globals = {
    "HideBarTooltipsDB",
    "SLASH_HIDEBARTOOLTIPS1",
    "SLASH_HIDEBARTOOLTIPS2",
    "SLASH_HIDEBARTOOLTIPS3",
    "SlashCmdList",
    -- Named by ## AddonCompartmentFunc* in the TOC, so the client looks them
    -- up as globals by those exact names. Renaming one means editing the TOC.
    "HideBarTooltips_OnAddonCompartmentClick",
    "HideBarTooltips_OnAddonCompartmentEnter",
    "HideBarTooltips_OnAddonCompartmentLeave",
}

-- Client API. Keep this list to what is actually called: an unused entry here
-- is a silent licence to typo a function name that does not exist.
read_globals = {
    "CreateFrame",
    "GameTooltip",
    "GameTooltip_SetDefaultAnchor",
    "GetLocale",
    "Settings",
    "UIParent",
    "UnitAffectingCombat",
    "hooksecurefunc",
    "strtrim",
}

-- Every file is loaded by the client with (addonName, addonTable) as varargs.
files["*.lua"] = {
    max_line_length = 100,
}

-- The test harness fakes the client, so it defines the globals every other
-- file may only read, and deliberately reaches for _G and os.
files["tests/*.lua"] = {
    std = "lua51 + busted",
    globals = { "HideBarTooltips_OnAddonCompartmentClick" },
    read_globals = { "_G", "os", "loadfile", "setmetatable" },
    not_globals = {},
}
