"""The second trailer: the game at the first trailer beside the game now, a tour of the finished
sect, what is new in battle, and what is planned. Cut by `cut.py --film=second`; see cut.py for
what the lists mean. Its takes lie in raw/second, and the sect as it was in raw/then.

More that a shot can be: {"closer": n} cuts into its middle, {"then": take} opens on that older take and is wiped over by the
newer one, and {"grade": "high"} clears the haze from a shot taken from far above."""
import numpy as np

import score
from score import BEAT, RATE, bass, clack, gong, guqin, hz, pad, sing, swell, taiko, times, war

NAME = "Immortal Petals trailer 2"
CREAM, FROST, FLAME, JADE, INK, RED = (255, 246, 228), (190, 232, 255), (255, 190, 120), (186, 245, 210), (23, 38, 56), (173, 33, 54)

CUT = [
    ("card", "card", 0, 8, {"in": 0.8}),
    ("jam", "second/ring", "ready+60", 6, {"in": 0.3}),
    ("then", "second/petal_lian", "ready+40", 6, {"then": "petal_lian", "flash": 1}),
    ("hong", "second/petal_hong", "ready+40", 5, {"then": "petal_hong"}),
    ("su", "second/petal_su", "ready+40", 5, {"then": "petal_su"}),
    ("march", "second/march", "ready+0", 4, {"then": "march"}),
    ("sect", "second/then_sect", "ready+20", 7, {"then": "then/then_sect", "grade": "high"}),
    ("rise", "second/rise", "ready+0", 16, {"flash": 1, "grade": "high"}),
    ("walk", "second/walk", "ready+50", 8, {}),
    ("forge", "second/smith", "ready+110", 4, {}),
    ("alchemy", "second/alchemy", "ready+70", 4, {}),
    ("hall", "second/hall", "ready+70", 4, {}),
    ("garden", "second/garden", "ready+90", 4, {}),
    ("pond", "second/pond", "ready+80", 5, {}),
    ("pagoda", "second/pagoda", "ready+60", 5, {}),
    ("spar", "second/spar", "ready+40", 4, {}),
    ("drill", "second/drill", "ready+10", 3, {}),
    ("tea", "second/tea", "ready+90", 4, {}),
    ("dice", "second/dice", "ready+60", 4, {}),
    ("whole", "second/whole", "ready+30", 7, {"grade": "high"}),
    ("war", "second/ford", "ready+250", 4, {"flash": 1}),
    ("numbers", "second/count", "ready+290", 5, {"closer": 1.85}),
    ("", "second/slash", "ready+440", 3, {}),
    ("dance", "second/dance", "ready+50", 10, {"flash": 1}),
    ("future", "painting", 0, 18, {"in": 0.5}),
    ("bloom", "second/lotus", "cast+15", 4, {"flash": 1}),
    ("", "second/phoenix", "cast+50", 3, {"flash": 1}),
    ("", "second/breath", "cast+75", 3, {"flash": 1}),
    ("last", "second/slash", "ready+478", 1, {"flash": 1}),
    ("", "second/smith", "ready+135", 1, {"flash": 1}),
    ("", "second/count", "ready+305", 1, {"flash": 1}),
    ("", "second/dance", "ready+235", 1, {"flash": 1}),
    ("black", "black", 0, 1, {}),
    ("title", "card", 0, 11, {"flash": 1, "out": 1.2}),
]

