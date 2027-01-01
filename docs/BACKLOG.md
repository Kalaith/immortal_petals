# Immortal Petals — implementation backlog

Updated 2 January 2027 against master (00846f0). This is the agent work queue, not a second design document. See GAME_DESIGN.md for the intended experience and implemented rules.

## Current scope

- 13 of 15 lands are implemented: Chapters One–Three and Moonlit Tombs / Cloud Stair in Chapter Four. Jiang Yulan is recruitable; Nascent Soul, Heaven's Step, vows, elemental reactions, sister calls and the victory dance already exist.
- Willow Ford has the new road/outpost layout. Mist Bamboo Vale and Crimson Gate remain on the old open layouts. The final two lands are Mirror Lake and White Jade Registry.
- Keep the existing campaign, recruitment, rewards, save compatibility and cultivation pillars. No new playable characters, generic gear slots, multiplayer, open world or skill tree.
- Character production and animation are separate work; do not rebuild named models, hands, rigs, or the crowd rig as part of these tasks. At revision time footwork changes were in progress in other files; don't overwrite or commit them.

## How to run the backlog

Take the first unfinished milestone whose dependencies are complete. If a dependency has been removed from the queue, confirm it shipped in the design or Git history rather than recreating it. Each is a **20–30 minute target**, not a promise to implement an entire subsystem in one session. Keep changes playable, use existing assets and APIs first, and defer extra polish to the next listed slice. If the time budget is nearly spent, finish the smallest working slice, run its check, commit it, and record the residual task here. Do not substitute a full-project review or tour for implementation. No human playtest prerequisites; agent evidence is explicitly not human validation.

- Read only relevant design/code, then implement. All checks referenced below without an existing definition are proposed new focused checks, registered in tools/sim_checks.gd.
- Preserve master and unrelated changes. Follow AGENTS.md: typed GDScript, files <800 lines and functions <400, data in data/, deterministic sim.rng, compatibility renderer. New persistent fields require versioned migration from the current save version (currently 5), snapshot/from_snapshot/problems and round-trip checks. Never use the user's real save for tests.
- Each milestone: one meaningful playable change, targeted check, relevant capture if visible, update durable decisions in GAME_DESIGN.md, remove the completed milestone from this queue (see its commit for history). Commit only your own files; no push or publish. If other work is dirty, isolate your own diff, don't reset or stage it. Do not mark an unverified task done.
- For numerical changes, compare before/after using the same seeds and leader/realm. Do not tune unrelated officers or inflate awake enemy counts. Keep first-time battles fair; Crimson Gate harder than the Vale; guard the existing realm economy. New movement work may change timings, so old measurements are reference only, not fresh baselines.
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

## 1. Finish the first chapter's battlefield layouts

The goal is a readable country of clearings, roads, loops and gates, not an open rectangle containing extra camps. Preserve the ready-to-play version of each land throughout. Existing strongholds, story, treasures, officer IDs and recruitment remain intact.

### F9 — Teach the Ford's first gate (20–30 min)
- **Player improvement:** a newcomer understands which outpost opens the Toll House road, where the next goal is and why the two side paths are worth exploring.
- **Change:** run a narrow seeded Ford route from entry through first gate, one optional find and commander. Improve initial objective/hint and map marker only where the route exposes confusion; label the gate holder and the reason it opens. No map redesign.
- **Depends / systems:** none; posts.gd, jobs.gd, hud.gd, field_map.gd, text_battle.json; existing capture_posts/capture_land.
- **Acceptance / verify:** starting marker leads to Toll House; closed gate blocks traversal, capture opens it and updates the marker; both finds remain accessible. Add check_ford_onboarding; run existing check_bot_opens_the_gate, check_finds and check_willow_ford_won individually; inspect entry and opened-gate screenshots. Record time and if hints are sufficient for a scripted route.

