-- HideHotbarTooltips -- localisation
--
-- enUS below is the source of truth: every key the addon uses is defined
-- here. Translations are layered on top of it, and anything a translation
-- leaves out falls back to the English text, so a partial translation is
-- safe to ship -- untranslated lines stay readable instead of surfacing as
-- raw keys in chat.

local _, ns = ...

local enUS = {
    -- Chat prefix. Coloured by the addon, so no escape codes here.
    PREFIX = "Hide Hotbar Tooltips",

    -- Reported by /hht status and echoed when the mode changes.
    STATUS_ON   = "hotbar tooltips are |cffff5555hidden|r.",
    STATUS_OFF  = "hotbar tooltips are |cff55ff55shown|r.",
    STATUS_AUTO = "hotbar tooltips are hidden |cffffd100in combat only|r -- %s.",

    -- Substituted into STATUS_AUTO's %s to say which half of auto mode is
    -- in effect at the moment the status is asked for.
    AUTO_IN_COMBAT     = "|cffff5555hidden|r right now, in combat",
    AUTO_OUT_OF_COMBAT = "|cff55ff55shown|r right now, out of combat",

    -- /hht help, and the response to an argument we don't recognise.
    USAGE_HEADER = "usage:",
    USAGE_TOGGLE = "toggle between hidden and shown",
    USAGE_ON     = "always hide hotbar tooltips",
    USAGE_OFF    = "always show hotbar tooltips",
    USAGE_AUTO   = "hide hotbar tooltips only while in combat",
    USAGE_STATUS = "report the current setting",
    USAGE_HELP   = "show this list",
    UNKNOWN_ARG  = "unknown option |cffff5555%s|r.",
}

-- Add a language by dropping a table in here keyed by the string GetLocale()
-- returns on that client: deDE, esES, esMX, frFR, itIT, koKR, ptBR, ruRU,
-- zhCN, zhTW. Partial tables are fine -- see the fallback note above.
--
-- Two things must survive translation:
--   * |cffRRGGBB ... |r colour pairs, kept balanced;
--   * %s placeholders, kept in the same order the English string uses them.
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
