"""Sculpt and tailor the sanctuary Master on the v09 armature. Distances in mm."""
from math import atan2, cos, exp, pi, sin, tau

import bpy
from mathutils import Vector as V

import master_face

rig = bpy.data.objects["Ruoxue"]
mats = bpy.data.materials
ivory, lining, ink = "Snow silk", "Ice lining", "Deep water"
silver, light, jade, jade_dark = "Moon silver", "Champagne", "Glacier", "Cornflower brocade"
black, glint = "Midnight", "Indigo sheen"


def clamp(t):
    return min(1, max(0, t))


def rgb(code):
    return V([(x / 255) ** 2.2 for x in bytes.fromhex(code)])


def material(name, code, base=ivory, painted=False):
    m = mats[base].copy()
    m.name = name
    m.diffuse_color = (*rgb(code), 1)
    shader = m.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = m.diffuse_color
    if painted:
        attr = m.node_tree.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Tint"
        m.node_tree.links.new(attr.outputs["Color"], shader.inputs["Base Color"])
    return name


alabaster = material("White jade", "e1fff3", jade)
green = material("Pale kingfisher", "91b6ae")
pewter = material("Oxidised silver", "627f88", silver)
pearl = material("Seed silk", "fffbeb", "Pearl")
bud = material("First plum", "f5b2b1", "Pearl")
bark = material("Silver thread", "84a0a3", silver)
wash = material("Winter wash", "f6f4ea", painted=True)
locks = material("Ink and silk", "151525", black, painted=True)
skin = material("Warm ivory", "ffdbc9", "Peach porcelain")
face_paint = material("Ink and rosewood", "b47969", "Peach porcelain", painted=True)


def fit(o):
    part = o["part"]
    name = o.name.split(".")[0]
    mesh = o.data
    mat = mesh.materials[0].name
    if part == "01":
        keep = master_face.sculpt(o, name, mats[face_paint])
        if keep:
            master_face.refine_profile(o)
        return keep
    if part in ("02", "04", "07") or name in ("Plum petal", "Seed pearl", "Sash loop", "Pelvis"):
        return False
    if part == "03":
        if name == "Neck":
            mesh.materials[0] = mats[skin]
        if name == "Standing collar":
            mesh.materials[0] = mats[ink]
        if name == "Lapel":
            mesh.materials[0] = mats[{ink: ink, lining: silver, ivory: lining}[mat]]
        if name == "Obi":
            mesh.materials[0] = mats[{jade_dark: ink, ink: jade_dark, light: green,
                                      silver: silver, lining: silver}[mat]]
        for v in mesh.vertices:
            x, y, z = v.co
            if name == "Obi" and mat == lining:
                v.co.z += .009
                v.co.x *= 1.042
                v.co.y *= 1.048
            if name == "White wrap" and z < 1.0:
                v.co.z = .995 + (z-.90)*.05
            if name == "White wrap":
                # Pleats converge at the wrapped waist, well inside the lapels.
                taper = clamp((1.28-z)/.17) * clamp((z-1.07)/.065)
                v.co.y *= 1 + taper*.051*cos(90*x+15*z)
            v.co.x *= 1.19 + .09*exp(-((z-1.14)/.123)**2)
            v.co.y *= 1.15 - .24*exp(-((z-1.246)/.078)**2)
        if name == "Neck":
            master_face.refine_profile(o)
    if part == "05":
        if name in ("Fitted stocking", "Silk vamp"):
            mesh.materials[0] = mats[ink]
        if mat == jade_dark:
            mesh.materials[0] = mats[pewter]
    if part == "06":
        if name in ("Bell sleeve", "Brocade band") or name.startswith("Grip"):
            return False
        if name == "Filigree" and not o.vertex_groups[0].name.endswith("Twist"):
            return False
        if name in ("Arm", "Inner sleeve"):
            mesh.materials[0] = mats[ink]
        if name.startswith("Open"):
            o.hide_set(False)
            o.hide_render = False
    return True


def blend(a, b, t):
    return {a: 1-clamp(t), b: clamp(t)}


