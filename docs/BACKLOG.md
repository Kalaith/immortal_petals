# Immortal Petals backlog

Thirteen improvements to the battle, five smaller ones to the sect (S1 to S5), and twelve new lands that carry the story to its end, with the groundwork for them (M1 to M6). Lands are L1 to L15; a plain number is always an item in the battle list. Each numbered milestone is one Luna session of 20 to 30 minutes and leaves the game playable. Work from the top: the order is player impact first, then what depends on what. Lian's model and hands are separate work (`LIAN_HANDS_MILESTONE.md`) and nothing here touches them.

When a milestone ships, move its lasting decisions into `GAME_DESIGN.md` and delete it here.

## Why these

What the code and the history show today:

- **Scenery hides the fight.** `battle_view.gd` `_aim_camera` never asks what stands between the eye and the disciple.
- **Officers do the harm, and some of it is not announced.** A wind-up draws only the first hit of a move. The second, wider ring of Duan, Elder Mo and the Sovereign (up to 9.5 m) has no warning, and nothing warns of an officer out of the picture.
- **Good play pays little.** Breaking a guard gives 50% more damage for 2.6 seconds and no move of its own. Nothing follows from a dodge. A streak is only a number.
- **Sisters cannot be directed.** They follow, strike at 35% strength and never use a technique.
- **Every camp is the same job:** fell three quarters, beat the captain. There are two kinds of soldier in the whole game.
- **The end runs out.** Core Formation needs the third land, which is the last, so its doubled strength has nothing to meet. The new lands answer most of this. A held land is the same battle for half the spoils, and its optional camp yields nothing new.

## Rules for all of it

- **Size limits.** `battle_sim.gd` is at 766 of 800 lines. New rules go in new files under `scripts/rules/battle/`, as static functions that take `sim`, as `crowd.gd` and `duelists.gd` do. The simulation gets a field and a call. 3.1 makes the room.
- **Numbers and words** go in `data/`. New keys are validated in `Catalog.problems()`.
- **A new button** needs: an action in `project.godot`; `KEY_ACTIONS` and `PAD_ACTIONS` in `game_settings.gd`; a label; `BUTTONS` in `battle_screen.gd` or its own branch. A control hint needs a line in both `battle_controls` texts and the same place in `names` in `hud.gd` `_draw_hints`, which pairs them by position.
- **Saves** are at version 2. A new saved field means `VERSION`, a step in `STEPS`, `snapshot`, `from_snapshot`, `problems`, and a check that a version 2 save loads.
- **Same seed, same battle.** Use `sim.rng` for anything random in the rules, never `randf()`.
- **The bot** (`tools/battle_bot.gd`) must learn any choice that changes results, or the balance figures mean nothing.

### Balance to hold

`tools/battle_spread.gd`, leader Lian, default care, measured on 2 January 2027 at `034dd28`:

| Land | Won | Seconds | Health lost to foot / arrows / officers |
| --- | --- | --- | --- |
| Willow Ford | 9 of 9 | 70 to 93 | 0.15 / 0.07 / 0.30 |
| Mist Bamboo Vale | 9 of 9 | 80 to 100 | 0.06 / 0.25 / 0.72 |
| Crimson Gate Pass | 6 of 7 | 76 to 90 | 0.03 / 0.17 / 0.96 |

These are small samples. Measure before and after each milestone marked **Balance**. The ford and the vale should still be won most of the time, and the gate should stay the hardest. Put a new effect right by its own number, not by changing every officer.

### Verifying

Every milestone names a check or a capture. Add checks to a new `tools/checks/checks_<topic>.gd` and its path to `tools/sim_checks.gd`. No run goes over 60 seconds.

```bash
GODOT="/c/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe"
timeout 55 "$GODOT" --path . --headless --audio-driver Dummy --script res://tools/sim_checks.gd -- --only=<check>
timeout 55 "$GODOT" --path . --headless --audio-driver Dummy --script res://tools/battle_spread.gd -- --land=willow_ford
```

Anything seen is captured at 1920x1080 with `tools/Capture.ps1 -Tour res://tools/<tour>.gd` and looked at. Run `--only=limits` after adding files.

---

## 1. Nothing stands between her and the camera

What blocks the view sinks away and rises again once it no longer does, as tall furniture and walls do in Familiar Disaster. The model is `_between` and `_ease` in `../familiar_disaster/scripts/presentation/world/dungeon/hall.gd`: a corridor from the character to the eye, eased by height, never counting what is beside or just behind her.

### 1.1 Halls, gates, tents and banners sink

- **Player sees:** backing against a keep or a tent no longer fills the screen with roof.
- **Change:** a new `scripts/presentation/battle/clear_view.gd` holds each blocker's node, ground footprint (half-size and turn) and height. Each frame after `_aim_camera` it tests the footprint against the corridor from hero to camera and eases `scale.y` at the rate Familiar Disaster uses. A building sinks to a low stump (about 0.12), because its footprint still stops her feet. Banners, lanterns and racks have no collision and disappear. `_build_camp` registers each piece as it makes it.
- **Detail:** use the footprint, not the centre. The commander's hall is 12 by 7 m, so a centre test would miss its corners. Something already sunk needs a slightly wider corridor to rise again, so it does not flicker at the edge. Also sink whatever the camera itself is inside.
- **Depends on:** nothing. `sim.solids` is unchanged.
- **Done when:** with the hero in front of, beside and behind each kind of building, she is in clear view from every yaw within half a second. Buildings beyond her never sink. Circling steadily produces no flicker.
- **Verify:** `check_clear_view` tests the corridor function: in the way, beside, beyond, a wide building's corner, the eye inside. A new `capture_clear_view.gd` places her south of the camera's path to the Fang Camp hall and a tent, and shoots before and after.

### 1.2 Trees and rocks sink too

- **Player sees:** fighting at the field's edge is not fought through a willow.
- **Change:** trees and rocks are copies in a `MultiMesh`, so no node can be hidden. `Scenery.grow` returns the belt's patches with their places. `clear_view.gd` rewrites only the transforms of copies that are changing (`set_instance_transform`). Trees shrink to nothing, and rocks sink to a stump because they block. The far woods of `_wood` are out of the camera's reach and are left alone.
- **Depends on:** 1.1.
- **Done when:** she is visible from every yaw at the four corners and edges of all three lands. A tree returns to exactly its old transform. The sanctuary, which also calls `grow`, looks as before.
- **Verify:** extend `check_clear_view` with a copy sunk and restored. Capture a corner of each land. Compare `capture_frames.gd -- --still` before and after: no measurable loss.

### 1.3 The crowd does not cover the lens

- **Player sees:** with the camera low, no soldier's back fills the picture.
- **Change:** `crowd_view.gd` `show_state` skips a soldier who stands close to the eye and inside the corridor. Skip only the drawing: he still fights, and the minimap still shows him. Never skip one who is winding up at her.
- **Depends on:** 1.1 for the corridor function.
- **Done when:** at the lowest pitch in the closed ring at Broken Mill she is visible from head to foot, and every attacker in reach of her is still drawn.
- **Verify:** a low-pitch shot added to `capture_clear_view.gd`. `capture_ring.gd` still counts its hundred.

