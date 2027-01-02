"""The third trailer: AsmonGameJam day 2. It opens in the middle of the fighting: every disciple's
secret art, the joint attacks, the last Registrar and Heaven's Step. Then the fifteen lands, and the
juniors, one of whom nobody reaches. Cut by `cut.py --film=third`; see cut.py for what the lists
mean. Its takes lie in raw/third (shots_third.json).

More that a shot can be: {"closer": n, "about": (x, y)} cuts in about a place other than the middle."""

import score
from score import BEAT, gong, guqin, pad, sing, swell, taiko, war
from film_second import stride

NAME = "Immortal Petals trailer 3"
CREAM, FROST, FLAME, JADE, INK, RED = (255, 246, 228), (190, 232, 255), (255, 190, 120), (186, 245, 210), (23, 38, 56), (173, 33, 54)
THUNDER, EARTH, BLOOD = (224, 200, 255), (255, 222, 140), (255, 138, 120)

LANDS = [("lands_a", ["willow_ford", "mist_vale", "crimson_gate", "lantern_market", "nine_bend"]),
         ("lands_b", ["salt_flats", "snow_crane", "drowned_library", "ember_quarry", "lotus_marsh"]),
         ("lands_c", ["mountain_foot", "moonlit_tombs", "cloud_stair", "mirror_lake", "white_jade_registry"])]

CUT = [
    ("open", "third/s_lian", "secret1+20", 5, {}),
    ("hong", "third/s_hong", "secret1+8", 4, {"flash": 1}),
    ("yulan", "third/s_yulan", "secret1+40", 4, {"flash": 1}),
    ("shan", "third/s_shan", "secret1+34", 4, {"flash": 1}),
    ("su", "third/s_su", "secret1+24", 4, {"flash": 1}),
    ("chain", "third/c_lian", "art5+12", 2, {"flash": 1}),
    ("", "third/c_hong", "heavy4+18", 2, {}),
    ("", "third/c_yulan", "art4+26", 2, {}),
    ("", "third/c_shan", "art4+30", 2, {}),
    ("", "third/c_su", "art5+14", 2, {}),
    ("pair", "third/p_snow", "call+14", 4, {"flash": 1}),
    ("pair2", "third/p_storm", "call+14", 4, {"flash": 1}),
    ("finish", "third/finish", "finish1+12", 3, {"flash": 1}),
    ("ink", "third/ink", "ready+75", 5, {"flash": 1}),
    ("heaven", "third/heaven", "ready+85", 6, {"flash": 1}),
] + [
    ("lands" if land == "willow_ford" else "last_land" if land == "white_jade_registry" else "", f"third/{take}", f"{land}+14", 1, {})
    for take, lands in LANDS for land in lands
] + [
    ("road", "third/join_xiaoyu", "comes+60", 5, {"in": 0.5}),
    ("met", "third/join_xiaoyu", "met+60", 3, {}),
    ("named", "third/join_xiaoyu", "named+28", 4, {}),
    ("sword", "third/j_sword", "stroke69-26", 3, {}),
    ("shield", "third/j_guard", "stroke94-50", 3, {}),
    ("bow", "third/j_bow", "stroke105-50", 3, {}),
    ("fell", "third/saved", "fell-26", 4, {"closer": 1.25, "about": (0.5, 0.45)}),
    ("reach", "third/saved", "saved-70", 4, {"closer": 1.25, "about": (0.5, 0.45)}),
    ("alone", "third/missed", "missed-180", 11, {"closer": 1.2, "about": (0.5, 0.3)}),
    ("dead", "third/fates", "ready+10", 6, {"closer": 1.5, "about": (0.5, 0.25), "in": 0.4}),
    ("annals", "third/fates", "annals+10", 8, {"closer": 1.3, "about": (0.5, 0.25), "in": 0.4, "out": 0.5}),
    ("rite", "third/rite", "ready+170", 6, {"in": 0.3}),
    ("forge", "third/smith", "ready+110", 3, {}),
    ("spar", "third/spar", "ready+190", 4, {}),
    ("tea", "third/tea", "answer-55", 4, {}),
    ("master", "third/master", "ready+20", 4, {}),
    ("list", "painting", 0, 15, {"in": 0.5}),
    ("bloom", "third/s_hong", "secret1+44", 3, {"flash": 1}),
    ("", "third/heaven", "ready+325", 2, {"flash": 1}),
    ("", "third/p_storm", "call+30", 2, {"flash": 1}),
    ("last", "third/c_hong", "heavy4+30", 1, {"flash": 1}),
    ("", "third/c_lian", "art5+28", 1, {"flash": 1}),
    ("", "third/c_shan", "art4+38", 1, {"flash": 1}),
    ("", "third/s_lian", "secret1+80", 1, {"flash": 1}),
    ("black", "black", 0, 1, {}),
    ("title", "card", 0, 11, {"flash": 1, "out": 1.2}),
]

