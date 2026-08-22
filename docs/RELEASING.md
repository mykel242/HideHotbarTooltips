# Releasing

Releases are built by `.github/workflows/release.yml`, which runs on any
pushed tag matching `v*`. There is no manual packaging step — do not build
and upload a zip by hand.

## Cutting a release

1. Bump `## Version:` in `HideHotbarTooltips.toc` to the new version
   (no leading `v`).
2. Add a `CHANGELOG.md` entry.
3. Commit both.
4. Tag and push:

   ```sh
   git tag -a v1.0.1 -m "HideHotbarTooltips v1.0.1"
   git push origin main
   git push origin v1.0.1
   ```

The workflow then validates, packages, and publishes the release with the
zip attached.

## The lint gate

Before anything is packaged, the release run calls
`.github/workflows/lint.yml` — the same job that runs on every push. It
parses every `.lua` file with Lua 5.1, the version the client actually runs,
and then runs `luacheck` against `.luacheckrc`.

That config lists the Blizzard API this addon is allowed to call, so a
typoed client function is reported as an undefined variable rather than
shipping and failing silently in game. **Adding a new client API call means
adding it to `read_globals` in `.luacheckrc`.**

## The version gate

The tag and the TOC must agree, or the run fails before anything is
published. The tag's leading `v` is stripped, and any prerelease suffix
after the first `-` is ignored for the comparison:

| Tag             | TOC `## Version:` | Result                      |
| --------------- | ----------------- | --------------------------- |
| `v1.0.1`        | `1.0.1`           | passes, normal release      |
| `v1.0.1-beta1`  | `1.0.1`           | passes, marked prerelease   |
| `v1.0.1-rc.2`   | `1.0.1`           | passes, marked prerelease   |
| `v1.1.0`        | `1.0.1`           | **fails** — bump TOC first  |
| `v1.1.0-beta1`  | `1.0.1`           | **fails** — base must match |

A suffixed tag is published as a GitHub prerelease automatically. The TOC
never carries the suffix.

## What ends up in the zip

The zip is produced by `git archive`, so it contains committed files only,
minus anything marked `export-ignore` in `.gitattributes`. It unpacks to a
single `HideHotbarTooltips/` folder that drops straight into
`Interface/AddOns/`.

Currently shipped: `HideHotbarTooltips.lua`, `Locales.lua`,
`HideHotbarTooltips.toc`, `Media/icon.png`, `README.md`, `LICENSE`.

Excluded: `.github/`, `docs/`, `art/`, `CHANGELOG.md`, `.gitignore`,
`.gitattributes`, `.luacheckrc`.

**To add a doc or dev file that should be committed but not shipped, add it
to the export-ignore list in `.gitattributes`.** Nothing else needs to
change. Verify locally before tagging:

```sh
git archive --format=zip --prefix=HideHotbarTooltips/ -o /tmp/check.zip HEAD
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

The workflow passes `--generate-notes`, so GitHub writes the body from
commits since the last tag. To publish curated notes instead, create the
release as a draft *before* pushing the tag — the workflow detects an
existing release and only uploads the asset to it, leaving the body alone.
