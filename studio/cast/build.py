from pathlib import Path
import sys
import bpy
from math import sin, cos, pi, tau, exp
from mathutils import Vector as V

here = Path(__file__).resolve().parent
who = sys.argv[sys.argv.index("--")+1]
hong, su, mei, master = [who == n for n in ("hong", "su", "mei", "master")]
bpy.ops.wm.open_mainfile(filepath=str(here.parent/"lian_ruoxue/Lian_Ruoxue_v09.blend"))
scene = bpy.context.scene
rig = bpy.data.objects["Ruoxue"]
# Robe, lining, belt, binding, piping, metal, stone, hair, highlights, iris.
palettes = {
    "hong": "b11d27 571828 d78423 341421 ffc35a e49b37 ff5220 241319 633035 ce6b26",
    "su": "f4f0d8 82c9ab 226657 184c47 52aaa0 e0ba69 31bb8e 38252a 70473b 31966b",
    "mei": "447966 f8e6bd a6332a 692424 eec586 d49649 de4931 301d19 6f4134 834822",
    "master": "69727f 3f4858 313546 262932 b39260 c9a86a 766047 918b87 d6d0be 54606c"
}
def rgb(code):
    return tuple((v/255)**2.2 for v in bytes.fromhex(code))

colors = list(map(rgb,palettes[who].split()))
materials = ["Snow silk","Ice lining","Cornflower brocade","Deep water","Moon silver",
             "Champagne","Glacier","Midnight","Indigo sheen"]
for name, color in zip(materials,colors):
    mat = bpy.data.materials[name]
    mat.diffuse_color = (*color,1)
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color,1)

def tailor(o):
    part, n = o["part"], o.name
    mat = o.data.materials[0].name
    if part == "07" or (part=="06" and n.startswith("Grip") and (master or mei)):
        return False
    if part == "02":
        if mat not in materials[7:] and not (hong and n.startswith("Hair tie")):
            return False
        if n.startswith(("Flyaway","Filigree","Coiled","Behind","Silk reflection")):
            return False
        if n.startswith("Wind") and (mei or master):
            return False
    if master and (part=="01" and mat in ("Glacier","Moon silver","Pearl","Carmine","Rosewater")
                   or n.startswith(("Plum petal","Seed pearl","Satin stitch","Sash loop","Pollen","Lash."))):
        return False
    if master and n.startswith("Cheek"):
        for point in o.data.color_attributes["Tint"].data:
            r,g,b,_ = point.color
            point.color = (.73*r,.46*r+.1*g,.34*r+.1*b,1)
    if master and n.startswith("Brow"):
        o.data.materials[0] = bpy.data.materials["Midnight"]
    if su and n.startswith("Free"):
        o["set"] = "Open"
    if n.startswith("Arm"):
        o.data.materials[0] = bpy.data.materials["Deep water" if hong else "Ice lining"]
    if hong and part=="05" and mat=="Snow silk":
        o.data.materials[0] = bpy.data.materials["Deep water"]
    if hong and n.startswith("Hair tie"):
        o.data.materials[0] = bpy.data.materials["Snow silk"]
    if n.startswith("Smoky"):
        for point in o.data.color_attributes["Tint"].data:
            r,g,b,_ = point.color
            if b>r*2 and g>r*1.5:
                point.color = (*(v*b*2.6 for v in colors[9]),1)
    if hong and o.data.materials[0].name.startswith(("Peach","Porcelain")):
        tint = o.data.color_attributes.get("Tint")
        if tint:
            for p in tint.data:
                r,g,b,a = p.color
                p.color = (r*.88,g*.72,b*.66,a)
        else:
            o.data.materials[0].diffuse_color = (.86,.49,.35,1)
    for v in o.data.vertices:
        x,y,z = v.co
        if part=="01" or part=="02" and z>1.48 and not n.startswith("Wind"):
            # Apply the same facial field to the painted eyes, lids and cheeks.
            width, jaw, tilt, brow, lip = {
                "hong": (1.04,.09,.003,.003,.002),
                "su": (.97,-.04,-.001,.001,0),
                "mei": (1.07,.1,-.002,-.001,.004),
                "master": (1.09,.19,0,-.003,0)
            }[who]
            low = max(0,min(1,(1.52-z)/.08))
            v.co.x *= width+jaw*low
            v.co.z += (abs(x)/.04-.6)*tilt*exp(-((z-1.534)/.023)**2)
            v.co.z += lip*min(1,abs(x)/.018)*exp(-((z-1.468)/.013)**2)
            if n.startswith("Brow"):
                v.co.z += brow*(abs(x)/.024-1)
            if su:
                v.co.z += .07*(z-1.53)
            if master and n.startswith("Brow"):
                v.co.z += 1.6*(z-1.549)
                v.co.y -= .004
            if master:
                v.co.z -= .003*exp(-((z-1.53)/.015)**2)
            if mei and n.startswith("Temple"):
                v.co.z -= .014*max(0,1-abs(x)/.07)
                v.co.x += .005
            if hong and n.startswith("Temple"):
                v.co.z += .012*(1-abs(x)/.1)
        elif part=="02" and n.startswith("Wind"):
            t = min(1,max(0,(1.615-z)/.8))
            v.co = (x*(.55 if hong else .86),y+.044*sin(t*pi),
                    1.615-(1.615-z)*(.72 if hong else .55)+(.05 if hong else 0)*(1-t))
        elif part=="04":
            t = min(1,max(0,(1-z)/.85))
            scale, drop = (.48,.68) if hong else (.64,.96) if mei or master else (.9,1)
            v.co = (x*(1-scale_factor(t,scale)),y*(1-scale_factor(t,scale)),
                    1-(1-z)*drop + (.11*t*exp(-(x/.13)**2) if hong and y<0 else 0))
        elif part=="03" and (master or hong):
            v.co.x *= 1.12 if hong else 1.24
            if master:
                v.co.y *= 1.12-.16*exp(-((z-1.25)/.075)**2)
        elif part=="06" and mat in materials and (hong or mei):
            v.co.y *= .65 if hong else .8
    return True