### F10a — Give Mist Bamboo Vale a road network (20–30 min)
- **Player improvement:** choose two approaches through bamboo terraces to the Lower Belfry and find Su in the archive, rather than seeing every camp at once.
- **Change:** replace the open field with a coherent approximately 180 x 240 m closed-ground layout using roads/clearings, thicket barriers, two connected loops; relocate the existing camps/commander and optional archive together with their props. Start with existing troop budget, rewards and core objectives. Keep all original IDs.
- **Depends / systems:** F9; territories.json, ground.gd, ways.gd, layout.gd, scenery.gd; use existing thicket rendering.
- **Acceptance / verify:** both routes reach the required strongholds; archive reachable without mandatory dead-end detour; no inaccessible camp or overlap in a road mouth. check_data_validates, check_mist_vale_won, capture_land for mist_vale; verify roads in map and from player view.

### F10b — Make the Vale's side roads worthwhile (20–30 min)
- **Player improvement:** six small outposts and three rewarding side paths make the Vale feel like territory being reclaimed.
- **Change:** add outposts/gate shortcuts/bands/finds using existing data contracts. Reach roughly ten meaningful places total, with no optional outpost preventing victory. Gate placement must teach and never trap the player. Keep garrisons in distant sections asleep; avoid adding archers where the route has no cover or approach.
- **Depends / systems:** F10a; territories.json, posts.gd, finds.gd, camps.gd, field_map.gd.
- **Acceptance / verify:** main objective still winnable with no optional captures; every dead end pays once, shortcuts open correctly, Su's rescue still works. Run check_gates_can_be_opened, check_roads_are_lived_in, check_mist_vale_won (separately); capture map and archive route.

### F10c — Balance and dress the Vale (20–30 min)
- **Player improvement:** bamboo terraces, belfry and sunken archive read as distinct areas without obscuring combat or causing a long empty walk.
- **Change:** polish existing scenery placement / archers / camp densities and tune only Vale rewards and troops. Aim at about 750 total enemies and roughly four minutes at the existing intended realm; reduce its fixed qi reward from 75 toward the original 45 only if added KO qi compensates.
- **Depends / systems:** F10b; balance.json, territories.json, scenery.gd, wilds.gd, capture_frames.gd.
- **Acceptance / verify:** compare three matched seed battles versus pre-change, most won, targeting 180–270 sec; total qi/first breakthrough pace not worse, peak awake troops/frame cost no meaningful regression. check_realm_pace, spread and capture_battle for mist_vale, inspect one route and combat still. Record measured tradeoffs rather than forcing a time target.

### F11a — Make Crimson Gate a layered fortress (20–30 min)
- **Player improvement:** approach through either Watch, then War Drum Court and Golden Throne; feel the fortress unfold in layers.
- **Change:** replace open rectangle with connected outer road, two branches to central court and final throne; reuse current captain, commander, vault, ring and troop data. Use existing closed ground/road systems; no optional gate required for victory.
- **Depends / systems:** F10a (F10c before balance); territories.json, layout.gd, ways.gd, ground.gd.
- **Acceptance / verify:** both Watch routes are valid; throne barrier depends only on required holds, tribute vault accessible, War Drum Court retains its surrounding crowd. check_data_validates, check_crimson_gate_won, capture_land and capture_ring on relevant fixture.

### F11b — Add garrison outposts and fortress shortcuts (20–30 min)
- **Player improvement:** reclaim walls and side courts, see gates open and gain routes back to the central court.
- **Change:** add approximately seven outposts / four optional finds to reach about twelve meaningful locations, with roads and loops; install gates opened by appropriate required or optional posts. Existing masonry buildings/walls frame routes; use safe existing barrier obstacles (no new renderer required).
- **Depends / systems:** F11a; territories.json, posts.gd, camps.gd, field_map.gd, battle_view.gd.
- **Acceptance / verify:** no gate bypass on foot, no unreachable required goal in either order, all finds reachable and awarded once; throne still winnable. check_gates_can_be_opened, check_finds, check_crimson_gate_won; capture map and a shortcut.

