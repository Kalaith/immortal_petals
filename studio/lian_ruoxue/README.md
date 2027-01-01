# Lian Ruoxue in Willow Ford

Open Lian_Ruoxue_v02.blend in Blender 5.0. The Willow Ford camera follows the rear battle mockup. Porcelain faces the head directly and Three quarter shows the cheek and jaw. Switch the active camera to Turntable for a 12-second orbit. Use a Cycles render for vertex-painted eyes and skin.

The second mockup guides the new face, centre part, pearl drops and standing collar. The profile, shoes and embroidery are interpretations. Version 01 preserves the earlier game-inspired portrait and forehead mark.

This is a static costume study with separate surfaces and no complete anatomy beneath the garments. The locks and ribbon shapes belong to this pose. The eyes use painted curved surfaces. There is no deformation rig or game export.

From the project root with Blender on PATH, the following rebuilds version 02 and overwrites its review renders. Save manual edits under a different filename first.

```powershell
blender -b --python-exit-code 1 -P studio/lian_ruoxue/build.py -- portrait angle front rear side
```