## 2. Every heavy blow can be read

### 2.1 Second hits are shown before they land

- **Player sees:** Duan's double spin and the Sovereign's double slam show both rings, the second filling after the first, so staying out of the first is no longer punished by the second.
- **Change:** `_draw_warning` draws `move.hits[0]` and frees it when the attack begins. Draw every hit of the move, later ones fainter, each filling up to its own moment, and keep them until that hit lands. Put the "where will it land" sum in one helper.
- **Depends on:** nothing. View only: no damage or timing changes.
- **Done when:** every officer move with two hits shows two marks, each gone within a frame or two of its hit, and none is left when an officer is stunned or beaten in mid-move.
- **Verify:** `check_warnings` walks `officers.json` and expects one mark for each hit at the right time. Capture the Sovereign's overhead during wind-up and between hits.

### 2.2 Danger outside the picture is pointed at

- **Player sees:** a red mark at the edge of the screen on the side an officer is winding up, and a thinner one for an archer drawing on her. Both grow as the blow comes.
- **Change:** a new `scripts/presentation/battle/threats.gd`, drawn by the HUD, reads officers in `windup` whose reach covers her, and archers in `WINDUP` with her as target, when they are off screen. Keep clear of the goal marker, and give it a sound no louder than the swing.
- **Depends on:** nothing. Best after 2.1.
- **Done when:** a blow from behind always shows a mark before it lands. Officers on screen never do. Four marks at most.
- **Verify:** `check_threats` with an officer placed ahead, behind and out of reach. One capture with Oracle Bai behind her.

## 3. A dodge opens an attack, and a broken guard opens an ending

### 3.1 She strikes out of a dodge

- **Player sees:** light or heavy at the end of a dodge gives a move of its own: Lian lunges through, Hong sweeps low, Su throws back as she slides. After a dodge through a blow it is stronger.
- **Change:** first move shots (`_loose`, `_fly_shots`, `_shot_lands`) out of `battle_sim.gd` into `shots.gd`, with no change in behaviour, to make room for this and 4 to 10. Then add `dash` to each disciple in `disciples.json`, built from poses they already have. `_drive_hero` answers a waiting attack near the end of a dodge with it, and `dodge_rewarded` raises its damage. **Balance.**
- **Depends on:** nothing.
- **Done when:** each disciple has a dash move. Dodge, attack, dodge cannot be repeated faster than `dodge_gap` allows. An ordinary light chain is unchanged.
- **Verify:** `check_same_seed_same_battle` passes straight after the move to `shots.gd`. `check_dash` then covers the plain and the rewarded dash. Teach the bot to attack after a dodge.

### 3.2 A broken guard is answered with a finishing blow

- **Player sees:** "Guard broken" becomes an invitation. A heavy attack near a stunned officer becomes her finishing blow: the camera leans in, the officer is thrown, the crowd around is knocked back, and spirit is paid.
- **Change:** replace the flat `stun_damage` bonus, which nobody can see, with a `finish` move for each disciple that lands once per broken guard and ends the stun. Nothing interrupts her during it. `hud.gd` shows the heavy button by the officer while it is open. **Balance:** one finish should be worth about what the whole stun gives now.
- **Depends on:** 3.1 for the room in `battle_sim.gd`.
- **Done when:** it works once per stun and only in reach. Letting it pass leaves the officer to recover as now. It can beat a captain, and Hong still yields rather than dies.
- **Verify:** `check_finish` for once only, out of reach, a commander, and Hong yielding. Capture each disciple's blow.

## 4. Her blade turns arrows

One milestone.

- **Player sees:** a swing that meets an arrow knocks it away with a spark. One met just as the swing starts goes back to the archer who loosed it. Arrows take a quarter of her health in the vale, and until now the only answer was to run.
- **Change:** in `shots.gd`, an arrow entering the arc of the hero's light or heavy attack is removed, or has its team, direction and owner turned round if it came within a short opening window. The archer has to be kept on the shot. Techniques clear arrows across their whole shape. **Balance:** if the vale gets much easier, raise `shooters` from 2 to 3 so there is more to answer.
- **Depends on:** 3.1.
- **Done when:** an arrow from behind still hits. A returned arrow fells an ordinary archer and counts for the streak. Officers' bolts are not affected.
- **Verify:** `check_arrows` for ahead, behind, early, late and returned. Vale and gate spread before and after.

## 5. Sisters fight with her, not near her

### 5.1 Call a sister

- **Player does:** presses one button to call the nearest ready sister. She runs in and uses her own technique where the leader is facing. Each sister has her own rest before she can be called again, shown by her face on the HUD.
- **Change:** a new `calls.gd` and an action `call_sister`. `duelists.gd` `_sister` gets a called state which uses `info.art` at a strength of its own in `balance.json`, not `SISTER_POWER`. Say what the button does the first time there is a sister. **Balance.**
- **Depends on:** 3.1.
- **Done when:** with one sister and with two, calls take turns. With none, the button and its faces are not shown. Calling never moves the leader or spends her spirit.
- **Verify:** `check_calls` for turns, rest, no sister, and a sister far away. Teach the bot to call when surrounded. Capture Hong's technique called by Lian.

### 5.2 Elements answer each other

- **Player sees:** fire on a chilled crowd bursts into steam that throws them. Wind on a burning one spreads the fire. Wind on a chilled one scatters ice at those behind. The choice of who to call, and when, now matters.
- **Change:** `_afflict` keeps chill and burn as separate timers and never looks at one when setting the other. Add a `reactions` table to `balance.json` and a `reactions.gd`: meeting a different element uses up the first and sets off one result around the spot. Cap how many go off in a blow, so a hundred soldiers do not set off a hundred. Name each the first time it happens. **Balance.**
- **Depends on:** 5.1.
- **Done when:** the three pairs each have their own look and sound and can be made with one call. A reaction cannot set off itself. One disciple alone never causes any.
- **Verify:** `check_reactions` for each pair, used up, capped, and the same seed twice. Watch the time per tick printed by `check_crimson_gate_won`: under 10% more.

### 5.3 Change places in mid-battle

- **Player does:** holds the call button to become that sister. The one who was leading fights on as a sister.
- **Change:** `hero` moves from one `Fighter` to another. The share of health and the spirit carry over, so changing is never a second health bar. `steer`, lock, hints and the HUD already read `sim.hero`, and the camera glides across. Check each use of `is_hero`. The result must still name who set out, and a place where only Foundation may lead must still hold for who can be changed to.
- **Depends on:** 5.1.
- **Done when:** it can be done while free, not in an attack, stun or finishing blow. Soldiers and officers turn to the new leader. The victory dance gathers round whoever leads at the end.
- **Verify:** `check_change_places` for health share, spirit, targets, `result().leader`, and refusal at the wrong moment. Capture before and after in a crowd.

