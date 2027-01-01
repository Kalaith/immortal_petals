# Refit: Lian Ruoxue ("The Last Snow")

First character-art milestone, based on the aspirational Willow Ford and Plum Mountain Sect mockups. Those images are art-direction targets, not footage. Preserve Lian's established age (26), frost powers, straight sword, dark long hair, white/ice-blue layered hanfu, plum ornament and visible Foundation/Core progression. The mockups show a back-biased action view; facial/profile depth, robe construction and unseen surfaces were inferred from the canonical look and original model, rather than presented as exact reference measurements.

## Editable construction

- `scripts/presentation/world/lian_portrait.gd`: section-based continuous head, facial relief, surface-fitted eyes and eyelids, layered tapered hair, hairpin and plum ornament.
- `scripts/presentation/world/lian_model.gd`: fitted crossed collar sampled from actual torso triangles, open silk sleeves, layered open-front robe, blue floral back panel with surface-aligned petals, shoes, hands and seated folded-leg variant.
- Lian is selected through the explicit `model` field in `data/disciples.json`. Other named figures and crowd meshes retain their former appearance. The selected figure still uses the original hierarchy, poses, sword attachment, flash, shader flutter and progression effects. Material exposure/soft shading are opt-in, defaulting to the original shader's behavior.
- This is native editable procedural geometry, not a Blender high-poly mesh or a baked texture/rig asset. No external asset dependency. The character-specific palette and meshes are intentionally separated from gameplay.

## Grounded checks

`tools/capture_lian.gd` saves matched 1920x1080 captures of the front/profile/back, portrait angles, run/slash/meditate and original vs refitted body. The latter is an apples-to-apples comparison in the same scene.

- [Before/after](verification/lian_before_after.png) (original left; new right)
- [Three views](verification/lian_three_views.png)
- [Portrait](verification/lian_portrait.png)
- [Poses](verification/lian_action_poses.png)
- [Real battle](verification/lian_battle_technique.png)
- [Meditation](verification/lian_meditation.png)
- [Foundation](verification/lian_foundation.png)

Native Compatibility renderer captured Willow Ford, including a working art attack, and sanctuary breakthrough through the existing scripted tours. All 17 simulation checks passed. The sect tour completed successfully but logged two 5,460-byte OpenGL texture leaks at shutdown; source was not isolated. Web release export succeeded into an unpublised local validation directory; actual browser execution and low-end performance have not yet been checked.

## Measured geometry

At Qi Refining, the prior figure was 14,712 visible source triangles in 14 mesh surfaces. The refit is 34,800 visible source triangles in 16 surfaces (35,928 allocated including hidden seated geometry); the separate outline pass adds rendering work. A Windows RTX 4080 Super capture reported 53–55 FPS at two Willow Ford samples with 339–408 soldier instances; whole-frame rendering work is substantial, and this is neither a controlled performance comparison nor a browser benchmark. Keep higher detail limited to the playable heroine for now. Further work should add camera-distance LOD (particularly close-up faces and embroidery), retain cheap crowd meshes, test target WebGL hardware, and improve character deformation and layered cloth motion before rolling out the approach to all disciples.

## Reproduce

```powershell
$godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --script res://tools/capture_lian.gd -- --size=1920x1080
& $godot --headless --path . --script res://tools/sim_checks.gd
```
