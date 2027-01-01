"""Hand studies in sleeve coordinates. Lengths are in millimetres."""

import bpy
from math import cos, sin, tau, pi
from mathutils import Vector as V


def build_hands(surface, interp, paint, skin):
    nail = paint("Rose shell", "f7c0b5", 0.29)
    ivory = paint("Nail edge", "ffe3ce", 0.34)

    def volume(rows, side, name=None, nail_start=0.7):
        # Cross sections follow each phalanx. The dorsal side is flatter than the pad.
        def section(t):
            p = V(interp(rows, t)[:3])
            d = (V(interp(rows, t + 0.0005)[:3]) - V(interp(rows, t - 0.0005)[:3])).normalized()
            n = d.cross(V(side)).normalized()
            return p, n.cross(d), n

        def shell(a, t):
            p, w, n = section(t)
            width, depth = interp(rows, t)[3:]
            h = sin(a)
            if h > 0:
                h = h**0.74
            return p + w * width * cos(a) + n * depth * h

        # Closed components for the skin union, independent of the nail plates.
        n = 32
        m = 72
        start = len(verts)
        for j in range(m + 1):
            for i in range(n):
                verts.append(shell(tau * i / n, j / m))
        for j in range(m):
            for i in range(n):
                a = start + j * n + i
                b = start + j * n + (i + 1) % n
                faces.append((a, b, b + n, a + n))
        faces.append(tuple(start + i for i in reversed(range(n))))
        faces.append(tuple(start + m * n + i for i in range(n)))
        if name is None:
            return

        def plate(u, v):
            # Arched cuticle and an almond tip with a small, pale free edge.
            q = 2 * u - 1
            t = nail_start + (0.945 - nail_start) * v + (0.027 - 0.074 * v) * q * q
            angle = pi / 2 + q * (0.79 + 0.135 * sin(pi * v) - 0.19 * v**3)
            p, w, normal = section(t)
            return shell(angle, t) + normal * (0.27 + 0.29 * (1 - q * q) + 0.14 * sin(pi * v))

        surface(name + " nail", nail, lambda u, v: plate(u, v * 0.89), 24, 22, False, 0.45)
        surface(name + " free edge", ivory, lambda u, v: plate(u, 0.89 + 0.11 * v), 24, 5, False, 0.45)

    def finish(name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts, [], faces)
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.data.collections["06 | Water sleeves"].objects.link(obj)
        mesh.materials.append(skin)
        obj.scale = (0.001,) * 3
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        mesh.remesh_voxel_size = 0.49
        mesh.use_remesh_preserve_volume = True
        bpy.ops.object.voxel_remesh()
        mod = obj.modifiers.new("Soften knuckle transitions", "SMOOTH")
        mod.factor = 0.76
        mod.iterations = 16
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.data.polygons.foreach_set("use_smooth", [True] * len(obj.data.polygons))
        obj.select_set(False)
        verts.clear()
        faces.clear()

    verts, faces = [], []
    volume(
        [
            (644, 0, 1255, 21, 15),
            (669, 0, 1254, 20, 14),
            (688, 0, 1253, 23, 13),
            (708, 0, 1252, 29, 12),
            (729, 0, 1252, 31.7, 10.5),
            (739, -2, 1252, 27, 8),
            (745, -7, 1252, 18, 5),
            (751, -6, 1252, 8, 2),
        ],
        (0, 1, 0),
    )
    # Metacarpals fan gently from the wrist. Stagger the knuckles and distal curves.
    for j, (name, root, y, length, spread, drop, r) in enumerate(
        [
            ("Index", 744, -23, 74, -6, 2, 7.25),
            ("Middle", 748, -7.5, 81, -1, 0, 7.45),
            ("Ring", 745, 8, 75, 3, -4, 6.95),
            ("Little", 736, 22, 61, 13, -9, 6.15),
        ]
    ):
        rows = []
        for t, height, width, depth in [
            (-0.48, -0.2, 0.68, 0.64),
            (-0.14, 0.7, 1.17, 1.39),
            (0, 1.1, 1.09, 1.29),
            (0.14, 0.7, 0.99, 1.04),
            (0.34, 0.45, 0.91, 0.89),
            (0.45, 0.7, 0.94, 0.94),
            (0.52, 0.45, 0.88, 0.85),
            (0.65, -0.4, 0.81, 0.79),
            (0.73, -0.7, 0.81, 0.78),
            (0.78, -1, 0.76, 0.72),
            (0.87, -1.2, 0.72, 0.68),
            (0.94, -1.5, 0.62, 0.57),
            (0.982, -1.65, 0.42, 0.4),
            (1, -1.7, 0.04, 0.04),
        ]:
            rows.append(
                (
                    root + t * length,
                    y + spread * t,
                    1252 + height + drop * max(t, 0) ** 1.35,
                    width * r,
                    depth * r,
                )
            )
        volume(rows, (0, 1, 0), name, 0.695)
    volume(
        [
            (678, -9, 1250, 8, 7),
            (698, -18, 1249, 14, 10),
            (709, -27, 1248, 12, 9.2),
            (718, -34, 1248, 9.7, 8.8),
            (730, -43, 1249, 8.2, 7.7),
            (738, -48, 1250, 8.4, 7.9),
            (743, -51, 1251, 7.4, 6.5),
            (750, -55, 1253, 6.7, 5.9),
            (755, -58, 1254, 5.8, 5),
            (758, -59, 1254, 3.8, 3.5),
            (760, -60, 1254, 0.3, 0.3),
        ],
        (0.6, 1, -0.6),
        "Left thumb",
        0.63,
    )
    finish("Left hand")

    # A diagonal palm from the cuff to the index knuckle. The heel of the
    # hand bears on the handle, with space under the wrist for the pommel.
    volume(
        [
            (-645, 0, 1258, 18, 14),
            (-667, 0, 1257, 22, 17),
            (-682, 0, 1256, 21, 15),
            (-699, 1, 1254, 22.5, 15),
            (-716, 2, 1249, 27, 17),
            (-734, 1, 1243, 28, 17),
            (-752, 1, 1238, 26, 14),
            (-766, 4, 1234, 20, 11),
            (-777, 6, 1229, 12, 7),
            (-781, 7, 1226, 4, 3),
        ],
        (0, -1, 0),
    )

    # The knuckles follow an arc. Locate the main bend independently of
    # where the fingertip ends its wrap, particularly for the little finger.
    for name, base, r, high, bend, slant, end in [
        ("Index", -775, 7.7, 23, -7, -5, 2),
        ("Middle", -757, 8.15, 26, -9, -5, 5),
        ("Ring", -740, 7.35, 23, -6, -4, -3),
        ("Little", -725, 6.05, 18, 0, -3.5, -12),
    ]:
        rows = []

        def joint(dx, y, h, width, depth):
            x = base + dx
            rows.append((x, y, 1214 + 0.166 * (x + 735) + h, width * r, depth * r))

        joint(14, 0, high + 5, 1.18, 1.2)
        joint(7, 9, high + 2, 1.19, 1.22)
        joint(1, 17, high, 1.13, 1.2)
        joint(0, 19.8, high - 5, 1.07, 1.09)
        joint(0.5 * slant, 21.3 if name != "Little" else 19.6, (high + bend) * 0.5, 0.91, 0.94)
        joint(0.88 * slant, 20.8, bend + 3, 0.91, 0.96)
        joint(slant, 20.4 if name != "Little" else 19.6, bend, 1, 1.05)
        joint(slant - 0.5, 18, bend - 4, 0.91, 0.93)
        joint(slant - 1, 11, -17 if name != "Little" else -14, 0.8, 0.86)
        joint(slant, 3, -20 if name != "Little" else -18, 0.85, 0.91)
        joint(slant + 1, -3, -20 if name != "Little" else -18, 0.81, 0.83)
        # The pads rest on the back of the shaft at different heights.
        for t, w in [(0.24, 0.78), (0.48, 0.74), (0.72, 0.69), (0.88, 0.6), (0.97, 0.39), (1, 0.045)]:
            angle = 0.15 + t * (pi / 2 + end / 19 - 0.15)
            radius = 14 + 0.72 * r
            joint(slant + 1 + 2 * t, -radius * sin(angle), -radius * cos(angle), w, w)
        volume(rows, (-1, 0, 0), "Right " + name, 0.746)

    # The thumb reaches diagonally across the first two folded fingers.
    volume(
        [
            (-693, -5, 1253, 9, 9),
            (-711, -13, 1248, 13, 12),
            (-729, -21, 1239, 15, 14),
            (-743, -24, 1229, 10, 9),
            (-750, -25, 1220, 9, 8),
            (-756, -30, 1213, 9, 8.3),
            (-763, -31, 1209, 8.2, 7.3),
            (-770, -30, 1206, 7.7, 6.4),
            (-775, -30, 1204, 6.1, 5.3),
            (-778, -29, 1203, 4.3, 3.7),
            (-780, -28, 1203, 0.2, 0.2),
        ],
        (0, 0, -1),
        "Right thumb",
        0.63,
    )
    finish("Sword hand skin")
