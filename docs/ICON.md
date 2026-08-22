# Icon

`## IconTexture:` in the TOC points at the image shown next to the addon name
in the in-game AddOns list.

## What ships today

`Media/icon.png` — 64x64 RGBA, downscaled from `art/HHTT-ICON.png`.

The 1024x1024 master stays in `art/`, which is `export-ignore`d: it is worth
keeping for regeneration and recrops, but there is no reason to put 1.3 MB
into every player's download. The prompt that produced it is in
[ICON-PROMPT.md](ICON-PROMPT.md).

Regenerate the shipped file from the master with:

```sh
ffmpeg -i art/HHTT-ICON.png -vf "scale=64:64:flags=lanczos" Media/icon.png
```

## What the client accepts

Custom addon textures may be **BLP, TGA, PNG or JPEG**, and every one of them
must have **power-of-two edge sizes**. The two edges need not match — 256x128
is fine, 256x200 is not. A non-power-of-two image is the classic cause of a
solid green square in game.

For TGA specifically: 8bpp greyscale, 24bpp RGB, or 32bpp RGBA, and **RLE
compression is supported**. Anything with transparency must be 32bpp so there
is an alpha channel to read.

PNG has one quirk that catches people: **a PNG path must carry the explicit
`.png` extension** in the TOC. TGA and BLP are resolved without one.

```
## IconTexture: Interface\AddOns\HideHotbarTooltips\Media\icon        # .tga / .blp
## IconTexture: Interface\AddOns\HideHotbarTooltips\Media\icon.png    # .png
```

Source: [TextureBase:SetTexture](https://warcraft.wiki.gg/wiki/API_TextureBase_SetTexture),
[TGA files](https://warcraft.wiki.gg/wiki/TGA_files).

## Converting generated art

Generate at 1024x1024, then downscale to **64x64** — the convention for addon
icons, and a power of two.

### PNG — simplest, no dependencies

`sips` is built into macOS:

```sh
sips -z 64 64 generated.png --out Media/icon.png
```

Then point the TOC at `…\Media\icon.png`, extension included.

### TGA — with ffmpeg

```sh
ffmpeg -i generated.png -vf "scale=64:64:flags=lanczos" -pix_fmt bgra -rle 0 Media/icon.tga
```

- `-pix_fmt bgra` forces 32bpp with a real alpha channel.
- `flags=lanczos` keeps a 16x downscale from going soft.
- `-rle 0` is optional — the client reads RLE fine — but ffmpeg defaults to
  RLE, and an uncompressed file is easier to inspect when something looks
  wrong.

### TGA — with ImageMagick

Not installed on this machine (`brew install imagemagick`):

```sh
magick generated.png -resize 64x64! -alpha on -compress none Media/icon.tga
```

## Verifying before you commit

`file` is enough for a quick look:

```sh
file Media/icon.tga
# Targa image data - RGBA 64 x 64 x 32 - 8-bit alpha - top
```

For the details `file` glosses over — the header's declared alpha depth is a
real trap, since a 32bpp image that declares zero alpha bits is malformed:

```sh
python3 -c "
import struct, sys
d = open(sys.argv[1], 'rb').read()
w, h, bpp, desc = struct.unpack('<HHBB', d[12:18])
print('%dx%d %dbpp alpha_bits=%d rle=%s' % (w, h, bpp, desc & 0x0f, d[2] == 10))
print('power of two:', (w & (w-1)) == 0 and (h & (h-1)) == 0)
" Media/icon.tga
```

Want `64x64 32bpp alpha_bits=8` and `power of two: True`.

`*.tga` and `*.blp` are marked `binary` in `.gitattributes` so line endings
are never rewritten in transit.
