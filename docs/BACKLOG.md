# Immortal Petals — implementation backlog

Updated 2 January 2027 against master (1847cb6). No set is queued at present. This is the agent work queue, not a second design document. See GAME_DESIGN.md for the intended experience and implemented rules.

## Current scope

- All 15 lands are implemented. Jiang Yulan is recruitable; Nascent Soul, Heaven's Step, vows, elemental reactions, sister calls and the victory dance already exist.
- Chapter One's three lands all have the road/outpost layout.
- Keep the existing campaign, recruitment, rewards, save compatibility and cultivation pillars. No new playable characters, generic gear slots, multiplayer, open world or skill tree in the current queue. Three-player drop-in co-op is a separate post-jam stretch goal in GAME_DESIGN.md, not a dependency or task here.
- Character production and animation are separate work; do not rebuild named models, hands, rigs, or the crowd rig as part of these tasks. At revision time footwork changes were in progress in other files; don't overwrite or commit them.

## How to run the backlog

Take the first unfinished milestone whose dependencies are complete. If a dependency has been removed from the queue, confirm it shipped in the design or Git history rather than recreating it. Each is a **20–30 minute target**, not a promise to implement an entire subsystem in one session. Keep changes playable, use existing assets and APIs first, and defer extra polish to the next listed slice. If the time budget is nearly spent, finish the smallest working slice, run its check, commit it, and record the residual task here. Do not substitute a full-project review or tour for implementation. No human playtest prerequisites; agent evidence is explicitly not human validation.

- Read only relevant design/code, then implement. All checks referenced below without an existing definition are proposed new focused checks, registered in tools/sim_checks.gd.
- Preserve master and unrelated changes. Follow AGENTS.md: typed GDScript, files <800 lines and functions <400, data in data/, deterministic sim.rng, compatibility renderer. New persistent fields require versioned migration from the current save version (see VERSION in save_game.gd), snapshot/from_snapshot/problems and round-trip checks. Never use the user's real save for tests.
- Each milestone: one meaningful playable change, targeted check, relevant capture if visible, update durable decisions in GAME_DESIGN.md, remove the completed milestone from this queue (see its commit for history). Commit only your own files; no push or publish. If other work is dirty, isolate your own diff, don't reset or stage it. Do not mark an unverified task done.
- For numerical changes, compare before/after using the same seeds and leader/realm. Do not tune unrelated officers or inflate awake enemy counts. Keep first-time battles fair; Crimson Gate harder than the Vale; guard the updated cultivation pace in GAME_DESIGN.md. New movement work may change timings, so old measurements are reference only, not fresh baselines.
- Facts about a simulated win or capture are not claims of human playtesting.

### Focused verification commands (PowerShell)

```powershell
$godot = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path . --audio-driver Dummy --script res://tools/sim_checks.gd -- --only=check_data_validates
& $godot --headless --path . --audio-driver Dummy --script res://tools/sim_checks.gd -- --only=check_files_stay_within_size_limits
& $godot --headless --path . --audio-driver Dummy --script res://tools/battle_spread.gd -- --land=mist_vale --leader=lian --first=1 --count=1
.\tools\Capture.ps1 -Tour res://tools/capture_land.gd -GameArgs '--land=mist_vale' -TimeoutSeconds 60
```

Use the exact check name or a narrow filter. Run long battles one at a time with a 60-second per-process limit (spread stops after 45 seconds); record actual seeds played, wins, time, remaining health and peak awake troops. For visuals use the appropriate existing capture or a short new targeted tour at 1920x1080, inspect the resulting screenshot. Use capture_frames.gd with matching land, seed, leader and --still for real frame comparisons, never FPS measured after skip(). Do not run all tours for a single feature.

## 1. Growth that lasts the whole campaign

Nothing is queued here: G1 to G12 and C1 to C5 are in the game. The rules, prices and reasons are in GAME_DESIGN.md, "Growth across the campaign"; change a number there and in balance.json together.

## Room for ten disciples

The full game may have about ten playable characters, perhaps the sect master too, but only in new game plus or as a final boss (see "Parked deliberately"). Nothing may name a disciple or count on four: who they are is `disciples.json`, and `checks_ten.gd` / `capture_ten.gd` play with six stand-ins. Rules, saves, voices, dances, joining scenes, pages and the choice of a party all hold.

