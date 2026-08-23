# Hide Bar Tooltips

A small World of Warcraft addon that suppresses the tooltips shown when you mouse
over an action, pet or stance bar button — and nothing else. Bag items,
equipped gear, the spellbook, the quest tracker and unit frames all keep their
tooltips.

Each of the three bars — **action**, **pet** and **stance** — can be turned on or
off independently.

## Why it only touches those bars

Each bar fills its mouseover tooltip through a distinct `GameTooltip` method:

| Bar | Method |
| --- | --- |
| Action bars | `SetAction` |
| Pet bar | `SetPetAction` |
| Stance bar | `SetShapeshift` |

Bags use `SetBagItem`, gear uses `SetInventoryItem`, the spellbook uses
`SetSpellBookItem`. Post-hooking only those three methods therefore targets
bar tooltips exclusively — no filtering, no guessing, no collateral damage
elsewhere in the UI.

The hooks are installed with `hooksecurefunc`, which cannot taint the secure code
path, so the addon is safe to use in and out of combat.

## Installation

Copy the `HideBarTooltips` folder into:

```
World of Warcraft/_retail_/Interface/AddOns/
```

Then restart the client, or run `/reload` if WoW is already running.

> **Upgrading from HideHotbarTooltips (1.x)?** Delete the old
> `HideHotbarTooltips` folder — leaving it installs the addon twice. Settings
> do not carry over: the client loads saved variables from a file named after
> the addon, so a renamed addon starts fresh. See the
> [changelog](CHANGELOG.md) for the full note.

## Usage

Bar tooltips are hidden as soon as the addon loads.

| Command | Effect |
| --- | --- |
| `/hbt` | Toggle bar tooltips on or off |
| `/hbt on` | Always hide bar tooltips |
| `/hbt off` | Always show bar tooltips |
| `/hbt auto` | Hide bar tooltips only while in combat |
| `/hbt status` | Report the current setting |
| `/hbt config` | Open the settings panel |
| `/hbt help` | List these commands |

`/hidebartooltips` works anywhere `/hbt` does, and `/hht` is kept as an
alias from the addon's former name.

### Settings panel

**Options → AddOns → Hide Bar Tooltips**, or `/hbt config`. It carries the
when (always / in combat only / never) and a checkbox per bar.

The addon also appears in the **addon compartment** on the minimap:
left-click cycles when tooltips are hidden, right-click opens the settings,
and hovering reports the current state.

The setting is saved per account in `HideBarTooltipsDB` and persists across
sessions, so there is no need to disable the addon to get tooltips back
temporarily.

### Auto mode

`/hbt auto` is the middle ground: tooltips are available while you are reading
your bars out of combat, and out of the way once a fight starts. If combat
begins while your cursor is already resting on a button, the tooltip is hidden
immediately rather than lingering — and if combat ends while you are still
hovering that same button, it comes back without needing you to move the mouse.

## Compatibility

Built against Interface `120100` (retail, patch 12.1).

Works with third-party action bars — Bartender4, Dominos, ElvUI — because they
drive real action slots through the same `GameTooltip:SetAction` call that
Blizzard's bars use.

Not covered: spell flyouts (mage portals, hunter aspects) and the zone ability
button, which populate their tooltips through `SetSpellByID` — a call shared
with much of the rest of the UI, so hooking it could not be limited to the bars.

## Development

```sh
luajit tests/run.lua       # behaviour tests, on 5.1 like the client
luacheck .                 # lint, incl. typoed Blizzard API names
scripts/deploy-local.sh    # install into the local client as a release would
```

Prefer `luajit` (or any 5.1) over a newer `lua` locally: CI runs the suite on
5.1 because that is what the client runs, and the two versions disagree about
enough to let a passing 5.4 run fail there.

## Translating

English is the only language shipped, but `Locales.lua` is set up to take
others a key at a time — see [docs/LOCALIZATION.md](docs/LOCALIZATION.md).
Contributions welcome.

## License

[MIT](LICENSE)
