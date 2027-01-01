# Mirror the closed grip as a pair for the fans. Both hands switch together.
if su:
    for n in ("Grip skin","Grip nails"):
        source = bpy.data.objects[n]
        o = source.copy()
        o.data = source.data.copy()
        scene.collection.objects.link(o)
        for v in o.data.vertices:
            v.co.x *= -1
        o.data.flip_normals()
        for g in o.vertex_groups:
            if g.name.startswith("Right"):
                g.name = g.name.replace("Right","Left")

for sign in ([-1] if hong else [-1,1]):
    bone = "Sword" if sign<0 else "LeftHand"
    p = V((sign*.601,0,.93))
    axis = V((sign*.755,0,-.656)).normalized()
    across = V((sign*.656,0,.755)).normalized()
    normal = V((0,1,0))
    if sign<0:
        # Roll the blade and right fan open towards the guard camera.
        angle = 1.12
        across,normal = across*cos(angle)+normal*sin(angle),normal*cos(angle)-across*sin(angle)
    def point(x,y=0,z=0):
        return p+axis*x+across*y+normal*z
    def rod(a,b,r,mat):
        tube("Haft",mat,point(a),point(b),r,bone,"Weapon")
    def panel(mat,f,m=40,k=8):
        grid("Crescent" if hong else "Pleat",mat,f,m,k,bone,"Weapon")
    if hong:
        rod(-.56,.868,.014,3)
        for a in (-.57,-.49,-.12,.1,.59,.65,.7,.76,.81):
            rod(a,a+.024,.018,5)
        rod(.72,.85,.027,0)
        for s in (-1,1):
            for i,mat in enumerate([5,"Pearl",4]):
                def edge(u,t):
                    w = (i+t)/3
                    return point(.827+.49*u,.17*u**3+(.06-.15*w)*sin(pi*u)**.68,
                                 s*.015*sin(w*pi)*(1-u))
                panel(mat,edge,64)
            for j in range(5):
                panel(0,lambda u,t:point(.74-.25*u,.02*s+.055*s*u+.015*t,
                                        .008*j+.018*sin(7*u+j)),32,3)
    else:
        rod(-.081,.175,.013,3)
        rod(-.087,-.063,.016,5)
        rod(.082,.117,.017,5)
        for i in range(36):
            def leaf(u,t):
                a = ((i+u)/36-.5)*2.15
                r = lo+(hi-lo)*t
                return point(.104+r*cos(a),r*sin(a),.013*(u if i%2 else 1-u)*r/.32)
            for lo,hi,mat in [(.09,.16,1),(.16,.169,5),(.169,.31,0),(.31,.345,2),(.345,.353,5)]:
                panel(mat,leaf,2,3)
            if i%2==0:
                lo,hi = 0,.35
                tube("Bamboo rib",5,point(.104),leaf(0,1),.003,bone,"Weapon")