## 2. Complete the campaign

Nothing is queued here: all fifteen lands and the ending are in the game. Story continuity: the Court of Still Heaven takes a tenth of the lands' qi. Ten years ago Plum Mountain refused; the Iron Fang were hired, and Jiang Yulan gave herself to the Court. The Sovereign's Gate kept both the sects from ascending and collectors from descending. The last door opens for those who stand together. Do not contradict the existing scenes or define the nameless master. Keep all fifteen territories playable.

## 3. Give the sanctuary more reasons to visit

Nothing is queued here. Do not change cosmetic grounds into mandatory power upgrades or add busywork. Existing halls, the training yard and tea house are the access points.

## 4. Targeted release-readiness follow-through

Nothing is queued here. The first clash at Foot of the Mountain (630 soldiers) now has 99% of its frames under 16.7 ms on an RTX 4080 Super, with a rare one over; the figures are in GAME_DESIGN.md. Known and open: no slower machine has been measured, neither in full nor with the "Simpler graphics" switch. Every check module passed again on 2 January 2027, after JS5 (`checks_battle` takes over a minute: run its checks by name). After the junior survival work the bot won every land again: Lian, seeds 1 and 2, no juniors, 30 of 30. Every land and the main pages were captured and looked at again after that work, without a fault but one line on the juniors' page, since mended. That is not a human playtest.

## Parked deliberately

- Beyond fifteen lands, additional named sisters, a shared skill tree or general gear inventory.
- Permanent loss of territories, mandatory settlement upgrades for cosmetic works, a seamless open world. Multiplayer is deferred until after the January jam; see the stretch goal in GAME_DESIGN.md.
- More enemies active around the leader as the main measure of scale. Keep the game readable and performant.
- The sect master as somebody who fights: only in new game plus, or perhaps as a final boss. Not decided which; not part of the first campaign.
- Human campaign playtest, trailer and jam submission work are tracked separately; agent tests above must not claim they replace human verification.

## 5. Junior disciples and independent companies

J1 to J12 are in the game and described in GAME_DESIGN.md. Their survival rules (JS1 to JS5) are too. Another junior needs only an entry in juniors.json and her scenes. Neither juniors nor companies may become a new compulsory objective.

### Junior survival, rescue and casualties

JS1 to JS5 are in the game and described in GAME_DESIGN.md (the bullets from "A junior who is hurt" to "In danger on another road"). Nothing is queued here. Three companies in Mist Bamboo Vale for 90 s, seeds 1, 2, 3, 4 and 21, before and after: 492 and 481 felled on average. Before, 7 of 20 juniors fell; now 13 of 20 leave the field hurt, 12 of them by turning back in time and 1 helped up, and none was missed (`tick_cost.gd --seed=`). In ordinary battles it is more: with juniors along (`battle_spread.gd --juniors`, Lian, 24 battles in 11 lands) the bot won 23, and 61 of 69 juniors were hurt: 54 turned back, 2 were helped up, 2 were down at the end and 3 died, all at Drowned Library (6 battles, 18 juniors; the one defeat was there too). Since then whoever turned back recovers and may rejoin once: the same 24 battles were won and lost alike, and 45 of 69 came home hurt (34 turned back, 5 helped up, 3 down at the end, 3 died, again at Drowned Library). The bot never goes to help anybody, so a player should lose fewer. As whoever is hurt sits out the next expedition, a junior travels about every other time. Still open, and only for a person: whether that is too often, and whether the warning, the 18 s and the 30% feel fair in play.

### Splitting into companies on the other lands

SP1 to SP7 are in the game and described in GAME_DESIGN.md ("Companies on different roads" and the two after it). Nothing is queued here. Nine Bend Gorge is not split because everyone is after one commander who runs; the other lands with a job are fought together for good.

## 6. Somebody joins: recruitment cinematics

RC1 to RC4 are in the game and described in GAME_DESIGN.md ("Somebody joins"). Nothing is queued here.

## 7. A face of her own for every junior

JF1 to JF3 are in the game and described in GAME_DESIGN.md ("A face of her own"). Nothing is queued here. Those who work at the sect (`attendants.json`) still share one face and could use the generator; the soldiers, seen only in a crowd, don't need it.
