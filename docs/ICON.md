# Icon

`## IconTexture:` in the TOC points at `Media/icon`, which is what the
in-game AddOns list shows next to the addon name.

## What ships today

`Media/icon.tga` is a **placeholder** — a flat crossed-out tooltip box drawn
programmatically, not final art. Replace it with the generated icon before
the artwork matters to anyone.

## File requirements

The client is strict about this, and a file that violates any of it renders
as a blank or green square with no error:

| Requirement | Value |
| --- | --- |
| Format | Uncompressed TGA (32-bit BGRA) or BLP |
| Dimensions | Power of two — `64x64` is the convention for addon icons |
| Alpha | Present; 32-bit even when fully opaque |
| Path in TOC | No file extension — the client resolves `.tga`/`.blp` itself |

## Converting generated art

Image generators emit PNG. Convert with ImageMagick:

```sh
magick icon.png -resize 64x64! -alpha on -compress none Media/icon.tga
```

`-compress none` matters — ImageMagick will happily write an RLE-compressed
TGA, which the client will not read. Verify:

```sh
file Media/icon.tga
# expected: Targa image data - RGB 64 x 64 x 32
```

`*.tga` is marked `binary` in `.gitattributes` so line endings are never
rewritten.

## Generator prompt

The prompt used to produce the artwork lives in [ICON-PROMPT.md](ICON-PROMPT.md)
so regenerating a consistent icon later doesn't mean reinventing it.