### F11c — Balance and finish fortress presentation (20–30 min)
- **Player improvement:** the harder first-chapter finale reads clearly as a military fortress; dangerous officers, not endless travel, provide challenge.
- **Change:** tune its garrison toward 900 distributed enemies and about five minutes; use existing masonry/roof assets and collision-aligned cover. Reduce fixed qi 165 toward 120 only if KO reward compensates. Keep the current active crowd cap.
- **Depends / systems:** F11b, F10c; territories.json, officers.json only where Crimson Gate requires it, scenery.gd, capture_frames.gd.
- **Acceptance / verify:** three matching seeds per Lian/Hong/Su across individual processes; all can win, gate harder than Vale, target 240–330 sec without frame/awake regression. Run check_crimson_gate_won and check_crimson_gate_won_with_fans separately; capture troop ring, commander and one fortress vista. If tuning needs another session, record the remaining offending case rather than retuning the campaign.

## 2. Complete the campaign

Story continuity: the Court of Still Heaven takes a tenth of the lands' qi. Ten years ago Plum Mountain refused; the Iron Fang were hired, and Jiang Yulan gave herself to the Court. The Sovereign's Gate kept both the sects from ascending and collectors from descending. The last door opens for those who stand together. Do not contradict the existing scenes or define the nameless master. Keep all thirteen current territories playable.

### S3a — A playable spar in the training yard (20–30 min)
- **Player improvement:** practise Lian against Hong without risking spoils or travelling to a real battlefield.
- **Change:** add a practice-only setup from an interaction with Hong once recruited. Reuse BattleScreen, challenge/ladder and existing Hong move data; small yard, no soldiers, guard break ends spar, exit returns to the same sect. Isolate practice from normal Run.finish_battle, rewards, counters and save writes, including seed consumption.
- **Depends / systems:** none; sect_screen.gd, main.gd, battle_sim.gd, challenge.gd, Fighter, officers.json / disciples.json.
- **Acceptance / verify:** enter, break guard or leave, return to the sect; winning/losing/exiting leaves run.snapshot() identical, even RNG. Add check_spar_isolated; capture one bout and return. Keep normal land entry unchanged.

### S3b — Choose which disciples spar (20–30 min)
- **Player improvement:** try any recruited disciple and her current dao against another; learn dodge windows and techniques.
- **Change:** extend the practice picker and shared opponent adapter to all four disciples' existing weapons/moves/elements (use stats from Run.stats and map attack shapes into officer moves; no new model). Distinct rosters, no guests or ascended disciples. Spirit refills in practice only.
- **Depends / systems:** S3a; disciples.json, run.gd, fighter.gd, duelists.gd, sect picker, battle_screen.gd.
- **Acceptance / verify:** all available ordered pairs can start and finish; opponent has recognizable attacks, chosen dao matters, controls work with pad, no new permanent event or reward. Add check_spar_pairs with short fixtures rather than playing all full matches. Capture Su versus Yulan.

### L14a — Mirror Lake: first reflection trial (20–30 min)
- **Player improvement:** a new optional-order Chapter Four land where she duels her reflection on still water.
- **Change:** add mirror_lake as a small, playable ladder land unlocked after Moonlit Tombs, parallel to Cloud Stair (use appropriate realm and current difficulty scale near 4.1, not the obsolete level 3.3). Reuse Snow Crane's ladder and water theme, make a complete initial trial against the leader's own adapted fighter. Add rewards, map placement, story for all four and Mei, replay support; no soldiers that can fight. Preserve the existing partial-campaign trial behavior until Registry is implemented; L15a verifies the final fifteen-land unlock.
- **Depends / systems:** S3b; territories.json, officers/disciples.json, ladder.gd, jobs.gd, chapters.gd, scenes.json, text_battle.json, checks_chapters.gd.
- **Acceptance / verify:** each eligible leader sees her own model/moves; win/lose/return/replay works, map offers both branches where intended, no placeholder references. Add check_mirror_lake_won and run check_data_validates/check_chapters separately; capture water court and map page.

### L14b — Reflections of her sisters (20–30 min)
- **Player improvement:** the duel trial tests her against the paths her sisters chose, not generic officers.
- **Change:** append sequential reflection courts for recruited, non-ascended sisters; no need to recruit every sister to finish. Derive bounded opponent stats and attacks from the expedition snapshot (realm, dao, equipment modifiers) not live save; make the actual reflected identity distinct, and write short fear-revealing lines. Do not change sister call rules outside this trial.
- **Depends / systems:** L14a, shared practice opponent adapter; ladder.gd, fighter.gd, layout.gd, scenes/text_battle.json, battle_bot.gd.
- **Acceptance / verify:** same seed/party same opponents; different leader/order/dao changes the matching moves; solo roster still winnable; no duplicate recruitment or side reward. Add check_mirror_roster; one spread for each leader (individual runs), capture one sister reflection. Target 2–3 min; use conservative health scaling.

