"""Build the three playable hand meshes from v08 without changing the clips."""
from math import cos, exp, sin, tau
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector as V
from mathutils.bvhtree import BVHTree

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here))
from hand_forms import grip, palm, relaxed, section, thumb, thumb_base

bpy.ops.wm.open_mainfile(filepath=str(here / "Lian_Ruoxue_v08.blend"))
rig = bpy.data.objects["Ruoxue"]
sleeves = bpy.data.collections["06 | Water sleeves"]
digits = ("Index", "Middle", "Ring", "Little")
segments = ("Proximal", "Intermediate", "Distal")


def arm(sign, x, y, z):
    origin = V((165*sign, 0, 1310))
    return (origin + Matrix.Rotation(.55*sign, 3, "Y") @ (V((sign*x, y, z)) - origin)) * .001


def blend(a, b, w):
    return {a: 1-w, b: w}


def clean_mesh(mesh):
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    assert all(e.is_manifold for e in bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def tree(mesh):
    return BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices[:] for p in mesh.polygons])


def tint(mesh, values):
    attr = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
    for v, rgb in zip(attr.data, values):
        v.color = (*rgb, 1)


def swatch_uv(mesh):
    # These surfaces use vertex paint over a solid swatch. Keep neighbours
    # together instead of stretching the tile across every tiny quad. That
    # splits vertices and bleeds adjacent colours into the grazing angles.
    layer = mesh.uv_layers.new(name="Surface")
    center = sum((v.co for v in mesh.vertices), V()) / len(mesh.vertices)
    radius = max((v.co-center).length for v in mesh.vertices)
    for loop in mesh.loops:
        x, y, z = (mesh.vertices[loop.vertex_index].co-center)/radius
        layer.data[loop.index].uv = (.5 + x*.3, .5 + (y+z)*.2)


def paint_material(source, name):
    mat = bpy.data.materials[source].copy()
    mat.name = name
    nodes = mat.node_tree.nodes
    color = nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Tint"
    mat.node_tree.links.new(color.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])


def shade(mesh, surface, blush):
    # Bake short-range occlusion and warm the knuckles with a wash of rose.
    # No light direction is baked into the moving hand.
    rays = []
    for i in range(32):
        azimuth = 2.399963*i
        r = ((i+.5)/32)**.5
        rays.append(V((r*cos(azimuth), r*sin(azimuth), (1-r*r)**.5)))
    for v in mesh.vertices:
        n = v.normal
        basis = n.to_track_quat("Z", "Y").to_matrix()
        start = v.co + n*.00015
        shadow = 0
        for ray in rays:
            length = surface.ray_cast(start, basis @ ray, .016)[3]
            if length is not None:
                shadow += (1-length/.016) / len(rays)
        warmth = max(strength*exp(-(v.co-pt).length_squared/r2) for pt, r2, strength in blush)
        yield ((1-.60*shadow)*(1-.04*warmth),
               .625*(1-.91*shadow)*(1-.23*warmth),
               .500*(1-.89*shadow)*(1-.19*warmth))


