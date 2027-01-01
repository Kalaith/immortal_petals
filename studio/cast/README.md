# Rigged cast

[Front](../../docs/verification/cast_front.png) · [Back](../../docs/verification/cast_back.png) · [Faces](../../docs/verification/cast_faces.png) · [Action](../../docs/verification/cast_action.png) · [Godot turnarounds](../../docs/verification/cast.mp4)

| Character | Blender 5 source | Godot scene | Visible source triangles in guard or idle |
| --- | --- | --- | ---: |
| Hong Yanmei | [hong.blend](hong.blend) | [hong.tscn](../../assets/characters/hong/hong.tscn) | 233,416 |
| Su Qinglan | [su.blend](su.blend) | [su.tscn](../../assets/characters/su/su.tscn) | 219,856 |
| Mei Yun | [mei.blend](mei.blend) | [mei.tscn](../../assets/characters/mei/mei.tscn) | 203,152 |
| Sect Master | [master.blend](master.blend) | [master.tscn](../../assets/characters/master/master.tscn) | 210,384 |

Each file starts from [Lian v09](../lian_ruoxue/PRODUCTION.md). Each character has a separate facial shape, painted eyes, costume and hair. The grey beard follows the earlier in-game Master.

## Editing

Keep the Ruoxue armature name and bind pose for shared animation tracks. The exporter uses the first material's diffuse colour and roughness, or the Tint attribute for painted surfaces. Keep UVs inside the unit square. Objects with a part property are exported. Part 04 marks fabric that folds onto the lap. The set property groups surfaces that switch visibility together.

The exporter removes authoring controls from the runtime copy. Godot imports 119 bones, generates distance meshes and uses one silk material per actor across three visible meshes for civilians and four for armed disciples. The triangle counts above precede distance reduction.

The glaive and right fan follow Sword. The second fan follows LeftHand. Su switches both hands together between Open and Grip. The controller shares animation libraries by style while keeping the current pose, expression, damage and cloth state per actor. Figure._dress selects the scene.

## Rebuilding

From the project root with Blender 5 on PATH, use hong, su, mei or master. The first command overwrites that character's blend from Lian v09. Skip it when exporting manual edits. The second writes the GLB and brocade atlas. Running the exporter without a character argument still exports Lian.

~~~powershell
blender -b --python-exit-code 1 -P studio/cast/build.py -- hong
blender -b --python-exit-code 1 -P studio/lian_ruoxue/export.py -- hong
$godot = "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . --import
& $godot --headless --path . --script res://tools/check_ruoxue.gd
& $godot --path . --script res://tools/capture_cast.gd -- --size=1920x1080
& $godot --path . --script res://tools/capture_cast.gd --write-movie "$env:TEMP/petals_cast.avi" --fixed-fps 30 -- --size=1920x1080 --reel
ffmpeg -y -i "$env:TEMP/petals_cast.avi" -an -vf "trim=start_frame=2:end_frame=1922,setpts=PTS-STARTPTS" -c:v libx264 -crf 17 -pix_fmt yuv420p -movflags +faststart docs/verification/cast.mp4
~~~

The reel uses the playable rigs in a review scene. The hands use fitted grips and the sleeves use secondary bones. Neither performs collision solving. Check fast swings, bent elbows and the shaft behind Hong's hand after pose edits.

## Verification

Godot 4.7.2 Compatibility at 1920x1080 on an RTX 4080 SUPER. The live capture_frames.gd tour sampled three seconds after each approach, with no other game run active.

| Leader and land | Mean frame time at 6 s | Mean frame time at 20 s |
| --- | ---: | ---: |
| [Hong at Crimson Gate](../../docs/verification/battle_crimson_gate_start.png) | 6.4 ms | 6.3 ms |
| [Su at Mist Bamboo Vale](../../docs/verification/battle_mist_vale_start.png) | 5.0 ms | 4.4 ms |

The Windows release booted headless. All cast rig checks passed using its embedded pack. The tea house tour captured [Mei speaking](../../docs/verification/tea_attendant.png) and [the Master seated](../../docs/verification/tea_seated.png).

The full simulation run passed 107 of 110 scenarios. Running checks_chapters before checks_returns and checks_controls also reproduced the three failures on the original revision 783c66a. Both affected modules passed separately with the new cast.
