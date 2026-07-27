# ItsTricky — Art Pipeline

## Style lock (v1)

| Token | Value |
|-------|--------|
| Era energy | Early-2000s extreme sports broadcast / “BIG” poster vibe |
| Medium | Stylized 3D-game PBR textures + painted character cards |
| Sky | Magenta–violet zenith, hot orange–coral horizon |
| Accents | Hot pink, electric cyan, caution orange |
| Snow | Cool blue-white, soft sparkle, no dirt blobs |
| Characters | Bold silhouettes, helmet + goggles, neon suit panels |
| Mood | Sunset drop-in, loud, confident, arcade |

**IP:** Original cast and branding only. No EA/SSX marks or likenesses.

## Folder map

```
assets/
  style/           # style anchors, bible screenshots
  characters/      # fullbody bases, boards
  world/           # tileable albedo maps
  sky/             # panorama / sky dome
  ui/              # panels, logo
  generated/       # raw Imagine output copies (optional)
```

## Generation rules

1. Characters: flat keyable background, full body, no cast shadow.
2. Same character again → `image_edit` from base only.
3. World tiles: seamless, even lighting, no landmarks; verify 2×2.
4. UI: no baked text (game localizes in-engine).
5. Import in Godot as **VRAM Compressed** + repeat for tiles.

## Integration

- `scripts/art/art_library.gd` loads textures and builds materials.
- Race track + rider call ArtLibrary at runtime.
- Menu uses logo + panel textures when present.
