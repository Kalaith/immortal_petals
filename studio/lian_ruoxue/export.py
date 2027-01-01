"""Export an edited v07 without saving any runtime reductions into the file."""
import bpy
import numpy as np
from pathlib import Path

here = Path(__file__).resolve().parent
out = here.parents[1]/"assets/characters/lian_ruoxue"
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.open_mainfile(filepath=str(here/"Lian_Ruoxue_v07.blend"))
scene = bpy.context.scene
rig = bpy.data.objects["Ruoxue"]
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="POSE")
for pb in rig.pose.bones:
    for c in list(pb.constraints):
        pb.constraints.remove(c)
bpy.ops.object.mode_set(mode="EDIT")
for joint in list(rig.data.edit_bones):
    if not joint.use_deform:
        rig.data.edit_bones.remove(joint)
bpy.ops.object.mode_set(mode="OBJECT")

# Repeating, padded fabric swatches. Face colour is vertex painted over white.
atlas = np.ones((512,512,4),dtype=np.float32)
tiles = {}
sets = {}
for o in list(scene.objects):
    if "part" not in o:
        continue
    o.hide_set(False)
    o.hide_render = False
    m = o.data
    mat = m.materials[0]
    painted = m.color_attributes.get("Tint")
    if mat.name not in tiles:
        i = len(tiles)
        assert i<64
        tiles[mat.name] = i
        tile = atlas[i//8*64:i//8*64+64,i%8*64:i%8*64+64]
        shader = mat.node_tree.nodes.get("Principled BSDF")
        if not painted:
            tile[:,:,:3] = mat.diffuse_color[:3]
        tile[:,:,3] = shader.inputs["Roughness"].default_value
        if shader.inputs["Sheen Weight"].default_value>0:
            u,v = np.indices((64,64))
            tile[:,:,:3] *= (1-.032*((u+v)%3))[:,:,None]
    i = tiles[mat.name]
    layer = m.uv_layers.active
    uv = np.empty(len(m.loops)*2,dtype=np.float32)
    layer.data.foreach_get("uv",uv)
    uv.reshape(-1,2)[:] = (uv.reshape(-1,2)*54+5+[64*(i%8),64*(i//8)])/512
    layer.data.foreach_set("uv",uv)
    if not painted:
        painted = m.color_attributes.new(name="Tint", type="FLOAT_COLOR",domain="POINT")
        painted.data.foreach_set("color",np.ones(len(m.vertices)*4,dtype=np.float32))
    m.materials.clear()
    sets.setdefault(o.get("set","Costume"),[]).append(o)
img = bpy.data.images.new("Brocade",width=512,height=512,alpha=True,float_buffer=True)
img.alpha_mode = "CHANNEL_PACKED"
img.pixels.foreach_set(atlas.flatten())
img.filepath_raw = str(out/"brocade.png")
img.file_format = "PNG"
img.save()

bpy.ops.object.select_all(action="DESELECT")
for label,group in sets.items():
    for obj in group:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = group[0]
    bpy.ops.object.join()
    obj = group[0]
    obj.name = label
    obj.data.name = label
    obj.data.color_attributes.active_color = obj.data.color_attributes["Tint"]
    print(label,len(obj.data.vertices))
    obj.select_set(False)
for group in sets.values():
    group[0].select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=str(out/"ruoxue.glb"),use_selection=True,
    export_format="GLB",export_materials="NONE",export_animations=False,
    export_vertex_color="ACTIVE",export_active_vertex_color_when_no_material=True,
    export_tangents=False,export_yup=True)