class Hand:
    def __init__(self, label):
        self.label = label
        self.armed = label == "Grip"
        self.side = "Left" if label == "Free" else "Right"
        self.points, self.faces, self.weights = [], [], []
        self.plates = {}
        self.joints = {}
        self.blush = []

    def bind(self, p):
        x, y, z = p
        height = 1214 - .166*x if self.armed else 1256
        return arm(1 if self.side == "Left" else -1, x + 735, y, height + z)

    def vertex(self, p, weights):
        self.points.append(self.bind(p))
        self.weights.append(weights if self.label != "Open" else {"Hand": 1})
        return len(self.points)-1

    def bridge(self, a, b, gap=()):
        for k in range(len(a)):
            if k not in gap:
                m = (k+1) % len(a)
                self.faces.append((a[k], a[m], b[m], b[k]))

    def build(self):
        # Cut a thumb socket out of two bands on the radial edge.
        rings = []
        for i, row in enumerate(palm(self.armed)):
            if i <= 2:
                weights = blend("Twist", "Hand", (0, .1, .65)[i])
            else:
                weights = blend("Hand", "Palm", min(1, (i-3)/4))
            loop = [self.vertex(p, weights) for p in row]
            if i:
                self.bridge(rings[-1], loop, (33,34,35,0) if i in (4,5) else ())
            else:
                self.faces.append(tuple(loop))
            rings.append(loop)
        socket = [rings[i][k] for i, k in (
            (3,0),(3,1),(4,1),(5,1),(5,0),(5,35),
            (5,34),(5,33),(4,33),(3,33),(3,34),(3,35))]
        self.finger("Thumb", list(thumb(self.armed)), socket, (0,3,6))
        # The bases share a pair of edges at each web. No buried caps,
        # intersecting palm pieces or mechanical seams at the knuckles.
        perimeter = [None]*36
        for j, name in enumerate(digits):
            rows = list(grip(j) if self.armed else relaxed(j))
            root = [self.vertex(p, blend("Palm", name+"Proximal", .72)) for p in section(*rows[0])]
            if j:
                for k, m in ((0,4), (11,5), (10,6)):
                    a, b = previous[m], root[k]
                    self.points[a] = self.points[a].lerp(self.points[b], .5)
                    self.weights[a] = {"Palm": .52, digits[j-1]+"Proximal": .24, name+"Proximal": .24}
                    if self.label == "Open":
                        self.weights[a] = {"Hand": 1}
                    root[k] = a
            for k in range(5):
                perimeter[4*j+k] = root[k]
                perimeter[34-4*j-k] = root[10-k]
            if j == 0:
                perimeter[35] = root[11]
            if j == 3:
                perimeter[17] = root[5]
            previous = root
            self.finger(name, rows, root, (0,4,9))
        self.bridge(rings[-1], perimeter)
        skin = self.object("skin", "Porcelain hands")
        clean_mesh(skin.data)
        bpy.context.view_layer.objects.active = skin
        modifier = skin.modifiers.new("Round the control loops", "SUBSURF")
        modifier.levels = 1
        bpy.ops.object.modifier_move_to_index(modifier=modifier.name, index=0)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        if self.armed:
            self.contact(skin.data)
        surface = tree(skin.data)
        tint(skin.data, shade(skin.data, surface, self.blush))
        swatch_uv(skin.data)
        self.nails(surface)
        if self.label == "Open":
            skin.hide_set(True)
            skin.hide_render = True

    def contact(self, mesh):
        # Compress the soft pads against the shaft after subdivision. Leave
        # room for the raised wire at the pommel end of the grip.
        origin = V((-165, 0, 1310))
        undo = Matrix.Rotation(.55, 3, "Y")
        for v in mesh.vertices:
            x, y, z = origin + undo @ (v.co*1000-origin)
            s = -735-x
            h = z-1214+.166*s
            r = (h*h+y*y)**.5
            limit = 14 + 3*max(0, min(1, (-s-15)/9))
            if -48 < s and r < limit:
                v.co = self.bind((s, y*limit/r, h*limit/r))
        mesh.update()

    def finger(self, name, rows, loop, joints):
        bones = [name+suffix for suffix in segments]
        for i in range(0 if name == "Thumb" else 1, len(rows)):
            if i < joints[1]-1:
                weights = blend("Palm", bones[0], .6 if i == 0 else 1)
            elif i <= joints[1]+1:
                weights = blend(bones[0], bones[1], .5 + (i-joints[1])*.38)
            else:
                weights = blend(bones[1], bones[2], max(0, min(1, .5 + (i-joints[2])*.4)))
            points = list(section(*rows[i]))
            if name == "Thumb":
                if i < 2:
                    points = thumb_base(self.armed, i)
                else:
                    points = points[-1:] + points[:-1]
            next_loop = [self.vertex(p, weights) for p in points]
            self.bridge(loop, next_loop)
            loop = next_loop
        self.faces.append(tuple(loop))
        self.plates[name] = rows[-6:]
        knots = [self.bind(rows[i][0]) for i in (*joints, -1)]
        if name != "Thumb":
            knots[0] = self.bind(rows[0][0] + V((-2,-3,9) if self.armed else (-10,0,0)))
        for i, (radius, strength) in enumerate(((.013,1.2), (.009,1.45), (.008,1.3), (.011,1))):
            self.blush.append((knots[i], radius*radius, strength))
        for i, key in enumerate(bones):
            self.joints[self.side+key] = (knots[i], knots[i+1])

    def object(self, part, material):
        name = self.label + " " + part
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        mesh.materials.append(bpy.data.materials[material])
        mesh.polygons.foreach_set("use_smooth", [True]*len(mesh.polygons))
        obj = bpy.data.objects.new(name, mesh)
        sleeves.objects.link(obj)
        obj["part"] = "06"
        if self.label != "Free":
            obj["set"] = self.label
        groups = {}
        for i, weights in enumerate(self.weights):
            for key, weight in weights.items():
                if weight > 0:
                    if key not in groups:
                        groups[key] = obj.vertex_groups.new(name=self.side+key)
                    groups[key].add([i], weight, "REPLACE")
        obj.parent = rig
        obj.modifiers.new("Skin", "ARMATURE").object = rig
        self.points, self.faces, self.weights = [], [], []
        return obj

    def nails(self, surface):
        # Trace from *inside* each fingertip after smoothing so the plate
        # follows the actual pad, including where the thumb overlaps a nail.
        colors = []
        for name, rows in self.plates.items():
            start = len(self.points)
            for j, t in enumerate((0, .07, .22, .38, .56, .74, .87, .91, 1)):
                for i in range(11):
                    q = (i - 5)/5
                    cuticle = .91 if self.armed and name != "Thumb" else .36
                    fraction = cuticle + (4.34-cuticle)*t + (.51 - 1.09*t)*q*q
                    k = int(fraction)
                    p, w, n = [rows[k][h].lerp(rows[k+1][h], fraction-k) for h in range(3)]
                    angle = q*(.68 + .1*sin(t*3.14) - .14*t)
                    origin = self.bind(p)
                    direction = (self.bind(p + n*cos(angle) + w*sin(angle))-origin).normalized()
                    hit, normal, _, dist = surface.ray_cast(origin, direction, .012)
                    assert hit is not None and dist > .001, (name, fraction, dist)
                    lift = .00032 + .00026*(1-q*q)*sin(t*2.6)
                    self.points.append(hit + normal*lift)
                    self.weights.append({"Hand" if self.label == "Open" else name+"Distal": 1})
                    # Translucent pink at the bed, a narrow pale free edge.
                    pearl = exp(-((q+.39)**2/.065 + (t-.43)**2/.047))
                    edge = 1 if t >= .9 else 0
                    rose = (1-q*q)*sin(t*2.6)
                    colors.append((.88+.09*rose+.1*edge+.03*pearl,
                                   .38+.1*rose+.26*edge+.16*pearl,
                                   .37+.09*rose+.18*edge+.13*pearl))
                    if i and j:
                        a = start + 11*j + i
                        face = (a-12, a-11, a, a-1)
                        self.faces.append(face if self.side == "Right" else face[::-1])
        nail = self.object("nails", "Petal pink")
        tint(nail.data, colors)
        swatch_uv(nail.data)
        if self.label == "Open":
            nail.hide_set(True)
            nail.hide_render = True


