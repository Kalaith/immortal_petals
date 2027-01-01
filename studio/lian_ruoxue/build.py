"""Lian Ruoxue | Willow Ford. Run with Blender 5 in background, from project root."""

import bpy
from math import sin, cos, pi, exp, sqrt, tau
from mathutils import Vector as V
from pathlib import Path
import sys

here = Path(__file__).resolve().parent
out = here.parents[1] / "docs/verification"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.render.use_persistent_data = True
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = device.type == "OPTIX"
    if any(d.use for d in prefs.devices):
        scene.cycles.device = "GPU"
except TypeError:
    pass


def paint(name, hexcode, rough=0.48, metal=0, silk=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    color = tuple((v / 255) ** 2.2 for v in bytes.fromhex(hexcode)) + (1,)
    m.diffuse_color = color
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    if silk:
        shader.inputs["Sheen Weight"].default_value = 0.22
        noise = m.node_tree.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 335
        bump = m.node_tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.12
        bump.inputs["Distance"].default_value = 0.00022
        m.node_tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        m.node_tree.links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return m


skin = paint("Peach porcelain", "ffceba", 0.56)
lip = paint("Rosewater", "cd4956")
rouge = paint("Carmine", "ac2a3e")
ink = paint("Kohl", "1a101e", 0.65)
hair = paint("Midnight", "211a23", 0.46)
gloss = paint("Indigo sheen", "483544", 0.33)
ice = paint("Glacier", "85dcff", 0.22, 0.25)
iris = paint("Lake", "32598a", 0.24)
white = paint("Pearl", "fff9f6", 0.31)
gold = paint("Champagne", "f5bd66", 0.25, 0.78)
silver = paint("Moon silver", "d1e8ff", 0.23, 0.68)
silk = paint("Snow silk", "f4f5ff", 0.42, 0, True)
mist = paint("Ice lining", "a8c4f2", 0.46, 0, True)
blue = paint("Cornflower brocade", "4665ab", 0.39, 0.08, True)
navy = paint("Deep water", "233768", 0.43, 0, True)


def group(name):
    global collection
    collection = bpy.data.collections.new(name)
    scene.collection.children.link(collection)


def surface(name, mat, f, n=64, k=32, loop=True, thickness=0):
    mesh = bpy.data.meshes.new(name)
    w = n if loop else n + 1
    points = [f(i / n, j / k) for j in range(k + 1) for i in range(w)]
    faces = []
    for j in range(k):
        for i in range(n):
            a, b = j * w + i, j * w + (i + 1) % w
            faces.append((a, b, b + w, a + w))
    mesh.from_pydata(points, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj.scale = (0.001,) * 3
    mesh.materials.append(mat)
    mesh.polygons.foreach_set("use_smooth", [True] * len(faces))
    if thickness:
        mod = obj.modifiers.new("Turned edge", "SOLIDIFY")
        mod.thickness = thickness
        mod.offset = 0
    return obj


def bead(p, r, mat, name="Seed pearl", angle=0):
    def point(u, v):
        a, b = tau * u, pi * (v - 0.5)
        x, y, z = r[0] * cos(a) * cos(b), r[1] * sin(a) * cos(b), r[2] * sin(b)
        return V(p) + V((x * cos(angle) + z * sin(angle), y, z * cos(angle) - x * sin(angle)))

    return surface(name, mat, point, 32, 20)


def interp(rows, t):
    t = max(0, min(0.99999999, t)) * (len(rows) - 1)
    i = int(t)
    t -= i
    a, b, c, d = [rows[max(0, min(len(rows) - 1, i + h))] for h in (-1, 0, 1, 2)]
    return tuple(
        y + 0.5 * t * (z - x + t * (2 * x - 5 * y + 4 * z - w + t * (3 * (y - z) + w - x)))
        for x, y, z, w in zip(a, b, c, d)
    )


def strand(name, mat, rows, axis=(0, 1, 0), ratio=1, steps=32, sides=12):
    def path(u, t):
        x, y, z, r = interp(rows, t)
        tangent = (V(interp(rows, t + 0.001)[:3]) - V(interp(rows, t - 0.001)[:3])).normalized()
        across = V(axis).cross(tangent).normalized()
        depth = tangent.cross(across)
        if mat == hair:
            r *= 1 + 0.011 * sin(23 * tau * u + 3 * t) + 0.018 * sin(9 * tau * u + 5 * t)
        return V((x, y, z)) + max(0.015, r) * (across * cos(tau * u) + depth * ratio * sin(tau * u))

    return surface(name, mat, path, sides, steps)


def line(mat, pts, r, name="Filigree"):
    return strand(name, mat, [(*p, r) for p in pts], (0.12, 0.97, 0.21), steps=max(12, len(pts) * 2), sides=8)


def plum(x, y, z, r, side):
    for i in range(5):
        a = tau * i / 5 + 0.3
        bead(
            (x + 0.54 * r * sin(a), y, z + 0.54 * r * cos(a)),
            (0.36 * r, 0.14 * r, 0.55 * r),
            white,
            "Plum petal",
            a,
        )
        bead((x + 0.31 * r * sin(a), y + side * 0.15 * r, z + 0.31 * r * cos(a)), (r * 0.055,) * 3, gold)
    bead((x, y + side * 0.11 * r, z), (r * 0.2,) * 3, gold)


sys.path.insert(0, str(here))
from portrait import sculpt

sculpt(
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
)

group("03 | Crossed hanfu")


def loft(name, mat, rows):
    def f(u, v):
        z, w, d, y = interp(rows, v)
        return (w * sin(tau * u), y - d * cos(tau * u), z)

    return surface(name, mat, f, 96, 56)


loft("Neck", skin, [(1310, 65, 62, 0), (1384, 39, 41, 0), (1431, 33, 37, 2), (1495, 41, 46, 7)])
body = [
    (909, 118, 88, 0),
    (1014, 114, 81, 0),
    (1100, 107, 82, 0),
    (1180, 134, 99, -8),
    (1243, 155, 116, -16),
    (1299, 184, 98, -6),
    (1336, 171, 77, 0),
    (1360, 115, 65, 0),
    (1382, 49, 51, 0),
]
loft("White wrap", silk, body)


def neckline(u, t):
    a = tau * u
    return (sin(a) * (55 - 10 * t), -cos(a) * (62 - 11 * t), 1363 + t * (50 - 20 * max(0, cos(a)) ** 4))


surface("Standing collar", mist, neckline, 96, 18, True, 2)
line(silver, [neckline(i / 96, 1) for i in range(97)], 2)
plum(0, -69, 1380, 12, -1)
for s in (-1, 1):
    collar = [
        (s * 28, 14, 1387, 5),
        (s * 42, -38, 1383, 15),
        (s * 45, -73, 1358, 18),
        (s * 31, -104, 1308, 21),
        (-s * 3, -140, 1245, 22),
        (-s * 52, -110, 1191, 23),
        (-s * 92, -64, 1116, 20),
        (-s * 79, -36, 1062, 10),
    ]
    if s < 0:
        collar = collar[:5] + [(6, -118, 1236, 3)]
    for j, mat in enumerate([navy, mist, silk]):
        strand(
            "Lapel",
            mat,
            [(x, y - 5 * j - 7 * (s == 1), z, r * (1 - 0.19 * j)) for x, y, z, r in collar],
            ratio=0.24,
        )
for z, w, d, h, mat in [
    (1040, 123, 94, 108, blue),
    (1041, 126, 98, 36, navy),
    (1045, 128, 100, 7, gold),
    (1092, 118, 92, 6, silver),
    (989, 129, 96, 8, mist),
]:
    loft("Obi", mat, [(z - h / 2, w + 1, d, 0), (z, w, d + 2, 0), (z + h / 2, w, d, 0)])
for side in (-1, 1):
    plum(0, side * 105, 1044, 26, side)
    for j in range(2):
        strand(
            "Sash loop",
            blue,
            [
                (0, side * 105, 1044, 7),
                (side * 58, side * 113, 1067 - j * 46, 15),
                (side * 74, side * 104, 1044, 12),
                (0, side * 110, 1044, 4),
            ],
            ratio=0.18,
        )


group("04 | Layered skirts and plum brocade")


# Angle measured from the back. The three hems catch the same gust.
def skirt(a, t, layer, lift=0):
    wave = sin(11 * a + 2 * t) + 0.41 * sin(19 * a - 3 * t)
    flare = t**1.42
    radius = 126 + 46 * t + (262 + layer * 34 + 27 * wave) * flare + lift + layer * 3
    y = 94 + 39 * t + (216 + layer * 34 + 24 * wave) * flare + lift + layer * 3
    front = max(0, -cos(a))
    drop = (
        797
        - 58 * layer
        + 42 * sin(a)
        - 94 * max(0, -sin(a)) ** 3
        - 48 * cos(4 * a + 1)
        - 21 * wave
        - 263 * front**3
    )
    y += 145 * t * front
    radius += max(0, -sin(a)) ** 3 * (359 * t - 147 * t * t)
    return V((290 * flare + radius * sin(a), 68 * flare + y * cos(a), 995 - drop * t))


for layer, mat, span in [(0, mist, pi), (1, silk, 2.75), (2, silk, 2.32), (3, blue, 0.71)]:

    def panel(u, t, h=0):
        a = (2 * u - 1) * span + 0.16 * t
        if layer == 3:
            t *= 1 - 0.14 * abs(2 * u - 1)
        return skirt(a, t, layer, h)

    surface("Flying panel", mat, panel, 144, 68, False, 2)
    for t, r, m in [(1, 3, navy if layer != 3 else silver), (0.975, 1.7, gold), (0.963, 1, mist)]:
        line(m, [panel(i / 100, t, 2) for i in range(101)], r, "Hem piping")
    for u in (0, 1):
        line(silver, [panel(u, i / 50, 2) for i in range(51)], 2, "Selvedge")
    if layer in (2, 3):

        def stitch(a, t):
            return skirt(a, t, layer, 4)

        def flower(a, t, size):
            for j in range(5):
                b = tau * j / 5

                def petal(u, v):
                    x = size * v * 0.59 * sin(tau * u)
                    y = size * (0.7 + 0.72 * v * cos(tau * u))
                    return stitch(
                        a + (x * cos(b) + y * sin(b)) / (125 + 390 * t**1.42),
                        t + (x * sin(b) - y * cos(b)) / 725,
                    )

                surface("Satin stitch", white if layer == 3 else mist, petal, 24, 9)
            surface(
                "Pollen",
                gold,
                lambda u, v: skirt(
                    a + size * v * cos(tau * u) / 1900, t + size * v * sin(tau * u) / 3100, layer, 6
                ),
                24,
                6,
            )

        if layer == 3:
            branch = [
                (-0.44, 0.755),
                (-0.18, 0.776),
                (0.04, 0.744),
                (0.23, 0.68),
                (0.31, 0.57),
                (0.46, 0.5),
                (0.52, 0.39),
            ]
            for da, dt in [(0, 0), (0.012, 0.008)]:
                line(
                    gold, [stitch(a + da, t + dt) for a, t in [interp(branch, i / 60) for i in range(61)]], 1.8
                )
            for a, t, r in [
                (-0.34, 0.75, 26),
                (-0.08, 0.784, 35),
                (0.16, 0.69, 30),
                (0.36, 0.59, 25),
                (0.45, 0.46, 16),
                (0.02, 0.635, 14),
            ]:
                flower(a, t, r)
        else:
            for s in (-1, 1):
                for j in range(7):
                    flower(s * (0.99 + j * 0.18), 0.87 + 0.03 * sin(j * 2), 14 + 4 * sin(j))


# Each tail rolls independently around its direction of travel.
for j, (mat, tail) in enumerate(
    [
        (blue, [(330, 364, 821), (549, 401, 777), (721, 389, 693), (794, 371, 588)]),
        (navy, [(352, 300, 872), (501, 324, 888), (727, 319, 793), (915, 262, 811)]),
        (mist, [(305, 224, 948), (464, 226, 873), (612, 257, 914), (684, 242, 953)]),
        (silk, [(365, 155, 988), (582, 159, 985), (804, 194, 1033), (974, 322, 932)]),
    ]
):
    path = [(25, 115 - 3 * j, 1035 + j * 5), (174, 250 - j * 39, 974 + j * 25), *tail]

    def streamer(u, t):
        center = V(interp(path, t))
        direction = (V(interp(path, t + 0.001)) - V(interp(path, t - 0.001))).normalized()
        up = direction.cross(V((0, 1, 0))).normalized()
        sideways = direction.cross(up)
        twist = t * (0.96 * sin(6 * t + j * 2) + 0.53 * j)
        across = up * cos(twist) + sideways * sin(twist)
        width = 8 + 9 * min(1, 4 * t) + 13 * sin(pi * t) + 5 * sin(8 * t + j) + j * 2
        return center + across * (2 * u - 1) * width + sideways * 4 * sin(pi * u)

    surface("Streaming waist tie", mat, streamer, 16, 96, False, 2)
    for edge in (0, 1):
        line(silver, [streamer(edge, i / 96) for i in range(97)], 1.25, "Ribbon edge")


for s in (-1, 1):
    strand(
        "Front tie",
        blue,
        [
            (0, -105, 1044, 15),
            (s * 45, -185, 910, 24),
            (s * 65 + 50, -331, 729, 27),
            (s * 97 + 120, -461, 586, 26),
            (s * 120 + 200, -506, 470 + 42 * s, 16),
        ],
        ratio=0.09,
    )


group("05 | Dancing boots")
from footwear import dress_legs

dress_legs(surface, line, plum, interp, silk, mist, blue, navy, gold, silver)


group("06 | Water sleeves")
for s in (-1, 1):

    def sleeve(u, t, h=0):
        a = tau * u
        fold = sin(7 * a + 5 * t) + 0.5 * sin(13 * a - 2 * t)
        w = (65 + 10 * sin(2 * pi * t) + 52 * t * t + fold * 6 + h) * min(1, 0.23 + t * 5)
        d = (63 + 16 * sin(2 * pi * t) + 94 * t * t + fold * 7 + h) * min(1, 0.28 + t * 4.8)
        return V(
            (s * (100 + 490 * t + 69 * t * t * cos(a)), w * sin(a), 1309 - 54 * t - 84 * t * t + d * cos(a))
        )

    surface("Bell sleeve", silk, sleeve, 96, 64, True, 2)
    for low, high, mat in [
        (0.924, 0.949, mist),
        (0.95, 0.977, blue),
        (0.32, 0.38, blue),
        (0.383, 0.395, gold),
        (0.284, 0.308, mist),
    ]:
        surface("Brocade band", mat, lambda u, v: sleeve(u, low + (high - low) * v, 3), 96, 10)
    for t in (0.319, 0.38, 0.92, 0.99):
        line(gold if t < 0.99 else navy, [sleeve(i / 100, t, 4) for i in range(101)], 2.4)
    strand(
        "Inner sleeve",
        mist,
        [(s * 148, 0, 1314, 44), (s * 397, 0, 1274, 37), (s * 620, 0, 1261, 29), (s * 672, 0, 1254, 24)],
        sides=32,
    )
    for i in range(5):
        line(
            navy if i % 2 == 0 else gold,
            [(s * (623 + i * 11), 32 * cos(a * 0.1), 1257 + 32 * sin(a * 0.1)) for a in range(64)],
            6,
        )
    strand(
        "Wrist and palm",
        skin,
        [
            (s * 630, 0, 1258, 24),
            (s * 670, 0, 1255 + (9 if s < 0 else 0), 23),
            (s * 707, 0, 1250 + (5 if s < 0 else 0), 34),
            (s * 742, 0, 1249, 30),
            (s * (758 if s < 0 else 750), 0, 1249, 0.2),
        ],
        axis=(0, 0, 1),
        ratio=0.54,
    )
    for j in range(4):
        y = -24 + j * 16
        if s > 0:
            pts = [
                (728, y, 1249, 9),
                (764, y * 1.14, 1250, 8),
                (797 - j * 3, y * 1.44, 1256 - j * 3, 6),
                (813 - 5 * j, y * 1.6, 1258 - j * 4, 4),
                (817 - 5 * j, y * 1.6, 1258 - j * 4, 0.1),
            ]
        else:
            # Index to little finger. Seat the proximal joints into the palm,
            # then curl the middle and distal phalanges around the bare grip.
            x = -750 + 17.5 * j
            z = 1233 + 0.166 * (x + 728)
            r = [9.1, 9.35, 8.65, 7.65][j]
            pts = [
                (x + 5, 3, z + 22, r * 0.9),
                (x + 1, 15, z + 18 - j, r * 1.08),
                (x, 21, z + 9 - j, r * 0.94),
                (x - 1, 22, z - 6, r),
                (x - 1, 15, z - 16, r * 0.86),
                (x, 4, z - 21, r * 0.83),
                (x + 1, -10, z - 18, r * 0.74),
                (x + 2, -18, z - 10 - j, r * 0.73),
                (x + 2, -19, z - 4 - j, 0.4),
            ]
        strand("Digit", skin, pts, axis=(1, 0, 0) if s < 0 else (0, 1, 0), steps=48, sides=24)
    thumb = [(693, -16, 1252, 13), (707, -35, 1243, 11), (731, -47, 1237, 8), (740, -48, 1235, 0.2)]
    if s < 0:
        thumb = [
            (-693, -9, 1256, 13),
            (-705, -23, 1250, 12),
            (-721, -25, 1237, 10),
            (-735, -24, 1228, 9),
            (-743, -22, 1225, 7),
            (-748, -21, 1225, 0.3),
        ]
    strand("Thumb", skin, thumb, steps=40, sides=24)


group("07 | Frost jian")


def sword(x, y=0, z=0):
    return V((-728 - x, y, 1233 - 0.166 * x + z))


line(navy, [sword(-82), sword(113)], 14, "Ray skin")
for i in (-5, -4, 3, 4, 5, 6, 7):
    line(gold, [sword(i * 14 + 5 * sin(a * 0.1), 15 * cos(a * 0.1), 15 * sin(a * 0.1)) for a in range(64)], 1.6)
for t in (-82, 104):
    bead(sword(t), (16, 21, 21), gold)
    bead(sword(t, 17), (9, 7, 9), ice)
for s in (-1, 1):
    strand(
        "Quillon",
        gold,
        [(*sword(x, 0, s * z), r) for x, z, r in [(113, 0, 17), (126, 36, 12), (116, 56, 8), (94, 65, 0.1)]],
    )
    plum(*sword(117, s * 18), 19, s)
for s in (-1, 1):
    for h in (-1, 1):

        def blade(u, t):
            taper = (1 - 0.24 * t) * min(1, (1 - t) * 10)
            return sword(127 + 955 * t, s * 6 * (1 - u) * taper, h * 23 * u * taper)

        surface("Honed edge", silver if s * h > 0 else ice, blade, 4, 100, False)
    line(white, [sword(140, s * 6), sword(930, s * 5), sword(1078)], 1.6, "Fuller")


# Turn the face toward the blade. Let the ends of the long locks trail behind.
for obj in list(bpy.data.objects):
    part = obj.users_collection[0].name[:2]
    if part in ("01", "02", "03", "06", "07"):
        for vert in obj.data.vertices:
            x, y, z = vert.co
            if part in ("01", "02"):
                # Scale the portrait about the jaw, easing back to full length at the loose ends.
                scale = 0.90
                if obj.name.startswith(("Wind lock", "Silk reflection")):
                    scale += 0.1 * min(1, max(0, (1520 - z) / 310))
                angle = -0.61
                if obj.name.startswith(("Wind lock", "Silk reflection")):
                    fade = max(0, min(1, (z - 1050) / 525))
                    angle *= fade * fade * (3 - 2 * fade)
                x, y, z = x * scale, y * scale, 1434 + (z - 1434) * scale
                x, y = x * cos(angle) - y * sin(angle), y * cos(angle) + x * sin(angle)
            lean = min(1, max(0, (z - 1040) / 310)) if part == "03" else 1
            reach = 0
            if part == "06":
                reach = max(0, min(1, (abs(x) - 175) / 508))
            if part == "07":
                reach = 1
            vert.co = (x - 74 * lean, y - 83 * lean - 204 * reach**2, z - reach * (98 if x > 0 else 40))
        obj.data.update()


group("09 | Studio")
scene.world = bpy.data.worlds.new("Cloud light")
scene.world.color = (0.38, 0.46, 0.63)


def aim(o, p):
    o.rotation_euler = (V(p) - o.location).to_track_quat("-Z", "Y").to_euler()


def camera(name, loc, target, width):
    data = bpy.data.cameras.new(name)
    data.type = "ORTHO"
    data.ortho_scale = width
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    obj.location = loc
    aim(obj, target)
    return obj


cams = {
    "boots": camera("Footwork", (-1.68, -3.0, 0.82), (0, -0.11, 0.18), 1.24),
    "heel": camera("Heel", (-2.5, 1.5, 0.48), (-0.34, -0.02, 0.13), 0.56),
    "grip": camera("Sword hand", (-1.33, 1, 1.01), (-0.816, -0.284, 1.2), 0.43),
    "portrait": camera("Porcelain", (-1.8, -2.6, 1.57), (-0.074, -0.083, 1.505), 0.91),
    "front": camera("Front", (0, -5, 1.46), (-0.31, 0, 0.87), 3.44),
    "rear": camera("Willow Ford", (0.52, 5, 2.55), (-0.33, 0, 0.88), 3.5),
    "angle": camera("Three quarter", (0.23, -3, 1.59), (-0.074, -0.083, 1.505), 0.87),
    "side": camera("Profile", (-5, -0.45, 1.54), (0, 0, 0.88), 3.45),
}
for loc, power, rgb, size in [
    ((-2, -3, 3.6), 210, (1, 0.83, 0.74), 2.8),
    ((1, 2, 3), 260, (0.72, 0.87, 1), 2),
    ((2, -1, 2), 65, (0.78, 0.85, 1), 2),
]:
    light = bpy.data.lights.new("Softbox", "AREA")
    light.energy, light.color, light.size = power, rgb, size
    obj = bpy.data.objects.new("Softbox", light)
    collection.objects.link(obj)
    obj.location = loc
    aim(obj, (0, 0, 1))
floor = paint("Slate", "74869e")
surface("Stage", floor, lambda u, v: (40000 * u - 20000, 40000 * v - 20000, -2), 2, 2, False)
orbit = camera("Turntable", (0, 5, 2), (0, 0, 0.87), 4.16)
scene.frame_end = 288
scene.render.fps = 24
for frame in range(1, 291):
    angle = tau * (frame - 1) / 288
    orbit.location = (5 * sin(angle), 5 * cos(angle), 2)
    orbit.rotation_euler = (1.348, 0, pi - angle)
    orbit.keyframe_insert("location", frame=frame)
    orbit.keyframe_insert("rotation_euler", frame=frame)
scene.frame_set(1)
scene.camera = cams["rear"]
scene.render.filepath = "//renders/lian_"
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.overlay.show_overlays = False
            space.shading.color_type = "MATERIAL"
            space.region_3d.view_perspective = "CAMERA"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here / "Lian_Ruoxue_v03.blend"))
views = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
for view in views:
    scene.camera = cams[view]
    scene.render.filepath = str(out / f"lian_studio_{view}.png")
    bpy.ops.render.render(write_still=True)
