# Lian Ruoxue in Willow Ford

For the playable rig, open Lian_Ruoxue_v09.blend and read the [production checklist, edit guide and measurements](PRODUCTION.md). The instructions below cover the original study only.

## High-resolution reference

Open Lian_Ruoxue_v05.blend in Blender 5.0. The Willow Ford camera follows the rear battle mockup. Porcelain faces the head directly and Three quarter shows the cheek and jaw. Switch the active camera to Turntable for a 12-second orbit. Use a Cycles render for vertex-painted eyes and skin.

The second mockup guides the new face, centre part, pearl drops and standing collar. The profile, shoes and embroidery are interpretations. Version 01 preserves the earlier game-inspired portrait and forehead mark.

Version 03 scales the version 02 portrait uniformly to 90% of its former size around the jaw. The Footwork, Heel and Sword hand cameras show contact details. The forefoot and heel tread sit on the studio floor in this stance.

Version 04 adds sculpted hands and individual nail plates. Open hand shows the left hand from above. Sword hand and Opposition show opposite sides of the grip. The hand photograph guides finger length, taper and nail shape.

Version 05 revises the sword wrist, grip and hilt length. Knuckle line adds an elevated view of the transition from cuff to fingers.

Version 05 is a static costume study with separate surfaces and no complete anatomy beneath the garments. The locks and ribbon shapes belong to this pose. The eyes use painted curved surfaces. There is no deformation rig or game export.

From the project root with Blender on PATH, the following rebuilds version 05 and overwrites its review renders. Save manual edits under a different filename first.

```powershell
blender -b --python-exit-code 1 -P studio/lian_ruoxue/build.py -- portrait angle front rear side boots heel grip hand thumb knuckles
```
