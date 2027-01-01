"""Deformation groups and optional Blender IK. Run after rest.py."""
import bpy
from pathlib import Path
from mathutils import Vector as V, Matrix
from math import sin, cos, pi

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here/"Lian_Ruoxue_v06.blend"))
scene = bpy.context.scene
objects = [o for o in scene.objects if "part" in o]
# Line the opening behind the lips. Both borders follow the same smile controls.
lip = next(o for o in objects if o.name.startswith("Cupid bow"))
width = lip["width"]
points = [v.co.copy() for v in lip.data.vertices[:width]]
mesh = bpy.data.meshes.new("Mouth")
mesh.from_pydata([v+V((0,.00035,z)) for z in (.0005,-.0005) for v in points],[],
                 [(i,i+1,i+1+width,i+width) for i in range(width-1)])
mesh.materials.append(bpy.data.materials["Kohl"])
mouth = bpy.data.objects.new("Mouth",mesh)
lip.users_collection[0].objects.link(mouth)
mouth["width"],mouth["rings"],mouth["part"] = width,1,"01"
objects.append(mouth)
for o in objects:
    if o.name.startswith("Arm"):
        for v in o.data.vertices:
            if abs(v.co.x)<.31:
                v.co.z -= .014
for obj in objects:
    if obj.name.split()[0] in ("Index","Little","Middle","Ring"):
        obj.name = "Left " + obj.name
