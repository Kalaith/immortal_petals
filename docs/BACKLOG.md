# Immortal Petals — implementation backlog

Updated 2 January 2027 against master (00846f0). This is the agent work queue, not a second design document. See GAME_DESIGN.md for the intended experience and implemented rules.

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

Nothing is queued here. The first clash at Foot of the Mountain (630 soldiers) now has 99% of its frames under 16.7 ms on an RTX 4080 Super, with a rare one over; the figures are in GAME_DESIGN.md. Known and open: no slower machine has been measured, neither in full nor with the "Simpler graphics" switch. Every check module passed on 2 January 2027, every land was won by the bot, and every land and the main pages were captured and looked at. That is not a human playtest.

## Parked deliberately

- Beyond fifteen lands, additional named sisters, a shared skill tree or general gear inventory.
- Permanent loss of territories, mandatory settlement upgrades for cosmetic works, a seamless open world. Multiplayer is deferred until after the January jam; see the stretch goal in GAME_DESIGN.md.
- More enemies active around the leader as the main measure of scale. Keep the game readable and performant.
- The sect master as somebody who fights: only in new game plus, or perhaps as a final boss. Not decided which; not part of the first campaign.
- Human campaign playtest, trailer and jam submission work are tracked separately; agent tests above must not claim they replace human verification.

## 5. Junior disciples and independent companies

J1 to J12 are in the game and described in GAME_DESIGN.md. The new survival queue is below. Another land of strongholds with roads can be split between companies by giving it `companies` in territories.json, and another junior needs only an entry in juniors.json and her scenes. Neither may become a new compulsory objective.

### Junior survival, rescue and casualties (new queue; J1-J12 stay shipped)

**Design direction:** Juniors are people to protect, not extra troop slots. Only named juniors can be permanently lost in combat; main playable disciples always survive defeat and withdraw. The current knock-down-and-return behaviour is the shipping baseline, not the desired final rule. Deliver the following slices after the current campaign playtesting, with permanent risk disabled until its warnings and rescue mechanics work. Keep the existing roles, mentor/realm caps, optional recruitment and troop budget.

#### JS1 - A frightened junior withdraws before she falls (20-30 min)
- **Player-facing improvement:** At low health, a junior calls out by name and retreats rather than continuing to attack; her mentor can see where she is going.
- **Change:** Add a tunable withdrawal threshold (start at 25% health) to `balance.json`; in `battle/novices.gd`, `crowd.gd` and `trooper.gd`, stop attacking, drawing aggro and chasing once retreating, then use existing pathing to reach a safe rally point on her company's route. Give her a visible named low-health/retreat cue in `junior_view.gd` and `hud.gd`, with a readable minimap marker. Keep the existing 18% single-hit cap and current safe outcome until later slices.
- **Depends on:** existing J5, J8, J11-J12 (shipped); `Ways`, `Companies`, existing battle events.
- **Acceptance/check:** A scripted hit sequence makes sword, bow and guard juniors withdraw at the threshold once; they stop attacking/drawing aggro, do not immediately rejoin combat, and can reach a safe rally without teleporting or being stuck behind a camp. At full health behaviour is unchanged. Main disciples and normal soldiers are unaffected. Add `check_junior_withdrawal` and inspect one close-up battlefield capture with named warning and marker.

#### JS2 - Rescue a fallen junior (20-30 min)
- **Player-facing improvement:** If her escape is cut off, a fallen junior creates a brief, urgent rescue opportunity, not another mandatory objective.
- **Change:** Replace the immediate removal in `Novices.withdraw` at zero HP with a distinct downed state and persistent battle-local casualty record. Show a named warning (e.g. "Xiaoyu is down!"), location and clearly visible countdown. A mentor reaching her (or any player-controlled sister through a simple rescue interaction) secures her and sends her to safety; an AI mentor can rescue when close without abandoning the whole battle plan. Start with a generous tunable rescue window, roughly 15-20 seconds. Unrescued juniors remain safe for now pending JS4.
- **Depends on:** JS1; `battle_sim.gd`, `novices.gd`, `companies.gd`, battle HUD/input and `junior_view.gd`. No new unit or crowd slot.
- **Acceptance/check:** Knock down a junior, find her through the warning, reach and rescue her before expiry; player and AI rescue each work once, do not resurrect or duplicate the unit, and cannot add rewards. A missed rescue expires visibly rather than remaining an endless alarm. No timer or damage can permanently kill a main disciple. Add `check_junior_rescue`; capture the rescue cue at 1920x1080.

