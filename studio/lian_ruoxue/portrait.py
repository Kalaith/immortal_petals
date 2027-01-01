"""Facial geometry, painted features and hair for the Willow Ford pose."""

from mathutils import Vector as V
from math import cos, sin, pi, tau, exp, sqrt


def sculpt(
    surface,
    bead,
    strand,
    line,
    plum,
    paint,
    interp,
    group,
    skin,
    lip,
    rouge,
    ink,
    hair,
    gloss,
    ice,
    iris,
    white,
    gold,
    silver,
    blue,
    mist,
):
    group("01 | Ruoxue")
    # Skull sections from chin to crown. Face toward -Y. Measurements in mm.
    head = [
        (1434, 2, 65, 3),
        (1440, 20, 75, 26),
        (1455, 39, 78, 48),
        (1480, 57, 82, 71),
        (1510, 74, 88, 90),
        (1542, 81, 88, 100),
        (1573, 88, 90, 102),
        (1600, 85, 85, 99),
        (1630, 73, 71, 88),
        (1652, 48, 44, 62),
        (1666, 1, 1, 1),
    ]

    def section(z):
        lo, hi = 0, 1
        for _ in range(15):
            mid = (lo + hi) / 2
            if interp(head, mid)[0] < z:
                lo = mid
            else:
                hi = mid
        return interp(head, mid)

    def face(x, z, h=0, row=None):
        _, w, d, _ = row or section(z)

        def g(a, b, c, e):
            return exp(-(((abs(x) - a) / c) ** 2) - ((z - b) / e) ** 2)

        depth = d * max(0, 1 - (x / w) ** 2) ** 0.39
        depth += 11 * g(0, 1527, 10, 35) + 13 * g(0, 1509, 10, 10) + 5 * g(9, 1506, 6, 6)
        depth += 5 * g(0, 1477, 24, 13) + 3 * g(0, 1452, 16, 10) - 4 * g(36, 1544, 24, 15)
        depth += 3 * g(46, 1522, 25, 14) + 2 * g(32, 1564, 27, 9)
        return V((x, -depth - h, z))

    def skull(u, t):
        row = interp(head, t)
        z, w, d, b = row
        x = w * sin(tau * u)
        return face(x, z, 0, row) if cos(tau * u) > 0 else (x, -b * cos(tau * u), z)

    def painted(obj, color):
        mesh = obj.data
        values = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
        for v in mesh.vertices:
            values.data[v.index].color = (*color(*v.co), 1)
        mat = mesh.materials[0].copy()
        attr = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Tint"
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        mat.node_tree.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
        mesh.materials[0] = mat

    def complexion(x, y, z):
        x = abs(x)

        def wash(a, b, w, h):
            return exp(-(((x - a) / w) ** 2) - ((z - b) / h) ** 2) if y < 0 else 0

        tint = V((1, 0.705, 0.643))
        tint -= V((0.06, 0.32, 0.22)) * (wash(52, 1520, 31, 17) + 0.65 * wash(0, 1506, 13, 9))
        tint -= V((0.22, 0.32, 0.25)) * wash(42, 1545, 30, 12)
        tint -= V((0.45, 0.335, 0.27)) * wash(39, 1550, 24, 6)
        tint -= V((0.12, 0.28, 0.22)) * wash(0, 1477, 24, 10)
        tint -= V((0.18, 0.21, 0.19)) * wash(10, 1503, 6, 4)
        return tint

    painted(surface("Cheek, temple & jaw", skin, skull, 256, 226), complexion)
    crease = paint("Umber", "803f4a", 0.66)
    brow = paint("Sable", "36232b", 0.72)
    for s in (-1, 1):
        bead((s * 82, 1, 1524), (13, 16, 26), skin, "Ear")
        line(silver, [(s * 88, -11, 1516), (s * 91, -18, 1490), (s * 94, -20, 1445)], 0.94)
        for j in range(3):
            bead((s * (90 + j), -19, 1494 - 17 * j), (3.4,) * 3, white)
        bead((s * 94, -20, 1442), (4.5, 4.5, 12), ice, "Frost drop")

        def lid(u, top):
            return 1539 + 3.6 * u + (7.8 if top else -5.7) * sin(pi * u) ** 0.78

        def eye(u, v):
            return face(
                s * (17 + 41 * u),
                lid(u, False) * (1 - v) + lid(u, True) * v,
                0.55 + 2.4 * sin(pi * u) * sin(pi * v),
            )

        def gaze(x, y, z):
            u = (abs(x) - 17) / 41
            dx = abs(x) - 36.5
            dz = z - 1543
            r = sqrt(dx * dx + dz * dz)
            if r > 9.9:
                rgb = V((0.91, 0.82, 0.8))
            elif r > 8.5 or r < 5.3:
                rgb = V((0.014, 0.009, 0.022))
            else:
                rgb = V((0.041, 0.084, 0.14)) * (1 - 0.106 * dz) * (0.93 + 0.11 * cos(23 * dx + 7 * dz))
            return rgb * (1 - 0.6 * exp(-max(0, lid(u, True) - z) / 3))

        painted(surface("Smoky sapphire", iris, eye, 152, 55, False), gaze)
        for dx, dz, r in [(-3, 2, 1.48), (3, -4, 0.76), (-5, 1, 0.52)]:
            bead(face(s * 36.5 + dx, 1542 + dz, 3.15), (r, 0.64, r), white, "Catchlight")
        for top in (False, True):
            pts = []
            for i in range(21):
                t = i / 20
                pts.append(
                    (
                        *face(s * (17 + 41 * t), lid(t, top), 1),
                        (0.16 + 1.72 * sin(pi * t * 0.76)) if top else 0.12 + 0.31 * t,
                    )
                )
            if top:
                pts.append((*face(s * 65, 1547, 1), 0.03))
            strand("Lash line", ink if top else crease, pts, steps=48)
        strand(
            "Lid fold",
            crease,
            [
                (*face(s * (17 + 41 * t / 20), lid(t / 20, True) + 3.7, 0.45), 0.43 * sin(pi * t / 20))
                for t in range(21)
            ],
        )
        for j in range(10):
            t = 0.49 + 0.05 * j
            x = 17 + 41 * t
            z = lid(t, True)
            strand(
                "Lash",
                ink,
                [
                    (*face(s * x, z, 2), 0.54),
                    (*face(s * (x + 2), z + 1, 4), 0.43),
                    (*face(s * (x + 3 + j * 0.34), z + 3.2 + sin(j), 5), 0.01),
                ],
            )
        strand(
            "Brow",
            brow,
            [
                (*face(s * x, z, 1), r)
                for x, z, r in [
                    (13, 1559, 0.2),
                    (19, 1560, 2.2),
                    (31, 1562, 2.55),
                    (46, 1564, 2.05),
                    (63, 1560, 0.1),
                ]
            ],
            ratio=0.39,
        )
        strand(
            "Nostril",
            crease,
            [(*face(s * x, z, 0.7), r) for x, z, r in [(4, 1503, 0.1), (8, 1504, 0.52), (11, 1504, 0.1)]],
        )

    def lipline(x):
        return 1477 + 0.98 * exp(-(((abs(x) - 0.34) / 0.24) ** 2)) - 0.4 * x * x

    for upper in (True, False):

        def mouth(u, v):
            x = 2 * u - 1
            bow = 5.6 + 1.7 * exp(-(((abs(x) - 0.31) / 0.22) ** 2))
            return face(
                x * 21,
                lipline(x) + v * (bow if upper else -7.7) * (1 - x * x),
                0.55 + (1 - x * x) * (2.8 * (1 - v) + 2.1 * sin(pi * v)),
            )

        surface("Cupid bow", rouge if upper else lip, mouth, 72, 18, False)
    strand(
        "Vermilion",
        crease,
        [
            (*face(x, lipline(x / 21), 0.75 + 2.85 * (1 - (x / 21) ** 2)), 0.74 * (1 - (x / 22) ** 2))
            for x in range(-21, 22)
        ],
    )

    group("02 | Cloud knot and loose hair")

    def cap(u, v):
        a = tau * u
        b = (1 - v) * (1.87 - 0.94 * cos(a) ** 3 if cos(a) > 0 else 2.06)
        return (98 * sin(a) * sin(b), 7 - 108 * cos(a) * sin(b), 1553 + 124 * cos(b))

    surface("Swept crown", hair, cap, 128, 60)
    bead((0, 76, 1670), (59, 58, 63), hair, "Coiled chignon")
    for s in (-1, 1):
        for j in range(5):
            pts = [
                (s * (1 + j), -72 + j * 8, 1620 + j * 7, 9),
                (s * (23 + j * 5), -92 + j * 7, 1633 + j * 6, 17),
                (s * (48 + j * 6), -90 + j * 6, 1618 + j * 5, 16),
                (s * (63 + j * 5), -78 + j * 6, 1578 + j * 6, 15),
                (s * (77 + j * 5), -61 + j * 5, 1544 + j * 4, 11),
                (s * (94 + j * 2), -26 + j * 6, 1538 + j * 5, 8),
                (s * 98, 16 + j * 4, 1556 + j * 5, 0.1),
            ]
            strand("Temple sweep", hair, pts, ratio=0.74, sides=96, steps=56)
            for h in (-1, 1):
                strand("Flyaway", gloss, [(x + h * r * 0.35, y - r * 0.71, z, 0.35) for x, y, z, r in pts])
        strand(
            "Tendril",
            hair,
            [
                (s * 68, -67, 1600, 4),
                (s * 78, -61, 1557, 5),
                (s * 77, -53, 1516, 3),
                (s * 82, -50, 1488, 2),
                (s * 79, -45, 1454, 0.1),
            ],
        )
        for j in range(3):
            strand(
                "Behind ear",
                hair,
                [
                    (s * 72, 24, 1605, 4),
                    (s * (84 + j * 6), 26, 1505, 14),
                    (s * (82 + j * 6), 35, 1422, 13),
                    (s * 91 + 32, 95, 1373, 7),
                    (s * 90 + 105, 155, 1301, 0.1),
                ],
            )
        for j in range(6):
            a = s * (0.45 + j * 0.19)
            line(gloss, [cap(a / tau, t / 20) for t in range(5, 20)], 0.6)
    for j in range(13):
        q = j / 6 - 1
        end = 597 + 87 * sin(j * 2.3)
        ztip = 1130 + q * 100 + 78 * sin(j * 3.5)
        y = 160 + 34 * sin(j * 4)
        pts = [
            (q * 54, 73, 1630, 15),
            (q * 69, 115, 1552, 26),
            (q * 73 + 64, y, 1432, 30),
            (q * 95 + 190, y + 70, 1330 + q * 44, 31),
            (q * 88 + 355, y + 132, 1280 + q * 52 + 25 * sin(j), 21),
            (end - 48, y + 170, ztip + 58, 10),
            (end, y + 175, ztip, 0.05),
        ]
        strand("Wind lock", hair, pts, ratio=0.64, steps=64, sides=20)
        for h in (-1, 1):
            strand(
                "Silk reflection",
                gloss,
                [(x, y + 0.62 * r, z + h * 0.19 * r, min(1.1, r * 0.06)) for x, y, z, r in pts],
                steps=64,
            )
    for j in range(7):
        a = j * pi / 7
        line(
            gloss,
            [
                (58 * cos(a + t * 0.1), 76 + 57 * sin(a + t * 0.1), 1670 + 10 * sin(t * 0.4 + j))
                for t in range(32)
            ],
            1.1,
        )
    for s in (-1, 1):
        for j in range(4):
            x = s * (55 + j * 12)
            z = 1645 + 18 * sin(j * 1.3)
            plum(x, -35 + j * 5, z, 11 + 4 * sin(j), -1)
            line(silver, [(x, -25, z), (x + s * 7, -24, z + 13), (x + s * (11 + j * 3), -23, z + 24)], 0.94)
            bead((x + s * (11 + j * 3), -23, z + 24), (2.5,) * 3, white)
    line(gold, [(-130, 85, 1638), (0, 95, 1647), (131, 89, 1656)], 3, "Hairpin")
    for s in (-1, 1):
        for j in range(3):
            plum(s * (69 + j * 18), 105 - j * 9, 1615 + 17 * j, 19 - 3 * j, 1)
        plum(s * 104, 78, 1654, 15, -1)
        line(gold, [(s * 112, 90, 1654), (s * 113 + 4, 91, 1622), (s * 118 + 6, 93, 1595)], 0.94)
        bead((s * 118 + 6, 93, 1596), (4, 4, 9), ice)
    plum(0, 149, 1623, 24, 1)
    for j in range(2):
        strand(
            "Hair tie",
            blue if j else mist,
            [
                (0, 138, 1623, 6),
                (85, 174, 1586, 10),
                (186, 204, 1598 - j * 40, 9),
                (288, 230, 1544 - j * 24, 8),
                (370 - j * 42, 235, 1562 - j * 46, 4),
            ],
            ratio=0.09,
        )
