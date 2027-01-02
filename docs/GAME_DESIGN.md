# Immortal Petals: game design

## Pitch

You are the master of a sect everyone calls finished. Guide its disciples, all grown women with their own reasons for staying, from the first realm of cultivation towards immortality.

The core fantasy: watch an insignificant sect become a powerful cultivation sisterhood, one disciple and one battlefield at a time.

## Pillars

- **One disciple, in your hands.** Each has her own weapon, element, technique and secret art, and she leads from the front.
- **Battles are about places and commanders.** Strongholds fall when their defenders are spent and their captain is beaten. The commander stays behind a barrier until they do.
- **Growth you can see.** A breakthrough changes her clothes, her light and what she can do. Captured land fills the courtyard with trees, lanterns and banners.
- **Her own path.** No shared skill tree: each disciple chooses one of two daos, once.

## Core loop

1. Sanctuary: talk, build, brew, temper, break through.
2. Map table: choose a land and who leads. The others fight beside her.
3. Battle: take strongholds, beat the officers, find the optional treasure, meet whoever is there.
4. Home with stones, herbs, iron, qi, a treasure and perhaps a new sister.

Losing costs nothing but the spoils. A land already held can be fought again for half.

## Progression

| Step | Opens |
| --- | --- |
| Willow Ford | Hong Yanmei yields and joins; the road to the vale; the first five layers of Qi Condensation |
| Mist Bamboo Vale | Su Qinglan is rescued; she joins once there is a lodge and herbs to heal her |
| Two lands, alchemy pavilion, one pill, 360 qi | Foundation Establishment: the dao, the secret art, a crown and shawl |
| Crimson Gate Pass | Needs a Foundation leader; the first chapter's ending |
| Six lands, two pills, 1200 qi | Core Formation: a halo and doubled strength; Snow Crane needs it |
| Eleven lands, three pills, 2300 qi | Nascent Soul, for the last chapter |

| Disciple | Weapon, element | Style |
| --- | --- | --- |
| Lian Ruoxue | Straight sword, frost | Quick; chills a crowd, then breaks it |
| Hong Yanmei | Glaive, fire | Wide and heavy; leaves them burning |
| Su Qinglan | Fans, wind | From a distance; draws them together, heals as she strikes |

## Growth across the campaign

Built so far: the ranks of training, bought at the striking post in the yard, and the bout that follows, with everyone who is free gathered round (the rank is saved when it is paid for, so the bout can be skipped). The soldiers and the outer disciples show their training. All four forms can be learned. Weapons take nine temperings in three grades. Qi Condensation has nine layers and every later realm four stages, and their pace is set as far as Nascent Soul. The first three chapters are settled for it. Still planned: the last realm's own pace (C4), cues for the steps (C5), and the levels of Chapter Four.

Growth was made for three lands and now has to last fifteen. The original stage system fills too quickly in the opening lands; the original balance reached Core Formation early and left most progress between Core Formation and Nascent Soul. Soldier training and longer tempering now extend sect growth, so personal cultivation needs a comparable arc rather than a larger grind.

The rule for all growth systems: **every land held opens one more step of something, and its spoils pay for only some of what is open.** What the sect holds sets the limit, so replaying an early land never runs ahead of the campaign. All numbers below are starting values, to be settled with `battle_spread.gd`.

### Trading pointers trains the troops

Two disciples trade pointers in the training yard while the outer disciples watch and learn. It opens when Hong joins, since it takes two.

- The player picks the pair and pays in stones. Each bout raises the troops' **training** by one rank, at most one rank for each land held and twelve in all. There is no waiting time; a save with many lands may buy several in a row.
- Each rank gives every soldier of ours 12% more damage and 8% more health, counted from the base. At rank 12 that is 12 damage and 55 health, so a foot soldier takes them 8 to 12 blows in every land after the first two. The numbers on the field do not grow: 44 friends at most, as now.
- Ranks cost 20, 25, 30, 35, 45, 50, 55, 60, 65, 70, 75 and 80 stones.
- At ranks 3, 6, 9 and 12 one of the two who trade pointers also teaches her **form**, which the soldiers keep for good. The player chooses whose. This is why the pair matters. If the two have none left to teach, the rank is gained all the same and the form can be learned later for nothing; so can the forms of a save that had trained before there were any.
- The bout gives the two disciples nothing themselves. If ascension leaves only one disciple, an attendant takes the other side.

| Teacher | Form | What the soldiers do |
| --- | --- | --- |
| Lian | Still Water | One in four carries a shield and takes half the harm from in front |
| Hong | Ember Charge | The first blow after a run strikes twice as hard and throws its target back |
| Su | Rising Wind | One in five carries a bow instead of a sword |
| Yulan | Following Thunder | They go first for anyone chilled, burning or windblown, and blows on them do half as much again |

The numbers are in `balance.json` `training.forms`. A run counts from 3.5 metres, and a charge is made once at each enemy. Helpers from the halls know no forms. Our archers are as healthy as the rest and never carry a shield too; an arrow does twice a soldier's blow, whatever the land's level, since they shoot a third as often. Their arrows are pale blue, pass over villagers and friends, and never reach a camp that sleeps. Measured at rank 3 in Crimson Gate, Lian with seed 1 and Hong with seed 2: all six battles won, without a form in 158 s and 143 s, with Still Water in 153 s and 144 s, with Ember Charge in 141 s and 148 s. Her health at the end varied too much between so few battles to tell the forms apart. At rank 6 the same land was won with and without Rising Wind by Su (seed 1, 133 s and 129 s) and Lian (seed 2, 141 s and 136 s), and Lotus Marsh at rank 9 with it by Lian (seed 1, 237 s).

Following Thunder counts a mark from the moment the blow or the drawing of the bow begins, uses no mark up and sets off no reaction. The bonus alone was felt in 0 to 4% of their blows, because marks last two or three seconds and the soldiers were busy elsewhere; so a marked enemy is sought as if at a third of the distance. At rank 9, seed 1, six battles (Drowned Library with Lian and Yulan, Crimson Gate with Lian and Su, Nine Bend with Hong, Moonlit Tombs with Lian) were all won, with the bonus on 2 to 9% of their blows. It is still the weakest of the four; settle it with the lands of Chapter Two.

