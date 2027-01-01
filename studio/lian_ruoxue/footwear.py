"""Aligned shoe lasts and fitted calf wraps. Dimensions are in millimetres."""

from math import cos, sin, tau, exp, pi
from mathutils import Vector as V


def dress_legs(surface, line, plum, interp, silk, mist, blue, navy, gold, silver):
    for side in (-1, 1):
        base = V((340 * side, 60 if side < 0 else -155, 0))
        yaw = side * (0.62 if side < 0 else 0.34)

        def local(across, forward, height):
            return base + V(
                (across * cos(yaw) + forward * sin(yaw), across * sin(yaw) - forward * cos(yaw), height)
            )

        # The last widens over the metatarsals before converging at the toe.
        # Each station gives distance from ankle, half breadth and vamp height.
        last = [
            (-55, 0.15, 32),
            (-52, 19, 73),
            (-42, 32, 89),
            (-24, 37, 100),
            (0, 38, 107),
            (25, 36, 99),
            (53, 35, 76),
            (80, 40, 56),
            (110, 46, 46),
            (129, 45, 42),
            (155, 36, 38),
            (178, 22, 35),
            (192, 9, 31),
            (196, 0.15, 26),
        ]

        def footbed(f):
            return 9 + 17 / (1 + exp((f - 64) / 12)) + 8 * max(0, (f - 143) / 53) ** 2

        def point(t, q, z):
            f, w, _ = interp(last, t)
            return local(w * q - side * 6 * max(0, f / 196), f, z)

        def sole(u, t):
            f, w, _ = interp(last, t)
            pad = footbed(f)
            arch = 16 * max(0, min(1, (70 - f) / 40)) ** 2
            toe = 8 * max(0, (f - 143) / 53) ** 2
            a = tau * u
            q = (1 if cos(a) > 0 else -1) * abs(cos(a)) ** 0.22
            v = (1 + (1 if sin(a) > 0 else -1) * abs(sin(a)) ** 0.22) / 2
            return point(t, q * 1.045, -2 + arch + toe + v * (pad + 2 - arch - toe))

        surface("Leather sole", navy, sole, 64, 130)

        # A shallow block heel, broad at the counter with a flat contact patch.
        def heel(u, t):
            a = tau * u

            def shape(q):
                return (1 if q > 0 else -1) * abs(q) ** 0.65

            return local((29 + 4 * t) * shape(cos(a)), -11 + (33 + 3 * t) * shape(sin(a)), -2 + 23 * t)

        surface("Stacked heel", navy, heel, 64, 12)
        surface("Heel tread", navy, lambda u, t: heel(u, 0).lerp(local(0, -11, -2), t), 64, 6)
        line(gold, [heel(i / 96, 0.42) for i in range(97)], 0.9, "Heel inset")

        def upper(u, t):
            f, w, h = interp(last, t)
            a = pi * u
            return point(t, cos(a), footbed(f) - 2 + (h - footbed(f) + 2) * sin(a) ** 0.74)

        surface("Silk vamp", mist, upper, 60, 128, False, 1.6)
        for edge in (0, 1):

            def facing(u, t):
                width = 0.11 + 0.12 * exp(-(((t - 0.24) / 0.21) ** 2)) + 0.28 * max(0, (t - 0.75) / 0.25)
                p = upper(abs(edge - u * width), t)
                return p + local((1 - 2 * edge) * 1.25 * min(1, 55 * t, 55 * (1 - t)), 0, 1.25) - base

            surface("Indigo quarter", blue, facing, 18, 128, False, 1)
            line(silver, [facing(1, i / 100) for i in range(101)], 1.3, "Vamp piping")
            line(
                gold,
                [point(i / 100, 1.035 * (1 - 2 * edge), footbed(interp(last, i / 100)[0])) for i in range(101)],
                1.2,
                "Welt",
            )
        line(silver, [upper(0.5, i / 100) for i in range(47, 101)], 1.2, "Toe seam")

        # Horizontal sections keep the ankle bone and narrow tendon distinct.
        rows = [
            (50, 0, 0, 30, 32),
            (82, 4, 0, 35, 38),
            (102, 10, 1, 33, 34),
            (132, 21, 2, 29, 30),
            (160, 30, 3, 30, 32),
            (203, 45, 6, 34, 37),
            (272, 70, 11, 44, 49),
            (355, 99, 17, 55, 60),
            (423, 126, 14, 53, 55),
            (532, 181, 45, 55, 58),
            (720, 218, 26, 68, 70),
            (934, 252, 0, 75, 74),
        ]

        def wrap(u, j):
            return 122 + j * 34 + 9 * cos(tau * u + j * 2) * side

        def calf(u, z, lift=0):
            lo, hi = 0, 1
            for _ in range(13):
                t = (lo + hi) / 2
                if interp(rows, t)[0] < z:
                    lo = t
                else:
                    hi = t
            _, offset, drift, w, d = interp(rows, t)
            inset = sum(2.2 * exp(-(((z - wrap(u, j)) / 9) ** 2)) for j in range(3))
            a = tau * u
            center = V((base.x - side * offset, base.y * (1 - (z - 50) / 884) - drift, z))
            return center + V(((w + lift - inset) * cos(a), (d + lift - inset) * sin(a), 0))

        surface("Fitted stocking", silk, lambda u, t: calf(u, 50 + 882 * t**1.65), 64, 168)
        for j in range(3):

            def band(u, v):
                return calf(u, wrap(u, j) + (v - 0.5) * (13 if j == 1 else 19), 1.0 + sin(pi * v))

            surface("Bound ankle", blue if j != 1 else mist, band, 80, 10, True, 1.6)
            for v in (0, 1):
                line(gold if j == 1 else silver, [band(i / 80, v) for i in range(81)], 1.05, "Bound edge")
        plum(*band(0.75, 0.5), 12, -1)