### L14c — Give Mirror Lake its own visual language (20–30 min)
- **Player improvement:** reflection duels feel unlike ordinary combat, with a readable water surface and mirrored figures.
- **Change:** use water plane, restrained reflection/duplicate only for combatants, distinguishing tint/outline and clear wake or transition between duels; reuse models, no real-time reflection pass for crowds. Add existing warning cues so opponent and real player never become indistinguishable.
- **Depends / systems:** L14b; battle_view.gd, scenery.gd, fighter view / figure.gd, warnings.gd.
- **Acceptance / verify:** reflection visible from gameplay angle; telegraphs and health bars legible; different model/moves remain visible, no extra collision or damage from reflected meshes. Inspect targeted capture, compare frames using same seeded scene; check_warnings.

### L15a — White Jade Registry: a complete playable finale (20–30 min)
- **Player improvement:** after both Mirror Lake and Cloud Stair, enter the final white hall and end the Court's rule.
- **Change:** add white_jade_registry with four accessible chapter-themed courts, an existing stronghold job, final commander Registrar Wuyou using existing officer attack/phase schema, a playable victory plus ending_four and post-land dialogue. Can start from a compact layout; subsequent slices extend it. Add final scene consistent with register closed, not destroyed, and the remaining path to Heaven's Step. Tune near Cloud Stair, not obsolete 3.6.
- **Depends / systems:** L14a accepted, Cloud Stair already shipped; territories.json, officers.json, chapters.gd, text_battle.json, scenes.json, Run.finished, ascension.gd.
- **Acceptance / verify:** unlock requires both lands, four courts can fall in different orders, commander opens and victory records 15th land only once, correct ending and Heaven's Step unlock at highest realm; old 13-land save progresses without reset. Add check_registry_won, check_data_validates, check_chapters, check_realm_pace individually; capture map, boss, return.

### L15b — Bring home the help we earned (20–30 min)
- **Player improvement:** previously liberated lands send visible coloured reinforcement bands to the Registry, giving optional stronghold treasure rescues lasting meaning.
- **Change:** build bounded reinforcement selection from captured land and its earned optional treasure/gift, sorted deterministically from run setup. Reuse friendly troops and existing colours, cap within current friendly count rather than scaling unbounded; no surprise requirement to revisit every land. A minimal-recruit route still receives a playable army.
- **Depends / systems:** L15a; run.gd battle_setup, layout.gd, battle_sim.gd, crowd_view.gd, land look data.
- **Acceptance / verify:** fixture with more optional objectives yields visually distinct allied banners/reinforcement mix, capped and deterministic; no extra permanent reward, no ally spawning through walls. Add check_registry_reinforcements; inspect before/after captures and one spread with minimal army.

### L15c — Court memories: the bell court (20–30 min)
- **Player improvement:** one Registry court recalls Lotus Marsh: break a qi-draining bell rather than just defeating its guard.
- **Change:** extend per-camp goal selection only for this court using existing hold/bell systems. Keep other three normal and don't change Lotus Marsh's whole-land job. Register the bell on the map and goal HUD; barrier falls only after correct mixed goals.
- **Depends / systems:** L15a; jobs.gd, bells.gd, holdings.gd, hud.gd, bell_view.gd, battle_bot.gd.
- **Acceptance / verify:** no capture from mere troop defeat while bell intact, bell breaks once, remaining courts work regardless of order. Add check_registry_bell_court on small fixture; check_registry_won and check_bells on affected behavior; capture bell court.