## 6. Soldiers worth telling apart

Two new kinds, each with one answer that can be seen. The crowd stays the same size: they replace foot soldiers in a garrison.

### 6.1 Shield-bearers in the vale

- **Player sees:** a wall of tall shields. Light attacks from the front only ring on them. A heavy, a technique, a dash or a blow from behind opens them.
- **Change:** `Trooper` has a single `archer: bool`. Replace it with a kind, used by `crowd.gd`, `crowd_view.gd` and the camp's data (`"shields": 12`). `hurt_trooper` asks the kind before it wounds. Add the mesh to all three distance tiers. **Balance.**
- **Depends on:** 3.1 (dash).
- **Done when:** they can be told from foot soldiers at 15 m. A blocked blow has its own sound and spark. No camp has so many that its count cannot be brought down by light attacks elsewhere.
- **Verify:** `check_shields` for front, behind, heavy and technique. `capture_ring.gd` and `capture_frames.gd -- --still` hold. Teach the bot to use heavies on them.

### 6.2 Drummers at the Crimson Gate

- **Player sees:** a drummer with a tall drum behind the lines. While the drum beats, those in its ring glow and strike more often. Felling the drummer silences it, and the soldiers near falter for a moment.
- **Change:** a second kind with an aura in `crowd.gd`, worked out once per drummer a few times a second. The drummer keeps away from her instead of attacking. Put them at the two Watches and War Drum Court, which finally earns its name. The `attackers` cap may rise by one or two inside the ring, never more. **Balance.**
- **Depends on:** 6.1 for kinds.
- **Done when:** the drum can be heard from its direction, the ring shows who is under it, and it ends the moment the drummer falls.
- **Verify:** `check_drummers` for aura on, off and overlapping. Gate spread before and after. Capture War Drum Court.

## 7. The challenge: a bow before the duel

The unexpected one. It suits the place: in these stories a master who bows is owed a fair fight, and the two lines officers already speak have been waiting for it.

### 7.1 She bows, and the garrison makes a ring

- **Player does:** facing a captain who is awake, presses Interact to lower her weapon and bow. The soldiers step back into a wide ring and watch, the sisters stand aside, and the two fight alone. Win, and the whole camp lays down its arms at once.
- **The choice:** it is quicker and nobody else touches her, but the captain fights harder, no sister can be called, nothing heals her, and every soldier who surrenders is qi not earned (`qi.per_ko`).
- **Change:** a new `challenge.gd` holds the state. The soldiers' keeping of distance exists in `crowd.gd` (`CIRCLE`, `STAND_OFF`); give it a wider radius and no attackers while the duel lasts. On winning, set the camp's `hold` to 0 and `_hold_camps` does the rest. Captains only, not the commander. **Balance.**
- **Depends on:** 3.2, so that a duel has an ending worth fighting for.
- **Done when:** it can be offered to every captain, Hong included. Nobody outside strikes her while it lasts. The prompt shows only when it would be accepted.
- **Verify:** `check_challenge` for the ring holding, surrender, no soldiers' blows and Hong still yielding. Spread with a bot that always bows and one that never does: both must be workable. Capture the ring.

### 7.2 Honour can be broken

- **Player sees:** striking a soldier or leaving the ring breaks the duel. The crowd roars and closes in, and that captain will not bow again. Each captain answers a bow in character: Peng laughs and strikes first, Rong returns it, Oracle Bai already knew.
- **Change:** breaking states in `challenge.gd`. Lines in `text_battle.json` through `_speak`. A `bow` entry in `officers.json` for how each answers. On the results page, say when a land was won with honour.
- **Depends on:** 7.1.
- **Done when:** blows that only pass over the ring's edge do not break it by accident. Every captain has an answer. A broken duel is not a lost battle.
- **Verify:** `check_challenge_broken` for both ways of breaking and no second bow. The same check confirms that every captain has words.

## 8. Commanders change as they weaken

At present an officer picks any move in reach at random, from full health to none. Each commander gets a second half, with its own look, line and one new thing to answer. Captains stay simple.

### 8.1 Iron Fang Duan throws away his guard

- **Player sees:** at half health Duan roars, pushes everyone back and fights faster, in chains of two, with a long rest after each chain: wait, then punish.
- **Change:** the system. An optional `second` in `officers.json` (`at`, `moves`, `speed`, `rest`, a line) read by `duelists.gd`. The change cannot be interrupted, and happens once. A mark on the health bar shows where. Moves are chosen by distance and never the same three times running. **Balance.**
- **Depends on:** 2.1.
- **Done when:** one huge blow past the mark still lets the change happen, or beats him outright if it takes all he has. Officers without `second` behave as before.
- **Verify:** `check_second_half` for once only, a skipped mark, and no `second`. Ford spread.

### 8.2 Elder Mo rings the Great Bell

- **Player sees:** the Elder goes to the bell and rings it. Rings run out across the whole ground with gaps to stand in, or can be dodged through for spirit. Breaking Mo's guard stops the ringing.
- **Change:** a hit shape `wave`: a thin ring which grows and strikes once as it passes. Use the existing dodge rule. Draw it with `fx.ring`'s look on the ground. **Balance:** officers already take most of her health here.
- **Depends on:** 8.1.
- **Done when:** the wave can be seen and dodged at every distance, strikes once, and does not touch Mo's own side.
- **Verify:** `check_wave` for near, far, dodged and struck once. Vale spread. Capture a ring halfway out.

### 8.3 The Sovereign borrows her strength

- **Player sees:** in the second half the Sovereign takes on the element she uses least, leaving burning or frozen ground where blows land. It can be answered with the right sister's call.
- **Change:** ground patches as plain data in the simulation (`pos`, `radius`, `element`, `left`), drawn as decals, at most six. They slow or burn her while she stands in them, and a reaction from 5.2 clears them. **Balance:** the gate is already the hardest.
- **Depends on:** 8.1, 5.2.
- **Done when:** there is always open ground to fight on. Patches are gone when the Sovereign is beaten. A leader without the matching sister can still win.
- **Verify:** `check_patches` for cap, effect, clearing and end. Gate spread for all three leaders, run side by side.

## 9. Which stronghold first is a real question

Camps differ only in size. Each now does something for the enemy until it falls, shown on the map table and by its goal in battle, so the order is a plan and the optional camp is worth the detour.

### 9.1 What each camp holds over the field

- **Player sees:** "Old Jetty: sends boats of bandits across the ford", "Lower Belfry: its bell wakes the whole vale", "West Watch: its archers see further". Taking it ends that at once, with a word on screen.
- **Change:** `holds` for each stronghold in `territories.json`, from a small set of effects: archers' reach, the wake distance, captains' poise, allies who come in when it falls. Apply and lift them in a new `holdings.gd`. No soldier may appear from nowhere: this is settled in `GAME_DESIGN.md`, so "boats" means that camp's own garrison sets out to meet her, seen from the start. **Balance.**
- **Depends on:** nothing. Best after 6.2.
- **Done when:** every stronghold has one effect, said in one line before the battle and during it. Lifting it can be noticed without reading.
- **Verify:** `check_holdings` applies and lifts each. Spread with the bot taking the nearest first and the furthest first: both can win, at different cost.