data = bpy.data.armatures.new("Ruoxue")
rig = bpy.data.objects.new("Ruoxue",data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.show_in_front = True
data.display_type = "STICK"
bpy.ops.object.mode_set(mode="EDIT")
edit = data.edit_bones
controls = data.collections.new("Pose controls")
deform = data.collections.new("Skin")


def bone(name,parent,a,b,ctrl=False):
    joint = edit.new(name)
    joint.head, joint.tail = V(a)*.001, V(b)*.001
    if parent:
        joint.parent = edit[parent]
    joint.use_deform = not ctrl
    (controls if ctrl else deform).assign(joint)
    return name


def arm(s,x,z):
    pivot = V((165*s,0,1310))
    return pivot + Matrix.Rotation(.55*s,3,"Y") @ (V((x*s,0,z))-pivot)


bone("Root",None,(0,0,0),(0,0,120))
parent = "Root"
for name,a,b in [("Hips",920,1000),("Spine",1000,1150),("Chest",1150,1300),
                 ("UpperChest",1300,1370),("Neck",1370,1434),("Head",1434,1650)]:
    parent = bone(name,parent,(0,0,a),(0,0,b))
bone("Jaw","Head",(0,-42,1490),(0,-84,1450))
bone("Lip","Head",(0,-85,1473),(0,-95,1473))
bone("HairTie","Head",(0,126,1600),(60,180,1420))
bone("Sash","Hips",(0,105,1040),(0,280,740))
bone("SashTip","Sash",(0,280,740),(0,490,360))
for j in range(8):
    x,y = sin(j*pi/4), -cos(j*pi/4)
    base = bone("Skirt"+str(j),"Hips",(x*110,y*90,978),(x*240,y*210,642))
    bone("Hem"+str(j),base,(x*240,y*210,642),(x*410,y*380,250))
for j in range(13):
    x = (j-6)*10
    base = bone("Lock"+str(j),"Head",(x,96,1530),(x,176,1240))
    bone("Tip"+str(j),base,(x,176,1240),(x,242,930))

sides = [(-1,"Right"),(1,"Left")]
for s,p in sides:
    for name,x,y,z in [("Eye",33,-82,1530),("Brow",34,-82,1548),("Lid",33,-82,1529),
                       ("Smile",17,-88,1473),("Drop",80,-10,1508),("Pin",102,80,1630)]:
        bone(p+name,"Head",(s*x,y,z),(s*x,y,z-(57 if name in ("Drop","Pin") else 10)))
    a,e,w = arm(s,165,1310),arm(s,415,1270),arm(s,665,1256)
    bone(p+"Shoulder","UpperChest",(s*48,0,1330),a)
    bone(p+"UpperArm",p+"Shoulder",a,e)
    bone(p+"LowerArm",p+"UpperArm",e,w)
    bone(p+"Twist",p+"LowerArm",e.lerp(w,.46),w)
    bone(p+"Sleeve",p+"LowerArm",e,arm(s,577,1130))
    bone(p+"Hand",p+"LowerArm",w,arm(s,727,1250))
    bone(p+"Palm",p+"Hand",arm(s,710,1252),arm(s,748,1247))
    if s<0:
        bone("Sword",p+"Hand",arm(s,735,1214),arm(s,839,1197))
    for obj in objects:
        if obj.name.split(".")[0] not in [p+" "+d for d in ("Index","Middle","Ring","Little","thumb")]:
            continue
        prefix = p+obj.name.split()[1].split(".")[0].title()
        width = obj["width"]
        def center(i):
            return sum((obj.data.vertices[round(i*obj["rings"]/18)*width+j].co for j in range(width)),V())*(1000/width)
        parent = p+"Palm"
        for suffix,i,k in [("Proximal",3,7),("Intermediate",7,11),("Distal",11,18)]:
            parent = bone(prefix+suffix,parent,center(i),center(k))
    hip,knee,foot = (s*88,0,895),(s*104,-32,490),(s*120,0,85)
    bone(p+"UpperLeg","Hips",hip,knee)
    bone(p+"LowerLeg",p+"UpperLeg",knee,foot)
    bone(p+"Foot",p+"LowerLeg",foot,(s*120,-120,32))
    bone(p+"Toes",p+"Foot",(s*120,-120,32),(s*120,-186,24))
    for label,point in [("Wrist",w),("Heel",foot),("ElbowPole",(s*400,440,1140)),
                        ("KneePole",(s*120,-540,490)),("Curl",w+V((0,-140,0)))]:
        bone(p+label,"Root",point,V(point)+V((0,0,80)),True)
bpy.ops.object.mode_set(mode="POSE")
for _,p in sides:
    for limb,target,pole in [("Arm","Wrist","ElbowPole"),("Leg","Heel","KneePole")]:
        ik = rig.pose.bones[p+"Lower"+limb].constraints.new("IK")
        ik.target = ik.pole_target = rig
        ik.subtarget,ik.pole_subtarget = p+target,p+pole
        ik.chain_count = 2
        ik.use_stretch = False
        ik.influence = 0
        ik.pole_angle = -pi/2
    for joint in rig.pose.bones:
        if joint.name.startswith(p) and joint.name.endswith(("Proximal","Intermediate","Distal")):
            c = joint.constraints.new("COPY_ROTATION")
            c.target,c.subtarget = rig,p+"Curl"
            c.owner_space = c.target_space = "LOCAL"
            c.mix_mode = "AFTER"
bpy.ops.object.mode_set(mode="OBJECT")


def blend(a,b,t):
    t = max(0,min(1,t))
    return {a:1-t,b:t}


def weights(o,v):
    x,y,z = v.co*1000
    p = "Right" if x<0 else "Left"
    part = o["part"]
    name = o.name.split(".")[0]
    t = (v.index//o["width"])/o["rings"]
    if part == "01":
        if name in ("Smoky sapphire","Catchlight"):
            return {p+"Eye":1}
        if name in ("Lash","Lash line","Lid fold"):
            return {p+"Lid":1}
        if name == "Brow":
            return {p+"Brow":1}
        if name in ("Filigree","Seed pearl","Frost drop"):
            return {p+"Drop":1}
        if name=="Mouth":
            return blend("Jaw" if t else "Lip",p+"Smile",(abs(x)-6)/12)
        if name in ("Cupid bow","Vermilion"):
            return blend("Jaw" if o.get("lower") else "Lip",p+"Smile",(abs(x)-6)/12)
        if name.startswith("Cheek"):
            return blend("Head","Jaw",(1471-z)/34)
        return {"Head":1}
    if part == "02":
        if "lock_id" in o:
            j = str(o["lock_id"])
            if t<.38:
                return blend("Head","Lock"+j,(t-.12)/.26)
            return blend("Lock"+j,"Tip"+j,(t-.38)/.38)
        if name=="Hair tie":
            return blend("Head","HairTie",t*3)
        if o.get("pendant"):
            return {p+"Pin":1}
        return {"Head":1}
    if part == "03":
        if name=="Neck" and z>1370:
            return blend("Neck","Head",(z-1370)/66)
        if z<1110:
            return blend("Hips","Spine",(z-1020)/90)
        return blend("Spine","Chest",(z-1110)/145)
    if part == "04":
        if name in ("Streaming waist tie","Ribbon edge"):
            return blend("Hips","Sash",(1030-z)/140) if z>850 else blend("Sash","SashTip",(850-z)/240)
        from math import atan2, floor
        angle = atan2(x,-y)*4/pi % 8
        j = min(7,floor(angle))
        result = {}
        for i,w in [(j,1-angle+j),((j+1)%8,angle-j)]:
            a,b = "Skirt"+str(i),"Hem"+str(i)
            pair = blend("Hips",a,(990-z)/175) if z>780 else blend(a,b,(780-z)/270)
            for key,value in pair.items():
                result[key] = result.get(key,0)+w*value
        return result
    if part == "05":
        if z>350:
            return blend(p+"LowerLeg",p+"UpperLeg",(z-410)/160)
        if y < -90:
            return blend(p+"Foot",p+"Toes",(-y-95)/50)
        return blend(p+"Foot",p+"LowerLeg",(z-67)/58)
    if part == "07":
        return {"Sword":1}
    if name.startswith(("Left ","Right ")):
        p,d = name.split()[:2]
        if d=="palm":
            return blend(p+"Hand",p+"Palm",t*2)
        key = p+d.title()
        if len(name.split())>2:
            return {key+"Distal":1}
        if t<.25:
            return blend(p+"Palm",key+"Proximal",(t-.08)/.17)
        if t<.5:
            return blend(key+"Proximal",key+"Intermediate",(t-.3)/.18)
        return blend(key+"Intermediate",key+"Distal",(t-.52)/.18)
    reach = (abs(x)-165)*cos(.55)+(1310-z)*sin(.55)+165
    if reach<290:
        return blend("UpperChest",p+"UpperArm",(reach-110)/115)
    if reach<490:
        return blend(p+"UpperArm",p+"LowerArm",(reach-340)/150)
    if name in ("Bell sleeve","Brocade band") or (name=="Filigree" and o.get("cuff")):
        return blend(p+"LowerArm",p+"Sleeve",(reach-490)/115)
    return blend(p+"LowerArm",p+"Twist",(reach-490)/122)


locks = sorted([o for o in objects if o.name.startswith("Wind lock")],key=lambda o:o.name)
for o in objects:
    name = o.name.split(".")[0]
    mid = sum((v.co for v in o.data.vertices),V())/len(o.data.vertices)
    if name in ("Wind lock","Silk reflection"):
        o["lock_id"] = min(range(len(locks)),key=lambda j:(locks[j].data.vertices[0].co-o.data.vertices[0].co).length)
    if name=="Cupid bow":
        o["lower"] = mid.z<1.4727
    if o["part"]=="02" and mid.y>.05 and abs(mid.x)>.095 and mid.z<1.612:
        o["pendant"] = True
    if o["part"]=="06" and name=="Filigree":
        o["cuff"] = mid.z<1.006
    groups = {}
    for v in o.data.vertices:
        for key,w in weights(o,v).items():
            if w<.00001:
                continue
            assert key in data.bones,key
            if key not in groups:
                groups[key] = o.vertex_groups.new(name=key)
            groups[key].add([v.index],w,"REPLACE")
    o.parent = rig
    o.modifiers.new("Skin","ARMATURE").object = rig
    if name.startswith("Right "):
        o["set"] = "Grip"
    elif name.startswith("Left "):
        spare = o.copy()
        spare.data = o.data.copy()
        o.users_collection[0].objects.link(spare)
        spare.data.transform(Matrix.Diagonal((-1,1,1,1)))
        spare.data.flip_normals()
        spare.vertex_groups.clear()
        spare.vertex_groups.new(name="RightHand").add(list(range(len(spare.data.vertices))),1,"REPLACE")
        spare["set"] = "Open"
        spare.hide_render = True
        spare.hide_set(True)
    elif o["part"]=="07":
        o["set"] = "Jian"
    elif o["part"]=="05":
        o["set"] = "Legs"
print(len(data.bones), "bones",sum(len(o.data.vertices) for o in objects),"vertices")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here/"Lian_Ruoxue_v07.blend"))
