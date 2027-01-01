"""Export an edited v09 without saving any runtime reductions into the file."""
import bpy
import sys
import numpy as np
from pathlib import Path

here = Path(__file__).resolve().parent
character = sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "lian_ruoxue"
out = here.parents[1]/"assets/characters"/character
source = here/"Lian_Ruoxue_v09.blend" if character=="lian_ruoxue" else here.parent/"cast"/(character+".blend")
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.open_mainfile(filepath=str(source))
scene = bpy.context.scene
rig = bpy.data.objects["Ruoxue"]
bpy.context.view_layer.objects.active = rig
rig.animation_data_clear()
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
    layer = m.uv_layers.active or m.uv_layers.new(name="Surface")
    uv = np.empty(len(m.loops)*2,dtype=np.float32)
    layer.data.foreach_get("uv",uv)
    uv.reshape(-1,2)[:] = (uv.reshape(-1,2)*54+5+[64*(i%8),64*(i//8)])/512
    layer.data.foreach_set("uv",uv)
    if not painted:
        painted = m.color_attributes.new(name="Tint", type="FLOAT_COLOR",domain="POINT")
        values = np.ones((len(m.vertices),4),dtype=np.float32)
        if o["part"]=="04":
            values[:,3] = 0.0
        painted.data.foreach_set("color",values.flatten())
    m.materials.clear()
    sets.setdefault(o.get("set","Costume"),[]).append(o)
# Encode channels independently. Blender colour management otherwise unpremultiplies
# the albedo using roughness, clipping the silk, skin and gold highlights.
import struct
import zlib


def chunk(tag, payload):
    return struct.pack(">I",len(payload))+tag+payload+struct.pack(">I",zlib.crc32(tag+payload))


atlas[:,:,:3] **= (1/2.2)
pixels = (atlas[::-1]*255).round().astype(np.uint8)
rows = b"".join(b"\0"+row.tobytes() for row in pixels)
(out/"brocade.png").write_bytes(b"\x89PNG\r\n\x1a\n"+
    chunk(b"IHDR",struct.pack(">IIBBBBB",512,512,8,6,0,0,0))+
    chunk(b"IDAT",zlib.compress(rows,9))+chunk(b"IEND",b""))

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
bpy.ops.export_scene.gltf(filepath=str(out/("ruoxue.glb" if character=="lian_ruoxue" else character+".glb")),use_selection=True,
    export_format="GLB",export_materials="NONE",export_animations=False,
    export_vertex_color="ACTIVE",export_active_vertex_color_when_no_material=True,
    export_tangents=False,export_yup=True)
