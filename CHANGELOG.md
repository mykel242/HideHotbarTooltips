# Changelog

All notable changes to this addon are documented here.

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

[1.0.1]: https://github.com/mykel242/HideHotbarTooltips/releases/tag/v1.0.1
[1.0.0]: https://github.com/mykel242/HideHotbarTooltips/releases/tag/v1.0.0