### L15d — Court memories: hold the gate (20–30 min)
- **Player improvement:** defend a court against one approaching company, recalling Foot of the Mountain.
- **Change:** one finite, clearly announced company using existing troops/hold movement, short defensive objective only for that court. Reuse hold.gd warning and progress UI in local form; no global failure timer in the other courts, no infinite spawning. If the player misses the defense window, allow retry or win by defeating the same company, without trapping the finale.
- **Depends / systems:** L15c; hold.gd, jobs.gd, camp goal data, hold_view.gd, battle_bot.gd.
- **Acceptance / verify:** company begins only when intended, goal clear and ends once; other courts remain viable; no dueling or companion softlock. Add check_registry_hold_court, run check_registry_won once; inspect warning and success.

### L15e — Court memories: a duel of honour (20–30 min)
- **Player improvement:** bow to the captain of a third court for an honourable surrender, with the final court offering conventional crowd combat.
- **Change:** specify distinctive captain and court lines using challenge.gd, no new forced duel system; duel is an alternative to normal capture as elsewhere. Confirm mixed-task progression is understandable.
- **Depends / systems:** L15d; challenge.gd, officers.json, territories.json, text_battle.json, goals/hud.
- **Acceptance / verify:** can win by bow or normal combat, all four courts remain order-independent and barrier unlocks; no extra rewards for surrendered troops. Add check_registry_court_orders, verify one bowed and one normal run, capture duel.

### L15f — Registrar Wuyou: brush and names (20–30 min)
- **Player improvement:** the commander draws dangerous markings in the air and on the floor, announcing the coming strike.
- **Change:** use existing ink/patches, waves/warnings and data phase system to give Wuyou unique brush attack and visible transition. Keep existing winner/ending and avoid wholesale second.gd changes.
- **Depends / systems:** L15a; officers.json, second.gd, patches.gd, warnings.gd, fx.gd.
- **Acceptance / verify:** telegraph precedes damage, one predictable dodge route, any element can erase ink as elsewhere, boss still winnable alone. check_registrar_ink, check_warnings, one registry spread and phase capture.

### L15g — Registrar Wuyou: a sister struck from the register (20–30 min)
- **Player improvement:** Wuyou briefly removes a companion from the fight; reach the marked sister to restore her, then face a final direct-combat phase.
- **Change:** local boss phase component using bounded state and marked position; if no eligible sister, use simpler evadable marking on the ground instead. Never delete roster entries, bypass tier restrictions or make companion recovery mandatory for victory. Phase ends on timer/recovery, boss fights directly.
- **Depends / systems:** L15f; second.gd, calls.gd, battle_sim.gd, hud.gd, battle_bot.gd.
- **Acceptance / verify:** phase fires once, affected sister unavailable but not lost, recovery or timeout restores normal behavior; solo and party victories work; phase cleared on defeat/retry. Add check_registrar_release; use targeted fixture, capture mark and recovery; sample one solo and one party run.

### L15h — Final chapter pacing and handoff to Heaven's Step (20–30 min)
- **Player improvement:** a coherent finish of roughly six minutes, followed by understandable ascension choice, not a sudden end or inaccessible trial.
- **Change:** targeted finale balance and map/story transition polish, compare minimum and completed sect rosters, inspect ending/final ascension labels. Only adjust Registry numbers and finale-specific text. If another leader needs tuning record separate follow-up.
- **Depends / systems:** L15b, L15c, L15d, L15e, L15f, L15g; battle_spread, chapters.gd, ascension.gd, sect_screen.gd, data content.
- **Acceptance / verify:** every leader can complete Registry with appropriate cultivation; normal and mixed court order no softlock; trial blocked before 15 lands, available at highest realm afterward; ascension still requires somebody remaining able to lead. Run check_chapters, check_realm_pace and relevant existing trial checks; one seed per leader, then targeted ending capture. Use measured actual results; if >400 simulated seconds, extend bot/test bound only for this task and keep process cap.

## 3. Give the sanctuary more reasons to visit

Do not change cosmetic grounds into mandatory power upgrades or add busywork. Existing halls and tea house are the access points.

### S1a — Camera clearance at the sanctuary halls (20–30 min)
- **Player improvement:** master stays visible when walking close to a hall or its roof.
- **Change:** adapt clear_view.gd in sect_view._look for hall footprints registered by raise; preserve open_to behavior and authored gaze for talks, rites and finished works. Don't rebuild the hall.
- **Depends / systems:** existing battle clear_view; sect_view.gd, sect_halls.gd.
- **Acceptance / verify:** near-side and far-side camera shots of lodge and alchemy hall never hide the master, collision remains, objects restore when camera turns. Add check_sect_hall_clearance; inspect two captures. Existing check_clear_view unchanged.