def surface(name, mat, f, m, n, bone="Head", tint=None):
    """The rig, UVs, cloth flag and colour atlas follow the cast exporter."""
    mesh = bpy.data.meshes.new(name)
    uv = [(i/m, j/n) for j in range(n+1) for i in range(m+1)]
    pts = [V(f(u, t)) for u, t in uv]
    faces = [(a, a+1, a+m+2, a+m+1) for j in range(n) for a in range(j*(m+1), j*(m+1)+m)]
    mesh.from_pydata([p*.001 for p in pts], [], faces)
    mesh.materials.append(mats[mat])
    layer = mesh.uv_layers.new(name="Surface")
    for loop in mesh.loops:
        layer.data[loop.index].uv = uv[loop.vertex_index]
    mesh.polygons.foreach_set("use_smooth", [True]*len(faces))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj["part"] = "04" if bone == drape else "08"
    if tint:
        attr = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
        for i, (u, t) in enumerate(uv):
            attr.data[i].color = (*tint(u, t), 0 if bone == drape else 1)
    obj.parent = rig
    if isinstance(bone, str):
        obj.vertex_groups.new(name=bone).add(list(range(len(pts))), 1, "REPLACE")
    else:
        groups = {}
        for i, p in enumerate(pts):
            for key, w in bone(p).items():
                if w > .00001:
                    if key not in groups:
                        groups[key] = obj.vertex_groups.new(name=key)
                    groups[key].add([i], w, "REPLACE")
    obj.modifiers.new("Deform", "ARMATURE").object = rig
    return obj


def bead(name, mat, p, r, bone="Head", m=12):
    surface(name, mat, lambda u,t: V(p)+V((r[0]*cos(tau*u)*sin(pi*t),
            r[1]*sin(tau*u)*sin(pi*t), -r[2]*cos(pi*t))), m, m//2, bone)


def spline(rows, t):
    t = clamp(t)*(len(rows)-1)
    j = min(int(t), len(rows)-2)
    a, b, c, d = rows[max(0,j-1)], rows[j], rows[j+1], rows[min(len(rows)-1,j+2)]
    t -= j
    return b + .5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*(b-c)+d-a)))


def cord(name, mat, rows, bone="Head", sides=7, steps=16, flat=1, tint=None):
    """A tapered strand with a parallel-transport frame through tight bends."""
    path = [V(row) for row in rows]
    rings = []
    axis = V((0, 1, 0))
    for j in range(steps+1):
        t = j/steps
        p = spline(path, t)
        tangent = (spline(path, t+.001)-spline(path, t-.001)).xyz.normalized()
        if abs(tangent.dot(axis)) > .995:
            axis = tangent.orthogonal()
        across = tangent.cross(axis).normalized()
        axis = across.cross(tangent)
        r = max(.025, p.w)
        rings.append((p.xyz, axis*r*flat, across*r))

    def point(u, t):
        p, a, b = rings[round(t*steps)]
        return p + a*cos(tau*u) + b*sin(tau*u)

    def shine(u, t):
        ridge = .5+.5*sin(7*tau*u+3*t)
        sheen = exp(-((t-.32-.05*sin(tau*u))/.13)**2)
        return V((.003, .003, .006)) + V((.017, .019, .031))*(.1+.3*ridge+.62*sheen)

    surface(name, mat, point, sides, steps, bone, shine if mat == locks else tint)


