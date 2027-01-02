# Immortal Petals — implementation backlog

Updated 2 January 2027 against master (00846f0). This is the agent work queue, not a second design document. See GAME_DESIGN.md for the intended experience and implemented rules.

## Current scope

- 13 of 15 lands are implemented: Chapters One–Three and Moonlit Tombs / Cloud Stair in Chapter Four. Jiang Yulan is recruitable; Nascent Soul, Heaven's Step, vows, elemental reactions, sister calls and the victory dance already exist.
- Chapter One's three lands all have the road/outpost layout. The final two lands are Mirror Lake and White Jade Registry.
- Keep the existing campaign, recruitment, rewards, save compatibility and cultivation pillars. No new playable characters, generic gear slots, multiplayer, open world or skill tree in the current queue. Three-player drop-in co-op is a separate post-jam stretch goal in GAME_DESIGN.md, not a dependency or task here.
- Character production and animation are separate work; do not rebuild named models, hands, rigs, or the crowd rig as part of these tasks. At revision time footwork changes were in progress in other files; don't overwrite or commit them.

## How to run the backlog

Take the first unfinished milestone whose dependencies are complete. If a dependency has been removed from the queue, confirm it shipped in the design or Git history rather than recreating it. Each is a **20–30 minute target**, not a promise to implement an entire subsystem in one session. Keep changes playable, use existing assets and APIs first, and defer extra polish to the next listed slice. If the time budget is nearly spent, finish the smallest working slice, run its check, commit it, and record the residual task here. Do not substitute a full-project review or tour for implementation. No human playtest prerequisites; agent evidence is explicitly not human validation.

- Read only relevant design/code, then implement. All checks referenced below without an existing definition are proposed new focused checks, registered in tools/sim_checks.gd.
- Preserve master and unrelated changes. Follow AGENTS.md: typed GDScript, files <800 lines and functions <400, data in data/, deterministic sim.rng, compatibility renderer. New persistent fields require versioned migration from the current save version (currently 7), snapshot/from_snapshot/problems and round-trip checks. Never use the user's real save for tests.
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

The intended rules, prices and reasons are in GAME_DESIGN.md, "Growth across the campaign". Numbers there are starting values: change them there and in balance.json together. Prioritise C1-C3 before G10-G12, so chapter tuning uses the expanded cultivation system. C4 needs the finale (L15a); leave it queued until that dependency ships. G8-G9 must preserve fair Chapter One battles; G10-G12 settle the rest. Each save change takes the next free version; when each slice ships move its part out of "planned".

### C1 - Nine Qi Condensation layers and four-stage realms (20-30 min)
- **Player improvement:** see a real Layer 1-9 cultivation path and Early/Middle/Late/Perfection in the meditation hall, instead of every realm having the same three labels.
- **Change:** generalise Run.stage_marks/stage_of/realm_strength/stats_at to validated per-realm threshold/label and gain data, retain existing major realm IDs and initial breakthrough costs. Show correct next-stage number, qi need, gain and full-stage state in cultivation/results UI. For this slice space the marks within the current costs; the next two tasks set the full pace. Keep existing major breakthrough choices.
- **Depends / systems:** none; balance.json, Catalog, run.gd, cultivation_panel.gd, gains_panel.gd, text_sect/text_ui, checks_sect.gd. Migrate a realm-specific stage floor if needed to avoid lowering an old save's effective strength.
- **Acceptance / verify:** fresh Lian starts Layer 1, each of eight marks advances once; other realms have four positions, increases are monotonic, a breakthrough remains stronger than Perfection; old saves preserve realm/dao/qi/effective stats, no invalid stage labels or missing translations. Extend check_stages, check_data_validates, save round-trip; capture Layer 5 and Core Perfection.