PLAN = {"x": 110, "anchor": "lm", "plain": 1}
DONE = {"x": 640, "anchor": "lm", "plain": 1}
WORDS = [
    ("open", 0.1, 2.3, "AsmonGameJam", "Day 2", CREAM, 170, 170),
    ("hong", 0.15, 1.75, "Hong Yanmei", "Vermilion Bird Descends", FLAME, 104, 905),
    ("yulan", 0.15, 1.75, "New: Jiang Yulan", "Ten Years’ Rain", THUNDER, 104, 905),
    ("shan", 0.15, 1.75, "New: Tie Shan", "Nine Peaks Rise", EARTH, 104, 905),
    ("su", 0.15, 1.75, "Su Qinglan", "Heaven’s Breath Returns", JADE, 104, 905),
    ("chain", 0.15, 4.6, "New effects for every blow", "", CREAM, 124, 950),
    ("pair", 0.15, 1.75, "Call a sister", "", CREAM, 124, 950),
    ("pair2", 0.1, 1.8, "and strike together", "", CREAM, 124, 950),
    ("finish", 0.1, 1.3, "Finish them", "", CREAM, 124, 950),
    ("ink", 0.15, 2.2, "Face the last Registrar", "", CREAM, 124, 950),
    ("heaven", 0.2, 2.6, "Survive Heaven’s Step", "", THUNDER, 124, 950),
    ("lands", 0.0, 1.5, "Yesterday: 3 battlefields", "", CREAM, 110, 170),
    ("lands", 1.5, 5.9, "Today: all 15", "", EARTH, 150, 170),
    ("road", 0.7, 1.7, "Juniors now join your sect", "", CREAM, 104, 905),
    ("sword", 0.1, 1.3, "They fight beside you", "", CREAM, 104, 950),
    ("shield", 0.1, 1.3, "guard you", "", CREAM, 104, 950),
    ("bow", 0.1, 1.3, "and grow with you", "", CREAM, 104, 950),
    ("fell", 0.95, 1.0, "And they can fall", "", BLOOD, 124, 950),
    ("reach", 0.1, 1.8, "Reach them in time", "", JADE, 124, 950),
    ("alone", 0.5, 2.3, "or they can die", "", BLOOD, 124, 950),
    ("annals", 0.6, 3.0, "Gone for good", "but never forgotten", CREAM, 104, 905),
    ("rite", 0.2, 2.6, "21 steps of cultivation", "", FROST, 104, 950),
    ("forge", 0.1, 1.3, "Nine temperings", "", FLAME, 104, 950),
    ("spar", 0.1, 1.8, "Spar with your sisters", "", CREAM, 104, 950),
    ("tea", 0.1, 1.8, "Share tea and grow close", "", JADE, 104, 150),
    ("master", 0.1, 1.8, "And a new look for the Master", "", CREAM, 104, 950),
    ("list", 0.4, 7.0, "Yesterday we promised", "", RED, 84, 180, PLAN),
]
PROMISED = ["Twelve new lands", "A fourth disciple", "Sisters you can call", "Finishing blows", "Heaven’s tribulation"]
KEPT = ["done", "and a fifth", "done", "done", "done"]
for _i, (_what, _how) in enumerate(zip(PROMISED, KEPT)):
    WORDS.append(("list", 1.0 + 0.2 * _i, 6.4 - 0.2 * _i, _what, "", INK, 58, 320 + 92 * _i, PLAN))
    WORDS.append(("list", 2.5 + 0.5 * _i, 4.9 - 0.5 * _i, _how, "", RED, 58, 320 + 92 * _i, DONE))
WORDS.append(("list", 5.5, 1.9, "All in one day", "", RED, 84, 850, PLAN))


