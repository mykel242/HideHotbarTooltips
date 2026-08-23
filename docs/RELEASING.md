# Releasing

Releases are built by `.github/workflows/release.yml`, which runs on any
pushed tag matching `v*`. It packages the addon and publishes it to both
CurseForge and GitHub. There is no manual packaging step — do not build and
upload a zip by hand.

## Testing locally first

CI runs the behaviour suite, but only against stubs — it proves the logic on
top of the client API, never that the stubbed API matches the real one. That
gap is exactly where an addon breaks on a patch day, so load it in the client
before tagging.

```sh
scripts/deploy-local.sh
```

That installs into
`/Applications/World of Warcraft/_retail_/Interface/AddOns/HideBarTooltips`
(override with `WOW_ADDONS_DIR`). It builds through `git archive`, so what
lands in AddOns is the packaged zip — docs, CI config and art sources
absent. A plain `cp -r` would deploy files players never receive, which is
how "works on my machine" starts. It deploys committed work and warns if the
tree is dirty; it replaces the folder rather than merging into it, so a file
left over from an older layout can't linger.

SavedVariables live under `WTF/` and are untouched, which is what lets you
test a migration against your real saved data.

### Reload or restart?

| Changed | Needs |
| --- | --- |
| `.lua` only | `/reload` |
| `.toc` — version, `IconTexture`, `Category`, file list | full client restart |
| `Media/` art | full client restart |

The TOC is parsed once at launch, so a bumped version or a new icon will not
appear on `/reload` and it is easy to conclude the change didn't work.

SavedVariables are written on logout or `/reload`, not continuously — to
inspect `WTF/Account/<ACCOUNT>/SavedVariables/HideBarTooltips.lua`, force
one of those first.

If the client flags the addon out of date, either `## Interface:` needs the
bump described at the end of this document, or tick **Load out of date
AddOns** in the character-select AddOns dialog to test anyway.

### What to check in game

CI proves the state machine against stubs. The client is the only thing that
proves the stubs match Blizzard, so this list deliberately walks the seams
between the addon and the API rather than re-testing logic `tests/run.lua`
already covers.

- **Other tooltips still work.** Hover a bag item, a piece of equipped gear,
  a spellbook entry, a quest in the tracker and a unit frame. Every one must
  still show its tooltip. This is the addon's entire design claim — that
  hooking three specific methods cannot touch anything else — and no unit
  test can check it, because the stub only implements the three.
- **Each bar.** Action, pet (bring a pet) and stance (bring a class with
  forms). `SetShapeshift` is the likeliest of the three to be renamed or
  retired by a patch, and a bar nobody tested would fail silently.
- **Auto mode across a combat transition.** Hover a button out of combat,
  pull something without moving the mouse — the tooltip should vanish — then
  let combat drop while still hovering, and it should come back on its own.
  That path leans on `GameTooltip_SetDefaultAnchor` and `IsMouseOver`
  behaving as stubbed.
- **The settings panel.** `/hbt config`, then change the dropdown and each
  checkbox. This is what confirms the `Settings.RegisterAddOnSetting`
  signature still matches; it is the most patch-fragile call in the addon,
  and a mismatch throws on load rather than degrading.
- **The addon compartment.** Left-click cycles, right-click opens settings,
  hovering reports state. Confirms the argument shapes `buttonName()` and
  `anchorFrame()` sniff for are still among what the client passes.
- **`/reload`, then re-check.** Proves the settings actually persisted rather
  than only living in the runtime copies.

Worth running against real saved data at least once per release, since
`deploy-local.sh` leaves `WTF/` alone: an upgrade path that works on a fresh
install can still fail on a profile written by an older version.

## Cutting a release

1. Bump `## Version:` in `HideBarTooltips.toc` to the new version
   (no leading `v`).
2. Add a `CHANGELOG.md` entry.
3. Commit both.
4. Tag and push:

   ```sh
   git tag -a v1.0.1 -m "HideBarTooltips v1.0.1"
   git push origin main
   git push origin v1.0.1
   ```

The workflow then validates, packages, and publishes the release with the
zip attached.

## The lint gate

Before anything is packaged, the release run calls
`.github/workflows/lint.yml` — the same job that runs on every push. It
parses every `.lua` file with Lua 5.1, the version the client actually runs,
runs `tests/run.lua`, and then runs `luacheck` against `.luacheckrc`.

`tests/run.lua` stubs the client API and drives the real source files, so
migrations, mode switching, per-bar coverage, combat transitions and the
settings binding are all checked without a client. It proves the logic on
top of the API, not that the stubs match the real API — loading it in the
game is still what proves that.

That config lists the Blizzard API this addon is allowed to call, so a
typoed client function is reported as an undefined variable rather than
shipping and failing silently in game. **Adding a new client API call means
adding it to `read_globals` in `.luacheckrc`.**