### S1b — Camera clearance for grounds, gates and trees (20–30 min)
- **Player improvement:** the same readability around the gate, plum trees, walls and built works.
- **Change:** register relevant occluding geometry on _lay_out / finish_work, reset stale references when rebuilding; hide workers with hidden parent where necessary. Preserve pond/tea house visibility behavior.
- **Depends / systems:** S1a; sect_view.gd, clear_view.gd, folk.gd, sect_works.gd.
- **Acceptance / verify:** rotate around key PLACES on developed grounds; no floating worker or stump hiding master, no lost collision, no invalid references after a new work. Add check_sect_view_rebuild; capture gate and completed pond.

### S2a — Tea with Lian and Hong (20–30 min)
- **Player improvement:** invite the two to sit together after an expedition and hear a short conversation that builds familiarity.
- **Change:** introduce pair-keyed bond progress and last-tea battle index (save migration); first interaction at unoccupied tea house table, three authored Lian/Hong conversations in scenes.json. Seat the disciples using existing summon/folk/sit mechanisms; advance once on scene completion, restore routines. No combat effect yet.
- **Depends / systems:** none; Run.battles, run.gd, save_game.gd, sect_screen.gd, sect_view.gd, folk.gd, scenes.json.
- **Acceptance / verify:** unlocked after Hong joins; only one tea per returned expedition, no repeat from reload, three conversations advance in order, canceled/failed scene doesn't spend it; both resume routines. Add check_bonds and save migration fixture from v5, capture pair at tea.

### S2b — Invite Su to tea (20–30 min)
- **Player improvement:** choose who sits together, including Su, at the tea house or built pond table.
- **Change:** pair selector, unordered canonical pair IDs, three short scenes for Lian/Su and Hong/Su; only eligible roster members attend, no guest or ascended member. Until the next slice, display only pairs with authored scenes.
- **Depends / systems:** S2a; sect_screen/generic panel, scenes.json, folk.gd.
- **Acceptance / verify:** same cooldown shared, progress belongs to pair; supported pairs selectable with keyboard and pad. Add check_bond_pairs; capture picker and pond seating.

### S2b2 — Welcome Yulan to the tea table (20–30 min)
- **Player improvement:** all four sisters can develop their own relationships after Yulan returns.
- **Change:** write three short scenes for each of Yulan's three unordered pairs, extend the selector with her roster eligibility and existing seating behavior. No new mechanics.
- **Depends / systems:** S2b; scenes.json, pair definitions and tea picker.
- **Acceptance / verify:** all six unordered pairs work, Yulan absent before recruitment, ascended/guests excluded, shared cooldown and persistence remain correct. Expand check_bond_pairs; capture Yulan and one sister.

### S2c — A joint attack for the first close pair (20–30 min)
- **Player improvement:** close Lian and Hong produce an identifiable combined frost/fire technique on a normal sister call.
- **Change:** data-driven pair move descriptor and named HUD cue, hook calls.gd using existing reaction and move systems. Support both directions, keep a normal call for unbonded pair; do not bypass rest, duel/front restrictions or single-call budget.
- **Depends / systems:** S2a; run.gd setup, disciples.json, calls.gd, reactions.gd, fx.gd, text_battle.json.
- **Acceptance / verify:** max bond changes one eligible call, works with either leading, no bond unchanged, not allowed in duel/Alone, no duplicate damage chain. Add check_pair_moves; check existing calls/reactions; one spread and one capture.