def scale_factor(t,scale):
    return (1-scale)*min(1,t*2)

for o in list(scene.objects):
    if "part" in o and not tailor(o):
        bpy.data.objects.remove(o,do_unlink=True)

# Parametric strips with a rigid or accessory bone in the same bind space.
def grid(name,material,f,m=32,k=12,bone="Head",group=None):
    mesh = bpy.data.meshes.new(name)
    points = [f(i/m,j/k) for j in range(k+1) for i in range(m+1)]
    faces = [(a,a+1,a+m+2,a+m+1) for j in range(k) for a in range(j*(m+1),j*(m+1)+m)]
    mesh.from_pydata(points,[],faces)
    layer = mesh.uv_layers.new(name="Surface")
    for corner in mesh.loops:
        j,i = divmod(corner.vertex_index,m+1)
        layer.data[corner.index].uv = (i/m,j/k)
    mesh.polygons.foreach_set("use_smooth",[True]*len(faces))
    mesh.materials.append(bpy.data.materials[materials[material] if isinstance(material,int) else material])
    o = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(o)
    o.parent = rig
    o["part"] = "07" if group else "08"
    if group:
        o["set"] = group
    o.vertex_groups.new(name=bone).add(list(range(len(points))),1,"REPLACE")
    o.modifiers.new("Deform","ARMATURE").object = rig

def bead(name,mat,p,r,bone="Head"):
    grid(name,mat,lambda u,t: V(p)+V((r[0]*cos(tau*u)*sin(pi*t),
         r[1]*sin(tau*u)*sin(pi*t),-r[2]*cos(pi*t))),24,14,bone)

def tube(name,mat,a,b,r,bone="Head",group=None):
    d = V(b)-V(a)
    x = d.orthogonal().normalized()*r
    y = d.normalized().cross(x)
    grid(name,mat,lambda u,t: V(a)+d*t+x*cos(tau*u)+y*sin(tau*u),16,2,bone,group)

if mei or su:
    for s in (-1,1):
        for i in range(4):
            def loop(u,t):
                a = tau*t
                b = tau*u
                radius = .021+.002*cos(7*b+3*a)
                return (s*(.079+(.034+radius*cos(b))*cos(a)+i*.004),
                        .046+radius*sin(b)+.023*sin(a)-i*.007,
                        (1.578 if mei else 1.627)+((.045 if mei else .065)+radius*cos(b))*sin(a))
            grid("Silk coil",7,loop,32,60)
        tube("Hair stick",5,(s*.047,.006,1.57),(s*.157,-.012,1.63),.003)
        bead("Jade finial",6,(s*.149,-.011,1.626),(.009,.009,.012))
        for j in range(5):
            a = tau*j/5
            bead("Blossom",6 if mei else "Pearl",(s*.103+.013*cos(a),-.006,1.591+.013*sin(a)),(.01,.008,.01))
        bead("Pollen",5,(s*.103,-.016,1.591),(.009,.005,.009))
