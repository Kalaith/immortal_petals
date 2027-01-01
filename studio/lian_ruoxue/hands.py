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

    volume(
        [
            (-646, 0, 1258, 19, 14),
            (-672, 0, 1260, 20, 14),
            (-691, 1, 1259, 22, 13),
            (-708, 3, 1257, 24, 11),
            (-731, 4, 1255, 23, 10),
            (-747, 5, 1252, 19, 9),
            (-755, 6, 1250, 9, 4),
        ],
        (0, -1, 0),
    )
    for j, (name, x, r) in enumerate(
        [("Index", -749, 7.7), ("Middle", -732, 7.9), ("Ring", -715.3, 7.35), ("Little", -699.5, 6.55)]
    ):
        z = 1233 + 0.166 * (x + 728)
        rows = []
        for dx, y, h, w in [
            (5, 4, 22, 1.23),
            (2, 13, 20, 1.29),
            (0, 18, 16, 1.14),
            (-0.4, 20.5, 7, 0.98),
            (-1, 21.5, -3, 0.91),
            (-1.3, 21, -8, 1),
            (-1.5, 18, -12, 0.9),
            (-1, 9, -18, 0.82),
            (0, 1, -20, 0.84),
            (1, -6, -18.5, 0.76),
            (1.7, -13, -15, 0.71),
            (2, -17, -11, 0.64),
            (2, -18, -8, 0.47),
            (2, -18, -6, 0.05),
        ]:
            rows.append(
                (
                    x + dx + (1.5 - j) * 0.12 * min(1, max(0, (18 - h) / 22)),
                    y,
                    z + h - j * 0.35 + (0.5 - j) * 1.1 * max(0, h / 22),
                    w * r,
                    w * r * 1.02,
                )
            )
        volume(rows, (-1, 0, 0), "Right " + name, 0.716)
    volume(
        [
            (-681, -6, 1259, 12, 10),
            (-700, -13, 1254, 13, 11),
            (-711, -20, 1249, 11, 10),
            (-720, -23, 1242, 9, 8),
            (-726, -24, 1236, 8, 7),
            (-732, -25, 1231, 8.5, 7.6),
            (-737, -25, 1228, 7.7, 6.6),
            (-743, -24, 1225, 7.2, 6),
            (-749, -23, 1224, 6, 5),
            (-752, -22, 1224, 4, 3.7),
            (-754, -21, 1224, 0.2, 0.2),
        ],
        (0, 0, -1),
        "Right thumb",
        0.63,
    )
    finish("Sword hand skin")
