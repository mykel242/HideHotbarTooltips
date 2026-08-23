# Localization

There are two separate layers, and adding a language means touching both.

## 1. In-game strings — `Locales.lua`

`enUS` in that file is the source of truth: every key the addon uses is
defined there. To add a language, add a table to `translations` keyed by what
`GetLocale()` returns on that client:

```lua
local translations = {
    deDE = {
        STATUS_ON = "Aktionsleisten-Tooltips sind |cffff5555ausgeblendet|r.",
    },
}
```

Valid keys: `deDE`, `esES`, `esMX`, `frFR`, `itIT`, `koKR`, `ptBR`, `ruRU`,
`zhCN`, `zhTW`.

**Partial tables are fine.** Anything a translation omits falls back to the
English string, so a language can be filled in a few keys at a time without
ever showing a raw key in chat.

Two things must survive translation:

- `|cffRRGGBB … |r` colour pairs, kept balanced.
- `%s` placeholders, in the same order the English string uses them.

Command words (`on`, `off`, `auto`, `status`, `config`, `help`) are
deliberately **not** localized. They are typed input, and translating them would break every
guide, macro and forum post that references them.

## 2. Addon list metadata — `HideHotbarTooltips.toc`

`## Title:`, `## Notes:` and `## Category-enUS:` each take locale-suffixed
variants that the client picks up automatically:

```
## Title-deDE: Aktionsleisten-Tooltips ausblenden
## Notes-deDE: …
## Category-deDE: Aktionsleisten
```

The settings panel and the addon compartment tooltip draw from the same `L`
table, so translating the `OPT_*` and `COMPARTMENT_*` keys localizes the UI
along with the chat output.

A locale with no line of its own falls back to the unsuffixed value. The
category string has to match what the client uses for that locale to group
alongside Blizzard's own entries; an unrecognised string simply gets its own
heading.
