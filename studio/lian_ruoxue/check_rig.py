"""Exercise both IK pairs and curl controls without writing the master."""
import bpy
from pathlib import Path
from mathutils import Vector

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here/"Lian_Ruoxue_v08.blend"))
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