def ear_details():
    """Wrap the hair around the ear root. Leave the rim and inner folds free."""
    for side in (-1, 1):
        def strand(name, rows, steps=24):
            cord(name, locks, [(side*x,y,z,r) for x,y,z,r in rows], steps=steps, sides=8)

        # An underlayer behind the lobe closes the gap to the hanging lengths.
        strand("Ear root", [(69,-8,1560,9),(63,5,1542,9),(61,6,1516,7),
                (62,5,1495,10),(61,9,1486,11),(62,28,1465,10),(66,54,1440,3)])
        for i in range(3):
            strand("Tucked sweep", [(60,-51,1586+i*5,3),(76,-35,1559+i*6,6),
                    (79-i,-11,1543+i*7,5.3),(78+i,8+i*3,1543+i*5,5.2),
                    (75+i,20+i*7,1526+i*5,6.4),(73-i,20+i*8,1500,7.1),
                    (71,21+i*7,1473,6),(68,37+i*6,1431,2),(69,53+i*7,1412,.09)])
        strand("Sideburn", [(72,-41,1565,3),(78,-28,1542,7),(76,-18,1521,5),
                (72,-16,1506,3.4),(67,-20,1489,1.6),(63,-29,1477,.08)])
        strand("Hair under lobe", [(72,24,1522,6),(71,16,1502,6.5),(69,5,1490,5),
                (65,-2,1483,4.5),(62,4,1464,2.2),(63,12,1448,.08)])
        for i in range(3):
            strand("Ear wisp", [(77,-28-3*i,1549,1.1),(77-i,-14-i*3,1526,1.6),
                    (73-i,-12-i*4,1508,1.1),(68-i,-14-i*5,1487-4*i,.1)], 16)

        def fold(name, rows, color):
            def shade(u, t):
                return rgb(color)*(.86+.14*sin(pi*t))
            cord(name, face_paint, [(side*(x-.85),y,z,r*.84) for x,y,z,r in rows],
                 steps=22, sides=9, tint=shade)

        fold("Helix", [(75,-6,1519,.6),(76.7,-9,1526,1.9),(77.1,-5,1533,2.1),
             (76.7,3,1536,2.2),(76.5,11,1530,2.1),(76,13,1519,1.9),
             (75,10,1506,1.7),(73,3,1497,.4)], "ffd5bd")
        fold("Antihelix", [(74,-5,1501,.45),(76,1,1506,1.9),(76.6,5,1514,2.1),
             (76.2,4,1522,1.8),(76,1,1528,.55)], "eca895")
        fold("Lower crus", [(76.4,5,1517,1.3),(76,-1,1520,1.4),(76,-6,1523,.3)], "fac3a9")
        fold("Tragus", [(75,-10,1516,.6),(76.5,-8,1512,2.4),(75,-8,1508,.65)], "ffccb4")
        fold("Concha", [(74,-6,1510,.25),(74.6,-4,1513,1.8),(74.6,-3,1516,.45)], "b6705e")


