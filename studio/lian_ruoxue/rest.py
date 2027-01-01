"""Build v06 from v05. Blender 5, background, from project root."""
import bpy
import math
import sys
from pathlib import Path
from mathutils import Vector as V, Matrix
from math import sin, cos, pi, tau

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here))
out = here.parents[1] / "docs/verification"
bpy.ops.wm.open_mainfile(filepath=str(here / "Lian_Ruoxue_v05.blend"))
scene = bpy.context.scene
bpy.context.preferences.filepaths.save_version = 0
scene.render.use_persistent_data = False
scene.cycles.samples = 5
scene.cycles.device = "CPU"
prefs = bpy.context.preferences.addons["cycles"].preferences
prefs.compute_device_type = "OPTIX"
prefs.get_devices()
for d in prefs.devices:
    d.use = d.type == "OPTIX"
    if d.use:
        scene.cycles.device = "GPU"


def clamp(x):
    return min(1, max(0, x))


def arm(p):
    x, y, z = p
    side = 1 if x > 0 else -1
    origin = V((side * 165, 0, 1310))
    return origin + Matrix.Rotation(side * 0.55, 3, "Y") @ (V(p) - origin)


def neutral(p, part, name, t):
    x, y, z = p
    if part in ("01", "02"):
        long = name in ("Wind lock", "Silk reflection")
        f = clamp((z - 1050) / 525) if long else 1
        x, y, z = Matrix.Rotation(.61 * f*f*(3-2*f), 3, "Z") @ V((x+74, y+83, z))
        if long:
            # Unwind each section by its longitudinal station, including the glints.
            x -= interp([(0,), (0,), (64,), (190,), (355,), (549,), (597,)], t)[0]
            z -= 218*t*t
            y -= 80*t*t
        if name == "Hair tie":
            x, z = x*.38, z-186*t
        return V((x,y,z))
    if part == "03":
        f = clamp((z-1040)/310)
        return V((x+74*f,y+83*f,z))
    if part == "05":
        s = 1 if x>0 else -1
        base = 60 if s<0 else -155
        if name in ("Fitted stocking", "Bound ankle", "Bound edge", "Seed pearl", "Plum petal"):
            offset = 252
            stations = [(50,0),(82,4),(102,10),(132,21),(160,30),(203,45),(272,70),
                        (355,99),(423,126),(532,181),(720,218),(934,252)]
            for (a,u),(b,v) in zip(stations, stations[1:]):
                if z <= b:
                    offset = u+(v-u)*clamp((z-a)/(b-a))
                    break
            return V((x-s*(220-offset+32*clamp(z/934)), y-base*(1-(z-50)/884),z))
        return Matrix.Rotation(-s*(.54 if s<0 else .26),3,"Z") @ V((x-340*s,y-base,z)) + V((120*s,0,0))
    if part in ("06","07"):
        x += 74
        r = clamp((abs(x)-175)/508)
        if r > .92:
            q = (r-.92)/.08
            r = .92+.08*q*(1+q-q*q)
        if x < -380:
            u = clamp((-x-380)/243)
            r = (205+243*u+345*u*u-285*u**3)/508
        if part == "07":
            r = 1
        return arm((x,y+83+204*r*r,z+r*(98 if x>0 else 40)))
    return V(p)


# Reuse the original mathematical surfaces, before the studio pose and file writes.
source = (here/"build.py").read_text(encoding="utf8")
exec(source[source.index("def interp"):source.index("sys.path.insert")])
mats = bpy.data.materials
gold, white, silver = mats["Champagne"], mats["Pearl"], mats["Moon silver"]
mist, navy, silk, blue = [mats[n] for n in ("Ice lining","Deep water","Snow silk","Cornflower brocade")]
skin, hair = mats["Peach porcelain"], mats["Midnight"]
paint = lambda name, *args: mats[name]
sizes = {
    "Cheek, temple & jaw":(112,108), "Smoky sapphire":(76,55), "Cupid bow":(32,6),
    "Flying panel":(88,18), "Bell sleeve":(44,24), "Brocade band":(44,3),
    "White wrap":(40,26), "Obi":(38,4), "Fitted stocking":(20,38),
    "Wind lock":(10,24), "Silk reflection":(4,20), "Swept crown":(48,26),
    "Coiled chignon":(40,25), "Temple sweep":(20,28), "Honed edge":(2,12),
    "Streaming waist tie":(5,26), "Satin stitch":(6,3), "Pollen":(6,2),
    "Seed pearl":(6,4), "Plum petal":(8,5), "Lash":(4,4), "Inner sleeve":(16,22),
    "Silk vamp":(16,32), "Indigo quarter":(6,32), "Bound ankle":(24,4),
    "Hem piping":(4,88), "Selvedge":(4,18), "Ribbon edge":(4,26)
}