### C2 - Slow the first two lands without requiring replays (20-30 min)
- **Player improvement:** progress across the Ford and Vale, reaching Foundation as a meaningful reward before Crimson Gate instead of filling the first realm immediately.
- **Change:** use ordered Qi stage marks across a candidate 360-qi breakthrough cost, map-based cap Layer 5 after Ford, Layer 9 after Vale; Foundation requires both lands. Tune first-win qi floors and kill rewards in those maps to let even an objective-focused winner reach Foundation from both first clears, including alchemy/pill access. Bank extra qi without bypassing cap; display the actual next land in cultivation and map hints. Keep the current two early maps beatable in Qi Condensation.
- **Depends / systems:** C1; Run.finish_battle/breakthrough_block/stage_of, balance.json, territories.json, cultivation_panel, sect_screen.next_aim, map_panel.
- **Acceptance / verify:** high-kill and repeated Ford wins or losses cannot exceed Layer 5 on a fresh run; low-kill first-clear route reaches Foundation before Crimson Gate with a pill, with or without meditation upgrade. Existing Foundation+ saves retain unlocked access. Add check_qi_pace_first_chapter, update old progression fixtures; run narrow matched Ford/Vale/Crimson tests and capture the capped bar and successful breakthrough.

### C3 - Foundation and Core across Chapters Two and Three (20-30 min)
- **Player improvement:** foundation and golden core each last a distinct section of the campaign, and minor advances still feel rewarding rather than immediately maxing the next realm.
- **Change:** candidate Core cost 1200 qi and six lands held (both Chapter Two branch maps before Snow Crane); cap Foundation stages by progress in the GDD table. Core Early/Middle after 7-9, Late/Perfection after 10-11. Budget fixed first-win qi and pills across both chapter-two orders, adjust excess kill contribution if needed. Delay Nascent Soul entry until Foot of the Mountain (11 lands); tune towards a 2300 qi cost, with a clearly visible next breakthrough requirement. Retain already unlocked realm/access in old saves; do not let Yulan's existing catch-up qi skip the new gates or make her useless.
- **Depends / systems:** C2; balance.json, territories.json, schedule in GAME_DESIGN.md, Run.stage marks/realm gates/recruit catch-up, checks_chapters.gd, map and cultivation panels.
- **Acceptance / verify:** check_realm_pace uses actual route prerequisites, both parallel orders, ordinary and low-kill wins, with/without meditation; every mandatory next land is legal on first-clear progression with an eligible leader. No C2 regressions or unwanted chapter lock, sisters can catch up at the current cap. Capture pre-Snow Crane Core and late Core. Sample a same-seed battle at each changed major gate; wider spread belongs to G10-G12.

### C4 - Nascent Soul progression lasts through the finale (20-30 min)
- **Player improvement:** the final four lands still advance the disciple; Nascent Soul Perfection feels like the reward for completing the campaign.
- **Change:** set explicit final-realm stage thresholds and campaign caps (Early/Middle by 12-13, Late at 14, Perfection at 15); tune the finale cultivation reward once those lands are authored so leading disciple can reach Perfection without grinding. Retain Heaven's Step rules for partial and complete campaigns, no additional gate and no new realm. Visible final-stage state and completion cue.
- **Depends / systems:** C3 and L15a for actual final land data (if missing, stage cap/partial-campaign behavior may be validated with the existing stand-in fixture; finish the real reward pass when L15a ships); balance.json, run.gd, Catalog.highest_realm, Ascension, cultivation/results UI, checks_chapters and checks_trial.
- **Acceptance / verify:** massive bank/replay cannot max Nascent Soul before final land in a fresh campaign; legitimate first-clear route reaches highest realm and can achieve Perfection on the finale, sisters can catch up but are not required. Thirteen-land partial build still supports its current trial; old ascended saves load. Update check_realm_pace, check_stages and focused trial access check; capture before/after finale state.