def hair():
    ear_details()
    # Tuck the hair behind the ears and sweep it back up into the knot.
    def cap(u, t):
        a = tau*u
        angle = min(a,tau-a)
        hairline = 1.055+.55*master_face.ease((angle-.52)/.64)
        hairline += .135*exp(-((angle-1.18)/.1)**2)-.105*exp(-((angle-1.55)/.24)**2)
        hairline += .54*master_face.ease((angle-1.67)/.53)
        b = (1-t)*hairline
        rib = .7*cos(31*a+2*b)+.4*cos(61*a-3*b)
        return ((83+rib)*sin(a)*sin(b), 5-(101+rib)*cos(a)*sin(b), 1540+(119+rib)*cos(b))

    surface("Brushed crown", black, cap, 112, 32)
    for side in [-1, 1]:
        for i in range(5):
            q = i/4
            cord("Combed wave", locks, [
                (side*(1+14*q), -83+17*q, 1589+24*q, 4),
                (side*(30+13*q), -82+19*q, 1602+13*q, 9),
                (side*(56+6*q), -64+16*q, 1590+14*q, 10),
                (side*(72-5*q), -38+22*q, 1571+25*q, 10),
                (side*(75-8*q), 1+24*q, 1568+23*q, 9),
                (side*50, 59, 1597+21*q, 10),
                (side*12, 52, 1659, 3)], sides=12, steps=29, flat=.8)
        for j in range(3):
            cord("Temple sheen", glint, [(side*4,-87,1593+j*2,.15),
                 (side*30,-91+j*4,1603+j*4,.48), (side*56,-74+j*4,1591+j*3,.4),
                 (side*70,-53,1583+j*3,.12)], sides=4, steps=15)
        cord("Temple lock", locks, [(side*36,-71,1606,2), (side*52,-73,1584,7),
             (side*63,-58,1536,5.6), (side*65,-51,1493,3.3), (side*60,-57,1454,1.45),
             (side*67,-57,1434+side*12,.1)], sides=12, steps=32)
        cord("Cheek wisp", locks, [(side*38,-80,1595,1), (side*57,-70,1560,1.65),
             (side*60,-63,1527,1.2), (side*57,-69,1496,.05)], sides=6, steps=22)
        for i in range(3):
            cord("Swept temple", locks, [(side*49,-69,1592+4*i,3),
                 (side*(64+i*3),-48+i*5,1561+i*6,7),
                 (side*(71+i*2),-30+i*6,1544+i*6,6),
                 (side*(72+i*2),-21+i*5,1512+i*13,.25)], sides=8, steps=20)
        cord("Loose wisp", glint, [(side*53,-78,1591,.45), (side*61,-59,1552,.8),
             (side*59,-56,1511,.64), (side*61,-62,1475,.05)])
        for i in range(3):
            cord("Nape", locks, [(side*65,21,1573,5), (side*(70-i*4),32+i*8,1491,12),
                 (side*(75-i*6),58+i*12,1423,14), (side*72,109+i*6,1368,9),
                 (side*65,138,1310,.2)], sides=10, steps=22)
    # The knot stays bound. One sweep comes loose across his right temple.
    for i in range(4):
        cord("Side part", locks, [(14+i*2,-52,1607+i*3,2),
             (-6-i*4,-92,1595+i*6,7+i), (-34-i*4,-87,1573+i*6,7+i*.6),
             (-51-i*3,-75+i*3,1548+i*5,4.8+i*.5), (-58-i*2,-67+i*3,1515+i*6,1.7),
             (-53-i*3,-69+i*4,1482+i*7,.1)], sides=10, steps=32, flat=.6)
    cord("Temple thread", black, [(-16,-94,1592,1.2),(-39,-83,1560,.85),
         (-53,-76,1520,.56),(-49,-81,1491,.04)], sides=5, steps=24)
    for j in range(13):
        q = (j-6)/6
        end = 752+124*q*q+36*sin(j*2.1)
        def chain(p):
            if p.z > 1280:
                return blend("Head", "Lock"+str(j), (1550-p.z)/270)
            return blend("Lock"+str(j), "Tip"+str(j), (1280-p.z)/295)
        cord("Waterfall", locks, [(30*q,62,1650,10), (60*q,104-23*q*q,1552,20),
             (74*q,110+9*sin(j*4)-27*q*q,1440,22), (84*q,149+8*cos(j*4),1330,23),
             (83*q+8,163+11*sin(j),1192,23), (89*q+10*sin(j),164+14*cos(j*3),1054,18),
             (100*q-20*sin(j),202+16*cos(j*3),922+28*sin(j),11),
             (111*q+24*sin(j),231+20*cos(j*3),end,.12)], chain, 14, 45, .82)
        if j % 2 == 0:
            cord("Loose lengths", locks, [(29*q,67,1648,3),(60*q,122-24*q*q,1540,5),
                 (75*q,133-27*q*q,1440,7),(87*q,168,1330,6),(74*q+8,185,1192,6),
                 (108*q,191,1054,5),(98*q-19,235,939,3),(132*q+8,262,end-48,.1)],
                 chain, 7, 33, .6)

    bead("Bound hair", black, (0,33,1675), (43,41,63), m=28)
    for j in range(8):
        a = j*pi/8
        cord("Twisted knot", locks, [(19*cos(a+t*.12)+23*cos(pi*t)*sin(a),
             33+20*sin(a)-25*cos(pi*t)*cos(a),1666+55*sin(pi*t),12-3*t)
             for t in [0,.2,.4,.6,.8,1]], sides=10, steps=18)

    # A scalloped white-jade guan, pierced on both sides by the same hairpin.
    def crown(u, t):
        a = tau*u
        r = 55+2*cos(pi*t*1.4)+3*t**3
        return (r*sin(a), 33-r*cos(a), 1642+t*(36+18*cos(a)**8+4*cos(8*a))
                + 15*(1-t)*max(0,cos(a))**3)

    surface("Lotus guan", alabaster, crown, 64, 8)
    for t in [.13,.94]:
        cord("Crown edge", silver, [(*crown(i/48,t),1.8) for i in range(49)], steps=64)
    for s in [-1,1]:
        bead("Guan setting", silver, (0,33+s*57,1669), (12,5,20))
        bead("Guan jewel", jade, (0,33+s*61,1669), (8,4,14))
        for d in [-1,1]:
            cord("Cloud scroll", alabaster, [(0,33+s*56,1675,4),(d*17,33+s*56,1699,4),
                 (d*30,33+s*48,1705,3), (d*21,33+s*50,1686,2),(d*12,33+s*50,1691,.4)])
    cord("Jade hairpin", alabaster, [(-94,33,1672,.1),(-65,33,1673,2.5),
         (53,33,1677,3.1),(77,33,1678,4)], sides=10)
    bead("Pin blossom", silver, (62,33,1677), (6,9,9))
    bead("Pin drop", jade, (76,33,1678), (11,6,6))


