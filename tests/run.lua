-- Behaviour tests for HideHotbarTooltips.
--
-- The addon's logic is a small state machine -- when to hide, which bars,
-- what a combat transition does to a tooltip already on screen -- and none
-- of that needs a running client to check. This file stubs the handful of
-- Blizzard functions the addon touches, loads the real source files
-- unmodified, and drives them.
--
-- What this does NOT prove: that the stubbed API matches the real one. That
-- is what loading it in the client is for. It proves the logic on top.
--
-- Run: lua tests/run.lua   (from the repository root)

local unpack = table.unpack or unpack -- luacheck: ignore

local failures, checks = 0, 0

local function check(ok, label)
    checks = checks + 1
    if not ok then
        failures = failures + 1
        print("  FAIL  " .. label)
    end
end

local function eq(got, want, label)
    check(got == want, ("%s (got %s, want %s)"):format(label, tostring(got), tostring(want)))
end

--------------------------------------------------------------------------
-- Stubbed client API
--------------------------------------------------------------------------

-- Builds a complete, isolated fake client so each scenario starts clean --
-- the addon installs hooks at file scope, so a shared GameTooltip would
-- accumulate one set of hooks per scenario and quietly change behaviour.
local function newClient(savedVariables, withSettings)
    local client = { printed = {}, combat = false, mouseOver = true }

    local tooltip = { shown = false, owner = nil, content = nil, onHide = {} }
    function tooltip:Hide()
        if self.shown then
            self.shown = false
            for _, fn in ipairs(self.onHide) do fn(self) end
        end
    end
    function tooltip:Show() self.shown = true end
    function tooltip:IsShown() return self.shown end
    function tooltip:GetOwner() return self.owner end
    function tooltip:SetOwner(frame) self.owner = frame end
    function tooltip.AddLine() end
    function tooltip:HookScript(name, fn)
        if name == "OnHide" then self.onHide[#self.onHide + 1] = fn end
    end
    function tooltip:SetAction(id) self.shown = true; self.content = { "action", id } end
    function tooltip:SetPetAction(id) self.shown = true; self.content = { "pet", id } end
    function tooltip:SetShapeshift(id) self.shown = true; self.content = { "stance", id } end
    client.tooltip = tooltip

    -- A hotbar button. IsObjectType is what the compartment helper sniffs for.
    function client.button(id)
        return {
            action = id,
            IsMouseOver = function() return client.mouseOver end,
            IsObjectType = function(_, kind) return kind == "Frame" end,
            GetID = function() return id end,
        }
    end

    local env = {}

    env.GameTooltip = tooltip
    env.UIParent = { IsObjectType = function() return true end }
    env.GetLocale = function() return "enUS" end
    env.UnitAffectingCombat = function() return client.combat end
    env.strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
    env.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        client.printed[#client.printed + 1] = table.concat(parts, " ")
    end
    env.GameTooltip_SetDefaultAnchor = function(tip, owner) tip:SetOwner(owner) end
    env.SlashCmdList = {}

    env.hooksecurefunc = function(tbl, name, post)
        local orig = tbl[name]
        tbl[name] = function(...)
            local results = { orig(...) }
            post(...)
            return unpack(results)
        end
    end

    env.CreateFrame = function()
        local frame = { events = {} }
        function frame:RegisterEvent(e) self.events[e] = true end
        function frame:UnregisterEvent(e) self.events[e] = nil end
        function frame:SetScript(_, fn) self.onEvent = fn end
        client.frame = frame
        return frame
    end

    -- A minimal stand-in for the Settings API: enough to prove the panel
    -- registers, binds to the saved-variables table, and round-trips a value.
    if withSettings then
        local settings = {}
        client.settings = settings
        env.Settings = {
            RegisterVerticalLayoutCategory = function(name)
                return { name = name, GetID = function() return 42 end }
            end,
            RegisterAddOnCategory = function() end,
            CreateControlTextContainer = function()
                local c = { data = {} }
                function c:Add(value, label) self.data[#self.data + 1] = { value, label } end
                function c:GetData() return self.data end
                return c
            end,
            CreateDropdown = function() end,
            CreateCheckbox = function() end,
            OpenToCategory = function(id) client.openedTo = id end,
            RegisterAddOnSetting = function(_, variable, key, tbl, _, _, default)
                if tbl[key] == nil then tbl[key] = default end
                -- The real Settings object caches its value and repaints the
                -- control from that cache; it does not re-read the table. A
                -- stub that reads through would hide a desynced panel, so
                -- this one caches too.
                local cached = tbl[key]
                local s = { variable = variable }
                function s.GetValue() return cached end
                function s:SetValue(v)
                    cached = v
                    tbl[key] = v
                    if self.callback then self.callback(self) end
                end
                function s:SetValueChangedCallback(fn) self.callback = fn end
                settings[variable] = s
                return s
            end,
        }
    end

    env.HideHotbarTooltipsDB = savedVariables

    -- Load the real source, in TOC order, sharing one addon namespace.
    --
    -- Sandboxing a chunk differs by version and there is no overlap: 5.1
    -- (what the client runs) has setfenv and ignores extra loadfile
    -- arguments, while 5.2+ dropped setfenv in favour of loadfile's env
    -- parameter. Getting this wrong is silent -- the chunk simply runs
    -- against the real globals and every stub is ignored.
    local function loadInto(file)
        if setfenv then
            local chunk = assert(loadfile(file))
            setfenv(chunk, env)
            return chunk
        end
        return assert(loadfile(file, "t", env))
    end

    local ns = {}
    setmetatable(env, { __index = _G })
    for _, file in ipairs({ "Locales.lua", "HideHotbarTooltips.lua", "Options.lua" }) do
        loadInto(file)("HideHotbarTooltips", ns)
    end

    client.env, client.ns = env, ns
    client.fire = function(event, arg) client.frame.onEvent(client.frame, event, arg) end
    client.load = function() client.fire("ADDON_LOADED", "HideHotbarTooltips") end
    client.slash = function(msg) env.SlashCmdList["HIDEHOTBARTOOLTIPS"](msg) end
    client.hover = function(bar, id)
        local method = ({ action = "SetAction", pet = "SetPetAction", stance = "SetShapeshift" })[bar]
        tooltip:SetOwner(client.button(id))
        tooltip[method](tooltip, id)
    end
    client.enterCombat = function() client.combat = true; client.fire("PLAYER_REGEN_DISABLED") end
    client.leaveCombat = function() client.combat = false; client.fire("PLAYER_REGEN_ENABLED") end
    return client
end

local function scenario(name, savedVariables, withSettings, body)
    local client = newClient(savedVariables, withSettings)
    client.load()
    print(name)
    body(client)
end

--------------------------------------------------------------------------

scenario("fresh install hides every bar", nil, false, function(c)
    eq(c.ns.GetMode(), "on", "defaults to on")
    for _, bar in ipairs({ "action", "pet", "stance" }) do
        c.hover(bar, 1)
        eq(c.tooltip:IsShown(), false, bar .. " tooltip hidden")
    end
end)

scenario("1.0.x boolean migrates", { enabled = false }, false, function(c)
    eq(c.ns.GetMode(), "off", "enabled=false becomes off")
    eq(c.env.HideHotbarTooltipsDB.enabled, nil, "old key cleared")
    c.hover("action", 1)
    eq(c.tooltip:IsShown(), true, "tooltip left alone")
end)

scenario("1.0.x enabled=true migrates", { enabled = true }, false, function(c)
    eq(c.ns.GetMode(), "on", "enabled=true becomes on")
end)

scenario("1.1.x mode-only gains bar defaults", { mode = "auto" }, false, function(c)
    eq(c.ns.GetMode(), "auto", "mode preserved")
    for _, bar in ipairs({ "action", "pet", "stance" }) do
        eq(c.ns.IsCovered(bar), true, bar .. " defaults to covered")
    end
end)

scenario("corrupt mode falls back", { mode = "banana" }, false, function(c)
    eq(c.ns.GetMode(), "on", "unknown mode reset to on")
end)

scenario("auto mode follows combat", { mode = "auto" }, false, function(c)
    c.hover("action", 5)
    eq(c.tooltip:IsShown(), true, "shown out of combat")
    c.enterCombat()
    c.hover("action", 5)
    eq(c.tooltip:IsShown(), false, "hidden in combat")
end)

scenario("combat starting under the cursor hides", { mode = "auto" }, false, function(c)
    c.hover("pet", 3)
    eq(c.tooltip:IsShown(), true, "up before the pull")
    c.enterCombat()
    eq(c.tooltip:IsShown(), false, "hidden when combat starts")
end)

scenario("combat ending under the cursor restores", { mode = "auto" }, false, function(c)
    c.enterCombat()
    c.hover("stance", 2)
    eq(c.tooltip:IsShown(), false, "hidden during combat")
    c.leaveCombat()
    eq(c.tooltip:IsShown(), true, "rebuilt when combat ends")
    eq(c.tooltip.content[1], "stance", "rebuilt through the right method")
    eq(c.tooltip.content[2], 2, "rebuilt with the original id")
end)

scenario("no restore once the cursor has moved", { mode = "auto" }, false, function(c)
    c.enterCombat()
    c.hover("action", 7)
    c.mouseOver = false
    c.leaveCombat()
    eq(c.tooltip:IsShown(), false, "stays hidden when the mouse left")
end)

scenario("per-bar coverage is independent", nil, false, function(c)
    c.ns.SetCovered("pet", false)
    c.hover("pet", 1)
    eq(c.tooltip:IsShown(), true, "pet bar opted out")
    c.hover("action", 1)
    eq(c.tooltip:IsShown(), false, "action bars still covered")
    eq(c.env.HideHotbarTooltipsDB.bars.pet, false, "persisted")
end)

scenario("slash commands", nil, false, function(c)
    c.slash("off")
    eq(c.ns.GetMode(), "off", "/hht off")
    c.slash("")
    eq(c.ns.GetMode(), "on", "bare /hht toggles back on")
    c.slash("")
    eq(c.ns.GetMode(), "off", "and off again")
    c.slash("auto")
    eq(c.ns.GetMode(), "auto", "/hht auto")
    c.slash("  AUTO  ")
    eq(c.ns.GetMode(), "auto", "trimmed and lowercased")
    local before = #c.printed
    c.slash("wat")
    check(#c.printed > before + 1, "unknown argument prints usage")
    c.slash("status")
    check(c.printed[#c.printed]:find("combat"), "status describes auto mode")
end)

scenario("bare /hht leaves auto mode", { mode = "auto" }, false, function(c)
    c.slash("")
    eq(c.ns.GetMode(), "off", "auto toggles to off, not back to auto")
end)

scenario("degrades without the Settings API", nil, false, function(c)
    local before = #c.printed
    c.slash("config")
    check(#c.printed == before + 1, "reports the panel is unavailable")
    check(c.printed[#c.printed]:find("not available"), "with the right message")
end)

scenario("settings panel binds to saved variables", nil, true, function(c)
    local modeSetting = c.settings["HideHotbarTooltips_mode"]
    check(modeSetting ~= nil, "mode setting registered")
    eq(modeSetting:GetValue(), "on", "reads the saved value")

    -- Panel -> addon.
    modeSetting:SetValue("auto")
    eq(c.ns.GetMode(), "auto", "changing the dropdown updates the addon")

    -- Addon -> panel.
    c.slash("off")
    eq(modeSetting:GetValue(), "off", "slash command updates the dropdown")
    eq(c.env.HideHotbarTooltipsDB.mode, "off", "and the saved variable")

    local petSetting = c.settings["HideHotbarTooltips_bar_pet"]
    check(petSetting ~= nil, "pet checkbox registered")
    petSetting:SetValue(false)
    eq(c.ns.IsCovered("pet"), false, "unchecking stops covering the pet bar")

    c.slash("config")
    eq(c.openedTo, 42, "/hht config opens the panel")
end)

scenario("compartment click cycles and opens", nil, true, function(c)
    c.env.HideHotbarTooltips_OnAddonCompartmentClick("HideHotbarTooltips", "LeftButton")
    eq(c.ns.GetMode(), "auto", "left-click on -> auto")
    c.env.HideHotbarTooltips_OnAddonCompartmentClick("HideHotbarTooltips", "LeftButton")
    eq(c.ns.GetMode(), "off", "auto -> off")
    c.env.HideHotbarTooltips_OnAddonCompartmentClick("HideHotbarTooltips", "LeftButton")
    eq(c.ns.GetMode(), "on", "off -> on")

    -- The newer argument shape: a table carrying the button name.
    c.env.HideHotbarTooltips_OnAddonCompartmentClick("HideHotbarTooltips", { buttonName = "RightButton" })
    eq(c.openedTo, 42, "right-click opens settings whichever shape the arg takes")

    c.env.HideHotbarTooltips_OnAddonCompartmentEnter("HideHotbarTooltips", c.button(1))
    eq(c.tooltip:IsShown(), true, "hover shows a tooltip")
    c.env.HideHotbarTooltips_OnAddonCompartmentLeave()
    eq(c.tooltip:IsShown(), false, "leaving hides it")
end)

--------------------------------------------------------------------------

print("")
print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