### C5 - Make cultivation milestones visible without new rigs (20-30 min)
- **Player improvement:** see growth in the meditation hall and on the character, not only a stat increase; recognize major realms and a perfected one at a glance.
- **Change:** reuse existing character realm robes, glow/halo and breakthrough presentation. Use subtle graduated cues for early/middle/late Qi bands, a restrained perfection accent for the later three realms, and one concise result notification reporting the highest stage reached in a battle. Keep the existing major breakthrough outfit/dao unlocks and no new high-detail models or free-flight mechanics.
- **Depends / systems:** C1-C3 (and use C4's final cues when it ships); figure/halo presentation, cultivation_panel, gains_panel/text, existing capture_grounds or targeted cultivation capture.
- **Acceptance / verify:** visually distinguish Qi Layer 1/5/9 and later realm Early vs Perfection at 1920x1080; compare before/after same rig/camera; no per-frame heavy new geometry or repeated result notices, normal player/sister and sect appearances unchanged except intended cues. Add focused stage presentation check; leave broad combat retune to G10-G12.

### G9 — Immortal steel: temperings seven to nine (20–30 min)
- **Player improvement:** a last grade for Chapters Three and Four, and weapons that look their grade in hand.
- **Change:** temper.max 9; three weapon looks by grade (trim and restrained glow on the existing models), in the forge, the sect and battle. Write the sums of GAME_DESIGN.md as a check that plays the stores through the lands.
- **Depends / systems:** G1, G8; balance.json, armoury.gd, figure/weapon presentation, workshop_panel.gd, checks_chapters.gd.
- **Acceptance / verify:** add check_growth_pace: with first wins only, the leader reaches step 9 by the thirteenth land, two sisters step 6, training rank 12, and no land pays for everything it opens. Capture the four weapons at each grade.

### G10 — Settle Chapters One and Two (20–30 min)
- **Player improvement:** Chapter Two stays a challenge for a sect that grows, and fair for one that does not.
- **Change:** first let the checks' sect_for and battle_spread equip a sect as the stores would allow at that land (training, tempering, stage), with a switch for an untrained one. Measure, each form as well (over several seeds: Following Thunder reaches only 2 to 9% of blows, and Lian won Crimson Gate at rank 6, seed 2, with no health left), and our soldiers against the new `grit` of theirs, then raise `level` or named officers in Lantern Market, Nine Bend, Salt Flats and Snow Crane. Chapter One's numbers change only if training spoils its order.
- **Depends / systems:** C2-C3, G8; territories.json, officers.json, checks_battle.gd, battle_spread.gd.
- **Acceptance / verify:** same seeds before and after, each leader: the bot wins most battles, usually ends under three quarters of her health, and still wins more than half untrained. Crimson Gate stays harder than the Vale. Record results in GAME_DESIGN.md. If one sitting does not cover every land, finish one and record the rest here.

### G11 — Settle Chapter Three (20–30 min)
- **Player improvement:** the easy lands of the third chapter ask something of a grown sect.
- **Change:** as G10, for Drowned Library, Ember Quarry, Lotus Marsh and Foot of the Mountain. Follow what the design already says: Meng before the guards in the marsh, the companies' numbers before the captains at the foot, and watch the frame there.
- **Depends / systems:** C3, G9, G10; territories.json, officers.json.
- **Acceptance / verify:** as G10; trained soldiers alone must not hold the road at the foot.

### G12 — Settle Chapter Four (20–30 min)
- **Player improvement:** the last lands are the hardest, for every leader.
- **Change:** as G10, for Moonlit Tombs and Cloud Stair, minding Su, who has it hardest on the stair. Check what stages and grades do to Heaven's Step. Name the level Mirror Lake and the Registry should start from, and correct L14a and L15a.
- **Depends / systems:** C3, G11; territories.json, officers.json, trial_spread.gd. Recheck final-realm pace after C4 ships.
- **Acceptance / verify:** as G10; at the tombs the side left alone still falls in the end, however well trained. Trial checks still pass.

## 2. Complete the campaign

Story continuity: the Court of Still Heaven takes a tenth of the lands' qi. Ten years ago Plum Mountain refused; the Iron Fang were hired, and Jiang Yulan gave herself to the Court. The Sovereign's Gate kept both the sects from ascending and collectors from descending. The last door opens for those who stand together. Do not contradict the existing scenes or define the nameless master. Keep all thirteen current territories playable.

### S3a — A playable spar in the training yard (20–30 min)
- **Player improvement:** practise Lian against Hong without risking spoils or travelling to a real battlefield.
- **Change:** add a practice-only setup from the training yard (G1) once Hong is recruited. Practice is free and teaches the troops nothing; only a paid lesson does. Reuse BattleScreen, challenge/ladder and existing Hong move data; small yard, no soldiers, guard break ends spar, exit returns to the same sect. Isolate practice from normal Run.finish_battle, rewards, counters and save writes, including seed consumption.
- **Depends / systems:** G1; sect_screen.gd, main.gd, battle_sim.gd, challenge.gd, Fighter, officers.json / disciples.json.
- **Acceptance / verify:** enter, break guard or leave, return to the sect; winning/losing/exiting leaves run.snapshot() identical, even RNG. Add check_spar_isolated; capture one bout and return. Keep normal land entry unchanged.

### S3b — Choose which disciples spar (20–30 min)
- **Player improvement:** try any recruited disciple and her current dao against another; learn dodge windows and techniques.
- **Change:** extend the practice picker and shared opponent adapter to all four disciples' existing weapons/moves/elements (use stats from Run.stats and map attack shapes into officer moves; no new model). Distinct rosters, no guests or ascended disciples. Spirit refills in practice only.
- **Depends / systems:** S3a; disciples.json, run.gd, fighter.gd, duelists.gd, sect picker, battle_screen.gd.
- **Acceptance / verify:** all available ordered pairs can start and finish; opponent has recognizable attacks, chosen dao matters, controls work with pad, no new permanent event or reward. Add check_spar_pairs with short fixtures rather than playing all full matches. Capture Su versus Yulan.

### S3c — Trade the pointers yourself (20–30 min)
- **Player improvement:** play one side of a lesson instead of watching it.
- **Change:** when a lesson is paid for in the yard, offer to step into the ring as either of the two. Uses the S3b bout in place of the G2 scene.
- **Depends / systems:** G2, S3b; yard panel, sect_screen.gd, main.gd.
- **Acceptance / verify:** the rank is the same whether she wins, loses or leaves, and is granted once; the bout itself changes nothing else in run.snapshot(). Extend check_spar_isolated; capture the offer.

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
- **Change:** build bounded reinforcement selection from captured land and its earned optional treasure/gift, sorted deterministically from run setup. Reuse friendly troops and existing colours, cap within current friendly count rather than scaling unbounded, and give them the sect's own training; no surprise requirement to revisit every land. A minimal-recruit route still receives a playable army.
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

Do not change cosmetic grounds into mandatory power upgrades or add busywork. Existing halls, the training yard and tea house are the access points.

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

### S5a — Two edges for Lian at the third tempering (20–30 min)
- **Player improvement:** the third tempering offers either extended sword reach or guard-breaking emphasis.
- **Change:** add an optional edge field to roster with save migration, Lian edge data, choice at the third temper in workshop_panel (later grades, G8 and G9, keep the edge and add no second choice). Distinguish reach and guard effects through existing attack/poise code (don't increase all damage). Offer a free choice to a Lian already tempered three times or more; reforging costs iron. Earlier tempering unchanged.
- **Depends / systems:** none; run.stats/temper, save_game.gd, disciples.json, balance.json, workshop_panel.gd, relevant battle move/poise logic.
- **Acceptance / verify:** choices behave differently in matched reach/broken-guard tests, mutually exclusive, old three-temper save not charged, reforge charges once; no change to other weapons. Add check_lian_edges and migration test; one spread per edge, capture forge choice.

### S5b — Hong's edges (20–30 min)
- **Player improvement:** choose whether Hong's glaive strikes more bodies or throws them farther.
- **Change:** extend edge data/modifiers into the bounded existing crowd/knockback logic, show both options in the forge.
- **Depends / systems:** S5a; disciples.json, battle_sim.gd, crowd.gd, workshop_panel.gd.
- **Acceptance / verify:** same crowd fixture shows distinct body-count and push effects, no change to other disciples, no double purchase or old-save fee. Extend check_edges for Hong; capture choice and matched spread.

### S5b2 — Su's edges (20–30 min)
- **Player improvement:** choose between returning fan hits and pulling enemies closer together.
- **Change:** extend edge data and existing projectile/crowd movement logic, preventing additional hit loops. Show both options in the forge.
- **Depends / systems:** S5b; disciples.json, shots.gd, crowd.gd, workshop_panel.gd.
- **Acceptance / verify:** each option changes its advertised behavior, at most one returning hit per intended target, bounded movement; no change to other disciples or old-save price. Extend check_edges for Su; capture choice and matched spread.

### S5c — Yulan's edges and visible weapon cues (20–30 min)
- **Player improvement:** choose thunder that jumps farther or a sabre that controls crowds; everyone can recognise their current temper visually.
- **Change:** extend edge data to Yulan (leap radius vs bounded crowd control). Reuse materials or simple glow/trim on four weapons, no re-rigging. Show the chosen edge in forge and battle, check refit when switching disciples.
- **Depends / systems:** S5b2; disciples.json, reactions.gd, figure/weapon presentation, workshop_panel.gd.
- **Acceptance / verify:** Yulan has two nonidentical working choices, no unbounded thunder chain, model/hand attachments preserved, visuals switch when reforged. Extend check_edges; capture all four equipped states, one spread for Yulan.

### M6a — Read the annals of Chapter One (20–30 min)
- **Player improvement:** recap conquered lands and people from Su's written chronicle at the map table, then Scripture Pagoda once built.
- **Change:** lightweight paginated annals panel backed by short text and existing map/art thumbnails in territories.json (or a separate indexed data file validated by Catalog). Derive read pages from run.captured; no new save progress. Include Chapter One summaries; for other held lands without authored summaries show their existing title only rather than leaks or fabricated history.
- **Depends / systems:** none; sect_screen.gd, map_panel.gd, existing panel style, Catalog.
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
- **Depends / systems:** L15a; sect_screen.next_aim, map_panel, run.territory_block, chapters.gd, text_sect/text_ui.json.
- **Acceptance / verify:** each route exposes next actionable step, no inaccessible goal or need to guess which realm, migration still works. Run check_chapters, check_realm_pace, check_map_pages separately; capture affected transition. Report scripted validation as such.

### Q2 — Protect crowded battle performance (20–30 min)
- **Player improvement:** large late-game battles remain responsive and readable without sacrificing important character detail.
- **Change:** compare same still and moving moments on a developed crowded field; identify one actual bottleneck and fix it using existing crowd LOD, visible-region batches or effect lifetimes (do not redo rigs/assets, do not simply strip enemies). If the sample already meets the previous frame budget and preserves warning visibility, record the matched evidence and close this check without a speculative rewrite.
- **Depends / systems:** L15h; capture_frames.gd, crowd_view.gd, fx.gd, battle_view.gd, PartMesh.
- **Acceptance / verify:** compare actual frame times on matching seed/leader/camera/renderer; show no visual loss of attack indicators or active enemies. No unmeasured FPS claims; capture before/after, run focused affected check and verify export startup locally if changed rendering path. No publish.

## Parked deliberately

- Beyond fifteen lands, additional named sisters, a shared skill tree or general gear inventory.
- Permanent loss of territories, mandatory settlement upgrades for cosmetic works, a seamless open world. Multiplayer is deferred until after the January jam; see the stretch goal in GAME_DESIGN.md.
- More enemies active around the leader as the main measure of scale. Keep the game readable and performant.
- Human campaign playtest, trailer and jam submission work are tracked separately; agent tests above must not claim they replace human verification.

## 5. Later expansion - Junior disciples and independent companies (deferred)

Start only after the current campaign and release-readiness queue (Q2). This is an optional expansion, not a new requirement for the jam build or for reaching the existing ending. The next development sessions should still take earlier milestones first.

**Direction:** the main disciples become mentors and field commanders. Lian, Hong and Su should be able to fight on three separate fronts in suitable missions once recruited; the player leads one, the other two fight independently with small companies. Jiang Yulan remains an existing main disciple and can fill a commander slot on eligible missions; do not remove her or require four simultaneous fronts. Junior (sub-)disciples are named recruits, permanently subordinate to a mentor, not new playable sisters or interchangeable anonymous soldiers. They are optional, live at the sect between battles, earn cultivation through service, and develop simple combat specialties. A trained junior is more effective than an ordinary soldier but always weaker than her mentor, with understated animations/effects. Aim for a cap of two deployed juniors per commander initially; keep other recruits safely at home. Do not add a second skill tree, duplicate resource grind, bespoke high-detail models for every junior or a general equipment inventory.

Keep the current sister calls/swapping, troop forms, ordinary attendants and mandatory story recruits separate. Reuse the existing captive camps, bows, roads, Wayfinding, troop and sect machinery. The current Moonlit Tombs two-side Fronts job is a special challenge; do not change its two-side rules or make every map a multi-front battle. Split companies should be opt-in on authored missions, with normal battles and the ending still fully playable without them. The following tasks are 20-30 minute implementation targets, each with a visible or playable result; use the normal migration, check, capture and commit rules above.

### J1 - Bring a first junior disciple home (20-30 min)
- **Player improvement:** rescue a named novice in the Smugglers' Barge at Willow Ford, win the expedition and see her join the sect; missing her does not prevent progression.
- **Change:** define a small junior catalog (one adult recruit to start, unique ID, name, look, basic role, land/camp/condition), separate from main disciples and attendants. Mark the rescue when the optional camp falls, persist only on a legitimate won battle, award her to the main disciple who rescued her (initially the controlled leader); show name and mentor in the gains panel. Support eligible first wins and later returns if still unrecruited; never award duplicate recruits or extra resources for a replay.
- **Depends / systems:** Q2; territories.json, new data/juniors.json, Catalog, Holdings/Camps, battle result, Run.finish_battle, save_game.gd, gains_panel.gd. Use the next available save version.
- **Acceptance / verify:** clearing the Barge and winning joins exactly one junior; skipping it, losing, practice and trial do not. An old save loads with an empty list and can recruit on a later visit; round-trip her identity and mentor, reject invalid IDs. Add check_junior_recruit and migration check; capture the named reward.

### J2 - See your recruits training at home (20-30 min)
- **Player improvement:** the first recruit becomes a visible person at the sanctuary, rather than a number on the results page.
- **Change:** reuse the outer-disciple Figure/folk routine and existing simple weapons. Give junior a consistent look, a name, mentor and novice title when approached, and a training-yard or quarters routine (fallback yard if quarters not built); keep Hall attendants and story guests unchanged.
- **Depends / systems:** J1; folk.gd, sect_view.gd/sect_screen.gd, Catalog, existing interaction panel and look/pose systems.
- **Acceptance / verify:** recruit appears once on return and after reload, trains in an accessible space, can be greeted; absent in an unrecruited save; no duplicate attendant or blocked walkway. Add check_junior_folk and capture the yard with and without her.

### J3 - Choose a mentor and travelling squad at the sect (20-30 min)
- **Player improvement:** decide which main disciple teaches and leads each recruit, directly at the yard, and see which juniors will travel.
- **Change:** add a small mentor/assignment panel at the yard/quarters, reuse existing roster UI; a recruit has exactly one recruited main-disciple mentor and at most two active juniors per mentor (others remain at home). Preserve initial assignment from recruitment and allow free reassignment between expeditions; show mentor, realm, specialty and active/home state. Do not add junior selection to playable leader, spar, sister call or ascension screens.
- **Depends / systems:** J1-J2; Run junior state, save validation/migration if needed, yard_panel.gd, map_panel.gd, sect_screen.gd.
- **Acceptance / verify:** assign, unassign from active duty and reassign to Hong once she joins; locks and cap are enforced in rules, unavailable mentors cannot be selected, selection survives reload. Add check_junior_assignment; verify pad/keyboard navigation and capture the assignment panel.

### J4 - Let a junior cultivate beneath her mentor (20-30 min)
- **Player improvement:** the junior visibly advances through cultivation after serving, while the mentor remains exceptional.
- **Change:** keep junior qi/progress and grades separate from Run.roster. Grant modest deterministic cultivation once per normal won expedition in which she is deployed; display realm/stage and next progress on the yard and results. Cap at one whole realm below mentor (use an Outer/Novice grade below the lowest playable realm), with explicit lower health and power ceilings even at late stage. Recompute effective strength when reassigned or mentor advances, preserve earned progress; cap surplus progress instead of granting an immediate chain of breakthroughs.
- **Depends / systems:** J3, C1-C4; balance.json, Run realm/stage helpers and finish_battle, save migration/validation, gains and yard panels.
- **Acceptance / verify:** repeated eligible wins advance a deployed junior; home, loss, practice and trial give no credit; early mentor keeps her novice, a higher mentor permits a later breakthrough; reassignment cannot exceed the new cap. Main disciple qi/stones/pills and realm gates stay unchanged. Add check_junior_growth and round-trip, capture a junior's breakthrough/result.

### J5 - A junior fights beside her mentor (20-30 min)
- **Player improvement:** bring the recruited novice to a normal battle and see her follow her own mentor, strike with a simple sword and protect the line.
- **Change:** add mentor-linked junior combat actors using the existing allied troop/figure pattern, replace one ordinary troop slot per deployed junior (within current company budget); use bounded movement, range and one basic strike from existing combat helpers. Never add a junior as a playable Fighter/sister in Calls or as a commander. Out of health means withdrawn until the next expedition, not permanently lost; ordinary ally counts and training forms still work. Show name/mentor sash and subdued effects; no ultimate, halo or second player health bar.
- **Depends / systems:** J3-J4; battle_setup, BattleSim, Crowd/Trooper, Ways, battle_view/crowd_view, HUD, results. Only the normal supported battle mode initially; omit from duels/practice/climbs/trials and Alone vow.
- **Acceptance / verify:** one junior follows the assigned mentor and hits a real enemy, never takes a stronghold alone, is weaker than mentor, and recovers on the next battle; no junior when not deployed or in excluded modes. Switching leaders does not change mentor identity or refill health. Add check_junior_battle; capture an actual ally strike, compare one seeded battle with/without and current awake-count budget.

### J6 - Give a second main disciple a separate objective (20-30 min)
- **Player improvement:** in an optional split-company version of an existing replay, send one available sister to attack a different camp while the player takes the main road.
- **Change:** pilot on Mist Bamboo Vale with authored reachable targets on opposite roads, an opt-in map-table choice (normal replay remains). Use a small mission-specific detachment adapter and camp-directed Ways path, not a rewrite of the special Fronts job. Allocate existing allies from one company budget; AI commander and her juniors pursue that target rather than following the player. Show target, travelling/fighting/secured status and a minimap marker. Start with one AI detachment; no changes to gate requirements.
- **Depends / systems:** J5; Run.battle_setup, Duelists sister targeting, Crowd, Ways, Camps, Jobs/Fronts (reference only), map_panel.gd, corner_map.gd, HUD.
- **Acceptance / verify:** in a seeded replay the two commanders separate and fight on distinct reachable roads, the AI can secure its optional camp through actual combat, not a timer; no path through walls, no permanent stall if the camp is lost/cleared, no camp counted twice. The player can still finish normally without detaching, including before Hong is recruited. Add check_detachment_one; capture both markers and a secured camp.

### J7 - Keep companies with their commanders when switching (20-30 min)
- **Player improvement:** change control to the other commander to help where needed, or recall her company, without losing track of either squad.
- **Change:** use mentor IDs rather than sim.hero for company ownership. Extend Calls change-places for the pilot to select the eligible detached commander and transfer the existing shared health/spirit rules, not a new health pool; the previously controlled commander resumes her assigned route. Add simple recall/rally command using existing targeting/control conventions; keep called sisters local and their existing reaction/skill rules intact. Do not alter the special Moonlit Tombs switch or the normal call binding.
- **Depends / systems:** J6; Calls, Duelists, Crowd, Ways, HUD/controls, existing change_block (realm, busy, duel).
- **Acceptance / verify:** repeated swaps retain both squads, current objectives and shared health/spirit, lower-realm/junior swaps blocked; recalling restores a reachable rally point without teleporting through ground or duplicating a company. Add check_detachment_switch; test normal sister swap and two-side Fronts regression; capture before/after a switch.

### J8 - Three commanders, three fronts (20-30 min)
- **Player improvement:** after recruiting the three main girls, see Lian, Hong and Su each leading a small group towards a distinct battlefield objective.
- **Change:** extend the pilot to two simultaneous AI detachments on three authored reachable orders, using the existing side-road camps rather than new terrain. Choose from available eligible main disciples (Yulan may substitute), limit to three active commander companies and reuse the same total troop budget. Detached sisters not counted as local call-ready; explicit target markers and a short status line per company; commanders who finish regroup or wait. No map-wide micro-management UI.
- **Depends / systems:** J7; detachment adapter, Catalog land data, BattleSim, Ways, Crowd, Calls, corner_map/HUD, map_panel.
- **Acceptance / verify:** three commanders and their owned juniors take different routes, each maintains true combat/target progress; no collisions with the existing Fronts two-side semantics, ability to play with zero/one/two companions, no soft-lock or auto-win against commander/required strongholds. Add check_detachment_three; capture the three company markers and compare a matched seed/frame sample to J6.

### J9 - A sister recruits someone on her own front (20-30 min)
- **Player improvement:** a successful branch mission can earn a junior for Hong or Su even if the player was fighting elsewhere. The results tell you who found whom.
- **Change:** use actual objective completion/credited company ID rather than current hero to identify the recruiter, including after control swaps. Add two authored optional junior rescue opportunities to the pilot/another existing eligible land; the AI can undertake them with the same camp-clear conditions as the player. Surface optional objective and named reward without mandatory detours. Award only once on victory, automatically assign to recruiter (home reserve if squad full); no new main sister gifts.
- **Depends / systems:** J1, J8; Camps/Holdings, objective data, detachment progress, battle result, Run.finish_battle, gains_panel.gd.
- **Acceptance / verify:** player-led and AI-led completion both grant the correct mentor, a mid-battle swap cannot misattribute, failed/abandoned/duplicate objectives grant nothing, no slots exceeded. Add check_junior_recruit_by_company; capture result with rescuer and recruit.

### J10 - Win a junior through honour, not only a rescue (20-30 min)
- **Player improvement:** on a particular optional side mission, a rival novice agrees to study at the sect after an honourable victory, rather than every recruit coming from a prison.
- **Change:** add one authored eligible rival/junior offer at an existing optional captain's camp, reusing bow/challenge/surrender logic. Telegraph the condition before fighting, require clean completion (breaking the duel makes her unavailable on that attempt); keep mandatory recruits, ordinary prisoner counts and random rival returns unchanged. Use the same named catalog/results/mentor pipeline and allow another eligible visit.
- **Depends / systems:** J9; territories/officers/juniors data, Challenge, Camps, Run eligibility and gains, text_battle.json.
- **Acceptance / verify:** clean duel victory then won expedition earns the recruit once; interrupted duel, straight defeat, trial or loss do not; replay allows a missed opportunity without farming. Add check_junior_honour; capture challenge cue and recruitment result.

### J11 - Give junior squads simple complementary specialties (20-30 min)
- **Player improvement:** choose a defensive junior or a ranged junior to complement the mentor, rather than chasing more flashy attacks.
- **Change:** extend the existing junior basic role with shield/guard and a modest ranged attack (reuse existing troop forms/shots; one role per recruit, short readable effects, ordinary troops retain their training forms). Apply small local support, no global buffs, free healing, full hero elemental techniques or new movesets. Expose role in home assignment and deployment preview; allocate slots within the same cap.
- **Depends / systems:** J5, J9-J10; juniors/balance data, Crowd/Trooper, Ranks/Shots, UI.
- **Acceptance / verify:** same matched fixture demonstrates distinct guard and ranged behavior, bounded target counts, neither out-damages/over-tanks her mentor nor bypasses officer guards or vow restrictions; ordinary troops and absent-junior battles unchanged. Add check_junior_roles; capture each support role.

### J12 - Make the growing sect and split battles readable (20-30 min)
- **Player improvement:** know who is where, which junior has grown and where to intervene; return to a visibly busier sect.
- **Change:** refine the existing yard/quarters routine and compact roster, show one clear milestone on junior progression, use subdued mentor-coloured sashes and small field markers. Compare same pilot map/seed before and after at max three companies/six active juniors. Fix one measured bottleneck or confusion point, not a global graphics redesign. Add no new compulsory objectives; future compatible lands may opt in via the proven data path only.
- **Depends / systems:** J8-J11; folk.gd, sect panels, battle HUD/corner_map, crowd/figure LOD, focused checks.
- **Acceptance / verify:** capture home after several recruits, three-front HUD and a junior upgrade, inspect at 1920x1080; run targeted recruitment, save, calls, Fronts and company-cap checks separately. Record real matched frame timing and peak awake counts; standard campaigns, old saves, practice and final trial still work without the feature. If a follow-up is necessary, record the exact reproducible issue at the bottom instead of postponing completion for a full tour.
