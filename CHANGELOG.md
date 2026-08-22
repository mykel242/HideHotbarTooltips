# Changelog

All notable changes to this addon are documented here.

## [1.1.0] - 2026-08-22

### Added

- `/hht auto` hides hotbar tooltips only while you are in combat, and shows
  them the rest of the time. Combat transitions are handled while the cursor
  is already resting on a button: the tooltip is hidden the moment combat
  starts, and rebuilt when combat ends if you never moved off.
- `/hht on`, `/hht off` and `/hht status` for setting the mode explicitly and
  reporting it. `/hht help` (or `/hht ?`) lists everything.
- `/hidehotbartooltips` as a long-form alias for `/hht`.
- `## IconTexture:` and `## Category-enUS: Action Bars`, so the addon shows an
  icon and files under Action Bars in the in-game AddOns list. The icon is a
  64x64 PNG; the 1024x1024 master it is cut from lives in `art/` and is left
  out of the packaged zip.
- Localization scaffolding in `Locales.lua`. English is the source of truth
  and the fallback, so translations can be added a key at a time.
- A `Lint` workflow that parses every Lua file with 5.1 — the version the
  client runs — and runs `luacheck` against a `.luacheckrc` declaring the
  Blizzard API the addon is allowed to call. Releases now depend on it, so a
  tag cannot publish code that would fail to load.

### Changed

- Bare `/hht` still toggles tooltips on and off, unchanged from 1.0.x.
- The saved setting moved from a boolean `enabled` to a three-state `mode`.
  Existing saved variables are migrated on load, so the mode you were in
  carries over.

## [1.0.2] - 2026-08-22

### Added

- `## X-Website:` pointing at the GitHub repository.

## [1.0.1] - 2026-08-22

### Changed

- Updated `## Interface:` to `120100` for WoW patch 12.1. No behaviour
  changes; this only clears the client's "out of date" flag.

## [1.0.0] - 2026-08-22

### Added

- Initial release. Hides action bar tooltips via a `hooksecurefunc`
  post-hook on `GameTooltip:SetAction`, leaving bag, gear, spellbook, quest
  and unit frame tooltips untouched.
- `/hht` toggles hotbar tooltips on and off; the choice is saved per account
  in `HideHotbarTooltipsDB` and persists across sessions.

[1.1.0]: https://github.com/mykel242/HideHotbarTooltips/releases/tag/v1.1.0
[1.0.2]: https://github.com/mykel242/HideHotbarTooltips/releases/tag/v1.0.2
[1.0.1]: https://github.com/mykel242/HideHotbarTooltips/releases/tag/v1.0.1
[1.0.0]: https://github.com/mykel242/HideHotbarTooltips/releases/tag/v1.0.0
