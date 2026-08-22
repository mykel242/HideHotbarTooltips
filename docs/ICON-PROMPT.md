# Icon generation prompt

Generate at **1024×1024**, then downscale to 64×64 per [ICON.md](ICON.md).
Generating small directly produces mush; generating large and downscaling is
what keeps the silhouette crisp. Edge sizes must be a power of two or the
client renders a solid green square.

The single hardest constraint is that this icon is looked at as a ~24px row
entry in the in-game AddOns list. **Silhouette legibility beats detail.**
Squint at any candidate: if you cannot tell it is a crossed-out box, reject it
regardless of how good it looks at full size.

## Primary prompt — Warcraft ability-icon style

> A single fantasy game ability icon, square 1:1 composition. Subject: a
> parchment-and-gold tooltip panel — a rounded rectangular pop-up box with a
> small pointer tail at its lower left and two faint horizontal bars
> suggesting lines of text — struck through by one bold diagonal slash of
> crimson energy running from lower left to upper right. Hand-painted
> Warcraft style, thick painterly brushwork, warm rim light from the upper
> left, deep shadow pooling to the lower right. Palette: aged parchment cream
> and antique gold for the panel, desaturated slate-purple background, a
> single saturated crimson accent for the slash. Heavy dark outline around
> the whole subject so it separates from the background. Centered, subject
> filling about 80% of the frame with clean margin on all sides. Flat
> background with a subtle radial vignette — no scene, no environment, no
> ground plane. High contrast, bold readable shapes, crisp at small sizes.

**Negative prompt:**

> text, letters, words, numbers, lettering, watermark, signature, UI frame,
> ornate border, beveled edge, drop shadow outside the subject, photorealism,
> 3D render, glossy plastic, lens flare, busy background, multiple objects,
> hands, characters, faces, clutter, fine detail, thin lines

## Variant — flat modern

Use this if the painted version reads as muddy at 24px, which is the usual
failure mode.

> A single flat vector app icon, square 1:1. Subject: a speech-bubble-shaped
> tooltip box with a small pointer tail at its lower left and two short
> rounded bars inside suggesting text, crossed out by one thick diagonal
> slash from lower left to upper right. Flat design, no gradients, no
> texture, no outline shading. Palette: near-black slate background, warm
> off-white for the tooltip box, muted grey for the inner bars, one saturated
> red for the slash. Thick uniform stroke weights. Centered, generous margin,
> geometric and symmetrical. Extremely high contrast, designed to stay legible
> at 24 pixels.

**Negative prompt:** same as above, plus `gradient, bevel, skeuomorphism,
drop shadow, texture, noise`.

## Notes on iteration

- If the generator insists on adding legible text inside the box, ask for
  "two solid horizontal bars, not text" explicitly — most models read
  "tooltip" as an invitation to write words.
- Ask for the slash to be **one** stroke. Models tend to draw an X.
- Reject anything where the slash's colour is close to the box's; the whole
  read depends on that contrast.
