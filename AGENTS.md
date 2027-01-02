# Immortal Petals

- **Read first:** `README.md`, `docs/GAME_DESIGN.md`.
- **Screen resolution:** 1920x1080, the only size to design, capture and check at. Compatibility renderer.
- **Layout:** `scripts/rules` is the game without a screen (`run.gd` the sect, `battle/` the fight at 60 ticks a second); `scripts/presentation` shows it. Checks: `tools/sim_checks.gd`. Captures: `tools/capture.gd` (title, sanctuary, by gamepad into battle), `capture_sect.gd`, `capture_grounds.gd` (every hall and work on the grounds, up close and whole), `capture_forge.gd` (the forge up close, the smith's hammer, the temper page), `capture_yard.gd` (the striking post and the page where two trade pointers, their bout), `capture_spar.gd` (a bout for practice, and a lesson fought), `capture_mirror.gd` (the lake and its reflections), `capture_registry.gd` (the last land, its Registrar and the ending), `capture_ten.gd` (the pages and a battle with a sect of ten), `capture_pond.gd` (over the bridge to a chair), `capture_teahouse.gd` (the road, the tea house, a round of dice), `capture_folk.gd` (everyone at the sect, at work, sparring and drilling), `capture_battle.gd -- --land=<id>`, `capture_victory.gd` (the dance after a won battle), `capture_figures.gd`, `capture_spells.gd -- --who=lian` (every attack of a disciple on sheets; or `--pair=hong+su`, `--foe=sovereign` with `--land=`), `capture_gait.gd` (one stride of each named figure, side on; `-- --only=hong`), `capture_grades.gd` (the weapons in hand at each grade of steel), `capture_steps.gd` (what shows of the steps within a realm, side by side), `capture_cultivation.gd` (the meditation hall at chosen steps, and a battle's gains), `capture_company.gd` (our soldiers' four looks side by side, or `-- --rank=9` in battle).
- **Frame cost:** `tools/capture_frames.gd` (run alone) times real frames; with `-- --still` it holds the same instant every run, for before and after. Never quote `Performance.TIME_FPS` after `skip()`.
- **Detail by distance:** `PartMesh.commit()` makes coarser versions the renderer picks by itself. A MultiMesh is judged as one body, so plant in patches (`scenery.gd`) and give a crowd its own tiers (`crowd_view.gd`).
- **Landscape:** quiet on purpose, so the crowd and effects stand out. The field is flat; `terrain.gd` raises the land beyond it and `landmarks.gd` stands there without collision. Roof tiles, masonry and rock layers are painted by `prop.gdshader` from `PartMesh.grain`, not modelled.
- **Attacks:** `battle/spells.gd` decides which effects make up each blow, `fx.gd` plays them, `spell_shapes.gd` holds the meshes. Textures wanted for them: `docs/SPELL_TEXTURES.md`.
- **Balance:** after touching battle numbers run `tools/battle_spread.gd` for each land; one won battle proves nothing.
- **Colours:** the Compatibility renderer lights in sRGB, so vertex colours are stored as written. A MultiMesh needs `use_colors` and white instances or it draws black.
- **Buildings in battle:** `battle_sim.gd` `_add_buildings` blocks where `battle_view.gd` `_build_camp` draws them; change both together.

## Shared WebHatchery Godot standards

The same in every WebHatchery Godot project; change all together.

- **Size limits:** files stay under 800 lines, functions under 400. Split by responsibility; never squeeze lines together or strip comments to fit.
- **Commits:** commit each feature or fix when it works, and finish with a clean tree. Don't push or publish unless asked.
- **Commit messages:** one present-tense line, under ~100 characters, no trailing period, saying what changed as the player feels it, then a lowercase tag for what it technically is:

  ```
  A prayer at the tree now feeds the god's Favour (shrine favour)
  Builders no longer wall themselves into the cottage they are raising (site reservation fix)
  No script over 800 lines: split main and the ritual screen (refactor)
  ```

- **Code:** Godot 4.7.2, statically typed GDScript. Rules code stays out of the scene tree; balance and content live in `data/`.
- **Visual changes:** 1920x1080 is the only target resolution: design, capture (`--size=1920x1080`) and check at that size, and don't write other sizes into code, docs or TODOs. Capture the screen and look at it before saying it works. Captures go in `docs/verification/`, overwriting the old one.
- **Headless runs:** use `"C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tools/<script>.gd`. Never `powershell -File Run.ps1 -GameArgs ...`: it drops `--headless` and opens a game window.
- **Toolkit link:** `addons/hatchery` is a junction to `../godot_toolkit`. Before deleting or copying a project, remove it with `cmd /c rmdir addons\hatchery`; a recursive delete goes through it and destroys the toolkit.
