# Lian hand and grip refit

Second character-art pass, scoped to Lian's wrists, hands, sword grip and sleeve openings. The face, body, hair, other disciples, weapons, controller and pose timing are unchanged. The hands are editable procedural meshes, not baked art.

- Five unequal, tapered digits on each hand; rounded knuckles, an independently curved opposing thumb, and a narrower wrist flowing into the palm. The armed hand wraps around the existing jian axis. The right hand changes to a relaxed pose automatically when the original controller hides the weapon for meditation/unarmed movement.
- Smooth sampled tubes, subtle nail relief and a thinner outline at hand scale. A slightly shorter sleeve and bracer leave clearance for the hand's animated bend. Hands are combined by bone into single mesh surfaces; no additional visible draw surface per finger.

## Verified in-engine captures

All screenshots are 1920x1080 native Compatibility-renderer images, not mockups. Baseline captures were recorded at `944e5ce` before the hand changes. The closeup tour uses the original Figure bone transforms in each actual pose, then presents matching views in independent camera tiles.

| Pose | Before | After |
| --- | --- | --- |
| Neutral and sword grip | [Before](verification/lian_hands_grip_before.png) | [After](verification/lian_hands_grip_after.png) |
| Slash with sleeves | [Before](verification/lian_hands_attack_before.png) | [After](verification/lian_hands_attack_after.png) |
| Meditation and cuffs | [Before](verification/lian_hands_meditation_before.png) | [After](verification/lian_hands_meditation_after.png) |

- [Run, slash and meditation in full-body context](verification/lian_hands_full_pose.png)
- [Willow Ford gameplay technique](verification/lian_hands_battle.png)

The right grip's 2,058 mesh vertices have a minimum radial distance of 0.01516m from the shaft axis, none inside the actual 0.013m radius. This is a vertex clearance check, not a comprehensive collision or deformation test. The fingers are static sculpted poses attached to the existing wrist hierarchy, not articulated individual finger bones; their close-up surface seams are still visible and the grip is intentionally slightly loose to avoid shaft intersection. At the game's existing zoom, the hand silhouette and weapon join read without conspicuous clipping, but tiny finger detail is mostly below pixel scale.

The previous Lian had 34,800 visible source triangles in 16 surfaces; this pass has 41,328 in 16 surfaces (45,948 allocated including hidden alternative poses). The added 6,528 visible triangles are about 0.43% of the 1.5–1.6 million source triangles reported in the actual battle samples. RTX 4080 Super Compatibility-renderer battle samples at 340–413 troops reported 45–53 FPS; the previous pass reported 53–55 FPS, but crowd positions and workload vary, so this is not a controlled comparison. **Correction:** the FPS figures here came from the engine's once-a-second counter just after the capture had run the fight forward, and are wrong; timed frame by frame, Crimson Gate runs at 250-300 FPS on that card (`tools/capture_frames.gd`). Do not replicate this detailed geometry across crowd instances. Web release export and seventeen simulation scenarios passed; no browser or low-end hardware benchmark was run.

## Reproduce

```powershell
$godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --script res://tools/capture_lian_hands.gd -- --size=1920x1080 --phase=after
& $godot --headless --path . --script res://tools/sim_checks.gd
```

Do not overwrite the baseline screenshots using the updated model.