### 9.2 The ground can be used

- **Player does:** knocks over oil jars and braziers in the camps. Jars burst into fire that hurts both sides, and soldiers thrown against a wall or into the river go down for good.
- **Change:** a few props for each land in `territories.json`, each with a place, a radius and one use. `_strike` and officers' blows both set them off, so drawing Duan's slam on to a jar is a plan. Thrown soldiers who meet a solid in `_tumble` take the blow. **Balance.**
- **Depends on:** 3.1. Use 8.3's patches for the fire if they are in, and otherwise add them here.
- **Done when:** props read as usable at 10 m, stand where the fight passes, and never block a path. They cannot fell an officer alone.
- **Verify:** `check_props` for the player's blow, an officer's blow, a thrown soldier, and used once. Capture a jar bursting in the Fang Camp.

## 10. A streak blooms

One milestone.

- **Player sees:** the streak becomes something to protect. At 40 in a row petals gather round her and the next technique is free and wider. Being struck hard loses it, and a dodge through a blow keeps it going.
- **Change:** `streak` is now only a number on a three-second clock. Add `bloom` with its count in `balance.json`. `cast_cost` and `art_reach` respect it, and it is spent by the cast. Petals in her element's colour, in place of the growing number. **Balance.**
- **Depends on:** nothing.
- **Done when:** it can be won at Qi Refining on the ford by good play, but not by holding the light attack down among the sisters' kills. It never stores more than one.
- **Verify:** `check_bloom` for reached, lost, kept and spent. Teach the bot to spend it. Count blooms in a ford battle: about two to four.

## 11. Held lands are worth going back to

### 11.1 Vows before setting out

- **Player does:** on the map table, for a land already held, takes up to three vows: no sisters, no healing, officers in their second half from the start, twice the archers, a wound carried in. Each raises the spoils from today's half towards the whole and beyond.
- **Change:** `vows` in `balance.json`, chosen in `map_panel.gd` and passed through `battle_setup`. They are read where the numbers are already used. They replace `replay_share` as the reason to return. The best set kept in each land is saved. **Save.**
- **Depends on:** 8.1 for one vow. The others stand alone.
- **Done when:** the spoils change on the page as vows are taken. Keyboard, mouse and pad can all choose. A first battle for a land never offers them.
- **Verify:** `check_vows` for each effect, spoils and the version 2 save. Capture the page with two taken.

### 11.2 The optional camp changes each time

- **Player sees:** a treasure already found is not "found" again. On a return, the optional camp holds one of three things: a cache of iron or herbs, a rival captain from another land, or prisoners who join as allies.
- **Change:** `battle_setup` passes the treasures already held, and `_take_camp` stops announcing them. The choice comes from the run's own saved generator, and the map table says which it is, so it is a reason to go and not a surprise.
- **Depends on:** nothing. Best after 11.1.
- **Done when:** the first visit to each land is unchanged, Su's rescue included. What the map says is always what is there.
- **Verify:** `check_returns` for all three, no repeat treasure, and the rescue.

## 12. Heaven answers: the tribulation

The last page of the story, after the fifteenth land: a disciple strong enough is tested by heaven on the sect's own peak. It is the game's one promise not yet kept, the road to immortality. It can be built before the lands are finished, opening after whichever land is then the last.

### 12.1 Lightning on the peak

- **Player does:** sets out from the map table with a disciple at the highest realm there is to a small round summit. There are no camps and no soldiers. Lightning is announced on the ground in patterns, and a strike dodged through pays spirit. She must last, and spend that spirit on the storm's heart when it comes down.
- **Change:** an entry in `territories.json` with a flag for its own kind, and `tribulation.gd`, run by `battle_sim.gd` in place of the camps. Strikes are timed circles drawn by the existing warnings. It must not count as a land held, or the chapters and `finished()` go wrong (see M1).
- **Depends on:** 2.1, 3.1.
- **Done when:** it needs the highest realm and every other land. It lasts 60 to 90 seconds. Losing costs nothing but the try. No pattern covers the whole ground.
- **Verify:** `check_tribulation` for the gate, patterns always leaving room, won and lost. It also confirms that the chapters end where they did. Capture the storm.

### 12.2 Shades of those she beat

- **Player sees:** between storms, the shades of Peng, Elder Mo and the Sovereign, and later the Registrar, rise one at a time, pale, fighting as they did. Her sisters stand at the edge, each called once.
- **Change:** officers from `officers.json` at reduced health with a tint, put into the order of `tribulation.gd`. Calls are limited to one for each sister.
- **Depends on:** 12.1, 5.1. Better with 8.1 and 8.2.
- **Done when:** shades have their own names and give no qi or treasure. The whole stays under three minutes.
- **Verify:** `check_shades` for order, one call each and no rewards. Spread for each leader at the highest realm: won more often than lost.

### 12.3 She ascends, or stays

- **Player does:** after the storm, chooses for her: ascend, or turn back and stay. One who ascends leaves a light over the sect and a lasting gift to all who remain. One who stays keeps fighting and has new words at the sect.
- **Change:** `ascended` in the run. She leaves the roster for battles, and her gift is an effect like a treasure's. Words for each disciple in `scenes.json`, and the closing page names them. The last disciple able to lead cannot ascend. **Save.**
- **Depends on:** 12.1.
- **Done when:** both choices can be made for all three, the page says what each means before it is made, and no save can be left with nobody to lead.
- **Verify:** `check_ascension` for both choices, the gift in `stats`, the last disciple, and the version 2 save. Capture the sect after one has gone.

## 13. She learns from each way of losing

One milestone. Small, and last because it reads what the others add.

- **Player sees:** after a defeat, one plain line about what felled her and what answers it: "Most of her wounds came from Oracle Bai's fans. Dodge through them, or call Hong." There is a button to set out again at once.
- **Change:** `hurt_hero` is not told who struck. Pass the source, and keep a sum for each in `result()`. Replace the fixed `gains_lost_note` in `gains_panel.gd` with the line for the largest. Advice is one text for each source, and never mentions something the sect does not have yet.
- **Depends on:** nothing. Write the advice after 4, 5 and 6 so it can name them.
- **Done when:** every source of harm in the game has a line. Setting out again keeps the land, the leader and any vows. A win shows none of it.
- **Verify:** `check_defeat_lines` for every officer and kind of soldier. `battle_spread.gd` can then use the same sums instead of guessing from amounts. Capture the page.

---

# The story: fifteen lands

Playtests went well and the three lands read clearly, so the campaign grows from three to fifteen in four chapters, with the tribulation (12) as its last page. The three that exist are Chapter One and do not change.