#### JS3 - Bring injured disciples home (20-30 min)
- **Player-facing improvement:** A junior who retreats safely or is rescued returns injured, keeps her earned cultivation and needs a short recovery before travelling again.
- **Change:** Pass named survivor outcomes from `BattleSim.result()` to `Run.finish_battle()` and persist injury/recovery in `Juniors`; default existing juniors to healthy through a versioned migration in `save_game.gd` (currently v14). One subsequent settled expedition at home is a reasonable starting recovery period. Show injured/recovering/ready in the gains and juniors panels and at the map table; disallow deployment while injured. A reserved, absent or freshly recruited junior must not be wrongly injured. Do not award service for missed expeditions; allow a rescued participant her normal service for a win.
- **Depends on:** JS2; `run.gd`, `juniors.gd`, `save_game.gd`, `gains_panel.gd`, `juniors_panel.gd`, `map_panel.gd`, `folk.gd`.
- **Acceptance/check:** Retreat and rescue resolve exactly once on a settled battle, named junior retains mentor/grade/served, sits out the next expedition and becomes deployable after recovery. Older v14 saves load healthy; round-trip injured and recovered entries. A restart or abandon before a result does not apply casualties. Add `check_junior_recovery` plus migration and result checks; capture status in the sect UI.

#### JS4 - Make an ignored rescue a genuine risk (20-30 min)
- **Player-facing improvement:** The stakes are now real: leave a junior down and unrescued and she may never come home. The rules are explicit before deployment and throughout combat.
- **Change:** Add a bounded, tunable, non-zero and non-guaranteed fatality chance for an unrescued junior whose full rescue window expired. Use deterministic battle RNG (calculate once per eligible junior per completed result, not per frame/damage tick or when opening the report). Show the risk and consequences in the deployment UI **before enabling loss**, and announce the missed rescue and final outcome by name; safe retreats, rescues, a window cut short by battle end, and ordinary low health alone cannot be fatal. A loss as well as a win may settle an eligible casualty; abandoning/restarting without settling the result must not spend or duplicate outcomes. No forced casualty in tutorials or scripted story events. Only juniors can be marked deceased; main disciples always survive/flee.
- **Depends on:** JS1-JS3; result flow, data validation, `Juniors` persistent records and save migration. Keep the deceased identity as a tombstone/history record so she cannot be recruited again, does not occupy travelling/mentor slots, is absent from the training yard, cannot be assigned or accrue service; open the freed slot normally. Show cause, land, mentor and name in the outcome and a simple memorial/annals entry; never delete the rest of a save. She is optional, so no story, cultivation or campaign gate may depend on her survival.
- **Acceptance/check:** With controlled deterministic outcomes prove both injury and death after missed rescue, no fatal outcome after safe rescue or withdrawal, permanent loss persists across save/reload and revisiting the recruitment camp, and no main disciple can enter the dead state even on defeat. Repeated results do not re-roll or reapply a casualty. Validate that the player can still complete the campaign after losing all juniors. Add `check_junior_casualties`, `check_junior_no_rerecruit` and a main-disciple survival regression. Inspect deployment warning and named result screenshots.

#### JS5 - Fair danger across independent companies (20-30 min)
- **Player-facing improvement:** Protecting juniors matters across all three fronts, but nobody dies silently because the player is controlling a different sister.
- **Change:** Carry junior rescue/retreat states through `Companies` leader switches, rally/separate commands, AI mentors and crowd activation. Warn globally by name, mentor and front; allow rapid switch to the relevant company. Keep risk fair for distant or blocked juniors (safe withdrawal or injury if a meaningful rescue warning/window cannot actually be offered). Mentors should not run into another front merely to save a remote junior; use their existing paths and local rescue. Never increase active troop capacity or require a rescue to win a map.
- **Depends on:** JS4 plus existing company split/role systems.
- **Acceptance/check:** In Mist Bamboo Vale with three companies and deployed sword/guard/bow juniors, test a remote low-health warning, switch and rescue, safe AI withdrawal/rescue, and a missed **reachable** rescue; no duplicated junior/markers, no unannounced offscreen permanent death, no change to territory or recruitment attribution. Verify held/optional/no-junior maps and main disciples still work. Run `check_junior_company_survival` plus existing company/junior checks; compare same-seed battle spread and real-frame/tick cost with a matching baseline. Tune warning timing and retreat reliability before raising fatality risk; human playtest the feeling separately.