### S2d — Joint techniques for the other pairs (20–30 min)
- **Player improvement:** Su and Yulan have their own distinctive combination moves with each sister.
- **Change:** extend data table for pairs that S2c didn't cover, derive named moves from current elements: wind gathers, thunder bridges existing marks, frost/fire stay distinctive. Reuse existing bounded VFX/element rules, display pair readiness on map selection. No new controls or combat tree.
- **Depends / systems:** S2b2, S2c; disciples.json, calls.gd, map_panel.gd, reactions.gd, HUD.
- **Acceptance / verify:** all unordered pairs resolve both directions without key collisions; UI shows only eligible close pair; unbonded/pair unavailable falls back to ordinary call. Expand check_pair_moves for all IDs; inspect map and one Yulan joint move; sample balance for affected leaders.

### S4a — Brew and carry a mending flask (20–30 min)
- **Player improvement:** make a preparation choice at the alchemy pavilion; take one emergency healing flask rather than spending all herbs on pills.
- **Change:** add priced flask inventory/selected preparation with save migration; brew in workshop_panel, choose in map_panel; consume only at expedition start through existing save path and apply once at a low-health threshold. Disable healing flask with Unhealed; no effect or consumption in practice or Heaven's Step.
- **Depends / systems:** none (honour S3 practice isolation if shipped); balance.json, run.gd, save_game.gd, workshop_panel.gd, map_panel.gd, main.gd, battle_sim.gd.
- **Acceptance / verify:** only one flask carried, triggers visibly exactly once, spent regardless of result, restart/retry cannot duplicate it; rejected setup doesn't spend, old saves have none. Add check_flask_mending, migration/round-trip; capture brew and selection; verify still enough herbs to reach Foundation on standard path.

### S4b — Spirit and elemental flasks (20–30 min)
- **Player improvement:** choose replenished starting spirit or longer elemental effects over emergency healing.
- **Change:** extend flask data and UI for two new variants, using existing spirit/element_time stats. Apply at intended time, no extra button; show active effect clearly. Keep selection optional, mutually exclusive, and all restrictions from S4a.
- **Depends / systems:** S4a; balance.json, run.gd, map/workshop panels, battle setup and Fighter stats.
- **Acceptance / verify:** each variant affects exactly its described property, withdrawal/selection logic correct, no stacking or unintended effect on sisters, no flask baseline identical. Add check_flasks, test Unhealed, start/defeat/win paths; compare one matched no-flask spread and capture UI.