**When:** do 1 to 3 of the battle list first, since every land gains from them. Then M1 to M4, then the lands in order. Each land names the battle milestones it needs, so the two lists can be worked in turn: a chapter, then a few from the battle.

## What happened ten years ago

The game already asks the questions. Duan was there when the sect died. The bell drank the vale's qi. The Sovereign called himself a lock. Su's missing page says "bring friends". The answer:

The **Court of Still Heaven** weighs every land and takes a tenth of its qi, and calls it order. Its bells are the scales. Ten years ago Plum Mountain refused to pay. It was struck from the register, and the Iron Fang were hired to see to the rest. Jiang Yulan, the sect's first sword, gave herself to the Court so that the mountain would be left standing, and told nobody. The Sovereign's gate kept sects from climbing, and it also kept the Court's collectors from coming down. Opening it has let them in.

The door to heaven does not open to one person alone, which is why nobody the Court let through was ever heard of again. It opens to those who come together.

The master stays nameless and undescribed. Others may say what they remember of that year, but never what the master felt or did.

## The lands

| | Land | Chapter | Opens after | Level | Job | What is different | What the story learns |
| --- | --- | --- | --- | --- | --- | --- | --- |
| L1 | Willow Ford | One | start | 1.0 | Strongholds | As now | The sect can still win |
| L2 | Mist Bamboo Vale | One | L1 | 1.3 | Strongholds | As now | Something drinks qi |
| L3 | Crimson Gate Pass | One | L2 | 1.75 | Strongholds | As now | The gate had two sides |
| L4 | Lantern Market | Two | L3 | 2.0 | Strongholds | Night; each camp taken lights the streets | Who paid Duan |
| L5 | Nine Bend Gorge | Two | L4 | 2.15 | Pursuit | Cliffs and switchbacks | Where the ledger went |
| L6 | Salt Pan Flats | Two | L4 | 2.15 | Escort | Open white ground, no cover | A witness speaks |
| L7 | Snow Crane Monastery | Two | L5 and L6 | 2.4 | Ladder of duels | Snow, and almost no soldiers | Yulan is alive |
| L8 | Drowned Library | Three | L7 | 2.6 | Strongholds | Causeways over a lake | What the Court is |
| L9 | Ember Quarry | Three | L7 | 2.6 | Strongholds | Vents that burn both sides | Where the bells are cast |
| L10 | Lotus Marsh | Three | L8 | 2.8 | Break the bells | The fallen rise while a bell rings | What a tenth costs |
| L11 | Foot of the Mountain | Three | L9 and L10 | 3.0 | Hold the road | They come to her | The sect is worth defending |
| L12 | Moonlit Tombs | Four | L11 | 3.15 | Two fronts | The field is split in two | Every sect that paid |
| L13 | Cloud Stair | Four | L12 | 3.3 | Strongholds | Gusts, narrow bridges | The collectors were people too |
| L14 | Mirror Lake | Four | L12 | 3.3 | Duels | She fights herself and her sisters | What each of them fears |
| L15 | White Jade Registry | Four | L13 and L14 | 3.6 | All of it | Lands she freed send help | The register is closed |

Two lands are open at once in the middle of each later chapter, so the player chooses the order. Levels are a place to start: set them by `battle_spread.gd`.

## Groundwork

### M1. A campaign longer than three

- **Player sees:** the third land ends Chapter One instead of the game: the same page, then "Chapter Two" and a new road.
- **Change:** `chapters` in `territories.json`, and `chapter` on each land. The ending is tied to `run.finished()`, which means every land in the data, so adding a fourth would silently take the ending from the third. Ask about the chapter instead in `sect_screen.gd` `_tell_news` and `next_aim`, and for `game_completed` in `main.gd`. `next_aim` names the three lands by hand: after the first chapter, build it from what is open.
- **Also:** `sect_view.gd` grows the plum tree, lanterns and banners with every land held (`_build_court`, `_build_groves`). At fifteen the tree would be three times its present size and the banners would stand outside the wall. Growth stops at three, and each later chapter adds one thing of its own. New works and halls are not part of this.
- **Depends on:** nothing. Until M2 and the first new land exist, Chapter Two reads "to come".
- **Done when:** a version 2 save with all three lands loads and goes on. Someone who has seen the ending is not shown it again.
- **Verify:** `check_chapters` with 0, 3 and 15 lands held. `check_nothing_built_stands_in_the_way` with 15. `capture_grounds.gd` looks the same at three.

### M2. A map table with a page for each chapter

- **Player sees:** an ink map for each chapter, turned with two buttons or the shoulder buttons. Roads follow what opens what.
- **Change:** `region_map.gd` draws every land on one sheet, with 150-pixel buttons and 320-pixel names, and joins them in the order of the data. Draw only the chosen chapter's lands, each with roads from its `needs.captured`. `map_panel.gd` opens on the newest chapter and can go back. A chapter not reached yet is a blank sheet with its name.
- **Depends on:** M1.
- **Done when:** four lands sit on a page without touching. Keyboard, mouse and pad reach every land and both page buttons. Held lands in old chapters can still be fought.
- **Verify:** `check_map_pages` for what each page holds and for focus. Capture Chapter One and a page of four.

### M3. A land's look is data

- **Player sees:** nothing yet. This is what lets each land below be one session.
- **Change:** a land's colours are keyed by its id in `battle_view.gd` (`ENEMY`), and its roof and river by theme in `_build_land` and `_build_camp`. Any new land crashes there today. Move them to a `look` on the territory: enemy cloth and trim, roof, storeys of the keep, river, light. Add to `Scenery.THEMES` what the new lands need: night, snow, salt, ash, marsh and cloud, with their trees in `plants.gd` and a landmark or two each in `landmarks.gd`. Build two themes here, night and salt, and the rest with their lands.
- **Depends on:** nothing. Keep the scenery quiet, as `AGENTS.md` says.
- **Done when:** the first three lands look exactly as before. `Catalog.problems()` refuses a land with no look.
- **Verify:** `check_looks` builds every land. Compare `capture_battle.gd` for the first three. Capture the two new themes with a crowd on them: soldiers must stand out at 20 m.

### M4. Walls, water and the way round them

- **Player sees:** cliffs, causeways and streets that shape a fight, and soldiers who come round a wall rather than press against it.
- **Change:** fields are open rectangles with up to sixteen rocks, and everybody walks in straight lines. Add `walls` to a territory: lines with a width, laid down as rows of circles in `solids`, so that `keep_clear`, arrows and the squares work as they are. Soldiers after the hero who have a wall between follow a shared flow field: a new `ways.gd` floods out from her once or twice a second on squares of about 2 m, one field for everyone. Officers, sisters and the bot use it too. Lands with no walls skip it all.
- **Depends on:** 3.1 for room in `battle_sim.gd`.
- **Done when:** nobody is stuck in a field with a U of walls. The fields of the first three lands do not change, and the same seed still gives the same battle. Under 15% more time a tick where there are walls.
- **Verify:** `check_ways` for reaching her round a U, a shut room, and no cost without walls. `check_same_seed_same_battle`.

