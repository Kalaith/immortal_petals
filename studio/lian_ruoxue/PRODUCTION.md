# Playing and editing Lian

The default Lian is [the skinned scene](../../assets/characters/lian_ruoxue/lian.tscn). The same Figure constructor handles the character panel, sanctuary, training, fights and allies. Pass `--classic-lian` after the Godot argument separator to compare the previous procedural model. Game data, save format and attack times are unchanged.

## Production checklist

- [x] Inspect the original model and record a Crimson Gate baseline.
- [x] Preserve v05, recover the A-pose, rebuild arm and finger sections and review in Cycles.
- [x] Bind the deform skeleton, add separate IK targets and finger controls, test the evaluated rig.
- [x] Export the reduced meshes and material atlas, verify import and the packed Windows resources.
- [x] Connect gameplay actions, expression controls, secondary motion and realm equipment.
- [x] Exercise the sanctuary, attacks, allied AI, cultivation and crowd rendering through Godot.
- [x] Compare frame timings and allocations. Run simulation and integration checks.
- [x] Check all 56 humanoid profile entries for unique targets and matching ancestor chains.
- [ ] Validate external humanoid animation retargeting, particularly twist axes and rest correction.
- [x] Join the fingers to the palm and check the grip, wrist lining and nails in close-up.
- [ ] Finish close-up polish for overlapping surfaces at locks and inner hems.
- [ ] Review sustained lateral motion and chained attacks for residual foot drift and cloth intersections.

## Which source to change

Open **Lian_Ruoxue_v09.blend** in Blender 5.0 for posing and weight edits. Save manual work to a new version and change the input filename in check_rig.py and export.py before exporting it. The studio folder has a Godot ignore marker. Keep the production files there.

| Version | Purpose | Builder |
| --- | --- | --- |
| 05 | Approved high-resolution costume study and original cameras | Preserved input |
| 06 | Neutral character in metres, fitted ankle and hand sections, local surface UVs | rest.py |
| 07 | Bind cage and deformation groups | rig.py |
| 08 | Rounded and closed finger sections, rigid bracelets, IK properties | refine.py |
| 09 | Continuous palms and fingers, fitted grip, nail plates and cuff lining | hands_v09.py |

For hand edits, adjust the sections in hand_forms.py and run hands_v09.py on the saved v08. The builder places the finger joints, fits the pads around the shaft and projects the nails onto the smoothed skin. The wrist and Sword retain their bind transforms. check_rig.py tests the three hand surfaces, nail clearance, contact with the handle and thumb placement in the bind pose.

Run `./tools/Capture.ps1 -Tour res://tools/capture_ruoxue.gd -GameArgs '--hands'` after import for just the [thumb](../../docs/verification/lian_grasp_thumb.png), [knuckles](../../docs/verification/lian_grasp_guard.png), both sides of a spin, [free left hand](../../docs/verification/lian_free_left.png) and [unarmed right hand](../../docs/verification/lian_open_right.png).

The rest builder reads the original grid meshes and reverses the study pose. It also uses the surface functions from build.py and hands.py to reconstruct the skirt, fingers and nails before the wind displacement and voxel hand union. Keep those source definitions and collection names together. This is a clothed character. The fitted wrap and stockings supply the covered torso and leg contours. There is no independent full-body sculpt under the dress.

### Posing

Select Ruoxue in Pose Mode. The Skin collection contains the FK bones. Each Wrist and Heel in Pose controls has an IK property in Bone Properties. Set it to 1 to move the target and position its ElbowPole or KneePole. At 0 use FK. Rotate Foot and Toes for foot roll. Rotate a Curl control in local space to influence all five digits. Add individual phalanx rotations as needed. Sword is a child of RightHand. Keep that rest offset for the fitted grip. Objects tagged Open are hidden in Blender and replace the gripping right hand in peaceful scenes. This alternate right palm is rigid. The gripping hand and free left fingers have individual joints.

Eye and Lid control the painted patches and lashes. Scale their local Y together for closure. Translate Brow, Jaw, Lip and each Smile corner by a few millimetres. The mouth has a dark lining. Eye direction uses small shifts of the painted surface. It does not track a 3D eyeball. The control set supports expressions and gestures, with no phoneme library.

### Runtime motion

Use humanoid.tres as the BoneMap for a separate retargeting import. It maps Godot thumb metacarpal and proximal to the first two thumb segments. Keep the main GLB bind axes and names intact because the clip builder uses them.

Edit motion.gd in the character asset folder for the 41 library entries, including reset and windup poses. It converts Figure's degree poses into local skeleton rotations in the bind frame. The exported GLB contains the bind pose. Godot builds a shared AnimationLibrary on the first instance. Blender timeline actions are not exported. The AnimationTree seeks through an AnimationPlayer clip on each Figure update. Keep simulation time as the authority. Ordinary cuts reach contact at clip phase 0.36. The multi-hit snow spin and lotus use the full technique duration. Check their keys against data/disciples.json if any timing changes.

