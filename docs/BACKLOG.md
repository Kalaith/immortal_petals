# Immortal Petals — implementation backlog

Updated 2 January 2027 against master (1847cb6). Three sets are queued: SP1 to SP7 (splitting into companies, section 5), RC1 to RC4 (recruitment cinematics, section 6) and JF1 to JF3 (the juniors' faces, section 7). None needs another, but the cinematics show the juniors up close, so JF1 and JF2 are best done before RC1. This is the agent work queue, not a second design document. See GAME_DESIGN.md for the intended experience and implemented rules.

## Current scope

- All 15 lands are implemented. Jiang Yulan is recruitable; Nascent Soul, Heaven's Step, vows, elemental reactions, sister calls and the victory dance already exist.
- Chapter One's three lands all have the road/outpost layout.
- Keep the existing campaign, recruitment, rewards, save compatibility and cultivation pillars. No new playable characters, generic gear slots, multiplayer, open world or skill tree in the current queue. Three-player drop-in co-op is a separate post-jam stretch goal in GAME_DESIGN.md, not a dependency or task here.
- Character production and animation are separate work; do not rebuild named models, hands, rigs, or the crowd rig as part of these tasks. The one exception is section 7, which varies the juniors' faces and nothing else about them. At revision time footwork changes were in progress in other files; don't overwrite or commit them.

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

Only Mist Bamboo Vale has `companies` in territories.json, so it is the only land that offers a split, and the map says nothing about why the others don't. All the rest of the rule is general: `Companies.most` also asks that the land is already held, that the vow Alone is not taken, and that a companion has the land's realm. Keep those three: a land is never split the first time it is attacked (decided 2 January 2027). Where every land stands:

| Land | Split today | Wanted |
|---|---|---|
| Mist Bamboo Vale | three roads | as it is |
| Willow Ford | no | no: the first map stays simple and is fought together |
| Crimson Gate Pass | no | three, SP2 |
| Lantern Market | no | three, SP3 |
| Drowned Library | no | three, SP4 |
| Ember Quarry | no | three, SP5 |
| Cloud Stair | no | three, SP6 |
| White Jade Registry | no | three, SP7 |
| Nine Bend Gorge | no | not queued: everyone is after one commander who runs, and the data check refuses a land with a `job` |
| Salt Pan Flats | no | no: everyone guards one escort |
| Lotus Marsh | no | no: its strongholds are bells, which cannot be left to a company |
| Foot of the Mountain | no | no: one line is held together |
| Moonlit Tombs | no | no: it has its own two fronts |
| Snow Crane Monastery, Mirror Lake | no | no: a climb is one duel after another |

**SP1. The map says whether a land can be split.** Where the buttons would be (`_offer_companies` in map_panel.gd), one short line when there are none: this land is fought together (and why: its job, or that it is the first map), it can be split once it is held, nobody else who goes has the realm for it, or the vow Alone forbids it. The rule that gives the reason belongs in companies.gd beside `most`, so that the two cannot disagree. A land that has no `companies` yet says nothing until its milestone is done. Accept: each reason is checked, every land with a job and Willow Ford give one, and no line shows beside the buttons. `check_split_reason` (new), one capture of the map.

**SP2 to SP7. One land each, in this order.** The roads below are a first proposal from the camps' places; the leader's comes first. Change them if a company has to double back or one road is done long before the others.

| | Land | Roads |
|---|---|---|
| SP2 | Crimson Gate Pass | west: winch, west_tower, armoury, barracks. East: banners, east_tower, kitchens, assay, vault. Middle: drum, stair |
| SP3 | Lantern Market | middle: lamps, puppets, square, tea. West: pawn, well, auction. East: herbs, scales, ledgers |
| SP4 | Drowned Library | west: landing, bindery, sluice, glue, closed. East: stacks, drying, keys. Middle: catalogue, lamp |
| SP5 | Ember Quarry | west: slag, ore, quench, pay. East: tally, moulds, chimney. Middle: bellows, floor, barracks |
| SP6 | Cloud Stair | west: winch, tollhouse, ledgers, waiting. East: kettle, ropes, cots, scales. Middle: landing, porch, basin |
| SP7 | White Jade Registry | middle: desk, inkstone, antechamber. West: drum. East: snow. The bell and the mountain's foot stay for everyone together |

For each land:

- Give it `companies` and nothing else, unless the land shows a fault. Who leads the second road with only one companion is the second entry, so the two first roads must be worth taking by themselves.
- Look at the gates. In SP2, SP4, SP5 and SP6 the straight way to the middle road is shut until another company takes the outpost that opens it; the middle company must go round or wait sensibly, never push against the gate.
- Look at what is special there: a treasure may lie on a road the player does not take, lamps and darkness (SP3), vents (SP5), gusts at a ledge (SP6), friends who come to help and the relief (SP7). A company nobody plays must not be stuck or thrown about by them.
- Accept: with two and with three companies each company takes every camp of its road within the time of the check, those who are done come back to the player, and the battle can be won. Going together plays as before.
- Extend checks_companies.gd with a check for the land, kept under 60 s by itself. Run `tick_cost.gd` for the land with three companies, and capture the map's choice and one moment of the battle (`capture_companies.gd`).
- Add the land to the description of companies in GAME_DESIGN.md.

## 6. Somebody joins: recruitment cinematics

Today it is easy to miss that somebody has joined. A junior gets one line in the news after the battle (`gains_panel.gd`), and her own words (`<id>_meet`) only when the master happens to walk up to her. A disciple gets a line and, for Hong Yanmei and Su Qinglan, a talk (`hong_joined`, `su_guest`, `su_joined`). Jiang Yulan has no `yulan_joined`; only `after_snow_crane` shows that she came home.

Wanted: a short cinematic in the game's own engine, 6 to 12 s, each time a disciple or a junior disciple joins. It plays at the sect after the news of a won battle, not in the battle: until the day is won nobody has joined. For all of them:

- Her own figure, the sect's own grounds, existing gaits, poses and voices, with the camera moved by script. No video files, no new models and no work on rigs or hands.
- It shows her arriving, then her name, her title and what she is now: "has joined the sect", or "learns from <mentor>" for a junior. The name stays long enough to be read.
- One press skips it, by keyboard, mouse or gamepad, and skipping changes nothing in the campaign. It works with the sound off.
- Once for each person in a campaign, kept by `run.first_time`. People who had joined before this existed do not get one when an old save is loaded.
- Several who join in one battle follow one another, and the scenes that come after the news (`after_<land>`, a chapter's end, heaven's answer) are still told afterwards. `_tell_news` in sect_screen.gd tells only the first that applies, so it has to become a queue.
- Nobody is named in code: who they are comes from disciples.json and juniors.json, so the full game's ten fit too.

**RC1. The cinematic itself, with one junior.** A new small script under `scripts/presentation/sect/` (sect_screen.gd is near 600 lines) that moves the camera, lets her walk in, shows the title and hands back control; and the queue after the news. First used for Mo Xiaoyu: she comes up the road to the gate, where her mentor meets her, and then says the first lines of `xiaoyu_meet`, which is then counted as told. Accept: a win at Willow Ford that frees her shows it once, a second visit or a reload does not, and skipping at any moment leaves the sect usable. `check_recruit_queue` (new), `capture_joining.gd` (new).

**RC2. Every junior.** The same for Ye Zhen and Cao Ping, who were freed, and Wei Sang, who asked to come after a fair duel: her arrival is her own choice, and she bows to her mentor first. The mentor shown is whoever found her, and one who waits at home for want of room is said to do so. Needs RC1. Accept: all four, each with two different mentors, and two juniors in one queue.

**RC3. The disciples.** Hong Yanmei, who yielded, and Jiang Yulan get a grander one than the juniors: her weapon drawn or her robe and element shown, her name large. Su Qinglan has two moments: carried home as a guest (short, and not called joining), and the real one when the lodge has healed her. The talks there are now follow directly. Write `yulan_joined` so that it agrees with `after_snow_crane`, which is told next. Needs RC1. Accept: each of the three, and Su's two, once each and in the right order with the talks.

**RC4. Seeing it again, and the rest.** The annals let the master watch any cinematic already seen. Check at 1920x1080 that the gate, the trees and the buildings never hide her at any stage of the sect's growth, and that a new campaign, an old save and the six stand-ins of `checks_ten.gd` all hold. Describe the whole in GAME_DESIGN.md. Needs RC2 and RC3.

## 7. A face of her own for every junior

All juniors have the same face today. `named_portrait.gd` gives everyone whose look is the `attendant` model one head size, one skin, one shape and slant of eye, one brow and one mouth; only the colour of the eyes, the hair and the robe differ. Two juniors side by side look like one woman in two robes.

Wanted: a small face generator for the junior disciples. Their robes stay basic and may stay alike. The differences are subtle, a matter of proportion: they all belong to the same style, and none becomes a caricature or outshines the disciples.

- **What varies.** The width and length of the head, the jaw and chin, the fullness of the cheeks, the size, spacing, slant and openness of the eyes, the height, angle and thickness of the brows, the nose, the width and fullness of the mouth, and a shade of skin. Now and then one small mark: a mole, a few freckles. Each has a narrow range, in data and not in code.
- **Hers for good.** The face is worked out from her id, so it is the same in battle, at the sect, on the pages and after loading. It never uses `sim.rng` or changes a battle, and nothing new is saved. An optional `face` in her `look` in juniors.json overrides any part of it by hand, where the generated one doesn't suit her.
- **Different from each other.** A plain hash can give two people nearly the same face, so the data check compares every pair of juniors and refuses two that are too close.
- **Nobody else changes.** Lian's approved face, the other disciples, the officers and the master stay exactly as they are. Everything fixed to the face (eyes, brows, mouth, earrings, hair) must follow the head's new shape without gaps or floating.

**JF1. The generator, on the features.** A new small script beside named_portrait.gd that turns an id into a face, and its use for the eyes, brows, mouth, skin and head size of the juniors, which today are fixed numbers there. Accept: the four juniors differ, the same id always gives the same face, and everybody else's figure has the same triangles and colours as before. `check_junior_faces` (new), `capture_faces.gd` (new): all juniors side by side up close, in the same robe and the same hair.

**JF2. The shape of the head.** Jaw, chin, cheeks and nose. `lian_portrait.gd` shapes one head for everybody (`_section`, `_relief`, and `_face_at`, by which the features are laid on it), so it must take a shape, with today's as the default. Needs JF1. Accept: in profile and from the front, no gap between the head and the hair, eyes or ears at either end of any range; Lian's head is the same vertex for vertex.

**JF3. Standing next to each other.** Look at pairs as the player sees them: two juniors beside one mentor at the sect, in a talk, on the juniors' page and in the battle's camera. Widen or narrow the ranges until the two can be told apart in a talk even in one robe, and set by hand whoever needs it. Try 24 made-up ids as well, so that juniors added later need no work. Describe it in GAME_DESIGN.md. Needs JF2. Accept: captures of every pair, and no measurable change in the cost of a frame with six along.

Not in this set: those who work at the sect (`attendants.json`) share the same face and could use the generator later; the soldiers, seen only in a crowd, don't need it.
