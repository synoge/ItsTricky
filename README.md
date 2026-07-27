# ItsTricky

**ItsTricky** is an original extreme snowboard racer inspired by early-2000s big-air sports games — enhanced look, original cast, classic grab / flip / spin / combo DNA.

> Not affiliated with EA, SSX, or any of their trademarks. All characters, tracks, and product names are original.

## Vertical slice (v0.1 goals)

| Feature | Status |
|--------|--------|
| Gamepad-first PC controls | Scaffolded |
| Board ride, turn, jump, boost | Scaffolded |
| Grabs, flips, spins, combos, Peak tricks | Scaffolded |
| One track: **Alpine Rush** | Scaffolded |
| 3 original riders | Scaffolded |
| Race + score HUD | Scaffolded |
| Enhanced lighting / post-feel | Placeholder materials |

## Requirements

- **Godot 4.3+** (developed against 4.x / 4.7)
- Windows PC + **Xbox / DualSense / generic gamepad** recommended
- Keyboard fallback included

## Open the project

1. Install [Godot 4](https://godotengine.org/download)
2. Godot → **Import** → select `C:\projects\ItsTricky\project.godot`
3. Press **F5** (main scene: main menu)

Or from a terminal (after Godot is on PATH):

```powershell
godot --path "C:\projects\ItsTricky"
```

## Controls (canonical — see `scripts/autoload/controls.gd`)

| Action | Gamepad | Keyboard |
|--------|---------|----------|
| Steer | Left stick **X** | A / D or ← / → |
| Lean / tuck | Left stick **Y** (soft) | W / S |
| Jump | **A** | Space |
| Boost | **RT** or **B** | Shift |
| Spin (air) | Right stick **X** | Q / E |
| Flip (air) | Right stick **Y** | R / F |
| Grabs (air) | **X** Indy · **Y** Mute · **LB** Nose · **RB** Tail | J K U I |
| Peak | **LT** | P or Ctrl |
| Pause | Start | Esc |

**Air only:** right stick + grabs. **Ground:** steer, jump, boost.  
Tricks fill boost → boost wins races. **LT** Peak when meter + air time allow.

## Project layout

```
ItsTricky/
  project.godot
  DESIGN.md
  scenes/           # menus, race, rider, track
  scripts/          # controllers, tricks, UI, art_library
  assets/           # art pipeline (see assets/ART_PIPELINE.md)
    style/          # key art / style lock
    characters/     # fullbody cards (PNG alpha)
    world/          # tileable snow/ice/rock/neon/metal
    sky/            # sunset panorama
    ui/             # logo + chrome
```

Art is loaded at runtime via `ArtLibrary` autoload.

## Roadmap after the slice

1. Polish board physics & camera
2. Rail grind state machine + rail meshes
3. Halfpipe / quarterpipe detection
4. Character select + unique Peak animations
5. Ghost race / local split-screen
6. Second track + career skeleton

See [DESIGN.md](DESIGN.md) for systems detail.
