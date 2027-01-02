# Named cast art pass

Extends the approved Lian refit to the two other adult playable disciples, the sect master, and all eight named non-disciple officers. Hong is also the hired officer met at Willow Ford and shares the same model. No changes to damage, recruitment, saves, stats, enemy counts or crowd geometry.

| Character | Identity retained and improved |
| --- | --- |
| Lian Ruoxue | Approved frost silk, hair, face and hand geometry retained (same measured triangle count). |
| Hong Yanmei | Flame-red and gold layered lamellar armour, split martial coat, tall boots, swept ponytail with fluttering ribbons, amber eyes and widened polearm grip. |
| Su Qinglan | Ivory/jade scholar silk, softer flowing coat, paired looped hair and jade pins, green eyes, twin continuous pleated silk fans with handles and mirrored grip. |
| Jiang Yulan | Storm-slate travelling coat and short cape, violet trim, one thick braid over the shoulder and a white lock, lightning mark on the brow, the irons of ten years ago still on her wrists; a hand-broad greatsabre with four back rings, carried on the shoulder. |
| Scarred Peng | Brown/brass martial kit, facial scar, sabre. |
| Iron Fang Duan | Dark brass lamellar guard, dark beard, glaive. |
| Acolyte Shen | Muted violet robe, topknot and sword. |
| Warden Gui | Ash-violet lamellar armour, topknot and sabre. |
| Elder Mo | Silver hair and longer beard, violet robe and bell. |
| Gate Captain Rong | Golden court armour and red sash, glaive. |
| Oracle Bai | Pale gold robe, silver long hair with pin, twin fans. |
| Sovereign Tianque | Ivory/gold court robe, white hair and beard with crown, sword. |
| Sect Master | The earlier model wore a straw hat and a grey and gold robe. See the [current rigged Master](character_production/sect_master.md) for his new design. |

The modules in scripts/presentation/world/named_model.gd, named_portrait.gd and named_hands.gd reuse Lian's sectioned face, fitted curved collar, sleeve, fabric surface and five-digit anatomical helpers. Named disciples receive fuller tessellation; officers have cheaper hair/hands/limbs. The shape kits are shared, not hand-sculpted individually; their differences are authored wardrobe, silhouette, expression, scale, ornament and palette. Existing Figure hierarchy, pose controller, art FX, glow and cultivation realm effects are preserved. Hands switch to a relaxed pose when weapons are hidden. Fan leaves are contiguous pleated meshes, avoiding the old overlapping box leaves.

## Real screenshots

- [Disciples before](verification/named_disciples_front_before.png), [front after](verification/named_disciples_front_after.png), [rear three-quarter after](verification/named_disciples_back_after.png)
- [Portraits before](verification/named_disciples_portrait_before.png), [portraits after](verification/named_disciples_portrait_after.png)
- [Western officers before](verification/named_officers_west_front_before.png), [after](verification/named_officers_west_front_after.png), [rear](verification/named_officers_west_back_after.png)
- [Eastern officers before](verification/named_officers_east_front_before.png), [after](verification/named_officers_east_front_after.png), [rear](verification/named_officers_east_back_after.png)
- [Master before](verification/named_master_front_before.png), [after](verification/named_master_front_after.png), [portrait](verification/named_master_portrait_after.png)
- [Hong at Crimson Gate](verification/named_hong_battle.png), [Su technique at Mist Vale](verification/named_su_battle.png), [all disciples in the sanctuary](verification/named_sanctuary.png), [Hong recruitment](verification/named_hong_joins.png)
- [Hong grips glaive during slash](verification/hong_hands_attack_after.png), [Hong meditation](verification/hong_hands_meditation_after.png)
- [Su twin fan attack grip](verification/su_hands_attack_after.png), [Su meditation](verification/su_hands_meditation_after.png)

Before full-body captures were made at 7ded0c3 before changes. Unarmed portrait baselines use that original figure construction (remove the new model selector). The front framing was adjusted to include the full glaive; the before and after body views therefore differ slightly in zoom.

## Validation and budget

62 scripts parsed without failure; 17/17 game simulation scenarios pass, including save round-trip, campaign completion, named hero battles and breakthrough. Windows Desktop and Web export both exit 0; files are in ignored builds/_named_check for local validation only. Not uploaded. The actual battle tours completed, with native 1920x1080 gameplay captures; the sanctuary tour reached the completed settlement, showed recruits and breakthroughs and logged the same two 5,460-byte GL texture shutdown leaks seen in the prior Lian tour. Browser runtime, low-end hardware and exhaustive pose/deformation checks remain untested.

Grip vertex clearance checks on 13, 16 and 17 mm weapon shafts at both mesh qualities found zero penetrating vertices after adjustment. This measures vertex distance to the grip cylinder, not swept collision testing. Both fan grips appear intact in actual hand-mounted pose captures. Fixed finger poses and stylised cloth joins remain visible in extreme close-up.

Measured visible source triangles at Qi Refining (outline pass adds render work):

| Character | Previous body* | Updated |
| --- | ---: | ---: |
| Lian | 41,328 | 41,328 |
| Hong | 14,892 | 35,524 |
| Su | 18,004 | 38,748 |
| Officers | 12,696-15,304 | 23,454-25,876 |
| Master | 12,216 | 23,468 |

*Body baseline is a fresh capture using old model code path. The fans include the new weapon geometry in both measured columns. These are named-figure source triangle totals only, excluding environment and crowd. Named disciples have 16-17 visible surfaces, officers 16-17, master 15. Crowd meshes remain unchanged. Actual Windows RTX 4080 Super capture samples range 31-44 FPS at Mist Vale and 22-41 FPS at Crimson Gate with 363-657 troops. They vary with scene activity/other work, not a controlled benchmark; a proper LOD profiling pass remains important before WebGL release. Prioritise reducing named and crowd render costs and shadows before rolling higher-detail models out further. **Correction:** the FPS figures here came from the engine's once-a-second counter just after the capture had run the fight forward, and are wrong; timed frame by frame, Crimson Gate runs at 250-300 FPS on that card (`tools/capture_frames.gd`).

## Reproduce

    $godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
    & $godot --path . --script res://tools/capture_named.gd -- --size=1920x1080 --phase=after
    & $godot --path . --script res://tools/capture_lian_hands.gd -- --size=1920x1080 --disciple=hong
    & $godot --path . --script res://tools/capture_lian_hands.gd -- --size=1920x1080 --disciple=su
    & $godot --headless --path . --script res://tools/sim_checks.gd

Do not overwrite the historical before captures with later builds.