### S5a — Two final tempering paths for Lian (20–30 min)
- **Player improvement:** the third tempering offers either extended sword reach or guard-breaking emphasis.
- **Change:** add an optional edge field to roster with save migration, Lian edge data, choice at final temper in workshop_panel. Distinguish reach and guard effects through existing attack/poise code (don't increase all damage). Offer a free choice to old fully tempered Lian; reforging costs iron. Earlier tempering unchanged.
- **Depends / systems:** none; run.stats/temper, save_game.gd, disciples.json, balance.json, workshop_panel.gd, relevant battle move/poise logic.
- **Acceptance / verify:** choices behave differently in matched reach/broken-guard tests, mutually exclusive, old three-temper save not charged, reforge charges once; no change to other weapons. Add check_lian_edges and migration test; one spread per edge, capture forge choice.

### S5b — Hong's final tempering paths (20–30 min)
- **Player improvement:** choose whether Hong's glaive strikes more bodies or throws them farther.
- **Change:** extend edge data/modifiers into the bounded existing crowd/knockback logic, show both options in the forge.
- **Depends / systems:** S5a; disciples.json, battle_sim.gd, crowd.gd, workshop_panel.gd.
- **Acceptance / verify:** same crowd fixture shows distinct body-count and push effects, no change to other disciples, no double purchase or old-save fee. Extend check_edges for Hong; capture choice and matched spread.

### S5b2 — Su's final tempering paths (20–30 min)
- **Player improvement:** choose between returning fan hits and pulling enemies closer together.
- **Change:** extend edge data and existing projectile/crowd movement logic, preventing additional hit loops. Show both options in the forge.
- **Depends / systems:** S5b; disciples.json, shots.gd, crowd.gd, workshop_panel.gd.
- **Acceptance / verify:** each option changes its advertised behavior, at most one returning hit per intended target, bounded movement; no change to other disciples or old-save price. Extend check_edges for Su; capture choice and matched spread.

### S5c — Yulan's final tempering paths and visible weapon cues (20–30 min)
- **Player improvement:** choose thunder that jumps farther or a sabre that controls crowds; everyone can recognise their current temper visually.
- **Change:** extend edge data to Yulan (leap radius vs bounded crowd control). Reuse materials or simple glow/trim on four weapons, no re-rigging. Show the chosen edge in forge and battle, check refit when switching disciples.
- **Depends / systems:** S5b2; disciples.json, reactions.gd, figure/weapon presentation, workshop_panel.gd.
- **Acceptance / verify:** Yulan has two nonidentical working choices, no unbounded thunder chain, model/hand attachments preserved, visuals switch when reforged. Extend check_edges; capture all four equipped states, one spread for Yulan.

### M6a — Read the annals of Chapter One (20–30 min)
- **Player improvement:** recap conquered lands and people from Su's written chronicle at the map table, then Scripture Pagoda once built.
- **Change:** lightweight paginated annals panel backed by short text and existing map/art thumbnails in territories.json (or a separate indexed data file validated by Catalog). Derive read pages from run.captured; no new save progress. Include Chapter One summaries; for other held lands without authored summaries show their existing title only rather than leaks or fabricated history.
- **Depends / systems:** none, best after F11; sect_screen.gd, map_panel.gd, existing panel style, Catalog.
- **Acceptance / verify:** fresh save no story spoilers, three captured lands shown in coherent order, keyboard/pad back works, pagoda/table open same content. Add check_annals_known_lands; capture open page.

### M6b — Fill the history of the campaign (20–30 min)
- **Player improvement:** revisit all four chapters and the finale in a few minutes without losing track of the story.
- **Change:** author concise entries for L4–15 grounded in actual after_land scenes; use held-only chapter headings and land-state-gated text, no future reveal even when branching. Use existing images/maps; no custom art generation required.
- **Depends / systems:** M6a, L15a and L14a; territories/scenes.json, annals panel, chapters.gd.
- **Acceptance / verify:** one entry for every actual land, no spoilers for unheld sister land, order robust to parallel branches, Registry/ascension distinguished. Expand check_annals_known_lands with both branch orders and fully captured save; capture a late chapter and early chapter.

## 4. Targeted release-readiness follow-through

### Q1 — Make campaign progression self-explanatory (20–30 min)
- **Player improvement:** after a win, know which disciple needs breakthrough, which land is next and why a land is locked.
- **Change:** narrow progression check through recruitment, Foundation, Chapter Two, Nascent Soul and endgame using real data; correct stale aim/reward/realm hints at those transitions. No full UI redesign; fix the one or two actual friction points found.
- **Depends / systems:** L15a, F11c; sect_screen.next_aim, map_panel, run.territory_block, chapters.gd, text_sect/text_ui.json.
- **Acceptance / verify:** each route exposes next actionable step, no inaccessible goal or need to guess which realm, migration still works. Run check_chapters, check_realm_pace, check_map_pages separately; capture affected transition. Report scripted validation as such.

### Q2 — Protect crowded battle performance (20–30 min)
- **Player improvement:** large late-game battles remain responsive and readable without sacrificing important character detail.
- **Change:** compare same still and moving moments on a developed crowded field; identify one actual bottleneck and fix it using existing crowd LOD, visible-region batches or effect lifetimes (do not redo rigs/assets, do not simply strip enemies). If the sample already meets the previous frame budget and preserves warning visibility, record the matched evidence and close this check without a speculative rewrite.
- **Depends / systems:** F11c, L15h; capture_frames.gd, crowd_view.gd, fx.gd, battle_view.gd, PartMesh.
- **Acceptance / verify:** compare actual frame times on matching seed/leader/camera/renderer; show no visual loss of attack indicators or active enemies. No unmeasured FPS claims; capture before/after, run focused affected check and verify export startup locally if changed rendering path. No publish.

## Parked deliberately

- Beyond fifteen lands, additional named sisters, a shared skill tree or general gear inventory.
- Permanent loss of territories, mandatory settlement upgrades for cosmetic works, a seamless open world or multiplayer.
- More enemies active around the leader as the main measure of scale. Keep the game readable and performant.
- Human campaign playtest, trailer and jam submission work are tracked separately; agent tests above must not claim they replace human verification.