### M5. The realm beyond the Core

- **Player sees:** Nascent Soul, a fourth realm, in Chapter Three. Core now comes at the start of Chapter Two and has four lands to be used in.
- **Change:** an entry in `realms`, to start from: 700 qi, 3 pills, 8 lands held, health 2.4 and power 2.6. `figure.gd` dresses each realm: give it a look beyond the halo. Words for each disciple. **Balance:** run Chapters Two and Three at the realm expected there.
- **Depends on:** M1. Do it before L8.
- **Done when:** whoever mostly leads reaches it around L9 without repeating a land, and her sisters by L12. Herbs are enough for the pills, or the rewards are raised.
- **Verify:** `check_realm_pace` plays the sums of qi, herbs and stones through fifteen lands, without battles. Capture each disciple in it.

## Every land

One session each, unless it says otherwise. What is always needed, so the entries below need not repeat it:

- An entry in `territories.json` with `map`, `needs`, `look`, rewards and one treasure in an optional camp. Two new officers and a commander in `officers.json`, each with one move that no other has. The strongholds' `holds`, if 9.1 is in.
- Lines in `text_battle.json`: start, each officer, shield down. After it, a `talk_<id>_<lands held>` for each disciple and for Mei Yun, and a scene at the sect where the story moves. Short and dry, as they are now.
- **Settled, and still holds:** the whole garrison stands on the field from the start, and the ground is flat. "Stairs" and "cliffs" are walls and scenery.
- **Done when:** the bot wins it at the realm expected there, most of the time but not always, in 75 to 150 seconds. Somebody seeing one still picture can say which land it is.
- **Verify:** `check_<land>_won` beside the present ones, run by name or by chapter: all fifteen together would pass 60 seconds. `battle_spread.gd` for each leader. `capture_battle.gd` with its table of leaders extended, and `capture_frames.gd` against Crimson Gate.

## Chapter Two: the ten-year road

### L4. Lantern Market

- **Player sees:** a town at night, stalls and narrow streets, with the sect's own stolen things for sale. It is dark beyond the nearest lamps. Each camp taken lights its quarter, and its archers can no longer hide.
- **Rival:** the Jade Abacus Guild. Madam Jin fights with an abacus of throwing beads and would rather settle.
- **Change:** streets from M4. Darkness is a view matter: fog drawn in close, lamps as light, and the HUD's map showing only soldiers in lit quarters. 2.2's marks still show every danger, so the dark is never unfair.
- **Depends on:** M1 to M4. Better with 2.2.
- **Story:** the guild's books show who was paid to burn Plum Mountain. The page with the payer's name has been sent away.

### L5.0 Pursuit: a job

- **Player does:** chases someone who will not stand and fight. The courier runs to the next camp whenever hurt badly enough or left too long. Camps not yet taken give shelter and healing, so clearing the road first or riding straight after are both plans.
- **Change:** `job` on a territory, "strongholds" by default, with what wins and what the goals say in a new `jobs.gd` in place of fixed rules in `_hold_camps` and `_draw_goals`. Pursuit is the first job in it: a commander who has no barrier and moves between camps by `ways.gd`. The courier never leaves the field, so the battle cannot be lost by slowness, only made longer.
- **Depends on:** M4.
- **Done when:** the three old lands run through `jobs.gd` and are unchanged. The courier can be caught at the first camp by good play. The goal marker follows.
- **Verify:** `check_pursuit` for running, healing, caught early and caught at the last. `check_same_seed_same_battle`.

### L5. Nine Bend Gorge

- **Player sees:** a road folded between cliffs, with archers on the inner bends and the courier's red cloak always one turn ahead.
- **Rival:** the Swift Hoof Riders, with Lu the Ferret, who talks all the way.
- **Change:** cliffs as walls, three camps along one road, and one short cut held by the optional camp.
- **Depends on:** L5.0, M3.
- **Story:** the page is caught. The payer is a seal, not a name: a pair of scales.

### L6.0 Escort: a job

- **Player does:** brings someone across alive. He walks when the way is clear and she is near, and stops and hides when it is not.
- **Change:** a second job. The one escorted is a fighter of ours with health, and can be a target only for the soldiers near him, never more than two at once. He follows the road, and never wanders into a fight. He can be knocked down and helped up again twice. The third time the battle is lost.
- **Depends on:** L5.0.
- **Done when:** the bot, which only fights what is near, gets him across most of the time. He is never the reason for waiting: he keeps up at a run.
- **Verify:** `check_escort` for walking, hiding, helped up and lost.

### L6. Salt Pan Flats

- **Player sees:** blinding white ground to the horizon, no rocks, no trees. Every band of riders is seen long before it arrives.
- **Rival:** the White Scar Clan, paid in salt. Their chief Batu respects whoever stands in the open.
- **Change:** the salt theme from M3. Camps lie either side of the road, and how near she lets each come is the choice. Ally soldiers matter here: there is nothing to hide behind.
- **Depends on:** L6.0, M3.
- **Story:** the man escorted is old Ferryman Qiu, who carried one passenger away from the mountain that night: the first sword, going willingly, in chains.

### L7.0 Jiang Yulan, a fourth disciple

Two sessions: **L7.0a** her fighting, **L7.0b** her person.

- **Player sees:** thunder and a heavy sabre. She is 38, has been gone ten years, and hits once where Lian hits four times. Her blow jumps from one enemy to the next if the first is chilled, burning or caught by the wind, so she is strongest with her sisters.
- **L7.0a:** `thunder` among `ELEMENTS`, in `_afflict`, `fx.gd` and the sound. Her entry in `disciples.json` with moves, secret art and two daos. The places that list three elements or three disciples need a fourth: 5.2's reactions, `folk.gd`, `dances.gd`, the forge's weapon rest. **Balance.**
- **L7.0b:** her look and portrait through `figure.gd`, with a brief in `NAMED_CAST_ART.md`. Her talks, and three more pairs for S2. `hong_hired` shows how a disciple stands as an enemy first.
- **Depends on:** nothing for a. Better after 5.1.
- **Done when:** she can lead any land and come as a sister, and she is not simply the best. Four fit on every page that shows the disciples.
- **Verify:** `check_yulan` for the jump and its limit. The spread at the gate beside the other three. Capture her in `capture_figures.gd` and the meditation hall with four.

### L7. Snow Crane Monastery

- **Player sees:** snow falling on empty courts, one above another. No crowd: monks line the walls and watch. One duel in each court, harder each time, and no healing between except by asking for it, which costs her honour with them.
- **Rival:** nobody's enemy. Abbot Kongming tests all who climb. At the top the Court's own guest waits, in a mask.
- **Change:** a third job, `ladder`, which is 7.1's ring without the bow: officers one after another. Snow theme, pines bent white, and footprints if they are cheap. About thirty monks who never fight. Few fallen means little qi, so its reward in qi is higher.
- **Depends on:** L7.0, 7.1, 3.2, L5.0, M3.
- **Story:** the mask is Yulan. She loses on purpose, or says so. She comes home, and Lian does not speak to her for a day.

