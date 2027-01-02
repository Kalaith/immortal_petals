"""Render the editable Master with softboxes, in a neutral standing pose."""
from math import cos, pi, sin
from pathlib import Path

import bpy
from mathutils import Matrix, Vector as V

here = Path(__file__).resolve().parent
out = here.parents[1]/"docs/verification"
bpy.ops.wm.open_mainfile(filepath=str(here/"master.blend"))
scene = bpy.context.scene
rig = bpy.data.objects["Ruoxue"]
camera = scene.camera
scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
scene.render.resolution_percentage = 100
scene.render.engine = "CYCLES"
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.cycles.device = "CPU"
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "OPTIX"
except TypeError:
    # Blender builds without OptiX can still render the sheets on the CPU.
    pass
else:
    prefs.get_devices()
    for device in prefs.devices:
        if device.type == "OPTIX":
            device.use = True
            scene.cycles.device = "GPU"

# Pose the bones once, then instance the whole rig for precise continuity.
for s, side in [(-1,"Right"), (1,"Left")]:
    for part, rotation in [
        ("UpperArm", Matrix.Rotation(-.09,3,"X") @ Matrix.Rotation(s*.52,3,"Y")),
        ("LowerArm", Matrix.Rotation(-.18,3,"X")),
        ("Hand", Matrix.Rotation(-s*.085,3,"Y"))
    ]:
        joint = rig.pose.bones[side+part]
        frame = joint.bone.matrix_local.to_3x3()
        joint.rotation_quaternion = (frame.inverted() @ rotation @ frame).to_quaternion()
    smile = rig.pose.bones[side+"Smile"]
    smile.location = smile.bone.matrix_local.to_3x3().inverted() @ V((0,-.0004,.0012+s*.0006))

actor = bpy.data.collections.new("Master")
for o in list(scene.objects):
    if "part" in o or o == rig:
        for collection in list(o.users_collection):
            collection.objects.unlink(o)
        actor.objects.link(o)

# A broad floor and a softly illuminated vertical sweep behind the four views.
stage = bpy.data.objects["Stage"]
stage.scale = (1, 1, 1)
path = [(-14,-.003)] + [(1.3+1.6*sin(j*pi/48),1.597-1.6*cos(j*pi/48)) for j in range(25)] + [(2.9,6)]
stage.data.clear_geometry()
stage.data.from_pydata([(x,y,z) for y,z in path for x in (-8,8)], [],
                      [(i,i+1,i+3,i+2) for i in range(0,2*len(path)-2,2)])
stage.data.polygons.foreach_set("use_smooth",[True]*(len(path)-1))
backdrop = stage.data.materials[0].node_tree.nodes["Principled BSDF"]
backdrop.inputs["Base Color"].default_value = (.33,.37,.41,1)
backdrop.inputs["Emission Color"].default_value = (.18,.21,.24,1)
backdrop.inputs["Emission Strength"].default_value = .65
scene.world.color = (.39,.42,.48)
camera.location = (0,-6,1.22)
camera.rotation_euler = (V((0,0,.88))-camera.location).to_track_quat("-Z","Y").to_euler()
camera.data.ortho_scale = 3.99
instances = []
for x, a in [(-1.44,0),(-.55,-pi*.5),(.319,pi),(1.36,-.23*pi)]:
    o = bpy.data.objects.new("View", None)
    o.instance_type = "COLLECTION"
    o.instance_collection = actor
    scene.collection.objects.link(o)
    o.location.x = x
    o.rotation_euler.z = a
    instances.append(o)


def render(name):
    scene.render.filepath = str(out/(name+".png"))
    bpy.ops.render.render(write_still=True)


render("master_studio")
for instance in instances[1:]:
    instance.hide_render = True
instances[0].location.x = 0
instances[0].rotation_euler.z = -.37
camera.location = (0,-4,1.58)
camera.rotation_euler = (V((0,0,1.461))-camera.location).to_track_quat("-Z","Y").to_euler()
camera.data.ortho_scale = 1.044
render("master_portrait")


def expression(name, smile, brow, lids):
    # Each study shares mesh data, with independent pose bones.
    study = bpy.data.collections.new(name)
    pose = rig.copy()
    study.objects.link(pose)
    for obj in actor.objects:
        if obj == rig or obj["part"] in ("04","05"):
            continue
        copy = obj.copy()
        copy.parent = pose
        for mod in copy.modifiers:
            if mod.type == "ARMATURE":
                mod.object = pose
        study.objects.link(copy)
    for side, s in [("Right",-1), ("Left",1)]:
        for part, lift in [("Smile",smile*(.7+.3*s)), ("Brow",brow*(.85+.15*s))]:
            joint = pose.pose.bones[side+part]
            frame = joint.bone.matrix_local.to_3x3()
            joint.location = frame.inverted() @ V((0,-.0008,lift))
            if part == "Brow":
                rotation = Matrix.Rotation(s*brow*36,3,"Y")
                joint.rotation_quaternion = (frame.inverted() @ rotation @ frame).to_quaternion()
        for part in ("Lid","Eye"):
            pose.pose.bones[side+part].scale.y = lids
    return study


camera.location = (0,-4,1.514)
camera.rotation_euler = (pi/2,0,0)
camera.data.ortho_scale = .94
for i, angle in enumerate([0,-.73,pi/2]):
    instances[i].hide_render = False
    instances[i].location.x = (i-1)*.314
    instances[i].rotation_euler.z = angle
render("master_face_angles")

instances[1].instance_collection = expression("Amused",.004,.003,.87)
instances[2].instance_collection = expression("Serious",-.001,-.002,.94)
for i, angle in enumerate([.27,0,-.41]):
    instances[i].hide_render = False
    instances[i].location.x = (i-1)*.314
    instances[i].rotation_euler.z = angle
camera.location = (0,-4,1.55)
camera.rotation_euler = (V((0,0,1.518))-camera.location).to_track_quat("-Z","Y").to_euler()
camera.data.ortho_scale = .94
render("master_studio_faces")
