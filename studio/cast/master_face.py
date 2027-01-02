"""Facial planes and features for the Sect Master on the cast's v09 skin weights.

All measurements are in millimetres. The eyes, lids, brows and mouth sit on
the same depth function as the head, including in the three-quarter view.
"""
from math import cos, exp, hypot, pi, sin, tau

from mathutils import Vector as V


def unit(x):
    return max(0, min(1, x))


def ease(t):
    t = unit(t)
    return t*t*(3-2*t)


# Height, half width, facial depth, back of head. The lower face tapers
# steadily from the cheekbone, ending in a short, level chin.
PROFILE = [
    (1425,  3, 64,  2), (1426, 12, 72,  5), (1429, 19, 76, 10),
    (1436, 29, 77, 18), (1448, 42, 77, 32), (1460, 51, 77, 43),
    (1468, 55, 78, 55), (1486, 61, 79, 74), (1509, 68, 80, 85),
    (1521, 69, 80, 89), (1535, 69, 79, 91), (1553, 72, 81, 92),
    (1574, 73, 79, 90), (1599, 62, 70, 79), (1628, 40, 44, 54),
    (1643,  1,  1,  1)
]


def section(z):
    for j in range(1, len(PROFILE)):
        if z <= PROFILE[j][0]:
            break
    a, b, c, d = (PROFILE[k] for k in (max(j-2, 0), j-1, j, min(j+1, len(PROFILE)-1)))
    span = c[0]-b[0]
    t = unit((z-b[0])/span)
    def curve(i):
        start = span*(c[i]-a[i])/(c[0]-a[0])
        end = span*(d[i]-b[i])/(d[0]-b[0])
        return b[i]+(c[i]-b[i])*ease(t)+t*(1-t)*((1-t)*start-t*end)
    return curve(1), curve(2), curve(3)


def bell(x, width):
    return exp(-(x/width)**2)


def depth(x, z, row=None):
    width, front, _ = row or section(z)
    a = abs(x)
    edge = max(0, 1-(a/width)**2)
    def g(cx, cz, w, h):
        return bell(a-cx, w)*bell(z-cz, h)

    # The cheek falls away under the zygomatic arch. The eyes sit under
    # the brow ridge, behind the line from the cheekbone to the forehead.
    base = front*edge**(.39-.052*ease((z-1480)/54))
    plane = 3.7*g(42, 1513, 23, 14)-2.4*g(46, 1485, 15, 21)
    plane += 5.1*g(30, 1545, 27, 9) - 6.7*g(33, 1531, 21, 9)
    plane -= 2.1*g(61, 1534, 14, 17)
    # Straight nasal dorsum, narrow root, rounded tip and flared alae.
    plane += (12.3-.25*(z-1525))*ease((z-1484)/18)*ease((1564-z)/27)*bell(a, 12.2)
    plane += 2.4*g(0, 1497, 9, 8)+5.8*g(10.2, 1494, 5.5, 5.1)
    plane += 2.3*g(0, 1489, 4.3, 5.7)-1.1*g(0, 1481, 3, 6)
    # Project the chin beyond the hollow below the lower lip.
    plane += 5.2*g(0, 1468, 26, 12)-1.4*g(0, 1455, 16, 6)+3.3*g(0, 1438, 22, 13)
    return base + plane*ease(edge*4)


def complexion(x, z):
    a = abs(x)
    def g(cx, cz, w, h):
        return bell(a-cx, w)*bell(z-cz, h)
    # Bake the soft occlusion of the orbital rims and nasal side walls.
    # Keep these readable under the broad light in the sanctuary.
    tone = V((1.0, .742, .646))
    tone -= V((.24,.235,.19))*(g(59,1491,18,33)+.6*g(36,1453,19,23))
    tone -= V((.07,.132,.12))*g(45,1513,24,15)
    tone -= V((.39,.37,.30))*(g(32,1538,29,10)+.50*g(15,1530,8,16))
    tone -= V((.23,.24,.20))*g(34,1524,21,4.8)
    tone += V((.055,.057,.06))*g(36,1517,20,5)
    tone -= V((.205,.19,.16))*(g(10,1508,6,21)+.74*g(15,1493,4,6))
    tone += V((.06,.08,.09))*g(0,1510,4,22)
    tone -= V((.23,.27,.22))*(g(6,1490,9,3.9)+.24*g(0,1498,11,7))
    tone -= V((.18,.18,.15))*(g(0,1478,4,5)+g(0,1458,15,4.5))
    tone -= V((.14,.23,.18))*(g(0,1468,23,7)+.6*g(21,1468,5,5))
    tone -= V((.19,.16,.12))*(g(54,1573,19,26)+.7*g(14,1592,39,14))
    return tone