## Chapter Three: the weighing of the world

### L8. Drowned Library

- **Player sees:** a library sunk to its second floor in a still lake. Causeways join the islands, and a soldier knocked off one is gone.
- **Rival:** the Silent Index, librarians of the Court. Archivist Yao blots out the ground with ink where her brush lands.
- **Change:** water as a wall for walking but not for arrows or for anyone thrown: soldiers thrown in are out. She cannot fall in. Narrow causeways make wide arcs worth less and lines worth more, so Su and Lian do well.
- **Depends on:** M3, M4, M5. Use 8.3's patches for the ink.
- **Story:** the Court's own account of itself. Su finds that her archive was one of its branches, and that she was guarding its books for eleven years.

### L9. Ember Quarry

- **Player sees:** black rock, red light from below, and a half-cast bell as big as a house. Vents breathe out in a rhythm that can be learned, and do not care who stands on them.
- **Rival:** the Foundry of the Ninth Bell. Forewoman Shi swings a casting hammer.
- **Change:** vents as props of 9.2 on a clock: a mark, then fire, then quiet. Luring a crowd over one is the best blow in the land. Each camp taken stops its vents, and with them the chance to use them, so the order matters.
- **Depends on:** M3, 9.2.
- **Story:** Hong was hired here once and left without her pay. She knows the way in. Every bell is stamped with the land it will weigh, and the next has a plum blossom on it.

### L10. Lotus Marsh

- **Player sees:** pale people in the mist who fall and get up again. They are villagers with the qi drawn out of them, not soldiers. While a bell rings they rise. When it breaks they sit down, and look about them.
- **Rival:** Collector Meng, who is very polite about it.
- **Change:** a fourth job: bells in place of captains, each a thing to be struck and guarded by real soldiers. Villagers who fall rise after some seconds while their bell rings, and count for nothing: no kills, no qi, no streak. When the bell breaks they become allies who only stand and watch.
- **Depends on:** L5.0, M3. Better with 8.2.
- **Done when:** it is quite plain that fighting villagers is pointless and the bells are the way. No villager dies: the word "defeated" is not counted for them.
- **Story:** what a tenth means to those who pay it. Yulan carried the scales here for two years.

### L11.0 Hold the road: a job

- **Player does:** keeps a line while they come to her. Between bands there is a breath to move allies, set a brazier or an oil jar, and choose where to stand.
- **Change:** a fifth job. Every enemy camp stands in sight at the far side from the start, and sets out in turn with a horn, so nobody appears from nowhere. Too many past the line loses it. They cannot be ignored, and do not chase her.
- **Depends on:** L5.0, M4. Better with 9.2.
- **Done when:** the next band and its road are shown before it sets out. Three bands and then their leader, in two and a half minutes. Losing ground is seen on a meter, not guessed.
- **Verify:** `check_hold` for each band, the line, won and lost. Teach the bot to go back to the line.

### L11. Foot of the Mountain

- **Player sees:** the road below the sect at dusk, with the tea house's lanterns behind her and the mountain above. Everyone she has beaten and let go turns up, on one side or the other.
- **Rival:** the Court's levy under Marshal Huo. Peng and Warden Gui march with it and would rather not. If they were beaten in a bow (7.1), they change sides here.
- **Change:** a field of its own, with the tea house and the gate as landmarks. Nobody fights in the sect itself: that is settled, and this line is why. Attendants who live at the sect stand among the allies, more for every hall raised, which is the first time the sect is seen to fight for itself. They cannot be lost.
- **Depends on:** L11.0. Better with 7.2.
- **Story:** the sect was left alone ten years ago. This time it is not alone. Mei Yun does not close the tea house.

## Chapter Four: the door with no lock

### L12. Moonlit Tombs

Two sessions: **L12a** the job, **L12b** the land.

- **Player does:** the field is cut in two by a wall of tombs, with a fight on each side. She leads one and a sister the other, and she can change places with her at any time (5.3). Left alone, a side holds but does not win.
- **L12a:** a sixth job: two halves, each with its own camps and its own state on the HUD, and sisters who stay on their side. A side pressed too long calls out.
- **L12b:** moonlight, leaning stones, the banners of every sect that paid. Rival: the Keepers of the Paid. Their leader, Lady Hua, guards the dead honestly.
- **Depends on:** 5.3, L5.0, M4.
- **Verify:** `check_two_fronts` for holding, changing over and winning both. Teach the bot to change when called.
- **Story:** the Court let many through. Here are their sects, all of them empty. Everyone who went up, went up alone.

### L13. Cloud Stair

- **Player sees:** white bridges between towers over a sea of cloud. Before each gust the banners lift, and then everyone on a bridge slides.
- **Rival:** the Collectors, led by Meng again, who has begun to doubt it. Falling from a bridge is the end for a soldier, and costs her some health and her place.
- **Change:** a gust as an even push on all fighters and soldiers, always announced two seconds before. Water's rule from L8 serves for the drop.
- **Depends on:** L8, M3.
- **Done when:** a gust can always be answered by standing still behind a pillar or dodging into it. Arrows drift with it too.
- **Story:** the collectors were disciples once, each given up by a sect as the price. Meng opens the last gate for her.

### L14. Mirror Lake

- **Player sees:** still water, no soldiers, and her own reflection stepping out of it. Then her sisters'. Each fights with that disciple's own moves and dao, and says what she would never say aloud.
- **Change:** the ladder from L7, with disciples as officers from S3. The reflection takes its numbers from `run.stats`, so it is as strong as she is, less a share. Water as the ground, with a cheap mirrored copy of the fighters drawn under it, and no reflection of the crowd needed.
- **Depends on:** L7, S3.
- **Done when:** it works for any leader and any sisters, with any dao. What was chosen at the breakthrough is plainly seen coming back.
- **Story:** one line each. Lian's is that she stayed because she was afraid to leave.

### L15. White Jade Registry

Two sessions: **L15a** the field, **L15b** the Registrar.

- **Player sees:** a white hall without end, with a shelf for every land. Four strongholds may be taken in any order, and each is the memory of a chapter: its soldiers, its kind of ground. Banners of the lands she freed come in with her.
- **L15a:** every land held with its optional camp taken sends a band of its own colours, up to the limit on allies. The strongholds reuse the jobs in small: hold one, break a bell in one, bow in one.
- **L15b:** Registrar Wuyou, in three parts by 8.1: writes names in the air that become blows; strikes a sister from the register, who sits out until the leader reaches her; and at last puts the brush down and fights.
- **Depends on:** all the jobs, 8.1. Better with 5.1, 5.2 and 9.1.
- **Done when:** it takes three to four minutes and can be won with any leader. Nothing in it is new to the player except the Registrar.
- **Story:** the register is closed, and not burned. Su would not allow it. The last shelf is empty, and has the mountain's name on it. Then the peak, and 12 in the battle list.

