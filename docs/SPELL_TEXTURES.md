# Textures for the attacks

All 25 textures live in `assets/textures/spells/`. Godot imports them losslessly.
The shaders animate and tint the masks. The firebird has its own colours.
The circles follow the Earlier Heaven arrangement, with Heaven at the top.
The tables below describe the source assets and their use in battle.

## Rules for all of them

- **Greyscale, no colour.** The shaders tint them (`TONES` and `CORES` in
  `fx.gd`), so one texture serves every element. White is solid or hot, black is
  nothing. The exceptions are marked *colour*.
- **PNG, 8 bits a channel, no alpha** unless asked for. Black background, never a checkerboard.
- **Painted, not photographed:** two to four flat tones with crisp edges, to match
  the figures and roofs. No soft glow or blur; the shaders add what is needed.
- **Empty border** of at least 4 pixels on anything that isn't tiling.
- **Tiling** ones must repeat without a seam in the directions given.
- **Sheets** are an even grid, read left to right and top to bottom, every frame centred alike.
- No lettering, signature or watermark. Folder: `assets/textures/spells/`.

## First: seen in nearly every blow

| File | Size | What it shows | Tiles | Used for |
|---|---|---|---|---|
| `slash_brush.png` | 1024x256 | One dry-brush stroke, left (tail, torn into hairs) to right (wet, solid head). Sharp along the top edge, ragged along the bottom | No | Every sword, glaive and fan sweep, plain or elemental |
| `slash_wisps.png` | 1024x256 | 6 to 8 thin, separate strands flowing left to right, of unequal length | Across | Su's sweeps, whirlwind ribbons, the tail of every sweep |
| `flame_sheet.png` | 1024x1024, 4x4 frames | One tongue of fire over its life: catches, stands tall, tears off, goes out. Rounded foot at the bottom middle. Three flat tones: edge, body, heart | No | Every fire attack, burning ground, oil jars |
| `hit_star.png` | 512x512, 2x2 | Four different impact stars: uneven spikes round a small solid heart | No | The moment any blow meets a body |
| `dust_puffs.png` | 1024x512, 4x2 | One cartoon dust cloud swelling and breaking up, lit from above, two or three tones | No | Slams, heavy landings, spins |

## Second: what each element leaves and throws

| File | Size | What it shows | Tiles | Used for |
|---|---|---|---|---|
| `ground_frost.png` | 1024x1024 | Seen from above: feathered frost growing out from the middle, fern-like, thinning to a ragged rim | No | Lian's blows on the ground |
| `ground_scorch.png` | 1024x1024 | Red channel: soot, dense in the middle. Green channel: glowing cracks | No | Hong's blows on the ground |
| `ground_cracks.png` | 1024x1024 | Broken paving: cracks radiating from the middle, thick to thin | No | Plain and officers' slams |
| `ground_lightning.png` | 1024x1024, 2x2 | Four branching burns, running outward from the middle | No | Yulan's blows on the ground |
| `ground_wind.png` | 1024x1024 | A five-armed brush spiral, open in the middle | No | Su's blows on the ground |
| `ice_facets.png` | 512x512 | Flat planes of cut ice, three tones, with a few white scratches | Both ways | Ice crystals and the petals of the lotus |
| `lightning_strip.png` | 256x1024, 4 side by side | Four upright bolts, hard white core and a thin paler edge, with forks | Up and down | Yulan's bolts, lightning leaping between bodies |
| `motes_sheet.png` | 1024x512, 4x2 | In order: plum petal, petal edge-on, snowflake, ice chip, ember, willow leaf, heron feather, spark | No | Everything that flies off a blow |

## Third: the techniques' own pictures

| File | Size | What it shows | Tiles | Used for |
|---|---|---|---|---|
| `circle_frost.png`, `circle_fire.png`, `circle_wind.png`, `circle_thunder.png` | 1024x1024 each | A casting circle seen from above. Two rings, the eight trigrams in the right order, and in the middle a lotus, a bird, a heron or a storm drum | No | Under whoever casts |
| `lotus_petal.png` | 512x1024 | One lotus petal, point up: veins, a pale rim, a darker foot. With alpha | No | Ten Li of Frozen Lotus, Plum Snow Step |
| `firebird_wing.png` *colour* | 1024x512 | The right wing spread, root on the left: long separate feathers burning at their ends. With alpha | No | Vermilion Bird Descends, Sparrow Burns the Field |
| `firebird_body.png` *colour* | 512x1024 | Body and trailing tail plumes from above, beak up. With alpha | No | The same |
| `thrown_fan.png` | 512x512 | A crescent of wind seen from above, cutting edge up, three currents trailing down | No | Su's thrown fans and the officers' volleys |
| `ink_stroke.png` | 1024x256 | One heavy calligraphy stroke, left to right, pressed at the start and lifted at the end | No | Strokes written by the drowned library's archivist |

## Helpers that lift all of it

| File | Size | What it shows | Tiles |
|---|---|---|---|
| `noise_brush.png` | 512x512 | Streaky, hairy noise along one direction. Wears a sweep away in bristles | Both ways |
| `noise_erode.png` | 512x512 | Clumpy, high-contrast, painterly cloud. Wears fire, dust and frost away | Both ways |
| `noise_flow.png` *colour* | 256x256 | Swirling flow map: red is sideways, green is up and down, mid-grey is still | Both ways |

## Most frequently used textures

`slash_brush`, `flame_sheet`, `hit_star`, `dust_puffs` and `noise_erode`.
Together they touch every attack of every disciple and officer.

## Where they go in

| Shader | Textures |
|---|---|
| `slash.gdshader` | `slash_brush`, `slash_wisps`, `noise_brush`, `ink_stroke` |
| `flames.gdshader` | `flame_sheet`, `noise_erode` |
| `motes.gdshader` | `motes_sheet`, `dust_puffs`, `hit_star` |
| `scar.gdshader` | `ground_*`, `circle_*`, `noise_erode` |
| `streamer.gdshader` | `slash_wisps`, `lightning_strip`, `noise_flow` |
| `burst.gdshader` | `ice_facets`, `lotus_petal` |
| `firebird.gdshader` | `firebird_wing`, `firebird_body` |
| `thrown()` in `spell_shapes.gd` | `thrown_fan` |

The textures are required preloads. `fx.gd` binds shared maps when it creates
a material and chooses one ground mark or casting circle per effect.
`crowd_view.gd` binds `fan.gdshader` to the fan batch. Arrows keep their own material.
The first quad of a hit carries the star index, so the flash and streaks share a draw.