def drape(p):
    # Use the same eight chains for the lining, over-robe, piping and stitches.
    angle = atan2(p.x, -p.y)*4/pi % 8
    # A tiny negative angle at the centre seam can round to exactly eight.
    if angle >= 8:
        angle = 0
    j = int(angle)
    result = {}
    for i, amount in [(j, 1-angle+j), ((j+1)%8, angle-j)]:
        a, b = "Skirt"+str(i), "Hem"+str(i)
        pair = blend("Hips", a, (990-p.z)/175) if p.z > 780 else blend(a, b, (780-p.z)/270)
        for key, w in pair.items():
            result[key] = result.get(key, 0)+amount*w
    return result


def spray(place, bone, scale=1):
    """A plum bough in fabric coordinates, following each underlying pleat."""
    def stitch(x, y, h=0):
        return V(place(x*scale, y*scale, h))

    for branch in [
        [(0,0,3),(29,21,2.6),(39,47,2.1),(88,73,1.8),(123,117,1),(130,147,.15)],
        [(39,47,1.6),(31,80,1.4),(44,116,.7),(42,147,.1)],
        [(88,73,1.4),(116,79,1),(138,94,.2)],
        [(31,80,1.4),(15,99,.1)],
        [(122,115,1),(98,138,.1)],
    ]:
        cord("Silver stem", bark, [(*stitch(x,y), r*scale) for x,y,r in branch], bone, 5, 14)
    for j, (x, y, r) in enumerate([(41,40,14),(31,83,20),(50,115,11),(17,99,7),
                                    (85,74,17),(118,83,8),(137,95,12),(114,119,18),
                                    (98,139,9),(131,147,7),(41,148,6)]):
        for k in range(5):
            a = k*tau/5+j*1.76
            def petal(u,t):
                length = r*(.06+.94*t)
                width = r*.38*sin(pi*t**1.38)**.55*(u*2-1)
                return stitch(x+length*sin(a)+width*cos(a), y+length*cos(a)-width*sin(a),
                              1.5+scale*(2*sin(pi*t)+abs(2*u-1)))
            surface("Plum stitch", bud if j in (0,3,7,10) else pearl, petal, 3, 5, bone)
        bead("Stamen", pewter, stitch(x,y,3), (r*.21*scale,)*3, bone, 6)


def robes():
    # The fronts part below the knees. A cool lining lies between the two
    # pale panels, shortening towards the front so the feet can pass.
    def panel(a, t, layer=0, extra=0):
        front = max(0, cos(a))
        hem = 80+85*front**6+layer*27+10*sin(5*a+.7)+9*cos(11*a+.5)
        fold = (11*sin(14*a+1.3*t)+6*cos(23*a-1.4*t)+4*sin(7*a))*t**.8
        r = layer*(5+11*t)+fold+extra
        w = 141+101*t+42*t*t+r
        d = 106+113*t+44*t*t+r
        return V((w*sin(a), -d*cos(a)+33*t*t, 1005-(1005-hem)*t))

    def tone(u,t):
        # A dip-dyed edge catches a little of the colour of his sash.
        return rgb("fffdf7").lerp(rgb("acccca"), t**4*.93)

    for i, start in enumerate([.025,.23,.41]):
        def point(u, t, h=0):
            split = start*(.42+.58*t)+.12*t**4
            return panel(split+(tau-2*split)*u, t, i, h)
        surface("Underrobe" if i==0 else "Flowing panels", [lining, green, wash][i],
                point, 120, 26, drape, tone if i==2 else None)
        for at, thickness, mat in [(.998,.005,pewter), (.982,.012,light), (.955,.004,silver)]:
            surface("Woven border", mat, lambda u,t: point(u,at-thickness*t,2), 120, 1, drape)
        for side in (0,1):
            surface("Front binding", silver if i!=1 else ink,
                    lambda u,t: point(side+(1-2*side)*u*.007,t,2), 2, 26, drape)

    # The dark inset at the front continues the line of the crossed collar.
    def fall(u, t, h=0):
        a = (2*u-1)*(.33-.135*t)
        return panel(a, t*.82, 2, h+7) + V((0,0,50*t*abs(u*2-1)))

    surface("Sash fall", jade_dark, fall, 20, 24, drape)
    for side in [0,1]:
        surface("Sash inlay", light, lambda u,t: fall(side+(1-2*side)*(.04+.026*u), t, 2), 2, 24, drape)
    surface("Sash point", silver, lambda u,t: fall(u,.976+.024*t,2), 20, 2, drape)

    for base, direction, size in [(.71,1,1.27), (2.64,1,1.34), (-.79,-1,.86), (-2.12,-1,.8)]:
        spray(lambda x,y,h: panel(base+direction*x/267,.921-y/810,2,7+h), drape, size)

    # Narrow cloud bands echo the guan at the edge of the over-robe.
    for i in range(2):
        surface("Rolling mist", light, lambda u,t: point(u, .934-.014*i-.011*cos(18*pi*u)
                -.004*sin(36*pi*u)+.003*t, 3), 180, 1, drape)