PLAN = {"x": 110, "anchor": "lm", "plain": 1}
WORDS = [
    ("jam", 0.3, 2.5, "AsmonGameJam", "Day 1", CREAM, 170, 170),
    ("then", 1.9, 1.05, "New faces, new robes", "", FROST, 104, 940),
    ("hong", 1.45, 1.0, "for every disciple", "", FLAME, 104, 940),
    ("march", 0.8, 1.15, "Grander lands", "", CREAM, 104, 940),
    ("sect", 1.7, 1.75, "And the sect?", "", CREAM, 124, 940),
    ("rise", 0.15, 2.2, "Raise it from ruins", "", CREAM, 124, 940),
    ("rise", 5.9, 2.0, "hall by hall", "", CREAM, 124, 940),
    ("walk", 0.3, 3.4, "Welcome to Plum Mountain", "", CREAM, 124, 940),
    ("forge", 0.1, 1.8, "The forge", "where blades are tempered", FLAME, 96, 915),
    ("alchemy", 0.1, 1.8, "The alchemy pavilion", "where pills are brewed", JADE, 96, 915),
    ("hall", 0.1, 1.8, "The meditation hall", "where disciples break through", CREAM, 96, 915),
    ("garden", 0.1, 1.8, "The zen garden", "", JADE, 96, 940),
    ("pond", 0.1, 2.3, "The lotus pond", "cross the bridge and sit a while", FROST, 96, 915),
    ("pagoda", 0.1, 2.3, "The scripture pagoda", "", CREAM, 96, 940),
    ("spar", 0.1, 1.8, "Fifteen new people live here", "", CREAM, 96, 940),
    ("drill", 0.1, 1.3, "They spar, drill and work", "", CREAM, 96, 940),
    ("tea", 0.1, 1.8, "The tea house", "come for the rumours", FLAME, 96, 915),
    ("dice", 0.1, 1.8, "stay for the dice", "", FLAME, 84, 1015),
    ("whole", 0.4, 2.9, "A sect worth coming home to", "", CREAM, 124, 940),
    ("war", 0.1, 1.8, "Richer battlefields", "", CREAM, 124, 940),
    ("numbers", 0.1, 2.3, "See what every blow does", "", CREAM, 124, 940),
    ("dance", 0.6, 3.9, "Win, and they dance", "", CREAM, 124, 960),
    ("future", 0.4, 8.5, "Still to come", "", RED, 120, 200, PLAN),
    ("future", 1.5, 7.4, "Twelve new lands", "", INK, 60, 350, PLAN),
    ("future", 2.5, 6.4, "A fourth disciple", "", INK, 60, 440, PLAN),
    ("future", 3.5, 5.4, "Sisters you can call", "", INK, 60, 530, PLAN),
    ("future", 4.5, 4.4, "Finishing blows", "", INK, 60, 620, PLAN),
    ("future", 5.5, 3.4, "Heaven’s tribulation", "", INK, 60, 710, PLAN),
    ("future", 1.5, 7.4, "Planned, and may change", "", INK, 32, 1000, {**PLAN, "fine": 1}),
]


