"""The first trailer. Cut by `cut.py`; see there for what the lists mean."""
from score import make as music

NAME = "Immortal Petals trailer"
CREAM, FROST, FLAME, JADE = (255, 246, 228), (190, 232, 255), (255, 190, 120), (186, 245, 210)

CUT = [
    ("card", "card", 0, 8, {"in": 0.8}),
    ("army", "army", "ready+60", 6, {"in": 0.3}),
    ("march", "march", "ready+0", 4, {}),
    ("ring", "ring", "ready+20", 6, {}),
    ("drop", "blade", "ready+25", 3, {"flash": 1}),
    ("", "slash", "ready+440", 3, {}),
    ("", "ford", "ready+262", 2, {}),
    ("", "ember", "ready+138", 3, {"flash": 1}),
    ("", "heron", "ready+130", 3, {}),
    ("", "blade", "ready+262", 2, {}),
    ("count", "count", "ready+290", 6, {"flash": 1}),
    ("duel", "hong", "ready+0", 3, {"flash": 1}),
    ("", "hong", "ready+118", 2, {}),
    ("", "sovereign", "ready+0", 2, {"flash": 1}),
    ("", "sovereign", "ready+130", 3, {}),
    ("", "sovereign", "ready+425", 2, {}),
    ("petals", "petals", "ready+60", 6, {"in": 0.5}),
    ("lian", "petal_lian", "ready+60", 4, {}),
    ("hong", "petal_hong", "ready+60", 4, {}),
    ("su", "petal_su", "ready+60", 4, {}),
    ("bloom", "lotus", "cast-10", 5, {"flash": 1}),
    ("", "phoenix", "cast+13", 4, {"flash": 1}),
    ("", "breath", "ready+45", 5, {"flash": 1}),
    ("last", "slash", "ready+476", 1, {"flash": 1}),
    ("", "sovereign", "ready+136", 1, {"flash": 1}),
    ("", "ember", "ready+152", 1, {"flash": 1}),
    ("", "lotus", "cast+70", 1, {"flash": 1}),
    ("black", "black", 0, 1, {}),
    ("title", "card", 0, 11, {"flash": 1, "out": 1.2}),
]
WORDS = [
    ("army", 0.35, 2.5, "An army holds the mountain.", "", CREAM, 84, 900),
    ("march", 0.15, 1.75, "One swordswoman walks to meet it.", "", CREAM, 84, 900),
    ("ring", 0.9, 1.9, "Let them come.", "", CREAM, 96, 930),
    ("count", 0.1, 2.7, "Cut down hundreds", "", CREAM, 124, 210),
    ("duel", 0.1, 2.3, "Duel their champions", "", CREAM, 124, 900),
    ("petals", 0.4, 2.5, "Gather many petals", "", CREAM, 124, 965),
    ("lian", 0.1, 1.85, "Lian Ruoxue", "The Last Snow", FROST, 104, 905),
    ("hong", 0.1, 1.85, "Hong Yanmei", "Ember Blade for Hire", FLAME, 104, 905),
    ("su", 0.1, 1.85, "Su Qinglan", "Heron of the Vale", JADE, 104, 905),
    ("bloom", 0.1, 2.3, "and watch them bloom", "", CREAM, 124, 920),
]
