"""v08 detail pass over v07. Preserve v07 as the control cage."""
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector as V

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here/"Lian_Ruoxue_v07.blend"))
scene = bpy.context.scene
rig = bpy.data.objects["Ruoxue"]
for o in list(scene.objects):
    if "part" not in o:
        continue
    label = o.name.split(".")[0]
    if o["part"]=="06":
        mid = sum((v.co for v in o.data.vertices),V())/len(o.data.vertices)
        # A bracelet is rigid. The gold braid on the sleeve moves with its fabric.
        if label=="Filigree" and .535 < abs(mid.x) < .59 and mid.z>0.97:
            o.vertex_groups.clear()
            key = ("Left" if mid.x>0 else "Right")+"Twist"
            o.vertex_groups.new(name=key).add(list(range(len(o.data.vertices))),1,"REPLACE")
        if label.startswith(("Right ","Left ")) and not label.endswith((" nail"," free edge","palm")):
            # Keep the knuckle and distal stations, round the cross sections.
            hidden = o.hide_get()
            o.hide_set(False)
            bpy.context.view_layer.objects.active = o
            mod = o.modifiers.new("Finger loops","SUBSURF")
            mod.levels = 1
            bpy.ops.object.modifier_move_to_index(modifier=mod.name,index=0)
            bpy.ops.object.modifier_apply(modifier=mod.name)
            for v in o.data.vertices:
                total = sum(g.weight for g in v.groups)
                assert total>.99 and len(v.groups)<=4
            o.hide_set(hidden)
        if label.startswith(("Right ","Left ")) and not label.endswith((" nail"," free edge")):
            bm = bmesh.new()
            bm.from_mesh(o.data)
            boundary = [e for e in bm.edges if e.is_boundary]
            bmesh.ops.holes_fill(bm,edges=boundary,sides=0)
            bm.to_mesh(o.data)
            bm.free()
    if label=="Ray skin" or label=="Quillon":
        bpy.context.view_layer.objects.active = o
        mod = o.modifiers.new("Gold finish","SUBSURF")
        mod.levels = 1
        bpy.ops.object.modifier_move_to_index(modifier=mod.name,index=0)
        bpy.ops.object.modifier_apply(modifier=mod.name)

# Make the curl / IK switches easy to locate together on each hand and foot.
for side in ("Right","Left"):
    for end,limb in [("Wrist","Arm"),("Heel","Leg")]:
        target = rig.pose.bones[side+end]
        target["IK"] = 0.0
        target.id_properties_ui("IK").update(min=0,max=1,description="0 FK, 1 IK")
        target.bone.color.palette = "THEME04"
        ik = rig.pose.bones[side+"Lower"+limb].constraints[0]
        driver = ik.driver_add("influence").driver
        driver.type = "AVERAGE"
        var = driver.variables.new()
        var.targets[0].id = rig
        var.targets[0].data_path = target.path_from_id()+'["IK"]'
    for key in ["Curl","ElbowPole","KneePole"]:
        rig.pose.bones[side+key].bone.color.palette = "THEME03"
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here/"Lian_Ruoxue_v08.blend"))
# Render the rigged hand from opposite sides without storing camera overrides.
cam = bpy.data.objects["Sword hand"]
scene.camera = cam
center = rig.data.bones["Sword"].head_local
for i,d in enumerate([(.12,.75,.3),(-.24,-.75,-.2)]):
    cam.location = center+V(d)
    cam.rotation_euler = (-V(d)).to_track_quat("-Z","Y").to_euler()
    cam.data.ortho_scale = .37
    scene.render.filepath = str(here.parents[1]/f"docs/verification/lian_rig_grip_{i}.png")
    bpy.ops.render.render(write_still=True)