def skull(v, u):
    z = v.co.z*1000
    z -= 9*ease((1515-z)/81)
    row = section(z)
    # More samples around the bridge and the curve of the nostrils.
    angle = tau*u-.35*sin(tau*u)
    x = row[0]*sin(angle)
    y = -depth(x,z,row) if cos(angle)>0 else -row[2]*cos(angle)
    tint = complexion(x,z) if y<0 else V((.91,.66,.56))
    z += 10*ease((y+73)/61)*ease((1492-z)/48)
    return (x,y,z), tint


def eye_line(t):
    # A level upper lid with a short outer corner, no swept lash extension.
    base = 1528.4+3.7*t
    arch = max(0, sin(t*pi))**.77
    return base-3.8*arch, base+5.95*arch*(1.12-.24*t)


def eye(side, u, t):
    x = side*(14.7+32.6*u)
    bottom, top = eye_line(u)
    z = bottom+(top-bottom)*t
    y = -depth(x,z)-.85-2.2*sin(pi*u)*sin(pi*t)
    # Smaller irises with a dark limbal ring and one warm reflected arc.
    dx, dz = abs(x)-30.4, z-1531.5
    radius = hypot(dx,dz)
    sclera = V((.75,.67,.60))*(.52+.39*sin(pi*u))
    iris = V((.127,.062,.031))*(.8-.115*dz)*(.88+.12*cos(13*dx+8*dz))
    dark = V((.009,.006,.012))
    iris = dark.lerp(iris, ease((radius-3.3)/.7)*ease((7.1-radius)/1.2))
    tone = iris.lerp(sclera, ease((radius-7.12)/.54))
    tone = tone.lerp(V((.53,.245,.226)), .87*(1-ease(u/.11)))
    tone *= 1-.70*exp((z-top)/2.3)
    tone += V((.22,.18,.13))*bell(dx-side*2.9,.93)*bell(dz+2.5,.68)
    return (x,y,z), tone


def lip_line(t):
    return 1468.1+.56*bell(abs(t)-.33,.22)+(.88+.84*t)*t*t


def refine_profile(o):
    """Adjust depth on the finished head. Preserve every front-view X and Z."""
    name = o.name.split(".")[0]
    if name == "Ear":
        # Shade the fold inside the helix without enlarging the ear.
        tint = o.data.color_attributes["Tint"]
        for v in o.data.vertices:
            x, y, z = v.co*1000
            h = (z-1515)/23.4
            u = (y-3.5*h)/14.5
            ridge = bell(u-.28+.43*h*h,.21)*bell(h-.08,.58)
            hollow = bell(u+.18,.36)*bell(h+.12,.34)
            shade = (.18*ridge-.09*hollow)*ease((abs(x)-62)/5)
            p = tint.data[v.index]
            p.color = (*[c+shade for c in p.color[:3]], 1)
        return
    if name not in ("Cheek, temple & jaw", "Cupid bow", "Vermilion", "Mouth", "Nostril", "Neck"):
        return
    for v in o.data.vertices:
        x, y, z = v.co*1000
        if y >= 0 or z > 1514 or z < 1408:
            continue
        if name == "Neck":
            # Round the junction just under the jaw, above the collar.
            blend = ease((z-1415)/19)*ease((1454-z)/18)
            v.co.y -= .009*blend*bell(x,25)*ease(-y/30)
            continue
        # The face looks towards -Y. Ease the point of the chin back,
        # filling the hollow below the lower lip instead of moving the jaw.
        chin = 2.9*bell(z-1435,13)+3.1*bell(z-1425,6)
        fold = 1.25*bell(z-1455,7)
        shift = (chin-fold)*bell(x,23)*ease((-y-26)/40)
        # Move both lips and their lining with the skin, retaining the smile.
        shift += (1.32*bell(z-1467,5.2)-1.37*bell(z-1481,6))*bell(x,15)
        # Soften the turn from the bridge onto the tip and support the alae.
        shift += (1.18*bell(z-1501,4.6)-.83*bell(z-1494,4.8))*bell(x,9)
        shift -= .64*bell(z-1492,5.2)*bell(abs(x)-10,4)
        v.co.y += .001*shift*ease((-y-8)/32)*ease((1514-z)/6)


def lip_surface(u, t, lower):
    q = 2*u-1
    x = 23.7*q
    full = (1-q*q)**.78
    height = -5.45 if lower else 3.9+.88*bell(abs(q)-.34,.24)
    z = lip_line(q)+height*t*full
    lift = full*(1.95*(1-t)+(1.7 if lower else 1.1)*sin(pi*t))
    y = -depth(x,z)-.32-lift
    tone = V((.61,.213,.18)) if lower else V((.35,.111,.095))
    tone *= .73+.33*sin(pi*t)
    tone = tone.lerp(complexion(x,z), .95*ease((t-.18)/.91))
    return (x,y,z), tone