Training shows in four looks, a new one at ranks 3, 6 and 9 (`company_look.gd`): washed-out tunics, then blue coats with shoulder guards, then a steel breastplate, then white and gold armour with a crest. All are blue, and `check_looks` keeps each apart from every land's cloth. The outer disciples change their sashes at the same ranks, when the bell ends the bout. The map table says how many soldiers set out and their rank. Soldiers remain support. They hold a line and finish the wounded; they never take a stronghold without her.

### Longer tempering

Nine temperings in three grades instead of three in one. The first three keep their price and their 12%, so no old save loses anything.

| Grade | Steps | Lands held | Iron | Stones | Each adds |
| --- | --- | --- | --- | --- | --- |
| Mortal steel | 1, 2, 3 | none | 3, 5, 8 | 20, 35, 50 | 12% |
| Spirit steel | 4, 5, 6 | 4, 5, 7 | 6, 7, 8 | 60, 70, 80 | 5% |
| Immortal steel | 7, 8, 9 | 9, 11, 13 | 10, 11, 12 | 100, 115, 130 | 5% |

A finished weapon strikes at 1.66 of its base, where it is 1.36 now. The choice of an edge stays at the third tempering. Each grade changes the look of the weapon (`weapon_grades.gd`): spirit steel has a line of her own light laid into the blade and a collar below it, immortal steel gold edges, a second collar and a jewel between small wings. It shows at the forge, in the sect and in battle.

### Stages within a realm

**Before this revision:** every realm had early, middle and late stages, at one third and two thirds of the next realm's qi cost; Nascent Soul has marks of its own. Each of the first two stage advances gives a fifth of the difference in health and power to the next realm. This is derived from qi and shown in the meditation hall and on battle results. Current breakthrough costs are 100, 320 and 2500 qi, with minimums of one, three and eight lands held. A first Willow Ford win can grant over 100 qi from ordinary kills and officers alone; even before the meditation bonus that can fill all Qi Refining stages immediately. The realm gate still prevents reaching Nascent Soul on the second land, but the early cultivation journey is too compressed.

The steps are data (`marks`, `gain` and `steps` of each realm in `balance.json`, rules in `cultivation.gd`). The roster keeps the highest step she has stood on in her realm (`stage`), so a change of the marks never takes one back; a breakthrough begins anew. Saves from before the layers keep at least the strength they had.

