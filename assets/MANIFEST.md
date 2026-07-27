# Asset Manifest (pipeline v1)

| File | Role | Source |
|------|------|--------|
| `style/style_anchor_keyart.jpg` | Menu BG + style lock | Imagine |
| `characters/kai_card.png` | Kai in-game + menu (alpha) | Imagine + chroma key |
| `characters/nova_card.png` | Nova | Imagine + chroma key |
| `characters/rex_card.png` | Rex | Imagine + chroma key |
| `world/tex_snow.jpg` | Track snow albedo | Imagine seamless |
| `world/tex_ice.jpg` | Track ice albedo | Imagine seamless |
| `world/tex_rock.jpg` | Banks / peaks | Imagine seamless |
| `world/tex_metal_rail.jpg` | Grind rails | Imagine seamless |
| `world/tex_neon_pink.jpg` | Kickers / finish gates | Imagine seamless |
| `world/tex_neon_cyan.jpg` | Gates / halfpipe | Imagine seamless |
| `sky/sky_sunset.jpg` | Panorama sky | Imagine |
| `ui/logo_mark.jpg` | Logo emblem (no wordmark) | Imagine |
| `ui/panel_chrome.jpg` | HUD/menu chrome ref | Imagine |

## Known defects (v1)

- Metal rail has diagonal streak pattern — may read as repeating stripes on long rails.
- Character cards are 2D quads (not rigged 3D meshes) — intentional pipeline stage.
- Baked text was stripped via edit; re-gen if new text appears.
- Snow 2×2 tilecheck saved as `world/_tilecheck_snow_2x2.jpg`.

## Next pipeline stages

1. Side/back character views (edit-chain from cards)
2. Board albedo unique per character
3. Trick pose cards / Peak flash art
4. Optional Blender low-poly bodies using cards as texture reference
