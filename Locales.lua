-- HideHotbarTooltips -- localisation
--
-- enUS below is the source of truth: every key the addon uses is defined
-- here. Translations are layered on top of it, and anything a translation
-- leaves out falls back to the English text, so a partial translation is
-- safe to ship -- untranslated lines stay readable instead of surfacing as
-- raw keys in chat.

local _, ns = ...

local enUS = {
    -- Chat prefix and the name shown in the settings list. Coloured by the
    -- addon, so no escape codes here.
    PREFIX = "Hide Hotbar Tooltips",

    -- Bar names, used in status output and built into the option labels.
    BAR_ACTION = "action bars",
    BAR_PET    = "pet bar",
    BAR_STANCE = "stance bar",

    -- Reported by /hht status and echoed when the mode changes.
    STATUS_ON   = "hotbar tooltips are |cffff5555hidden|r.",
    STATUS_OFF  = "hotbar tooltips are |cff55ff55shown|r.",
    STATUS_AUTO = "hotbar tooltips are hidden |cffffd100in combat only|r -- %s.",

    -- Substituted into STATUS_AUTO's %s to say which half of auto mode is
    -- in effect at the moment the status is asked for.
    AUTO_IN_COMBAT     = "|cffff5555hidden|r right now, in combat",
    AUTO_OUT_OF_COMBAT = "|cff55ff55shown|r right now, out of combat",

    -- Which bars the setting applies to. %s is a comma-joined list built
    -- from the BAR_* names above.
    STATUS_BARS      = "covering %s.",
    STATUS_BARS_NONE = "|cffff5555no bars are selected|r, so nothing is hidden.",

    -- /hht help, and the response to an argument we don't recognise.
    USAGE_HEADER = "usage:",
    USAGE_TOGGLE = "toggle between hidden and shown",
    USAGE_ON     = "always hide hotbar tooltips",
    USAGE_OFF    = "always show hotbar tooltips",
    USAGE_AUTO   = "hide hotbar tooltips only while in combat",
    USAGE_STATUS = "report the current setting",
    USAGE_CONFIG = "open the settings panel",
    USAGE_HELP   = "show this list",
    UNKNOWN_ARG  = "unknown option |cffff5555%s|r.",

    -- Settings panel. Names are the control labels; TIP strings are the
    -- mouseover tooltips beneath them.
    OPT_MODE_NAME = "Hide tooltips",
    OPT_MODE_TIP  = "When hotbar tooltips should be suppressed.",
    OPT_MODE_ON       = "Always",
    OPT_MODE_ON_TIP   = "Hotbar tooltips never appear.",
    OPT_MODE_AUTO     = "In combat only",
    OPT_MODE_AUTO_TIP = "Tooltips are available while you read your bars out of "
        .. "combat, and out of the way once a fight starts.",
    OPT_MODE_OFF      = "Never",
    OPT_MODE_OFF_TIP  = "Hotbar tooltips behave normally. The addon stays loaded.",

    OPT_ACTION_NAME = "Action bars",
    OPT_ACTION_TIP  = "The main action bars, including bars supplied by "
        .. "Bartender, Dominos and ElvUI.",
    OPT_PET_NAME    = "Pet bar",
    OPT_PET_TIP     = "The pet command bar shown by hunters, warlocks, death "
        .. "knights and anyone driving a controlled unit.",
    OPT_STANCE_NAME = "Stance bar",
    OPT_STANCE_TIP  = "The stance, form, aura, presence and stealth bar.",

    -- Addon compartment (the button list on the minimap).
    COMPARTMENT_LEFT  = "|cffffd100Left-click|r  cycle when tooltips are hidden",
    COMPARTMENT_RIGHT = "|cffffd100Right-click|r  open settings",

    -- Shown if the client has no Settings API to register a panel with.
    OPTIONS_UNAVAILABLE = "the settings panel is not available on this client.",
}

-- Add a language by dropping a table in here keyed by the string GetLocale()
-- returns on that client: deDE, esES, esMX, frFR, itIT, koKR, ptBR, ruRU,
-- zhCN, zhTW. Partial tables are fine -- see the fallback note above.
--
-- Two things must survive translation:
--   * |cffRRGGBB ... |r colour pairs, kept balanced;
--   * %s placeholders, kept in the same order the English string uses them.
--
-- Command words (on, off, auto, status, config, help) are deliberately not
-- localised: they are typed input, and translating them would break every
-- guide, macro and forum post that references them.
local translations = {
}

local L = setmetatable({}, {
    __index = function(_, key)
        -- Second-level fallback: a key that exists in neither the active
        -- translation nor enUS returns its own name, which shows up as an
        -- obvious typo in chat rather than erroring inside string.format.
        return enUS[key] or key
    end,
})

for key, text in pairs(translations[GetLocale()] or {}) do
    L[key] = text
end

ns.L = L