**As built (C1 to C3; Nascent Soul's own caps wait for the finale, C4):** keep four major realms, with substantially more minor stages and meaningful pacing across all fifteen lands. A disciple's own progress, not just the sect's wallet, matters. The lifespan column is flavour from the cultivation setting; this campaign does not simulate centuries or ageing.

| Realm | Stages | Cultivation fantasy / gameplay identity | Approximate lifespan (lore) |
| --- | --- | --- | --- |
| Qi Condensation (Qi Refining) | Layers 1-9 | Sense, absorb and circulate qi in the dantian; build a mortal body into a cultivator's. Small improvements and visible gathering qi, ordinary weapon and technique. | Slightly above mortal |
| Foundation Establishment | Early, Middle, Late, Perfection | Stabilise the condensed qi into a foundation; existing dao choice, secret art and enhanced movement become the foundation of her style. Sword flight is setting inspiration, not free flight through maps. | ~200 years |
| Core Formation (Golden Core) | Early, Middle, Late, Perfection | Form and refine a spiritual core; halo, stronger signature techniques and improved combat efficiency. The existing dao expresses her unique path, not a new generic skill tree. | ~500 years |
| Nascent Soul | Early, Middle, Late, Perfection | Birth an origin soul; refined aura and powerful secret arts, culminating in Heaven's Step. Soul survival is lore inspiration; any later recovery ability must respect existing defeat and Rise rules. | ~1,000 years |

That is 21 named progression positions, including the starting layer and all three major breakthroughs. Minor progress should happen naturally as qi is earned, with a clear next threshold, actual stat change and a small visual/notification cue. Every major breakthrough still happens deliberately at the meditation hall, uses pills and keeps the existing one-time choice of dao. No new currency, wait timer or repetitive meditation minigame.

#### Target campaign pace

| First clears held | Intended leading disciple progress |
| --- | --- |
| 0 | Qi Condensation, Layer 1 |
| 1 (Willow Ford) | Around Layers 4-5, with room to grow in the Vale |
| 2 (Mist Bamboo Vale) | Layer 9; Foundation available before Crimson Gate |
| 3-4 | Foundation Early/Middle; Core not yet available |
| 5-6 | Foundation Late/Perfection; Core available after both chapter-two branches, before Snow Crane |
| 7-9 | Core Early/Middle |
| 10-11 | Core Late/Perfection; Nascent Soul available after Foot of the Mountain |
| 12-13 | Nascent Soul Early/Middle |
| 14 | Nascent Soul Late |
| 15 (White Jade Registry) | Nascent Soul Perfection achievable; Heaven's Step remains the culmination |

The leading disciple gets there first; sisters gain their existing smaller share and catch up naturally. Keep the eligible leader requirements for Crimson Gate (Foundation) and Snow Crane (Core), and account for the order of either parallel branch. Yulan remains a later recruit with catch-up progress but does not immediately skip several realms. Failing to max every sister is not a reason to block the ending. Heaven's Step must remain accessible under its existing highest-realm/land rules while the campaign is incomplete; after all fifteen lands, reward the last stage at the finale without creating a mandatory replay grind or adding a new ascension prerequisite.

- Preserve the four realm IDs and existing base realm multipliers. Store per-realm ordered threshold/label data rather than one hard-coded three-stage formula. A first pass can interpolate the existing 40% of the next realm's strength across eight small Qi layers (5 percentage points of that gap per layer); Foundation/Core can use 20% of the gap per advance, up to 60% at Perfection, so a breakthrough is always the larger step. Nascent can start at 4% per advance, including its final stage. Treat these as initial balance targets, not final performance measurements.
- Make each stage require qi and a sensible campaign milestone, not simply enemy count. On first win of the Ford cap Qi at Layer 5 and unlock the remaining layers in the Vale; later chapter stage ceilings follow the table. Excess earned qi stays in the character's pool, but does not bypass the next section's stage/realm limit. Replays and defeat can help catch up to the current ceiling, never run ahead of it. Display which land unlocks the next cap; a full bar must not look like a broken button.
- Settled: 360 qi for Foundation (after two lands), 1200 for Core (after six), 2300 for Nascent Soul (after eleven). The lands each step waits for are `lands` beside its `marks`. The fixed qi rose to 125 at the Ford, 200 in the Vale, 150 at the Gate and 200 to 210 in Chapter Two before Snow Crane. `check_realm_pace` plays three orders of the roads, with many and with few felled, with and without the better hall: the leader always founds with two lands, forms her core with six and her soul with eleven, and no road is ever shut to everyone. Hong and Su form their cores with six to nine lands; felling few and without the better hall, their souls do not wake on first wins. Yulan comes with 1300 qi: she founds at once and forms her core one land later. `check_qi_pace_first_chapter` holds the ceiling of Layer 5 through twenty wins or defeats at the Ford, and shows that somebody can found before the Gate even if Hong led in the Vale and few were felled.
- The reasoning behind the prices: Existing pill costs 1/2/3 are the starting point; adjust the fixed first-win reward/brew supply before adding requirements. Measure normal, low-kill and high-kill first victories, with and without meditation upgrade, so even a low-kill objective-focused route earns enough qi and pills for each mandatory realm gate through ordinary first clears. Adjust fixed rewards versus combat qi if necessary, rather than forcing players to farm hundreds of already defeated enemies. Avoid scaling total power with kill inflation.
- Existing saves must retain earned qi, major realm, dao, treasures, chapter access and existing effective strength (grandfather already-achieved stages for the current realm if the caps would otherwise demote them; do not grant permanent exemption from future stage gates). Version any new persisted stage floor and test it. Short campaigns or future incomplete builds must not show unreachable bars or soft-lock the trial. Keep the player-facing advancement and results UI accurate when several minor stages arrive together.

Every future growth/battle balance task must use this pace, not the old goal of Nascent Soul around the ninth land. Implement C1-C3 before the wider G10-G12 chapter tuning; C4 settles the final rewards after the Registry is authored and C5 adds restrained stage cues. See BACKLOG.md. For the first release, the numbers, labels, unlocks and stage cues are more important than expensive realm-specific animation, free flight or a new combat system.

### What it does to the balance

- **Stores.** Summed over the thirteen lands that exist, first wins only and without what is found on the roads, this pays for every hall and every work, all twelve ranks, nine temperings for the leader, six for Hong and Su and two for Yulan. Iron is what runs short until the end. The rest is what going back to held lands is for. `check_growth_pace` plays this through: on first wins alone all of it is bought by the thirteenth land, and after every land before that something open is still too dear.
- **Strength.** At the end a leader is about a third stronger than today, and the lands from Chapter Three on are already on the easy side. The land levels of Chapters Two to Four therefore rise with it, chapter by chapter. Chapter One stays as it is.
- **How it is measured.** `battle_spread.gd` sets out with the sect the lands before would have made (`tools/growth.gd`: each won once, the treasures found, the spoils spent). `--plain` is a sect that never trained its soldiers, missed every treasure and carries the weapons of the chapter before. The land's level moves the result little, because she mends at every camp she takes; what decides how she ends is the commander.
- **Chapters One and Two, settled.** One bot battle for each seed, three leaders. Chapter One did not need touching: the Ford left Lian 29 to 90% of her health, the Vale 51 to 78%, the Gate 11 to 100%, Lian having it hardest. Nor did Lantern Market (8 of 8 won, 33 to 76%) or Snow Crane (14 of 14, 27 to 90%; plain 7 to 45%), since both are now led a realm lower than before. Nine Bend went to level 3.4 with more health for Lu the Ferret, and Salt Pan Flats to 3.5 with a stronger Chief Batu and captains. Nine Bend: 8 of 8 won, 54 to 100%, four of them above three quarters; a plain Su won 5 of 7, the two lost being caught by Lu in the first forty seconds, which harder blows from her had made worse than even. The Flats: 6 of 6, 25 to 100%; plain 8 of 8, 18 to 81%. Hong stays the sturdiest. At Nine Bend none of the first three forms stood out: two leaders, one seed each, 38 to 87%.
- **Chapter Three, settled.** One bot battle for each seed, four leaders, all won. Drowned Library: 7 battles, 56 to 100% of her health left; plain 4, 41 to 95%. Ember Quarry: 7, 12 to 91%; plain 5, 38 to 75%. Lotus Marsh: 8, 56 to 100%; plain 5, 17 to 98%. Foot of the Mountain: 7, 12 to 93%, with 0 to 27 of the 40 who may pass getting by; plain 6, 52 to 95%. The Marsh and the Foot stay on the easy side, more than half of the Foot's battles ending above three quarters. Lian was tried with each of the first three forms, one seed each, at the Quarry (37 to 89%) and the Foot (70 to 100%): all won. The best-trained soldiers with all four forms lose the Foot without her in about two minutes (`check_hold_needs_her`).
- **No trap.** Each land must still be winnable by a sect that spent nothing on training, with the temperings of the chapter before.

## The grounds

Six works are bought with spirit stones at the plans by the gate (`works` in `data/balance.json`). They change nothing but the look of the sect, and each is shown the moment it is done. The pond's bridge can be crossed, and the master can sit at the tea table in its pavilion.

| After | Works |
| --- | --- |
| First land | Paved avenue, zen garden, lantern strings |
| Second land | Lotus pond, disciples' quarters |
| Third land | Scripture pagoda |

## Those who live here

Every hall raised and every work done on the grounds brings someone to look after it (`data/attendants.json`; the quarters bring five, and the second level of the meditation hall a reader). They change nothing in play: nobody is stronger for them.

Each has a task with its own tool and motion, and one or more posts to do it at (`POSTS` in `scripts/presentation/sect/folk.gd`). Between stints of work they do what the disciples do: spar in pairs, train alone, sit, walk about, talk, and go down to the tea house for a cup. At the quarters' work the four outer disciples drill in time with Qin Ruo. All of them can be spoken to (`talk_<id>_<lands held>` in `data/scenes.json`). To add someone: an entry in the data, a line to say, and a post.

## The tea house

It stands outside the wall, on the road below the gate, and is open from the start: the master walks out through the gate to it. Strangers may stop there without entering the sect, which is why it is the place for rumours. More will be added here later.

- **Mei Yun** keeps the counter (`data/teahouse.json`). Her rumours (`talk_mei_<lands held>` in `data/scenes.json`) change as land is taken.
- **Big or Small** is three dice under a cup. Small (4 to 10) and Big (11 to 17) pay 1 to 1; three of a kind beats both and pays 30 to 1 to those who called it. The house keeps about 3 stones in 100 on Small and Big, and 14 on a triple. Stakes and odds are `dice` in `data/balance.json`. Nobody plays on credit, and every roll is saved as the cup goes down, so loading again changes nothing.
- The chairs can be sat on.

## Decided

- Nobody fights in the sect, so its buildings (`sect_halls.gd`, `sect_works.gd`) carry detail the battlefields go without.
- The master is never named or described beyond the hat, so the player can be anyone.
- A camp's whole garrison stands in it from the start and nobody is ever added, so no enemy appears out of nowhere. The camp breaks when three quarters of it has fallen.
- Broken Mill (the first land) and War Drum Court (the last) are rings: the garrison waits round an open court, then over a hundred close on her from every side. The crowd keeps an open circle about her and the camera draws back, so she is never lost in it. `tools/capture_ring.gd` fails if fewer than a hundred are in the picture or the ring has more than one gap.
- Nothing hides her: what stands between her and the camera sinks, to a low stump if it still stops her feet and out of sight if not (`clear_view.gd`). A building is judged by its footprint, never its centre. Soldiers by the lens are left undrawn, but never one in reach of her or striking at her. `tools/capture_clear_view.gd` shows it in each land.
- Every hit of an officer's move is marked on the ground where it will land, the later ones fainter, each until it lands (`warnings.gd`). A blow from outside the picture shows as a red mark at the edge of the screen, four at most (`threats.gd`).
- An attack at the end of a dodge is a move of its own (`dash`), stronger after a dodge through a blow. It never shortens the pause between two dodges. A heavy attack beside an officer whose guard is broken is her finishing blow (`finish`): once a break, it ends the stun, and it replaced a flat damage bonus nobody could see (`openings.gd`).
- Her swing turns arrows that come from in front: knocked away, or sent back to the archer if the swing had only just begun. Techniques clear them from their whole shape. Officers' volleys are not turned, only dodged. Three archers may shoot at her at once, one more than before she could answer them.
- One button calls the nearest rested sister: she runs in and casts her own technique where the leader faces, at most of the leader's strength, and rests 24 seconds. Held, it changes places: the sister leads with the same share of health and the same spirit, so it is never a second health bar, and a land that needs a higher realm is never led by a lower one. The one who set out is still named in the result (`calls.gd`).
- Two elements on one body use up the first and break out around it: steam, wildfire or shattered ice. Three at most at a time, and none sets off another (`reactions.gd`).
- Shield-bearers (the vale) ward off light blows from the front; a heavy blow, a technique, a dash, or any blow from behind opens them. A camp never has more shields than it can break without opening one. Drummers (the gate) drive those in their ring: shorter rests, and two more may strike at her. Felling one makes the ring falter. Both replace foot soldiers, so no camp grew (`ranks.gd`).
- She may bow to any captain still fresh, never to a commander: the soldiers of both sides step back into a ring, nobody else strikes, no sister can be called, nothing heals her and the captain fights harder. Won, the camp lays down its arms, and those who surrender earn no qi. Blows meant for the captain never harm the watchers. Only striking at the watchers or walking out of the ring breaks the duel, and then they rush her and that captain bows no more (`challenge.gd`, `bow` in `officers.json`).
- A commander changes once, at a share of health marked on the bar: a shout that throws everyone back and cannot be interrupted, then quicker blows in chains with a long breath after each, and a weaker guard. Captains have no second half. Commanders pick moves by distance and never one three times running (`second.gd`, `second` in `officers.json`).
- In the second half Elder Mo goes back to his own place to ring the Great Bell: three rings run over the whole ground, each with two gaps. Each strikes once as it passes, can be dodged through for spirit, and spares his own side. Breaking his guard stops the ringing (`waves.gd`).
- In the second half the Sovereign borrows whichever of fire and frost has been used against him least, and leaves it on the ground where his blows land: six patches at most. Fire burns, frost holds her feet, and another element clears a patch with a reaction. They also burn out by themselves, so no sister is ever needed to win (`patches.gd`).
- Every stronghold does one thing for the enemy until it falls, said on the map table and under its name in battle: some of its men set out to meet her, archers reach further, soldiers see her sooner, captains' guards hold longer, or soldiers strike sooner. Optional camps hold captives, who join the sect when it falls (`holds` in `territories.json`, `holdings.gd`).
- Oil jars and braziers stand in the camps and can each be used once, by a blow from either side. The fire spares nobody, but never takes an officer's last health. A soldier thrown hard against a rock or a building, or into the river, is down for good (`props` in `territories.json`, `props.gd`).
- Forty defeated in a row by her own hand bloom: petals circle her and the next technique is free and wider. Those felled by plain light blows count half, a heavy blow scatters it, a dodge through a blow keeps the streak alive, and only one is ever held (`bloom.gd`). The petals show the streak; its number no longer grows.
- A held land pays half its spoils, and up to three vows taken on the map table raise that, past the whole with two hard ones or three. A first battle never offers them, and the best set kept in each land is remembered (`vows` in `balance.json`, `returns.gd`).
- Once a land has nothing left to find, its optional camp holds something else on each return: stores, prisoners who join, or a captain from another held land made a match for this one. It is chosen when the last expedition comes home, so the map table always tells the truth, and never twice running.
- Heaven's Step opens on the map table once every land is held, to a disciple at the highest realm. It is a `trials` entry, not a land: it is never held, pays nothing and costs nothing to lose. Storms, the shades of Peng, Elder Mo and the Sovereign, and the storm's heart come in the order the data gives (`tribulation.gd`). A bolt dodged through pays spirit, every pattern leaves a way through, the heart can lose only a third each time it comes down, and each sister answers one call.
- One who stands through the tribulation is asked whether she goes on. If she goes she leaves the roster for good, a light stays over the court and her gift works for all who remain (`gift` in `disciples.json`, `ascension.gd`). If she stays nothing is lost and she may climb again. Nobody may go unless someone remains whom every land would admit.
- After a defeat the page names what cost her most health and what answers it, and offers to set out again with the same land, leader and vows. Every blow names its source to `hurt_hero` (`wounds.gd`), and every officer and kind of soldier must have its two lines in `text_battle.json`.
- A land may shut its ground: with `roads` or `clearings` only those, the start and the rounds of its camps are open, and cliff, thicket or water bars the rest (`ground.gd`). Roads are at least 12 m wide, since the camera stands 8 m and more behind her. Arrows cross water only. A land that has neither is open everywhere. A place no road reaches is refused with the data.
- Where ground is shut, everyone walks round it: one flood of 2 m squares runs out from her and is renewed as she moves, and each place keeps one of its own (`ways.gd`). Nobody sees, chases or strikes through a cliff, and an archer may shoot across water. A sister left more than 28 m of road behind runs at twice the pace. When ground opens, `ways.changed` is told.
- Between the roads of a shut land the ground steps up at once, by broken rock or thick bushes, and trees stand back from it (`lie.gd`, `wilds.gd`). No slope is higher than 3 m within 10 m of a road, so nothing ever comes between her and the eye. Water where a road crosses it is a pale ford; elsewhere it is deep and bars the way.
- An outpost (`outposts` in a land, `posts.gd`) is a small camp without a captain that nobody has to take. Each gives one thing when it falls: it opens a gate, friends join, or she is healed. It never holds up the commander's barrier. A gate bars a road from edge to edge until the place named falls, and never shuts again. With the data it is checked that every place can be reached whatever falls first, and that no gate can be walked round. The marker leads to whoever holds the gate when nothing else can be reached.
- Bands of 6 to 24 stand on the roads of a shut land, with carts and shrines where nobody is (`bands`, `sights`). A band is never a goal and gives nothing. Camps and bands wake by the length of the road to her, not through a cliff, and once she has left them behind they go home and back to sleep (`camps.gd`), so what is awake stays near her.
- She runs in curves: a new direction is swept into, a full about-turn plants a foot, blows leave her some way of her own, and a dodge can be bent while it lasts (`footwork.gd`). Aim holds until the last hit of a blow has fallen. Running sideways brings the camera gently round, unless the player has just turned it or is locked on.
- With nobody near for a second and a half she runs light-footed, half as fast again, until she strikes, dodges, is hurt or is seen (`light_foot.gd`). Friends keep pace with her.
- In a land of roads the first fall does not lose the battle once a stronghold is held: she is carried to the last one taken and rises with half her health and no spirit, and whoever beat her goes back to their place as hurt as they were. The second fall loses (`rise.gd`). In a land without roads the first fall loses, as before.
- The corner map shows 50 m about her, with an arrow at its edge for the road to the next goal. Holding M, or Back on a pad, opens the whole land on paper while the battle goes on, and the map table shows the same sheet before setting out (`field_map.gd`, `land_sheet.gd`). Every kind of place has its own shape, what is held a tick, and a shut gate a cross, so nothing is told by colour alone. Bands are never on the map as a goal.
- While nothing but a shut gate can be reached, whoever holds it stands first in the list of goals, and near a shut gate it is said whose fall opens it (`hud.gd`).
- Every road that ends at no place has a find at its end (`finds.gd`): offerings, herbs, a spring or someone in hiding. Every map has a question mark there from the start, so a side road is known to be worth the walk; it is marked for what it is once seen and taken by walking up to it. What is found comes home only from a won battle, half of it from a land already held, and is never worth more than a quarter of the land's own spoils. `Catalog.problems()` refuses a blind road with nothing at it.
- Willow Ford is a wide land of eight places on both banks of a river with two fords and a bridge. Its first outpost stands on the only road ahead with the gate right behind it, so nobody misses what an outpost is for; after that every place has two ways in. No point of a road is more than 30 m from something to see (`check_roads_are_lived_in`). A land pays about the qi it paid before: `qi.per_ko` fell with the larger garrisons.
- Mist Bamboo Vale is thicket with roads cut through it, 180 by 240 m. The road forks at once: west over the Herb Terrace, east round to the Lower Belfry, with a road between the two, and from there two more to the Great Bell. The Sealed Archive lies on a road that goes on, so going for Su is never a walk back. Six outposts, eight bands and three side roads lie between; the Sluice House opens a short way north through the middle, and nothing needed ever stands behind a gate (`check_vale_needs_no_outpost`). Each camp shows what it is: drying racks, bells, bookshelves (`sights`). With 733 soldiers the bot won 5 of 5 over three leaders in 131 to 156 s, where the old open field took 66 to 91; at most 153 are awake at once. That is short of the three to four minutes meant, but a person is slower than the bot. The fixed qi fell from 75 to 45, since some 230 more fall.
- Crimson Gate Pass is a fortress in layers, 168 by 240 m, cut between rock: an outer road to either Watch, a road from each to War Drum Court in the middle, and the Golden Throne behind it. The Watches may be taken in either order. Seven outposts stand between: the Winch House opens a straight road from the first fork to the court, and the Old Barracks and the Assay Office each open a way round to the throne. None is needed (`check_gate_needs_no_outpost`), and four side roads have something at their end. Curtain walls (`walls`) cross the rock between the roads and end in a tower at each; they only ever stand on shut ground, so the rock is what stops her and the walls need no collision of their own. With 909 enemies the bot won 9 of 9, three seeds each: Lian 153 to 174 s with 27 to 44% of her health left, Hong 139 to 153 s with 78 to 91%, Su 130 to 137 s with 60 to 74%. That is harder than the Vale and about twice as long as the old open field, but short of the four to five and a half minutes meant; it was not padded out. At most 214 are awake at once, where the old field had 254. A held frame takes 6.9, 5.4 and 6.6 ms (start, 6 s, 20 s) against 5.8, 4.2 and 3.7 on the old field with 250 fewer soldiers; the walls are 0.1 to 0.3 of that. The fixed qi fell from 165 to 120.
- The campaign is told in four chapters (`chapters` in `territories.json`, rules in `chapters.gd`). One is over when all its lands are held, and its ending is told once. A chapter without lands reads "to come". The court stops growing at three lands; each later chapter leaves one keepsake in it: the bell, the stone of names, the lions at the gate. Heaven's Step opens when every land there is has been won, because it is the last page.
- The map table has a page for each chapter, turned with its two buttons, the shoulder buttons or Page Up and Page Down. It opens on the newest road still to be won. Roads are drawn from a land's `needs`: from the last land before it on the same page, or from the sect. A chapter not reached is a blank sheet with its name.
- A land's look is data: `look` holds the cloth and trim of its people, its roofs and the storeys of its keep; `theme` names a palette in `scenery.gd`, with its plants and landmarks. Night and salt are ready beside the first three. A theme may name its own plants for the edges (`edges`). `check_looks` builds every land and theme, so a new one cannot fail only when somebody sets out.
- Nascent Soul is a fourth realm, for eleven lands held: 2300 qi and three pills, lotus petals behind the halo and three lights round her. A realm that asks for more lands than the campaign has is not spoken of (`Catalog.highest_realm()`), and Heaven's Step asks for the highest that can be reached. `check_realm_pace` plays the sums through fifteen lands: whoever leads gets there at the eleventh.
- Lantern Market (`shut`: "street", `dark`) is a town at night: shops and houses are its walls (`town.gd`), and every street belongs to the nearest place. Until that place is ours its lamps and windows are out, soldiers there are shapes in the dark, and the corner map does not tell of them (`lamps.gd`). Darkness is only the picture: nobody fights differently in it, warnings show as ever, and her own side is always lit.
- Madam Jin's beads come back to her hand (`returns` on a thrown hit) and strike again on the way. Collector Tuo's blows walk forward; Lampwright Ye's two rings of lights fill each other's gaps. Beaten, Madam Jin settles: a commander who `yields` ends the battle on her knees.
- A chapter ends only when all the `lands` it is meant to have exist and are held. A land's own scene at the sect is `after_<land>` in scenes.json, told once after it is first taken. A camp never pitches a tent in the mouth of a road.
- Enemy soldiers have `grit`: 32 more health in every land (16 for archers) on top of what the land's level gives, because at Willow Ford a quarter to a third of them fell to a single blow. Being the same everywhere, it weighs most at the start. None of Lian's plain blows now fells a fresh foot soldier there; a short string does. In three battles 8 to 11% still fell to one blow, mostly a technique. Battles in Chapter One ran 5 to 30% longer. Our own soldiers did not change, so theirs take them about twice as many blows at Willow Ford as before.
- Soldiers are thrown, not laid down: each body has a direction, height and spin of its own, may go head over heels, and lands on its back or face with a leg folded and the arms flung (`Trooper.make`; `lean` in `crowd.gd`; the limbs in `soldier.gdshader`). One who lives is laid flat too and gets up after most of a second. It is worked out, not a physics engine's ragdoll: hundreds share one mesh, and a battle must play the same from the same seed.
- What a land asks for is its `job` (`jobs.gd`): strongholds and a barrier when none is named. In a `pursuit` there is no barrier: the commander begins at the first stronghold and runs for the next when hurt by three tenths, left standing half a minute, or when the place falls. A place not yet taken shelters and heals the one who runs; at the last there is nowhere left to go. A broken guard stops a run, so good play can end it early. Nobody escapes the field, so slowness never loses. No gate may bar the way between those places, and the data check refuses one that does.
- Nine Bend Gorge is the pursuit: one road folded nine times, where each outpost at a bend opens a cut through the ridge to the next fold and the optional Hidden Stable opens the last. Red spires stand on the ridges (`crags.gd`, theme `gorge`) and sink when they come between her and the eye. Lu the Ferret cuts and springs back, runs in a red cloak (`cloak` in a look), talks at every run, and yields the page: no name on it, only a seal, a pair of empty scales.
- Each disciple and Mei Yun has a talk for every number of lands held. Where two lands are open at once the talk must be true whichever was taken first, so what a land itself revealed is told in its own `after_` scene.
- An `escort` brings someone across alive (`escort.gd`): they walk a set road while it is clear and she is near, run to keep up, stop short of whoever stands on the road and hide from whoever comes close. Only soldiers can hurt them, never more than two at once. Struck down they are helped up by standing beside them for a second; the third fall loses. The commander has no barrier and stands on the road, and beating him only clears it: the end of the road wins. Bands with `rides` wait far out and set off for the one escorted when that much road has been walked.
- Salt Pan Flats is the escort: three great clearings of white ground with no walls, where the camps lie either side of Ferryman Qiu's road and five companies of riders (`rides`) come from the edges one after another as he gets further. Level 3.5: the bot brings him across in 90 to 170 s. Sergeant Sarnai strikes before and behind at once, Oghul's stones land far out first and walk in, and Chief Batu's sweep reaches everyone he can see. He yields and has the old man given water. Qiu saw Yulan go over the river in chains of her own accord.
- Jiang Yulan is the fourth disciple, thunder and a heavy sabre. Each blow is slow and carries through many bodies (`bodies` in a hit, in place of `blow_bodies`). Thunder leaves no mark of its own: it leaps from whoever is chilled, burning or windblown (`swept`) to the nearest enemy not yet struck, four times, each leap within 6.5 m (`leap` in `reactions`). One dao leaps further and harder; the other leaves the charge itself, for playing her without her sisters. At the gate the bot wins 9 of 10 with either, between Lian and Hong. She cannot be met until Snow Crane Monastery.
- A `ladder` is a climb of duels (`ladder.gd`): one court above another, with monks along the walls who only watch and can't be hurt. Stepping into a court begins its duel; she can't leave or break it. She brings no soldiers, sisters can't be called, and nothing mends her, not even time. Once in each court she has won she may ask for tea: half her health, for one honour. Who never asks is given the land's `gift` at the top. Changing places is allowed between duels, because health carries over as a share.
- Snow Crane Monastery is the ladder: Brother Anshi, Sister Miaoyin, Abbot Kongming, and the Court's Guest in a white mask, who is Jiang Yulan. Level 3.2: the bot wins every time with each leader in about two minutes, asking for tea once or twice and ending between a tenth and three quarters of her health. Few fall here, so its qi is high (420).
- Yulan comes home a beginner: what the Court lent her went back with the mask. `recruit.qi` gives her enough to break through twice at once, so her dao is chosen by the player like the others'. Once she is home, `again` in the land's commander names who waits in her place: Old Fu, the cook.
- `shut: "lake"` is ground with water all round it. Arrows fly over it, nobody walks in it, and a thrown soldier who reaches the edge is gone at a light shove (`shove` in `props`, where walls and rivers need `hard`). She, her sisters and officers are always held at the edge. Nothing solid stands in a corner of a causeway, where someone could be wedged between it and the water.
- Ink (`ink` on a hit, `patches.gd`) holds her feet and lets her gather no spirit while she stands in it. It never hurts. Any element of ours washes it off and is paid 10 spirit.
- Drowned Library opens Chapter Three at level 4.5, after Snow Crane. Binder Tao's thread pulls her in, Reader Ziyu's pages come as a slow wall, Archivist Yao leaves ink. The bot takes it in 145 to 160 s.
- Vents (`vents.gd`, `vents` in a land) breathe on a beat of 5.6 s: quiet, a mark that fills for 1.3 s, then fire that kills soldiers, costs her 13% and an officer 5%. Kills in the fire are hers. Each is fed by one stronghold and goes cold when that falls, hold their breath in a duel, and answer a hammer blow with `vents` at once.
- Ember Quarry is level 4.6, open beside Drowned Library after Snow Crane. Its rivers are molten: water by every rule, with `glow` in its theme. Soldiers there wear grey, so that fire is the only orange thing that matters. The bot takes it in 125 to 150 s.
- Walking straight to a place needs room for a body past every corner (`Ways.passable`). Seeing and shooting do not (`Ways.straight`). Before this, anyone could be pinned for good against a corner they could see past.
- A land whose job is `bells` holds its villages by a bell in place of a captain (`bells.gd`, `holds: "bell"`, `villagers`). The stronghold stands until its bell breaks, however few guards are left. Villagers who fall leave the field for `sim.folk`, where nothing can touch them, and rise at the next toll, every 6.5 s. They give no kill, spirit or streak, and no villager ever dies. Our own side never picks one as a target.
- Lotus Marsh is level 4.8 and opens after Drowned Library. Collector Meng's blows with `tithe` take a share of her spirit and mend him by it. The bot takes it in 165 to 205 s. Should it prove too easy, make Meng stronger before the guards.
- A land whose job is `hold` brings the enemy to her (`hold.gd`). Every company stands in sight from the start and sets out at a horn, its road marked through the breath before. Those who march mind only who bars the way, never more than a few on her at once. `most` over the line loses it. Going to meet a company sends it at once, and one that lingers 75 s does not hold up the next. Between companies she may set down a jar or a brazier, the fallen come back, and our soldiers stay where they stand when the horn blows.
- Officers beaten in a duel are remembered for good (`bowed` in a save, version 5; older saves begin with none). Where a stronghold names an `instead`, such a captain fights beside her there and someone else leads the company. `matched` gives a captain from an easier land the strength of this one.
- Foot of the Mountain closes Chapter Three at level 5.8. One ally for each attendant at the sect stands on the road, can be knocked down and is never lost. Nobody fights in the sect itself. The bot holds it in 165 to 190 s, short of the four minutes meant; with nobody holding the road it is lost at about two minutes. The companies are 115, 125, 145 and 130 strong. With 517 soldiers on the field, 99% of frames took under 15.5 ms on an RTX 4080 Super, so there is little room for more.
- A land whose job is `fronts` is cut in two (`fronts.gd`). The first sister of the realm the land asks for keeps the other side, with half the soldiers, and changing places works from any distance. A side without the leader goes back to its last camp and is pressed by bands from its own next stronghold, larger each time. It never wins by itself, calls below half, steadies at once when she comes, and loses the battle at nothing. A side is won by its strongholds, which opens its gate (`opens` takes a side's id) to the common ground. Pressing stops during a duel. A leader who falls is carried only to a stronghold on her own side. With no sister who may lead there, the gates stand open and it is one ordinary field.
- Moonlit Tombs opens Chapter Four at level 4.0. Every sect sent one person, alone, and every grave is empty. The Keepers wear ochre, because anything blue is lost beside our own soldiers by moonlight. The bot won 24 of 24 over four leaders in 184 to 277 s, ending between an eighth and all of its health; left alone, the other side falls in about a minute and a half.
- A land with `wind` (`gust.gd`) has gusts every fifteen seconds or so. The banners lift for two seconds and point the way, then everybody in the open is carried evenly, arrows too. Pillars stand along every bridge by rule, not by hand. A pillar's lee, a camp's walls or a dodge answers it. Over the edge, one of theirs is gone, and she loses an eighth of her health and climbs out at the nearest ground she holds. Our own are roped together and never fall. The commander's seat has no walls, and his bell calls a gust from him to her.
- Cloud Stair stands at level 4.1. The Collectors were the one disciple each sect sent, told to wait and then given a list. Meng opens the last gate himself. The bot won 16 of 16 over four leaders in 205 to 251 s; Su has it hardest, ending between 6% and 46% of her health.
- A blow fells only the nearest few (`blow_bodies`), or one technique would clear the ring.
- Arrows stray, so archers often miss.
- The controls stay on screen in the first two battles until each has been used.
- At most six soldiers on foot and two archers may strike at the played disciple at once. Without the cap on archers, arrows did most of the harm and no skill answered it.
- Dodging through a blow gives spirit, so the good answer to danger is to stay close.
- A won battle ends in a dance, each disciple's her own (`dances.gd`). Sisters within 25 m, and one who has just yielded, run to the leader's side; the soldiers step back and the instruments clear.
- A battle in progress is not saved; the sect is saved as it sets out.
- Battle numbers are judged by win rate over many seeds (`tools/battle_spread.gd`), never by one run. The bot stands for a middling player: it should win the ford and the vale most of the time, and the vale nearly always after a breakthrough.

## Post-jam stretch goal: three-player drop-in co-op

**Status: planned for after the January 2027 game jam.** Not a requirement for the end-of-month release, the campaign ending, or any current backlog milestone. Finish and polish the solo campaign first. Do not begin networking implementation merely because this section exists.

### Player experience

- One player hosts their own sect's expedition. Up to two invited friends take control of recruited main disciples who would otherwise be AI-controlled. Lian, Hong and Su can lead three companies across the same field, with Jiang Yulan available as a substitute where she is recruited and eligible. Juniors remain AI support under their own mentor; they are not additional playable slots.
- Start with friends joining before deployment; the target is joining or reconnecting to an unoccupied, eligible disciple during compatible battles without restarting. If a guest leaves, the same character and company return to AI control with their health, spirit, cooldowns and objectives intact.
- Each player has their own camera, movement, attacks, techniques and character health/spirit state. Agree on co-op fall/recovery and shared defeat rules before expanding beyond the pilot; do not preserve the solo health-sharing swap mechanic in a way that duplicates or resets health. Human-controlled sisters cannot be summoned or swapped away by another player. Preserve solo sister calls/swaps and special mission rules when offline.
- The host's cultivation, recruits, unlocked lands and rewards define the expedition. On victory the host receives the normal result once, including credits for recruits earned by another company. Guest saves remain untouched in the first release; no character imports, trading, independent progression or reward duplication. Start on suitable ordinary battlefields; keep duels, Heaven's Step and other special jobs solo until explicitly adapted.
- All campaign content remains completable solo. No co-op-only unlock gate or increase to soldier count just because more players join. No public matchmaking, cross-platform accounts, PvP, dedicated servers or anti-cheat service in the initial scope.

### Technical direction

Use a listen server: the host's game runs the authoritative simulation, not a mesh of separate battle simulations. The guests send movement and attack intent for the characters assigned to them; the host resolves AI, hits, camps, casualties, rewards and RNG. Separate control ownership from the current single `sim.hero` and global camera assumptions in the existing rules/presentation split. The independent-company expansion in BACKLOG.md (J1-J12) is a natural foundation, not a reason to add network code now.

- Prototype with Godot's built-in ENet on LAN or direct UDP. Internet direct-connect may need port forwarding and can fail behind NAT.
- For the eventual Steam build, prefer Steam invitations/lobbies plus Steam Networking Sockets/Datagram Relay through a Godot-compatible integration. Verify compatibility with the project's Godot version and export targets when development starts. This avoids operating dedicated game servers and normally avoids asking players to configure routers.
- Web co-op is a separate optional phase: browsers cannot use native ENet UDP sockets. WebRTC can negotiate peer-to-peer data channels through a small signalling service; use STUN and, where needed, a TURN relay. A relay carries gameplay bandwidth, so do not promise universally free direct connections or treat the browser build as a launch requirement.
- Sync the mission setup/version once, and use stable actor IDs, interest-managed compact snapshots of nearby actors and reliable significant events (camp capture, casualties, recruitment, outcome). Interpolate remote motion locally; measure bandwidth and responsiveness before increasing update rates. Do not stream every soldier at 60 Hz or assume that sharing the seed alone makes independent simulations stay synchronized. Add other players' areas to camp activation with a bounded awake-actor budget.
- Friends may deliberately modify their private co-op game; competitive cheat prevention is not a priority. Still enforce session/character ownership, packet size/type limits, safe decoding, version compatibility and once-only authoritative save/reward handling. Private invitation-only sessions, timeouts and a clean return to solo when the host disconnects; host migration can wait.

### Implementation sequence (after the solo release)

1. **Local proof:** two game instances on a small practice field, separate input/cameras and each controls an existing disciple. One host, one guest; both agree on positions, attacks and enemy state.
2. **Shared combat:** authoritative damage, death, objectives and snapshot interpolation on one compact real mission under latency and packet loss; complete/lose together without double rewards.
3. **Three companies:** add a third player/commander slot (three players total), independent squads and named recruit attribution; make joining, leaving and reconnecting hand control back and forth safely. Test existing solo behavior and large battle performance.
4. **Internet invitations:** integrate Steam lobbies/relays, test on separate networks, handle mismatched versions and host shutdown. No dedicated simulation server required.
5. **Web feasibility (optional):** only if players want browser multiplayer, verify signalling/ICE connectivity, actual TURN usage and cost, browser performance and export compatibility.

Before implementation, split these stages into independently playable 20-30 minute Luna milestones with acceptance and focused checks. A successful stretch goal means three invited players can finish an eligible battle over the internet, the host alone receives exactly one result, a departing guest becomes AI without losing a squad, and the offline campaign remains unchanged.

References: [Godot high-level multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html), [Godot WebRTC](https://docs.godotengine.org/en/stable/tutorials/networking/webrtc.html), [Steam lobbies](https://partner.steamgames.com/doc/features/multiplayer/matchmaking), [Steam Datagram Relay](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay).

## Open questions

- Does a full campaign by hand take the intended 20 to 30 minutes? The bot needs about 100 seconds a battle; nobody has timed a person.
- Blades, ice, shouts and the forest are recordings, the rest is synthesised. The mix was set by measurement and has not been judged by ear.
- Is there room for a second recruit condition that is not healing?
