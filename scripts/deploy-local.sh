#!/usr/bin/env bash
#
# Install the addon into the local WoW client exactly as a release would.
#
# Usage:
#   scripts/deploy-local.sh [git-ref]        # defaults to HEAD
#   WOW_ADDONS_DIR=/path/to/AddOns scripts/deploy-local.sh
#
# SavedVariables live under WTF/ and are never touched, so your current
# setting survives a redeploy -- which is what you want when testing the
# 1.0.x -> 1.1.0 migration.

set -euo pipefail

ADDON=HideHotbarTooltips
DEST="${WOW_ADDONS_DIR:-/Applications/World of Warcraft/_retail_/Interface/AddOns}"
REF="${1:-HEAD}"

cd "$(git rev-parse --show-toplevel)"

if [ -n "$(git status --porcelain)" ]; then
    echo "warning: working tree is dirty -- deploying committed ${REF}, not your edits" >&2
fi

if [ ! -d "$DEST" ]; then
    echo "error: AddOns directory not found: $DEST" >&2
    echo "       set WOW_ADDONS_DIR if your client lives elsewhere" >&2
    exit 1
fi

# Refuse to delete anything that isn't recognisably a previous install of
# this addon.
if [ -e "$DEST/$ADDON" ] && [ ! -f "$DEST/$ADDON/$ADDON.toc" ]; then
    echo "error: $DEST/$ADDON exists but has no $ADDON.toc -- refusing to replace it" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# git archive applies the export-ignore rules, so what lands in AddOns is
# what players get in the zip -- docs, CI config and art sources absent.
# Testing the real package is the point; a plain copy would not.
git archive --format=tar --prefix="$ADDON/" "$REF" | tar -x -C "$tmp"

# Replace rather than merge. A stale file left over from an older layout is
# exactly the kind of thing that keeps working locally and breaks for
# everyone who installs clean.
rm -rf "${DEST:?}/$ADDON"
mv "$tmp/$ADDON" "$DEST/$ADDON"

echo "deployed $ADDON @ $(git rev-parse --short "$REF") -> $DEST/$ADDON"
find "$DEST/$ADDON" -type f | sed "s|^$DEST/||" | sort | sed 's/^/  /'
