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

The toggle is saved per account in `HideHotbarTooltipsDB` and persists across
sessions, so there is no need to disable the addon to get tooltips back
temporarily.

## Compatibility

Built against Interface `120100` (retail, patch 12.1).

## License

[MIT](LICENSE)