def music(at, seconds):
    m = score.Track(seconds)
    # Straight into it.
    for name in ("open", "hong", "yulan", "shan", "su", "chain", "pair", "finish", "ink", "heaven", "bloom"):
        m.add(at[name], gong(65, 4), 0.36, room=0.6)
        m.add(at[name], taiko(42, 1.8), 1.1, room=0.5)
    war(m, at["open"], at["chain"], 1.0)
    war(m, at["chain"], at["heaven"], 1.1)
    war(m, at["heaven"], at["lands"], 1.2)
    sing(m, at["hong"], at["heaven"], score.TUNE, BEAT, 0.32)
    sing(m, at["heaven"], at["lands"], [74, 77, 79, 81, 79, 77], BEAT, 0.34)
    # A land on every beat.
    stride(m, at["lands"], at["road"] - BEAT, 1.0)
    m.add(at["lands"], pad([50, 57, 62, 65], at["road"] - at["lands"], 1200, 0.3), 0.28, room=0.7)
    for i in range(15):
        m.add(at["lands"] + i * BEAT, taiko(50 + 2 * i, 0.9), 0.6, 0.2 * (-1) ** i, 0.5)
        m.add(at["lands"] + i * BEAT, guqin([62, 65, 67, 69, 72][i % 5] + 12 * (i // 10), 2.0), 0.5, 0.3 * (-1) ** i, 0.7)
    # Somebody comes up the road.
    quiet(m, at["road"], at["sword"])
    sing(m, at["road"] + 2 * BEAT, at["sword"], [74, 0, 77, 76, 72, 0, 74, 0, 69, 0], BEAT, 0.14)
    stride(m, at["sword"], at["fell"], 0.8)
    sing(m, at["sword"], at["fell"], score.TUNE, BEAT, 0.2)
    m.add(at["sword"], pad([50, 57, 65], at["fell"] - at["sword"], 1000, 0.3), 0.26, room=0.6)
    # She falls: a heart, and the time running out.
    for i in range(round((at["alone"] - at["fell"]) / BEAT)):
        for off, hard in ((0.0, 0.9), (0.16, 0.55)):
            m.add(at["fell"] + i * BEAT + off, taiko(46, 0.5, 0.2), hard, room=0.5)
    m.add(at["fell"], pad([50, 51, 57], at["alone"] - at["fell"], 1300, 1.5), 0.3, room=0.6)
    long = 3.0
    for i in range(6):
        m.add(at["alone"] + i * BEAT, taiko(44, 0.6, 0.2), 0.8 - 0.1 * i, room=0.7)
    m.add(at["alone"], pad([38, 45, 50], long, 600, 0.5), 0.3, room=0.8)
    # Nobody came. One stroke, and then only a string.
    m.add(at["alone"] + long, gong(49, 7), 1.0, room=0.9)
    m.add(at["alone"] + long, taiko(36, 2.4), 1.0, room=0.9)
    for when, note in [(0.0, 62), (1.0, 65), (2.0, 60), (3.0, 57), (4.5, 62), (5.5, 58), (6.25, 57), (7.0, 53)]:
        if at["dead"] + when < at["rite"] - 0.3:
            m.add(at["dead"] + when, guqin(note, 4.0), 0.5, 0.1, 1.0)
    m.add(at["dead"], pad([38, 50, 53, 57], at["annals"] - at["dead"] + 0.3, 600, 1.0), 0.2, room=0.9)
    m.add(at["annals"], pad([34, 50, 53, 58], at["rite"] - at["annals"], 650, 1.0), 0.2, room=0.9)
    # Up again.
    m.add(at["rite"], swell(1.15), 0.3, room=0.5)
    m.add(at["rite"] + 1.15, gong(98, 5), 0.4, room=0.9)
    stride(m, at["rite"] + 2 * BEAT, at["list"], 0.7)
    quiet(m, at["rite"], at["list"])
    sing(m, at["rite"] + 2 * BEAT, at["list"] - 0.3, score.TUNE, BEAT, 0.2)
    # What was promised, and a drum for every one that was kept.
    m.add(at["list"], gong(98, 5), 0.25, room=0.9)
    long = at["bloom"] - at["list"]
    for i, notes in enumerate([[38, 50, 57, 65], [46, 53, 62, 65], [48, 55, 60, 67]]):
        m.add(at["list"] + i * long / 3, pad(notes, long / 3 + 0.3, 800, 0.8), 0.3, room=0.8)
    for i in range(5):
        m.add(at["list"] + 2.5 + 0.5 * i, taiko(50 + 4 * i, 1.0), 0.75, room=0.7)
        m.add(at["list"] + 2.5 + 0.5 * i, guqin([62, 69, 72, 74, 77][i], 3.2), 0.6, 0.1, 0.8)
    m.add(at["list"] + 5.5, guqin(81, 3.0), 0.6, 0.1, 0.8)
    m.add(at["bloom"] - 2.0, swell(2.0), 0.34, room=0.4)
    war(m, at["bloom"], at["black"], 1.15)
    sing(m, at["bloom"], at["last"], score.TUNE, BEAT, 0.34)
    sing(m, at["bloom"], at["last"], score.TUNE, BEAT, 0.2, 12, -0.3)
    for i in range(round((at["black"] - at["last"]) / (BEAT / 4))):
        m.add(at["last"] + i * BEAT / 4, taiko(80 + 3 * i, 0.3, 0.8), 0.45 + 0.02 * i, 0.3 * (-1) ** i, 0.3)
    sing(m, at["last"], at["black"], [74, 77, 79, 81], BEAT, 0.34, 0)
    score.close(m, at["title"], seconds)
    return m.mixed()


def quiet(m, start, end):
    """The garden's strings."""
    chords = [[50, 57, 65, 69], [46, 58, 62, 65], [53, 60, 65, 69], [48, 60, 64, 67]]
    bar = 0
    while start + bar * 4 * BEAT < end - 0.3:
        when, notes = start + bar * 4 * BEAT, chords[bar % 4]
        m.add(when, pad(notes, min(4 * BEAT, end - when) + 0.25, 850, 0.35), 0.24, room=0.8)
        for i in range(8):
            if when + i * BEAT / 2 < end - 0.2:
                m.add(when + i * BEAT / 2, guqin([notes[0] + 12, notes[1], notes[2], notes[3], notes[2] + 12, notes[3], notes[2], notes[1]][i], 2.2), 0.34, 0.35 * (-1) ** i, 0.7)
        bar += 1
