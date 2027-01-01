"""Control sections for Lian's new hands, in mm along each sleeve.

For the armed hand, measure height from the centreline of the jian. The
first axis runs towards the guard, the second towards the knuckles.
"""
from math import cos, sin, radians, tau
from mathutils import Vector as V


def section(p, across, back, width, depth):
    # Four edges across each nail bed, two down each side and four on the pad.
    for i in range(12):
        a = (i - 2) * tau / 12
        h = cos(a)
        yield p + across * (width * sin(a)) + back * (depth * (h**.78 if h > 0 else h))


def palm_loop(back, pad, sides):
    # Control points at the index edge, between digits and at the little edge.
    # Raise the four metacarpals slightly above the hollows between them.
    def strip(points):
        for a, b in zip(points, points[1:]):
            for k in range(4):
                yield V(a).lerp(V(b), k / 4)
        yield V(points[-1])

    return [*strip(back), V(sides[1]), *strip(pad[::-1]), V(sides[0])]


def wrist(x, y, height, width, depth):
    return [V((x, y + width * sin((k-8)*tau/36), height + depth * cos((k-8)*tau/36)))
            for k in range(36)]


def palm(armed):
    # The wrist recedes under the bracelet. Its last two loops are on the hand
    # side of the articulation so the crease moves with the wrist.
    for x, w, d in [(-98, 18, 15), (-81, 21, 16), (-68, 22, 16), (-56, 23, 16)]:
        yield wrist(x, 0, 42 + .166*x if armed else 0, w, d)
    if armed:
        # The heel clears the end cap and bears down on the grip. The palm
        # turns from the line of the forearm to lie across the handle.
        yield palm_loop(
            [(-26,-22,42), (-30,-13,48), (-34,0,50), (-38,15,47), (-42,23,39)],
            [(-26,-22,24), (-30,-13,20), (-34,0,18), (-38,15,20), (-42,23,28)],
            [(-26,-26,33), (-42,26,34)])
        yield palm_loop(
            [(-2,-19,38), (-6,-10,45), (-14,3,48), (-22,16,45), (-32,24,35)],
            [(-2,-19,15), (-6,-11,12), (-14,3,13), (-22,14,17), (-32,23,23)],
            [(-2,-24,27), (-32,28,29)])
        yield palm_loop(
            [(19,-13,34), (12,-4,42), (1,8,45), (-14,20,41), (-28,23,30)],
            [(20,-12,12), (13,-7,12), (0,3,13), (-13,9,12), (-26,17,16)],
            [(20,-16,23), (-28,26,23)])
        yield palm_loop(
            [(35,-3,31), (23,6,39), (6,15,41), (-10,23,36), (-25,23,25)],
            [(35,-4,15), (24,1,13), (7,6,12), (-9,10,10), (-24,15,13)],
            [(37,-5,23), (-26,23,19)])
        ridge = palm_loop(
            [(43,18,29), (26,24,33), (8,26,33), (-9,25,30), (-24,22,20)],
            [(43,10,14), (26,8,12), (8,9,12), (-9,11,11), (-24,14,9)],
            [(45,13,21), (-25,19,14)])
    else:
        yield wrist(-40, -2, -1, 29, 17)
        yield wrist(-22, -2, -2, 34, 16)
        yield palm_loop(
            [(-5,-33,4), (-5,-17,11), (-6,0,12), (-8,17,10), (-13,31,3)],
            [(-5,-33,-7), (-5,-17,-14), (-6,0,-12), (-8,17,-15), (-13,31,-10)],
            [(-5,-36,-2), (-13,34,-4)])
        yield palm_loop(
            [(5,-34,5), (8,-17,10), (8,0,10), (6,17,8), (-3,31,2)],
            [(5,-34,-6), (8,-17,-11), (8,0,-11), (6,17,-12), (-3,31,-9)],
            [(5,-36,0), (-3,34,-4)])
        ridge = palm_loop(
            [(12,-34,6), (14,-17,9), (14,1,9), (11,17,6), (3,31,0)],
            [(12,-34,-5), (14,-17,-9), (14,1,-9), (11,17,-11), (3,31,-8)],
            [(12,-36,0), (3,34,-4)])
    for i in range(17):
        relief = sin(i * tau / 8) ** 2
        ridge[i].z += 2.5 * relief
        ridge[i].y += 3.1 * relief if armed else 0
        ridge[34-i].z -= 1.5 * relief
    yield ridge


def grip(j):
    # MCP, PIP and DIP follow separate arcs. The little finger starts its
    # wrap sooner and has a shorter reach around the underside of the hilt.
    base = (34, 16, -1.5, -17.8)[j]
    advance = (9, 8.6, 8.2, 6.6)[j]
    r = (8.85, 9.2, 8.65, 7.6)[j]
    high = (23, 25, 22, 17)[j]
    bend = (-10, -12, -10, -6)[j]
    reach = (10, 12, 9, 7)[j]
    end = (-1, .6, 1.3, 2.1)[j]
    # Advance along the blade, position around the hilt, section angle,
    # half width and depth. Extra loops hold the outside of each bent joint.
    rows = [
        (.18, 22, high-8, 71, 1.06, 1.16),
        (.40, 22.6, high*.5-4, 83, 1.02, 1.04),
        (.67, 21.5, bend+8, 93, .95, .94),
        (.86, 21.5, bend+4, 104, .98, 1.00),
        (1, 20.2, bend, 119, 1.02, 1.06),
        (1.02, 16.7, bend-4, 136, 1, 1.00),
        (1.02, 10, -19.2, 154, .95, .91),
        (1, 3, -21.6, 179, .93, .88),
        (.96, -4, -21, 196, .93, .87),
        (.90, -9, -19, 210, .96, .93),
        (.83, -14.5, -16.5, 226, .96, .86),
        (.75, -18, -12, 245, .93, .79),
        (.67, -19.7, -8, 259, .90, .76),
        (.50, -20.4, -8+(reach+8)*.36, 270, .89, .75),
        (.33, -19.8, -8+(reach+8)*.68, 279, .84, .69),
        (.24, -18.4, reach-2, 290, .71, .58),
        (.20, -17.5, reach, 294, .46, .34),
    ]
    for k, (dx, y, z, angle, w, d) in enumerate(rows):
        a = radians(angle)
        x = base + advance*dx + end * max(0, (k-9)/7)
        yield V((x, y, z)), V((-1,0,0)), V((0,sin(a),cos(a))), r*w, r*d


