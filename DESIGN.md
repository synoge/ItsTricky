# ItsTricky — Design (Vertical Slice)

## Vision

A modern-feeling throwback to early-2000s extreme snowboard racers: **go fast, stay stylish, chain tricks, boost, win**.  
Enhanced presentation (PBR-ish materials, dynamic light, readable VFX) with an **original roster** and **real-world + original trick naming**.

## Pillars

1. **Flow** — Never feel stuck; recover from wipes, keep the mountain readable.
2. **Style pays** — Tricks fill boost; boost wins races. Skillful play is optimal play.
3. **Character fantasy** — Stats change *how* you win (speed vs air vs edge).
4. **Gamepad first** — Analog steer/air control; face-button grabs like classic sports titles.

## Modes (slice)

- **Race (Alpine Rush)** — One lap, checkpoints, finish time + trick score bonus display.
- **Practice** (toggle on menu later) — Infinite boost meter fill for trick labbing.

## Core loop

```
Start gate → carve course → hit jumps/rails → air tricks → clean land → boost meter up
→ spend boost on straights → Peak finisher for big score → finish line
```

## Board model (simplified)

| State | Behavior |
|-------|----------|
| Grounded | Forward thrust from slope + input; lateral steer; friction by edge angle |
| Airborne | Gravity, spin/flip rates, grab modifiers, landing grade |
| Grinding | Stick to rail spline; balance meter; dismount jump |
| Boosting | Extra forward force; slight stability buff |
| Wiped out | Short ragdoll/lockout, respawn on track spline |

Landing grades: **Sick / Clean / Sloppy / Slam**.  
Slam zeros current combo and knocks a chunk of boost.

## Trick system

### Building blocks

- **Grabs** — Indy, Mute, Stalefish, Nose, Tail, Method, Japan, Tailfish (real snowboard lexicon).
- **Spins** — 180 / 360 / 540 / 720 / 900+ (continuous degrees, scored in 180 steps).
- **Flips** — Front / back (pitch), scored when ≥ ~120° and landed.
- **Combos** — Switch grab mid-air, add spin+flip → multiplier climbs.
- **Peak tricks** — High meter + height + button chord; big score, cool-down; original names (not licensed).

### Scoring sketch

```
base = grab_points + spin_steps * spin_pts + flip_pts
combo_mult = 1 + 0.25 * (unique_moves - 1)
air_bonus = clamp(air_time * k, 0, max)
score += base * combo_mult * air_bonus * character.trick_mult
boost += score * boost_gain_rate * character.boost_gain
```

## Characters (original)

| ID | Name | Archetype | Speed | Edge | Air | Tricks | Boost |
|----|------|-----------|-------|------|-----|-------|-------|
| kai | Kai Frost | All-rounder | 3 | 3 | 3 | 3 | 3 |
| nova | Nova Voss | Style queen | 2 | 3 | 4 | 5 | 4 |
| rex | Rex Calder | Speed demon | 5 | 2 | 2 | 2 | 3 |

Stats are 1–5 → float multipliers in `CharacterData`.

## Track: Alpine Rush

Short downhill (~45–90s expert).

1. Start cornice + gentle S-turns  
2. **Rail garden** — two parallel rails  
3. **Big kicker** — primary trick zone  
4. **Halfpipe gulp** — optional wall ride / air  
5. Forest gate + final straight boost war  
6. Finish banner  

For v0.1 the track is **procedural CSG / mesh primitives** laid along a path so the game is playable without art pipeline.

## Camera

Third-person chase: lag spring on position, look-ahead by velocity, FOV punch on boost and big air.

## Presentation (enhanced, still slice)

- Directional + ambient + point lights at kickers  
- Snow particle spray when carving hard  
- Trail mesh on boost  
- Readable HUD: speed, boost bar, combo, rank/time  

## IP / content rules

- **Do not** use SSX names, logos, character likenesses, or track names from EA titles.  
- **Do** use generic snowboard trick terms (industry standard).  
- Product name: **ItsTricky**. Tagline freeform.

## Tech

- Engine: **Godot 4.x**  
- Language: **GDScript**  
- Physics: `CharacterBody3D` rider + area detectors for rails/checkpoints  
- Input map: joypad axes + keyboard mirrors  

## Success criteria for vertical slice

- [ ] Finish Alpine Rush without softlock  
- [ ] Land a multi-grab spin combo and see multiplier + boost  
- [ ] Boost changes race outcome vs no-boost  
- [ ] Switch between 3 characters and feel stat difference  
- [ ] Full playable with Xbox-layout controller on Windows  