def music(at, seconds):
    m = score.Track(seconds)
    # The painting, as the first trailer opens.
    low = at["rise"]
    t = times(low)
    drone = (np.sin(2 * np.pi * hz(38) * t) + 0.5 * np.sin(2 * np.pi * hz(45) * t * 1.001)) * np.minimum(t / 2, 1) * np.minimum((low - t) * 6, 1)
    m.add(0, drone, 0.14)
    m.add(0.1, gong(), 0.3, room=0.8)
    for when, note in [(0.6, 62), (1.1, 69), (1.6, 72), (2.1, 74), (2.85, 72), (3.1, 69), (3.35, 67)]:
        m.add(when, guqin(note, 3.0), 0.42, -0.2 + 0.1 * (note % 5), 0.8)
    # The jam: a drum, faster and faster.
    m.add(at["jam"], taiko(42, 1.8), 0.9, room=0.5)
    long = at["then"] - at["jam"]
    m.add(at["jam"], pad([50, 57, 62], long, 1000, 0.4), 0.26, room=0.6)
    for i in range(1, round(long / BEAT * 2)):
        m.add(at["jam"] + i * BEAT / 2, taiko(56 + 2 * i, 0.6), 0.25 + 0.03 * i, 0.3 * (-1) ** i, 0.4)
    m.add(at["then"] - 1.4, swell(1.4), 0.25, room=0.4)
    # Then and now: a light step, and a stroke as each one turns.
    m.add(at["then"], gong(78, 4), 0.35, room=0.6)
    stride(m, at["then"], at["rise"], 0.6)
    sing(m, at["then"] + 4 * BEAT, at["rise"] - 0.3, score.TUNE, BEAT, 0.15)
    for name in ("then", "hong", "su", "march", "sect"):
        turn = at[name] + TURN[name][0]
        m.add(turn, swell(TURN[name][1]), 0.2, room=0.4)
        m.add(turn + TURN[name][1], guqin(86, 2.0), 0.35, 0.2, 0.8)
    # The sect rises, a drum for every hall.
    m.add(at["rise"], pad([38, 50, 57, 65], 8, 900, 1.0), 0.3, room=0.8)
    for i in range(10):
        when = at["rise"] + (2 + i) * BEAT
        m.add(when, taiko(50 + 2 * i, 1.2), 0.6 + 0.03 * i, room=0.6)
        m.add(when, guqin([62, 65, 67, 69, 72, 74, 77, 79, 81, 86][i], 2.6), 0.5, 0.3 * (-1) ** i, 0.8)
    m.add(at["rise"] + 11 * BEAT, gong(65, 5), 0.5, room=0.8)
    # The tour: the garden's music, with a step to walk to.
    long = at["war"] - at["walk"]
    chords = [[50, 57, 65, 69], [46, 58, 62, 65], [53, 60, 65, 69], [48, 60, 64, 67]]
    for bar in range(int(np.ceil(long / (4 * BEAT)))):
        start, notes = bar * 4 * BEAT, chords[bar % 4]
        m.add(at["walk"] + start, pad(notes, min(4 * BEAT, long - start) + 0.25, 850, 0.35), 0.24, room=0.8)
        for i in range(8):
            if start + i * BEAT / 2 < long - 0.3:
                m.add(at["walk"] + start + i * BEAT / 2, guqin([notes[0] + 12, notes[1], notes[2], notes[3], notes[2] + 12, notes[3], notes[2], notes[1]][i], 2.2), 0.34, 0.35 * (-1) ** i, 0.7)
    stride(m, at["forge"], at["war"] - 2 * BEAT, 0.42)
    sing(m, at["walk"] + 2 * BEAT, at["war"] - 1.0, [74, 0, 0, 77, 76, 0, 72, 0, 74, 0, 69, 0, 72, 0, 74, 0, 77, 0, 0, 79, 81, 0, 77, 0, 76, 0, 72, 0, 74, 0, 0, 0], BEAT, 0.15)
    m.add(at["war"] - 1.5, swell(1.5), 0.32, room=0.4)
    # Battle, and the dance after it.
    for name in ("war", "dance", "bloom"):
        m.add(at[name], gong(65, 4), 0.42, room=0.6)
        m.add(at[name], taiko(42, 1.8), 1.1, room=0.5)
    war(m, at["war"], at["dance"], 1.0)
    sing(m, at["war"], at["dance"], score.TUNE, BEAT / 2, 0.3)
    war(m, at["dance"], at["future"] - 0.25, 0.7)
    sing(m, at["dance"], at["future"] - 0.25, [74, 77, 79, 81, 79, 77, 74, 72], BEAT, 0.3)
    # What is to come: quiet, and a string as each line is written.
    long = at["bloom"] - at["future"]
    m.add(at["future"], gong(98, 5), 0.25, room=0.9)
    for i, notes in enumerate([[38, 50, 57, 65], [46, 53, 62, 65], [48, 55, 60, 67]]):
        m.add(at["future"] + i * long / 3, pad(notes, long / 3 + 0.3, 800, 0.8), 0.3, room=0.8)
    for when, note in [(0.4, 62), (1.5, 69), (2.5, 72), (3.5, 74), (4.5, 77), (5.5, 81)]:
        m.add(at["future"] + when, guqin(note, 3.2), 0.6, 0.1, 0.8)
        m.add(at["future"] + when, taiko(50, 1.0), 0.3, room=0.7)
    m.add(at["bloom"] - 2.0, swell(2.0), 0.34, room=0.4)
    # In flower, and the painting again.
    war(m, at["bloom"], at["black"], 1.15)
    sing(m, at["bloom"], at["last"], score.TUNE, BEAT, 0.34)
    sing(m, at["bloom"], at["last"], score.TUNE, BEAT, 0.2, 12, -0.3)
    for i in range(round((at["black"] - at["last"]) / (BEAT / 4))):
        m.add(at["last"] + i * BEAT / 4, taiko(80 + 3 * i, 0.3, 0.8), 0.45 + 0.02 * i, 0.3 * (-1) ** i, 0.3)
    sing(m, at["last"], at["black"], [74, 77, 79, 81], BEAT, 0.34, 0)
    score.close(m, at["title"], seconds)
    return m.mixed()


def turn(beats):
    """When a then-and-now shot is wiped over, and for how long, in seconds."""
    return round(beats * BEAT * 0.4, 2), 0.6


TURN = {name: turn(beats) for name, _take, _first, beats, how in CUT if "then" in how}


def stride(m, start, end, hard):
    """A light step: a drum on the beat, wood between."""
    for s in range(round((end - start) / (BEAT / 2))):
        when = start + s * BEAT / 2
        if s % 4 == 0:
            m.add(when, taiko(52, 0.9), 0.6 * hard, room=0.4)
            m.add(when, bass(38), 0.4 * hard)
        elif s % 4 == 3:
            m.add(when, taiko(74, 0.5), 0.4 * hard, 0.2, 0.4)
        m.add(when, clack(), 0.16 * hard, 0.4 * (-1) ** s, 0.4)