def grid(name,mat,f,n,k,loop,part,old=None):
    a,b = sizes.get(name,(min(n,5 if n<=16 else 18), min(k,14 if k<55 else 30)))
    if name.endswith((" nail"," free edge")):
        a,b = 8,5 if "nail" in name else 2
    w = a if loop else a+1
    pts = [V(f(i/a,j/b))*.001 for j in range(b+1) for i in range(w)]
    faces = []
    uv = []
    for j in range(b):
        for i in range(a):
            v = j*w+i
            h = j*w+(i+1)%w
            faces.append((v,h,h+w,v+w))
            uv.extend([(i/a,j/b),((i+1)/a,j/b),((i+1)/a,(j+1)/b),(i/a,(j+1)/b)])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(pts,[],faces)
    mesh.materials.append(mat)
    mesh.polygons.foreach_set("use_smooth",[True]*len(faces))
    layer = mesh.uv_layers.new(name="Surface")
    layer.data.foreach_set("uv",[x for p in uv for x in p])
    if old and old.color_attributes.get("Tint"):
        col = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR",domain="POINT")
        for j in range(b+1):
            for i in range(w):
                col.data[j*w+i].color = old.color_attributes["Tint"].data[round(j*k/b)*(n+int(not loop))+round(i*n/a)].color
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj["part"] = part
    obj["rings"] = b
    obj["width"] = w
    return obj


for obj in list(scene.objects):
    collection = obj.users_collection[0]
    part = collection.name[:2]
    if part == "09":
        continue
    name = obj.name.split(".")[0]
    if part != "04" and name not in ("Left hand","Sword hand skin") and not name.endswith((" nail"," free edge")):
        mesh = obj.data
        width = mesh.polygons[0].vertices[3]
        k = len(mesh.vertices)//width-1
        n = len(mesh.polygons)//k
        assert n in (width,width-1), name
        def sample(u,t):
            p = mesh.vertices[round(t*k)*width+round(u*n)%width].co
            return neutral(p,part,name,round(t*k)/k)
        grid(name,mesh.materials[0],sample,n,k,n==width,part,mesh)
    bpy.data.objects.remove(obj,do_unlink=True)


def surface(name,mat,f,n=64,k=32,loop=True,thickness=0):
    return grid(name,mat,f,n,k,loop,collection.name[:2])


collection = next(c for c in bpy.data.collections if c.name.startswith("04"))
panels = source[source.index("def skirt("):source.index('group("05')]
panels = panels.replace("290 * flare", "0").replace("359 * t - 147 * t * t","0")
panels = panels.replace(" + 0.16 * t","").replace("145 * t * front","35 * t * front")
panels = panels.replace("42 * sin(a)","0").replace("94 * max(0, -sin(a)) ** 3","0")
panels = panels.replace(" + 50,"," ,").replace(" + 120,"," ,").replace(" + 200,"," ,")
panels = panels.replace("-331","-254").replace("-461","-315").replace("-506","-366")
panels = panels.replace("    def streamer", """
    path = [(p[0]*(1-i/6.2)*(-1 if j%2 else 1), p[1]+i*42, p[2]-i*91) for i,p in enumerate(path)]
    def streamer""")
exec(panels)

# Keep the stations and nail profiles before the high resolution voxel union.
collection = next(c for c in bpy.data.collections if c.name.startswith("06"))
hands = (here/"hands.py").read_text(encoding="utf8")
hands = hands[:hands.index("        # Closed")] + """
        label = name or ("Left palm" if rows[0][0]>0 else "Right palm")
        grid(label,skin,lambda u,t: arm(shell(tau*u,t)),12 if name else 18,18,True,"06")
""" + hands[hands.index("        if name is None:"):]
hands = hands[:hands.index("    def finish")] + "    def finish(name): pass\n" + hands[hands.index("    verts, faces"):]
exec(hands)
build_hands(lambda name,mat,f,*args: surface(name,mat,lambda u,t: arm(f(u,t)),*args),interp,paint,skin)

# Continuous shoulder, elbow and wrist sections under the bell openings.
for side in (-1,1):
    rows = [(145,1310,49),(235,1297,48),(370,1278,38),(415,1270,34),
            (438,1268,33),(510,1264,36),(618,1258,25),(668,1256,19)]
    def limb(u,t):
        x,z,r = interp(rows,t)
        return arm((side*x,r*sin(tau*u),z+r*cos(tau*u)))
    surface("Arm",skin,limb,16,28)
collection = next(c for c in bpy.data.collections if c.name.startswith("03"))
surface("Pelvis",mist,lambda u,t:(145*cos(tau*u),90*sin(tau*u),840+140*t),28,8)
for key, loc in [("Front",(0,-5,.88)),("Profile",(-5,0,.88)),("Willow Ford",(0,5,.88)),("Porcelain",(0,-3,1.538))]:
    cam = bpy.data.objects[key]
    cam.location = loc
    cam.rotation_euler = (V((0,0,loc[2]))-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.ortho_scale = .62 if key=="Porcelain" else 3.25
scene.camera = bpy.data.objects["Front"]
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(here/"Lian_Ruoxue_v06.blend"))
for key in ["Front","Profile","Willow Ford","Porcelain"]:
    scene.camera = bpy.data.objects[key]
    scene.render.filepath = str(out/("lian_rest_"+key.split()[0]+".png"))
    bpy.ops.render.render(write_still=True)


