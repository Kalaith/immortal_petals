# Tie Shan

Defeat the hired axe at Stone Corral and win Nine Bend Gorge in Chapter Two. Her roster ID is `shan`. The encounter uses `shan_hired`. The short lines in scenes and battle text are provisional for the story rewrite.

The editable model and axe are built in `scripts/presentation/world/shan.gd`. The two-handed grip is solved in `axe_motion.gd`. The first reference informed the swing, the second the jade and layered clothing, the third the double blade and rear silhouette, and the fourth the shoulders and brow. The game version wears trousers and a single right pauldron.

## Focused checks

Run these from the project root in PowerShell.

```powershell
& 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tools/check_shan.gd
.\tools\Capture.ps1 -Tour res://tools/capture_shan.gd -Resolution 1920x1080
.\tools\Capture.ps1 -Tour res://tools/capture_spells.gd -GameArgs '--who=shan' -Resolution 1920x1080
.\tools\Capture.ps1 -Tour res://tools/capture_spells.gd -GameArgs '--foe=shan_hired','--land=nine_bend' -Resolution 1920x1080
```

## Follow-up

The bot lost both Mirror Lake trials to officers at 96 and 133 seconds. Reproduce with `tools/battle_spread.gd -- --land=mirror_lake --leader=shan --first=1 --count=2`. Compare more seeds and another leader before tuning the reflection fight. The grip check measures hand contact with the shaft. It does not test clothing intersections throughout the gait.