## The version gate

The tag and the TOC must agree, or the run fails before anything is
published. The tag's leading `v` is stripped, and any prerelease suffix
after the first `-` is ignored for the comparison:

| Tag             | TOC `## Version:` | Result                       |
| --------------- | ----------------- | ---------------------------- |
| `v1.0.1`        | `1.0.1`           | passes, normal release       |
| `v1.0.1-beta1`  | `1.0.1`           | passes, marked beta          |
| `v1.0.1-alpha2` | `1.0.1`           | passes, marked alpha         |
| `v1.1.0`        | `1.0.1`           | **fails** — bump TOC first   |
| `v1.1.0-beta1`  | `1.0.1`           | **fails** — base must match  |

The TOC never carries the suffix.

**Release type comes from the tag containing the literal word `alpha` or
`beta`, and nothing else counts.** The packager decides this by substring
match, so `-rc.2` and `-pre` produce a *full* release on both CurseForge and
GitHub, not a prerelease. This differs from the hand-rolled workflow that
preceded it, which treated any suffix as a prerelease. Use `-beta1` when you
mean a prerelease.

## What ends up in the zip

The release zip is built by the packager from the `ignore` list in
`.pkgmeta`. It unpacks to a single `HideBarTooltips/` folder that drops
straight into `Interface/AddOns/`.

Currently shipped: `HideBarTooltips.lua`, `Locales.lua`, `Options.lua`,
`HideBarTooltips.toc`, `Media/icon.png`, `README.md`, `LICENSE`.

Excluded: `.github/`, `docs/`, `art/`, `scripts/`, `tests/`,
`CHANGELOG.md`, `.gitignore`, `.gitattributes`, `.luacheckrc`, `.pkgmeta`.

### Two ignore lists, kept in step by hand

There are two, and they are not the same mechanism:

| File | Governs | Used by |
| --- | --- | --- |
| `.pkgmeta` `ignore:` | the published zip | the release workflow |
| `.gitattributes` `export-ignore` | `git archive` | `scripts/deploy-local.sh` |

The packager does not read `.gitattributes`, and `git archive` does not read
`.pkgmeta`. **Adding a dev file that should be committed but not shipped
means adding it to both.** If they drift, the folder you test locally stops
being the one players receive — which is the exact failure `deploy-local.sh`
exists to prevent. Nothing checks this automatically yet.

Verify what the local build produces before tagging:

```sh
git archive --format=zip --prefix=HideBarTooltips/ -o /tmp/check.zip HEAD
unzip -l /tmp/check.zip
```

## Interface version

`## Interface:` encodes the WoW patch as `XXYYZZ` — expansion, minor, patch,
each zero-padded to two digits.

| WoW patch | Interface |
| --------- | --------- |
| 12.0.7    | `120007`  |
| 12.1.0    | `120100`  |
| 12.1.5    | `120105`  |

Bump it when a patch ships, or the client flags the addon out of date.

## Notes on the release body

`.pkgmeta` sets `manual-changelog: CHANGELOG.md`, so the release body and
the CurseForge file changelog both come from the curated changelog rather
than from raw commit messages.

That setting is doing two jobs. Without it the packager generates a
changelog from commits **and adds it to the zip**, which ships players a
file full of internal commit prose and — worse — puts a file in the package
that `git archive` never produces, so `deploy-local.sh` would stop
installing what players receive. With it, and with `CHANGELOG.md` in the
ignore list, the changelog is read from the checkout instead of copied into
the package, and nothing extra ships.

Note that the *whole* file is sent as the release body, not just the newest
entry.

## Where releases are published

| Destination | Routed by | Needs |
| --- | --- | --- |
| CurseForge | `## X-Curse-Project-ID:` in the TOC | `CF_API_KEY` env, from the `CF_API_TOKEN` secret |
| GitHub release | always | the built-in `GITHUB_TOKEN` |

An upload happens only when both halves are present. Drop the TOC id or the
token and that destination is **silently skipped** — the run still reports
success. Confirm by the log line: `CurseForge ID: <id> [token set]`. Without
the `[token set]` suffix, nothing was uploaded.

The env var name is a trap. `release.sh` at the `v2` tag reads `CF_API_KEY`;
only master added a `CF_API_TOKEN` fallback. `release.yml` sets both from the
one secret so it works either way.

**Game versions are read from `## Interface:`.** CurseForge rejects a file
with no valid game version, so a stale interface line is a release-time
failure, not just an in-game "out of date" flag.

To add Wago later: register the project, put `## X-Wago-ID:` in the TOC, add
`WAGO_API_TOKEN` to the repo secrets, and add that variable to the `env:`
block in `release.yml`. No other change is needed.