def sleeves():
    for s in (-1,1):
        side = "Right" if s < 0 else "Left"

        def weights(p):
            reach = (abs(p.x)-165)*.819+(1310-p.z)*.574
            if reach < 150:
                return blend("UpperChest", side+"UpperArm", (reach+53)/100)
            if reach < 320:
                return blend(side+"UpperArm", side+"LowerArm", (reach-170)/145)
            return blend(side+"LowerArm", side+"Sleeve", (reach-320)/130)

        def sleeve(u,t,h=0):
            a = tau*u
            fold = 4*sin(7*a+4*t)+3*sin(11*a-2*t)
            r = (71+8*sin(tau*t)+38*t**3+fold+h)*min(1,.28+4.5*t)
            drop = (10+83*t**2)*(1-cos(a))*.5
            x = -65+501*t-18*drop/110
            z = r*cos(a)-drop+19*sin(pi*t) - 17*exp(-((t-.14)/.14)**2)
            return V((s*(165+.819*x+.574*z), r*sin(a), 1310-.574*x+.819*z))

        def dye(u, t):
            shade = .08+.72*t**5+.05*sin(t*22+tau*u)**2
            return rgb("fffdf7").lerp(rgb("b7cdca"), shade)

        surface("Water sleeve", wash, sleeve, 56, 30, weights, dye)
        # A second, narrower silk lining has its own lower edge.
        surface("Sleeve lining", lining, lambda u,t: sleeve(u,.68+.36*t,-11-21*t), 56, 12, weights)
        for t, h, width, mat in [(1.027,-30,.012,jade_dark),(.989,2,.011,pewter),
                                  (.957,3,.026,light), (.944,2,.01,silver),(.914,2,.005,light)]:
            surface("Cuff piping", mat, lambda u,v: sleeve(u,t+v*width,h), 56, 2, weights)
        for i in [0,1]:
            surface("Cloud cuff", silver, lambda u,v: sleeve(u, .88-i*.022+.01*cos(10*tau*u)
                    +v*.005, 3), 120, 1, weights)
        for facing in [-1,1]:
            spray(lambda x,y,h: sleeve(facing*(.27+x/820),.80-y/510,5+h), weights, .77)
        # A short, open oversleeve softens the shoulder.
        def cover(u,t,h=0):
            reach = .361+.091*cos(tau*u)+.048*cos(2*tau*u)
            return sleeve(u, t*reach, h+5+3*t)
        surface("Outer shoulder", ivory, cover, 48, 16, weights)
        for low, high, mat in [(.97,1,silver),(.89,.94,lining)]:
            surface("Shoulder piping", mat, lambda u,t: cover(u,low+(high-low)*t,2), 48, 2, weights)
        for facing in [-1,1]:
            spray(lambda x,y,h: cover(facing*(.248-x/555),.84-y/202,3+h), weights, .51)


def belt():
    for j in range(-6, 8):
        a = j*tau/14
        for inset, mat in [(0,silver),(1,jade_dark),(2,jade)]:
            def plaque(u,t):
                b = a+(u-.5)*(.39-.068*inset)*(1-.14*abs(2*t-1)**4)
                h = (t-.5)*(49-8*inset)
                r = 3*inset+3*sin(pi*u)*sin(pi*t)
                return ((154+r)*sin(b), -(119+r)*cos(b),1041+h)
            surface("Jade plaque", mat, plaque, 8, 5, "Hips")
    for mat,y,w,d,h in [(pewter,-125,47,11,38), (light,-130,41,10,34), (jade_dark,-134,34,9,28),
                        (jade,-137,28,8,23)]:
        bead("Bi clasp", mat, (0,y,1041), (w,d,h), "Hips", 20)
    for i in range(5):
        a = i*tau/5
        bead("Clasp plum", alabaster, (11*sin(a),-145,1041+11*cos(a)), (6,4,6), "Hips")
    bead("Clasp centre", pewter, (0,-147,1041), (5,3,5), "Hips")
    for s in [-1,1]:
        cord("Knotted cord", light, [(s*87,-105,1039,2),(s*73,-125,975,3),
             (s*41,-145,951,3),(0,-153,941,2)], drape)
    for z, r, mat in [(941,7,silver),(925,10,jade_dark),(912,5,light),(852,7,silver)]:
        bead("Pendant bead", mat, (0,-157,z), (r,r,r), drape)
    cord("Jade disc", jade, [(24*sin(tau*i/28),-159,882+24*cos(tau*i/28),7)
         for i in range(29)], drape, 9, 32)
    for i in range(7):
        cord("Tassel", jade_dark if i%2 else green, [(0,-157,850,2),(i*3-9,-163,789,2),
             (i*4-12,-181,714+5*cos(i*4),1)], drape, 5, 7)