### M6. The story can be read again

- **Player does:** in the scripture pagoda, or from the map table until it is built, turns the pages Su is writing: each land with a picture, what was learned there, and who was met.
- **Change:** one page for each land held, from a short text in `territories.json`. Fifteen lands over many evenings need a place that says what has happened. It changes nothing in play, like the pagoda itself.
- **Depends on:** M1. Any time from Chapter Two on.
- **Done when:** nothing not yet learned is hinted at. Someone who comes back after a month can read the whole of it in three minutes.
- **Verify:** `check_annals` for only lands held, and a text for every land. Capture a spread.

---

# The sect

The sanctuary works and is liked as it is, so this is only five changes, and the battle comes first. S1 is the exception: do it straight after 1.2, while that code is fresh. The rest fit anywhere once what they depend on is in.

What holds it back today: the camera goes through roofs here too; each person has one short thing to say until the next land falls; a disciple can only be tried by taking her to war; and the alchemist and the smith each sell one thing, so there is nothing to decide. Works on the grounds and the people they bring still change nothing in play. That stays.

## S1. The sanctuary opens to the eye

One milestone.

- **Player sees:** walking close to a hall, the gate or the old plum no longer puts a roof or a trunk between the camera and the master.
- **Change:** use `clear_view.gd` from 1.1 and 1.2 in `sect_view.gd` `_look`. Register the halls in `raise`, and the gate, walls and trees in `_lay_out`. `_lay_out` frees and rebuilds the land, so the list must be rebuilt with it. Keep what the pavilion roof and the tea house (`open_to`) already do. Do nothing while `gaze` is set: talks, breakthroughs and finished works choose their own view.
- **Depends on:** 1.1, 1.2.
- **Done when:** the master is in view from every yaw at each place in `PLACES`. People working inside a hall sink out of sight with it, and nobody is left standing on a stump.
- **Verify:** `check_sect_view` for the list after a hall is raised and a work finished. Capture the master behind the lodge, before and after.

## S2. Tea for two

The sisters live together and hardly speak. This gives the sect a reason to be visited after each battle, and what happens there goes back into the fight.

### S2.1 Two sisters share a pot

- **Player does:** once after each battle, asks two disciples to sit down to tea, at the tea house or at the pond's table once it is built. They walk there and talk, and the player is there to hear it. Each pair has three talks that follow on: wary, easier, close.
- **Change:** `bonds` in the run, by pair, and whether tea has been taken since the last battle. A short page to choose the pair, opened by Interact at an empty table beside "Sit down". Nine talks in `scenes.json`, played by `play_scene` with both of them seated. **Save.**
- **Depends on:** nothing. It starts when Hong joins.
- **Done when:** the pair really sit, and get up again afterwards. Choosing one pair means another waits for the next battle. Guests who are not yet well are not asked.
- **Verify:** `check_bonds` for one tea a battle, the order of talks, and the version 2 save. Capture Lian and Hong at the table.

### S2.2 What they said comes out in battle

- **Player sees:** a close pair fight as one. When one leads and calls the other, they strike together with a move named for the two of them.
- **Change:** a `pairs` table in `disciples.json`: a name and a few hits for each of the three pairs, used by `calls.gd` in place of the ordinary call once they are close. The map table shows who is close to whoever leads, so it is a reason to choose her. **Balance.**
- **Depends on:** S2.1, 5.1. Better with 5.2.
- **Done when:** each pair has its own move, whichever of the two leads. Without a bond, calls are exactly as before.
- **Verify:** `check_pair_moves` for both ways round and for no bond. Capture one.

## S3. A bout in the yard

One milestone.

- **Player does:** asks any disciple to spar, then plays either one against the other in the training yard, to a broken guard and not to a fall. It is the only place to try Su's fans or a new dao without going to war, and the quiet place to learn dodging.
- **Change:** a small entry for `BattleSim` with no camps, no soldiers and one officer, made from the other disciple's own moves. Hong already fights this way at the mill (`hong_hired`); Lian and Su need the same kind of entry in `officers.json`. It is played on `BattleScreen` with a yard for a field, ending at the first broken guard, and goes straight back to the sect.
- **Depends on:** nothing. Best after 3.2 and 4.
- **Done when:** it costs and pays nothing, does not count as a battle, and does not touch the save. Spirit refills quickly, so techniques can be practised. Leaving early is one button.
- **Verify:** `check_spar` for each pairing, the ending, and the run being unchanged by it. Capture Lian against Su.

## S4. A flask for the road

One milestone.

- **Player does:** the alchemist brews more than one thing. Before setting out, the leader may carry one flask: one mends her when she is nearly beaten, one fills her spirit at the start, one makes her element last longer. Herbs spent on a flask are herbs not spent on a breakthrough pill.
- **Change:** `flasks` in `balance.json`, with herbs as the price. Brewing in `workshop_panel.gd`, the choice in `map_panel.gd`, and the effect through `battle_setup`. They act by themselves: no new button. Used up whether the battle is won or lost. **Save. Balance:** the bot carries none, so the figures above still stand.
- **Depends on:** nothing. With 11.1, "no healing" also rules out the mending flask.
- **Done when:** one flask at most is carried, its effect is seen when it acts, and the sect can never be left unable to reach Foundation: a held land still yields herbs.
- **Verify:** `check_flasks` for each effect, one only, used up, and the version 2 save. Capture both pages.

## S5. The last tempering is a choice

One milestone.

- **Player does:** the first two temperings stay as they are. The third asks what the blade should become, one of two for each weapon: Lian's sword reaches further or breaks guards faster; Hong's glaive fells more in a blow or throws them harder; Su's fans come back to strike again or draw the crowd closer. It can be seen on the weapon, at the forge and in battle.
- **Change:** `edges` for each disciple in `disciples.json`, as effects read by `stats` the way a dao's are. `temper` takes the choice. `_weapon` in `workshop_panel.gd` shows both, with the weapon drawn each way. `edge` in the roster. A weapon already finished in an older save is offered the choice free. Unlike a dao it can be forged again, for iron. **Save. Balance.**
- **Depends on:** nothing. Best after 3.2, so that breaking guards is worth something.
- **Done when:** both choices can be felt in the first crowd, and neither is simply more damage.
- **Verify:** `check_edges` for each effect, changing it, and an older save with three temperings. Spread at the gate for both of Lian's.

---

## Left out on purpose

- **Lands beyond the fifteen.** Each of these has a job or a ground of its own. One that would only be another set of camps is left out.
- **More disciples after Yulan.** Each needs moves, art, words and a place in every pair. Four done well is enough.
- **Loot, gear slots or a skill tree.** "Her own path" is a pillar: each disciple has two daos, chosen once.
- **Bigger crowds.** The number drawn already sets the frame cost. What they do matters more now.
- **A block button.** Dodging through a blow is the game's answer to danger, and 3 and 4 build on it.
