"""Check the hands, IK pairs and curl controls without writing the master."""
import bmesh
import bpy
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def surface(obj, faces=None):
    if faces is None:
        faces = obj.data.polygons
    return BVHTree.FromPolygons([v.co for v in obj.data.vertices], [p.vertices[:] for p in faces])


def check_skin(label):
    obj = bpy.data.objects[label+" skin"]
    nails = bpy.data.objects[label+" nails"]
    # One continuous skin from the cuff to all five fingertips.
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    assert all(e.is_manifold for e in bm.edges), label+" open seam"
    todo = [next(iter(bm.verts))]
    while todo:
        v = todo.pop()
        if not v.tag:
            v.tag = True
            todo.extend(e.other_vert(v) for e in v.link_edges)
    assert all(v.tag for v in bm.verts), label+" detached skin"
    bm.free()
    skin = surface(obj)
    for i, j in skin.overlap(skin):
        a, b = obj.data.polygons[i], obj.data.polygons[j]
        assert set(a.vertices).intersection(b.vertices), (label,"intersecting skin",i,j)
    assert not skin.overlap(surface(nails)), label+" nail clips skin"
    assert all(skin.find_nearest(v.co)[3] < .0007 for v in nails.data.vertices), label+" loose nail"


def check_grip():
    grip = bpy.data.objects["Grip skin"]
    nails = bpy.data.objects["Grip nails"]
    handle = surface(next(o for o in bpy.context.scene.objects if o.name.startswith("Ray skin")))
    # Measure against the handle faces in the bind pose, allowing for facet edges.
    gaps = {}
    thumb = set()
    for v in grip.data.vertices:
        key = grip.vertex_groups[max(v.groups, key=lambda g: g.weight).group].name
        if key.startswith("RightThumb"):
            thumb.add(v.index)
        if key == "RightTwist":
            continue
        pos, normal, _, distance = handle.find_nearest(v.co)
        assert (v.co-pos).dot(normal) > -.0002, (key,"through handle")
        gaps[key] = min(distance, gaps.get(key, 1))
    for key in ["Palm", "IndexIntermediate", "MiddleIntermediate", "RingIntermediate", "LittleIntermediate"]:
        assert gaps["Right"+key] < .0003, key+" off the grip"
    pad = surface(grip, [p for p in grip.data.polygons if all(i in thumb for i in p.vertices)])
    for digit in ["Index", "Middle"]:
        group = nails.vertex_groups["Right"+digit+"Distal"].index
        distance = min(pad.find_nearest(v.co)[3] for v in nails.data.vertices if v.groups[0].group == group)
        assert distance < .0005, "loose thumb over "+digit
    print("Hand skin, nails and grip contact passed")


here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here/"Lian_Ruoxue_v09.blend"))
for label in ("Grip", "Open", "Free"):
    check_skin(label)
check_grip()
rig = bpy.data.objects["Ruoxue"]
pose = rig.pose.bones
assert sum(b.use_deform for b in rig.data.bones)==119
for o in bpy.context.scene.objects:
    if "part" not in o:
        continue
    for v in o.data.vertices:
        assert 1<=len(v.groups)<=4 and abs(1-sum(g.weight for g in v.groups))<.001,o.name
        assert all(rig.data.bones[o.vertex_groups[g.group].name].use_deform for g in v.groups)
for p,sign in [("Left",1),("Right",-1)]:
    for name,limb,offset in [
        ("Wrist","Arm",(-.065*sign,-.10,.055)),
        ("Heel","Leg",(0,-.08,.09))
    ]:
        control = pose[p+name]
        joint = pose[p+"Lower"+limb]
        control["IK"] = 1.0
        rig.update_tag()
        bpy.context.view_layer.update()
        mat = control.matrix.copy()
        mat.translation += Vector(offset)
        control.matrix = mat
        bpy.context.view_layer.update()
        error = (joint.tail-control.head).length
        print(p,name,"IK miss (m)",error)
        assert error<.003
        control["IK"] = 0.0
        rig.update_tag()
        bpy.context.view_layer.update()
    index = pose[p+"IndexDistal"]
    start = index.tail.copy()
    pose[p+"Curl"].rotation_mode = "XYZ"
    pose[p+"Curl"].rotation_euler.x = .2
    bpy.context.view_layer.update()
    assert (index.tail-start).length>.001
print("Rig checks passed")