if mei:
    # Short bib and contrast binding.
    for edge in (False,True):
        def apron(u,t):
            a = (u-.5)*1.62
            q = .57+.018*t if edge else .58*t
            return ((.144+.26*q)*sin(a),-(.115+.305*q)*cos(a)-.006*cos(16*a)*q, .992-q+.04*q*a*a)
        grid("Tea apron",5 if edge else 1,apron,64,18,"Hips")
if su:
    for s in (-1,1):
        for i in range(6):
            bead("Kingfisher collar",4 if i%2 else 1,(s*(.063+i*.017),-.078+i*.006,1.339-i*.006),
                 (.026,.014,.035-i*.002),"Chest")
if hong:
    for side in [-1,1]:
        shin = "RightLowerLeg" if side<0 else "LeftLowerLeg"
        for i in range(3):
            grid("Greave binding",5 if i!=1 else 0,lambda u,t:
                 (side*.108+.059*cos(tau*u),-.017+.064*sin(tau*u),
                  .334+.014*i+.014*t+.016*cos(2*tau*u)),40,3,shin,"Legs")
    bead("High knot",7,(0,.081,1.64),(.055,.056,.058))
    bead("Scarlet tie",0,(0,.108,1.64),(.058,.018,.055))
    bead("Flame",0,(0,-.085,1.561),(.004,.004,.01))
    for s in (-1,1):
        for i in range(3):
            for rim in (0,1):
                def plate(u,t):
                    a = tau*u
                    b = (1.37+.13*t if rim else 1.42*t)
                    return (s*(.184+i*.025+.103*cos(a)*sin(b)),.121*sin(a)*sin(b),
                            1.326-.04*i+.066*cos(b)-.02*cos(a))
                grid("Phoenix pauldron",5 if rim else (0 if i!=1 else 3),plate,44,14,
                     "RightUpperArm" if s<0 else "LeftUpperArm")
    for i in range(4):
        for j in range(-6,7):
            a = j*.216
            for rim in (0,1):
                def lamella(u,t):
                    b = a+(u-.5)*.209
                    q = .91+.09*t if rim else t
                    r = .169-.007*i+.008*q
                    return (r*sin(b),-(r-.023)*cos(b),1.244-.037*i-.05*q+.01*(2*u-1)**2)
                grid("Laced scale",5 if rim else (3 if i%2 else 0),lamella,8,4,"Spine")
            bead("Rivet",5,((.174-.007*i)*sin(a),-(.151-.007*i)*cos(a),1.227-.037*i),(.004,)*3,"Spine")
if master:
    for j in range(1,17):
        r = .018*j
        grid("Reed band",4,lambda u,t: ((r+.001*cos(tau*t))*cos(tau*u),
             (r+.001*cos(tau*t))*sin(tau*u),1.729-.59*r+.006*sin(9*tau*u)*r+.0012*sin(tau*t)),96,5)
    for i in range(4):
        def straw(u,t):
            a = tau*u
            r = (.005+.315*t if i==0 else [.32,.301,.123][i-1]+.006*cos(tau*t))
            return (r*cos(a),r*sin(a),1.727-.59*r+.006*sin(9*a)*r+
                    (.001*cos(96*a)+.001*cos(300*r) if i==0 else .007*sin(tau*t)))
        grid("Woven reed",5 if i==0 else 3,straw,240,48 if i==0 else 10)
    for s in (-1,1):
        for i in range(8):
            grid("Whisker",7 if i%3 else 8,lambda u,t: (s*(.006+.049*t+.008*cos(tau*u)),
                 -.111+.023*t+.008*sin(tau*u),1.483-.023*t*t-.002*i),14,16)
    grid("Silver beard",7,lambda u,t: ((.065*(1-t)**.62+.002*cos(22*pi*u))*cos(tau*u),
         -.051-.066*t+(.045+.003*cos(30*pi*u))*(1-t)*sin(tau*u),1.47-.171*t+.012*sin(8*pi*u)*t+.028*abs(cos(tau*u))*(1-t)),96,32)
if hong or su:
    exec((here/"weapons.py").read_text())
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here/(who+".blend")),compress=True)