def fit_sleeves():
    for obj in list(sleeves.objects):
        if obj.name.startswith(("Left ", "Right ")):
            bpy.data.objects.remove(obj, do_unlink=True)
        elif obj.name.startswith("Arm"):
            # Keep the forearm underneath the lining, including under twist.
            width = obj["width"]
            for i in range(0, len(obj.data.vertices), width):
                ring = obj.data.vertices[i:i+width]
                center = sum((v.co for v in ring), V())/width
                for v in ring:
                    v.co = center.lerp(v.co, .79)
        elif obj.name.startswith("Inner sleeve"):
            # Turn the lining back in under the bracelet around the wrist.
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            end = [e for e in bm.edges if e.is_boundary and abs(e.verts[0].co.x) > .5]
            rim_verts = {v for e in end for v in e.verts}
            center = sum((v.co for v in rim_verts), V())/len(rim_verts)
            rim = bmesh.ops.extrude_edge_only(bm, edges=end)
            for v in rim["geom"]:
                if isinstance(v, bmesh.types.BMVert):
                    v.co = center.lerp(v.co, .54)
            bm.to_mesh(obj.data)
            bm.free()


def fit_handle():
    # Restore the 14 mm shaft. The five-sided handle shrank when smoothed
    # in v08, leaving its three gold wraps suspended above the surface.
    handle = next(o for o in bpy.context.scene.objects if o.name.startswith("Ray skin"))
    sides = 32
    points = []
    faces = []
    for x in (-39, -34, -30, -28, -20, 0, 30, 50, 56, 70, 78):
        radius = min(14, 9+(x+39)*.6)
        for i in range(sides):
            a = tau*i/sides
            y, h = radius*cos(a), radius*sin(a)
            if x > -39:
                p = len(points)
                q = p+1 if i+1 < sides else p+1-sides
                faces.append((p-sides, p, q, q-sides))
            points.append(arm(-1, 735+x, y, 1214-.166*x+h))
    mesh = handle.data
    mesh.clear_geometry()
    mesh.from_pydata(points, [], faces)
    mesh.polygons.foreach_set("use_smooth", [True]*len(faces))
    swatch_uv(mesh)
    handle.vertex_groups.new(name="Sword").add(list(range(len(points))), 1, "REPLACE")


paint_material("Peach porcelain", "Porcelain hands")
paint_material("Rose shell", "Petal pink")
fit_sleeves()
fit_handle()
for label in ("Grip", "Free", "Open"):
    hand = Hand(label)
    hand.build()
    if label != "Open":
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="EDIT")
        for name, (head, tail) in hand.joints.items():
            bone = rig.data.edit_bones[name]
            bone.head, bone.tail = head, tail
        bpy.ops.object.mode_set(mode="OBJECT")

bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here / "Lian_Ruoxue_v09.blend"))