def jian():
    # Fixed to the hip, never to Sword. A sheathed civilian has two free hands.
    axis = V((.19,.68,-.72)).normalized()
    side = axis.cross(V((1,0,0))).normalized()
    normal = side.cross(axis)
    def at(t, a=0, b=0):
        return V((176,-99,1006)) + axis*t + side*a + normal*b

    def band(name, mat, start, end, r, width, taper=0):
        def ring(u, t):
            a = u*tau
            p = (1-taper*t)*(.94+.06*sin(t*pi))
            return at(start+(end-start)*t, width*cos(a)*p, r*sin(a)*p)
        surface(name, mat, ring, 16, 6, "Hips")

    band("Lacquered scabbard", ink, 0, 736, 15, 24, .25)
    for s in (-1,1):
        cord("Silver spine", silver, [(*at(t,s*(24-t*.008)),1.5) for t in (0,360,731)], "Hips")
    for t in (8,84,172,696):
        r = 1-t/3000
        band("Scabbard mount", silver, t,t+29,17*r,26*r)
        band("Scabbard inlay", jade_dark,t+5,t+24,18*r,27*r)
        band("Chased edge", light,t+10,t+15,19*r,28*r)
    bead("Chape", silver, at(730), (12,17,15), "Hips")
    band("Wrapped hilt", jade_dark,-158,0,13,14)
    for i in range(12):
        band("Silk lacing", green,-147+i*11,-143+i*11,14,15)
    for t in (-159,-24):
        band("Ferrule", light,t,t+12,16,17)
    bead("Pommel", silver, at(-165), (16,23,23), "Hips")
    bead("Pommel stone", jade, at(-165,0,12), (8,14,14), "Hips")
    for s in (-1,1):
        cord("Swallow guard", silver, [(*at(t,a*s),r) for t,a,r in
             [(-4,0,17),(3,26,13),(-3,46,8),(-18,57,4),(-27,53,.25)]], "Hips", 10)
    bead("Guard setting", light, at(0,0,13), (9,18,18), "Hips")
    bead("Guard jade", jade, at(0,0,19), (6,12,12), "Hips")
    for t, y in [(98,-46),(186,32)]:
        cord("Suspension", jade_dark, [(144,y,1040,7), (172,y,1016,6), (*at(t),6)], "Hips")


def dress():
    hair()
    # A high crossover under the broad outer lapels.
    def collar(u,t):
        a = (u-.5)*2.1
        return (62*sin(a)*(1+.22*t), -(67+67*t)*cos(a), 1384-125*t*cos(a)**3)
    surface("Dark inner collar", ink, collar, 32, 16, "Chest")
    for s in (-1,1):
        cord("Crossing collar", silver, [(s*51,-36,1385,2),(s*43,-77,1355,3),
             (s*18,-106,1318,2),(-s*11,-126,1284,1.2)], "Chest")
    robes()
    sleeves()
    belt()
    jian()
    for obj in bpy.context.scene.objects:
        if "part" in obj:
            for group in obj.vertex_groups:
                if group.name not in rig.data.bones or not rig.data.bones[group.name].use_deform:
                    raise ValueError(f"{obj.name} has no deform bone for {group.name}")
    scene = bpy.context.scene
    scene.camera = bpy.data.objects["Front"]
    scene.camera.location = (0,-5,.89)
    scene.camera.rotation_euler = (pi/2,0,0)
    scene.camera.data.ortho_scale = 3.44
    scene.render.filepath = "//renders/master_"