def stroke(name, side, u, t, upper):
    # Reuse the rings of the rigged strokes. Keep small features close to
    # the skin even as the brows raise and the eyelids close.
    phi = tau*u
    if name == "Brow":
        a = 10.1+44.9*t
        h = 1541.7+7.3*ease(t/.86)-1.9*ease((t-.72)/.28)
        r = (.79+2.43*ease(t/.20))*(1-.39*t)*(1-ease((t-.64)/.37))
        shade = V((.022,.012,.016))*(1+.32*cos(39*t+phi))
        shade = shade.lerp(V((.26,.14,.105)), .5*(1-ease(t/.26)))
        front, thickness = 2.05, .88
    elif name == "Nostril":
        a = 4.8+7.1*t
        h = 1490.3+1.25*t+.68*sin(pi*t)
        r = .62*sin(pi*t)
        shade = V((.20,.073,.057))
        front, thickness = .43, .32
    elif name == "Vermilion":
        a = (2*t-1)*23.7
        h = lip_line(2*t-1)
        r = .44*sin(pi*t)**.56
        shade = V((.14,.051,.046))
        front, thickness = .40+2.05*(1-(2*t-1)**2)**.78, .28
        side = 1
    else:
        a = 14.7+32.6*t
        bottom, top = eye_line(t)
        if name == "Lid fold":
            h = top+2.8*sin(pi*t)**.52
            r = .37*sin(pi*t)
            shade = V((.25,.115,.086))
            front, thickness = .95, .22
        elif upper:
            h = top
            r = (.26+.94*sin(pi*t)**.6)*(.73+.40*t)
            shade = V((.024,.011,.011))
            front, thickness = 1.05, .45
        else:
            h = bottom
            r = .36*sin(pi*t)**.5
            shade = V((.19,.083,.06))
            front, thickness = .91, .26
    z = h+max(.04,r)*sin(phi)*side
    y = -depth(a,h)-front+min(r,thickness)*cos(phi)
    return (side*a,y,z), shade


def sculpt(o, name, paint):
    mesh = o.data
    if name in ("Filigree", "Frost drop", "Seed pearl", "Lash"):
        return False
    if name == "Ear":
        # The helix wraps around a recessed inner ear, visible in profile.
        mesh.materials[0] = paint
        tint = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
        for v in mesh.vertices:
            x, y, z = v.co*1000
            height = (z-1515)/23.4
            radius = hypot(y/14.5, height)
            hollow = (1-ease((radius-.52)/.37))*ease((abs(x)-70)/6)
            rim = bell(radius-.8,.12)
            side = -1 if x<0 else 1
            v.co = V((.94*x+side*(1.8*height-6*hollow+1.5*rim), y+3.5*height, z))*.001
            tint.data[v.index].color = (.94-.47*hollow,.628-.467*hollow,.52-.38*hollow,1)
        return True
    if name == "Catchlight":
        centre = sum((v.co for v in mesh.vertices), V())*1000/len(mesh.vertices)
        if centre.z < 1530 or abs(abs(centre.x)-33) > 3.35:
            return False
        x = (30.4 if centre.x>0 else -30.4)-2.05
        z = 1532.6
        for v in mesh.vertices:
            offset = (v.co*1000-centre)*.78
            v.co = (V((x,-depth(x,z)-3.35,z))+offset)*.001
        return True
    upper = mesh.materials[0].name == "Kohl"
    if name == "Smoky sapphire":
        shader = mesh.materials[0].node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = .47
    tint = mesh.color_attributes.get("Tint")
    if name != "Mouth" and not tint:
        tint = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
        mesh.materials[0] = paint
    side = -1 if mesh.vertices[0].co.x<0 else 1
    wrap = name not in ("Smoky sapphire", "Cupid bow", "Mouth")
    for v in mesh.vertices:
        j, i = divmod(v.index, o["width"])
        u, t = i/(o["width"]-int(not wrap)), j/o["rings"]
        if name.startswith("Cheek"):
            point, color = skull(v,u)
        elif name == "Smoky sapphire":
            point, color = eye(side,u,t)
        elif name == "Cupid bow":
            point, color = lip_surface(u,t,o["lower"])
        elif name == "Mouth":
            (x,y,z), _ = lip_surface(u,0,False)
            v.co = V((x,y+.28,z+.38-.76*t))*.001
            continue
        else:
            point, color = stroke(name,side,u,t,upper)
        v.co = V(point)*.001
        tint.data[v.index].color = (*color,1)
    return True