def relaxed(j):
    # Separate resting curves, including the cascade from index to little.
    x, y, z, length, spread, curl, r = [
        (9, -26, 1, 74, -4, 7, 8.4), (12, -8.5, 1, 80, -.5, 14, 8.7),
        (9, 8.7, -1, 74, 1, 22, 8.2), (0, 24, -4, 61, 6, 24, 7.2)
    ][j]
    for t, h, w, d in [
        (.15,.6,1.04,1.12), (.22,.2,.99,1), (.34,.1,.91,.90),
        (.40,.3,.93,.92), (.46,.5,.97,.98), (.51,.2,.93,.90),
        (.58,-.1,.86,.86), (.65,-.1,.82,.82), (.70,0,.83,.81),
        (.74,.2,.85,.84), (.77,.1,.81,.78), (.81,0,.79,.75),
        (.86,0,.77,.73), (.91,-.1,.75,.71), (.95,-.2,.71,.67),
        (.982,-.4,.58,.53), (1,-.5,.32,.3)
    ]:
        # The strongest change of direction is at the middle joint.
        drop = .5*t*t + .9*max(0, t-.46)
        p = V((x + t*length - t*t*curl*curl/length, y + t*spread, z + h - drop*curl))
        back = V(((t + .9*min(1,max(0,(t-.4)/.12)))*curl, 0, length)).normalized()
        yield p, V((0,1,0)), back, w*r, d*r


def thumb(armed):
    # Roll the thumbnail towards the viewer as the pad settles over the
    # folded index and middle fingers. Keep the free thumb slightly opposed.
    if armed:
        rows = [
            (-18,-28,23,16,14), (-5,-32,22,13,11), (4,-32,20,11.8,10.7),
            (9,-32,16,10.8,9.6), (13,-34,12,10,9.2), (17,-35.4,7,9.5,8.6),
            (21,-35.65,2,10,9), (24,-35,-1,9.3,8.2), (27,-34.3,-5,8.8,7.3),
            (30,-32.3,-9,8.4,7.1), (33,-30.6,-12,8.1,6.8), (35,-28.7,-14,6.9,5.9),
            (36,-27.2,-15,4.2,3.7)
        ]
    else:
        rows = [
            (-34,-35,-5,15,12), (-26,-44,-8,13,11), (-20,-47,-10,11,10),
            (-14,-49,-11,10,9), (-8,-52,-12,9.5,8.3), (-2,-54,-13,8.9,8),
            (4,-56,-14,9.2,8.2), (8,-57,-14,8.6,7.5), (12,-58,-14,8,7),
            (17,-59,-14,7.7,6.5), (21,-60,-14,7.3,6), (24,-60,-14,6,5),
            (26,-60,-14,3.7,3)
        ]
    for i, (x, y, z, w, d) in enumerate(rows):
        t = (V(rows[min(i+1,len(rows)-1)][:3]) - V(rows[max(i-1,0)][:3])).normalized()
        normal = V((0, -1, .7 - min(1,i/6)*(.68 if armed else .24)))
        across = normal.cross(t).normalized()
        yield V((x,y,z)), across, t.cross(across), w, d


def thumb_base(armed, index):
    # An oblique saddle between the palm and the much narrower thumb.
    if armed:
        if index == 0:
            return [(-40,-31,28), (-31,-34,34), (-22,-34,37), (-11,-31,36),
                    (-6,-28,33), (-4,-26,28), (-4,-25,22), (-9,-23,17),
                    (-17,-21,13), (-26,-22,13), (-36,-25,16), (-41,-29,21)]
        return [(-18,-36,16), (-16,-39,22), (-13,-40,27), (-9,-39,32),
                (-4,-35,34), (0,-31,32), (2,-28,28), (2,-25,23),
                (0,-23,17), (-4,-23,12), (-11,-26,10), (-16,-31,12)]
    if index == 1:
        return [(-39,-44,-10), (-37,-47,-6), (-33,-48,-2), (-28,-47,1),
                (-24,-44,2), (-20,-42,0), (-18,-40,-5), (-18,-38,-11),
                (-22,-35,-16), (-27,-34,-18), (-33,-36,-18), (-38,-39,-15)]
    return [(-50,-32,-3), (-47,-34,2), (-39,-36,4), (-31,-38,3),
            (-25,-38,0), (-22,-38,-5), (-22,-37,-10), (-25,-33,-14),
            (-34,-28,-17), (-43,-26,-16), (-48,-27,-13), (-50,-30,-8)]