In lian.gd, sample selects a clip, plant_feet estimates sole height, gesture curls the free fingers and secondary applies bounded damped motion. The skirt uses eight weighted sectors with separate hem bones. The seated folds use vertex alpha in silk.gdshader. The solver has knee clearance and pose-specific folds, with no general collision simulation or world-space foot locking. Use mood, wink and focus for expression overrides. Pass an empty mood to resume automatic expression changes. SwordSocket exposes the sword transform for effects.

### Rebuilding from the project root

Each builder writes its named version. To preserve a manually edited v09, run only check_rig and export in the loop. The export strips controls in memory without saving back to Blender. The swatch atlas packs colour and roughness in RGBA. Surface UVs reuse padded swatches. The face and hands use vertex paint. Embroidery, piping and jewellery are geometry. Godot generates mesh LODs on import. Keep the GLB import sidecar.

```powershell
$blender = 'C:\Program Files\Blender Foundation\Blender 5.0\blender.exe'
$godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
foreach ($step in 'rest','rig','refine','hands_v09','check_rig','export') {
    & $blender -b --factory-startup --python-exit-code 1 -P "studio/lian_ruoxue/$step.py"
    if ($LASTEXITCODE) { throw $step }
}
& $godot --headless --path . --import
& $godot --headless --path . --script res://tools/check_ruoxue.gd
& $godot --headless --path . --script res://tools/check_ruoxue.gd -- --classic-lian
& $godot --headless --path . --script res://tools/sim_checks.gd
.\tools\Capture.ps1 -Tour res://tools/capture_ruoxue.gd
.\tools\Capture.ps1 -Tour res://tools/capture_lian_battle.gd
.\tools\Capture.ps1 -Tour res://tools/capture_lian_battle.gd -GameArgs '--ally'
.\tools\Capture.ps1 -Tour res://tools/capture_sect.gd
.\tools\Capture.ps1
```

## Evidence and performance

See [the opening conversation](../../docs/verification/sect_talk.png), [three views](../../docs/verification/lian_three_views.png), [the grip](../../docs/verification/lian_grasp_1.png), [meditation](../../docs/verification/sect_breakthrough_gathering.png), [Foundation](../../docs/verification/sect_breakthrough.png), [the crowd](../../docs/verification/battle_still_crimson_gate_6s.png) and [allied combat](../../docs/verification/lian_ally.png). The pad tours sent engine input to a running game with saves disabled. The second battle tour grants spirit before each cast and uses the bot to reach a crowd. The ally tour lets Hong lead. These are assisted sessions.

Run capture_frames alone with `-GameArgs '--leader=lian','--at=6,20','--still'` and repeat without --still. The original baseline predates integration. The optimized v08 measurements precede the final knee clearance and reaction adjustments. Godot 4.7.2 Compatibility, RTX 4080 SUPER, 1920x1080. Held results average 400 frames per instant. Timings are single runs and vary with load.

| Held instant | Soldiers | Frame ms old / new | GPU ms old / new | Triangles in thousands old / new | Draws old / new |
| --- | ---: | ---: | ---: | ---: | ---: |
| Opening | 671 | 3.61 / 3.83 | 0.92 / 1.09 | 577 / 570 | 524 / 474 |
| 6 s | 666 | 4.25 / 2.94 | 1.28 / 0.96 | 467 / 469 | 477 / 427 |
| 20 s | 556 | 2.77 / 2.91 | 0.61 / 0.90 | 435 / 427 | 401 / 349 |

Live means at 6 and 20 seconds went from 3.7 and 3.6 ms to 4.1 and 3.5 ms. The 99th percentiles went from 6.7 and 6.8 ms to 9.9 and 7.5 ms. Live simulation samples differ in soldier counts. Battle construction took 748 ms before and 745 ms after in live runs. The first integrated version drew 692 thousand opening triangles. The distance adjustment reduced that to 570 thousand.

The v08 headless check measured roughly 1.86 versus 11.4 MiB of Godot static allocation for the first Core figure, including shared resources and excluding GPU memory. In one paired run, first construction and update took 173 versus 49 ms. A 1,200-step running loop averaged 0.020 versus 0.126 ms per Figure step. Rendering is excluded from this microbenchmark. The armed figure has four visible surfaces with about 182 thousand source triangles in v08 and 197 thousand in v09.

The Windows release was built locally. The headless rig check ran with the executable as Godot's main pack. Rendered gameplay was checked in project runs. The Web export and a complete manual campaign remain unverified.
