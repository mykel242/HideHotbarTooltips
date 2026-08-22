# Hide Hotbar Tooltips

A small World of Warcraft addon that suppresses the tooltip shown when you mouse
over an action bar button — and nothing else. Bag items, equipped gear, the
spellbook, the quest tracker and unit frames all keep their tooltips.

## Why it only touches the hotbars

Action bar buttons fill their mouseover tooltip by calling
`GameTooltip:SetAction(slot)`. Bags use `SetBagItem`, gear uses
`SetInventoryItem`, the spellbook uses `SetSpellBookItem`, and so on. Post-hooking
`SetAction` alone therefore targets hotbar tooltips exclusively, with no
collateral damage elsewhere in the UI.

The hook is installed with `hooksecurefunc`, which cannot taint the secure code
path, so the addon is safe to use in and out of combat.

## Installation

Copy the `HideHotbarTooltips` folder into:

```
World of Warcraft/_retail_/Interface/AddOns/
```

Then restart the client, or run `/reload` if WoW is already running.

## Usage

Hotbar tooltips are hidden as soon as the addon loads.

| Command | Effect |
| --- | --- |
| `/hht` | Toggle hotbar tooltips on or off |
| `/hht on` | Always hide hotbar tooltips |
| `/hht off` | Always show hotbar tooltips |
| `/hht auto` | Hide hotbar tooltips only while in combat |
| `/hht status` | Report the current setting |
| `/hht help` | List these commands |

`/hidehotbartooltips` works anywhere `/hht` does.

The setting is saved per account in `HideHotbarTooltipsDB` and persists across
sessions, so there is no need to disable the addon to get tooltips back
temporarily.

### Auto mode

`/hht auto` is the middle ground: tooltips are available while you are reading
your bars out of combat, and out of the way once a fight starts. If combat
begins while your cursor is already resting on a button, the tooltip is hidden
immediately rather than lingering — and if combat ends while you are still
hovering that same button, it comes back without needing you to move the mouse.

## Compatibility

Built against Interface `120100` (retail, patch 12.1).

Works with third-party action bars — Bartender4, Dominos, ElvUI — because they
drive real action slots through the same `GameTooltip:SetAction` call that
Blizzard's bars use.

Not covered: the pet bar, the stance bar, and spell flyouts, which populate
their tooltips through different calls.

## Translating

English is the only language shipped, but `Locales.lua` is set up to take
others a key at a time — see [docs/LOCALIZATION.md](docs/LOCALIZATION.md).
Contributions welcome.

## License

[MIT](LICENSE)
