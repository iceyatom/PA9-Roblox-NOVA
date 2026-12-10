"""Prestige 10 artwork in atlas-cell coordinates, with y pointing up."""

from math import cos, exp, pi, sin, tau

INK = "090e23"
BLUE = "2536ba"
CYAN = "25e8ff"
GOLD = "ffc340"
AMBER = "ad5c19"
VIOLET = "a440ff"
WHITE = "f6fdff"


def dragon_art(art_type, kind, phase):
    art = art_type()
    pulse = .5 + .5*cos(phase)
    flash = (.5 + .5*cos(phase - tau/3))**12

    def rgb(color):
        return tuple(int(color[i:i+2], 16)/255 for i in (0, 2, 4))

    def fill(points, color, z, alpha=1):
        art.fill(points, rgb(color), z, alpha)

    def line(points, width, color, z, alpha=1):
        art.line(points, width, rgb(color), z, alpha)

    def spark(x, y, radius, color, z, alpha=1):
        art.sparkle(x, y, radius, rgb(color), z, alpha)

    def disc(x, y, r, color, z, alpha=1, squash=1):
        points = [(x+r*cos(i*tau/64), y+r*squash*sin(i*tau/64)) for i in range(64)]
        if kind == 3:
            points = [(min(120,u), max(-56,min(56,v))) for u,v in points]
        fill(points, color, z, alpha)

    def bloom(x, y, radius, color, z, strength, squash=1):
        previous = 0
        for i in range(1, 25):
            u = 1-i/25
            opacity = strength*(exp(-4*u*u)-exp(-4))
            disc(x,y,radius*u,color,z+i*.00012,(opacity-previous)/(1-previous),squash)
            previous = opacity

    def circuit(x, y, radius, z):
        bloom(x,y,radius*1.20,BLUE,z,.67+.13*pulse)
        for i, color in enumerate((CYAN,GOLD,VIOLET)):
            points = []
            for j in range(38):
                angle = phase*(1 if i != 1 else -1) + i*tau/3 + j*.087
                r = radius*(.90 + .067*sin(angle*3+phase))
                points.append((x+r*cos(angle),y+r*sin(angle)))
            depth=z+.01+i*.012
            line(points, radius*.19, color, depth, .13)
            line(points[5:], radius*.083, color, depth+.002, .31)
            line(points[10:], radius*.034, color, depth+.004, .86)
            line(points[28:], max(.55,radius*.018), WHITE, depth+.006, .73+.26*pulse)
            for echo in (3, 2, 1):
                px,py=points[-1-echo*3]
                spark(px,py,radius*(.095-.02*echo),color,depth+.007+echo*.0001,.66/echo)
            px,py=points[-1]
            spark(px,py,radius*(.045+.065*flash),WHITE,depth+.009,.78+.22*flash)

    def crest(x, y, scale, z):
        def facet(points,color,layer):
            fill([(x+u*scale,y+v*scale) for u,v in points],color,z+layer*.002)

        # Asymmetric horns and mane frame the three-quarter-profile head.
        facet([(-12,3),(-34,13),(-39,28),(-35,38),(-23,45),(-23,34),
               (-29,27),(-25,21),(-5,15)],AMBER,0)
        facet([(-13,10),(-32,17),(-36,27),(-32,37),(-23,45),(-27,34),
               (-32,27),(-29,22),(-8,15)],GOLD,1)
        facet([(-36,27),(-32,37),(-23,45),(-31,31)],"fff1aa",2)
        facet([(6,11),(20,28),(20,36),(16,43),(26,40),(31,31),(29,22),(18,9)],AMBER,0)
        facet([(14,15),(25,29),(24,35),(16,43),(25,39),(29,31),(27,25),(21,18)],GOLD,1)
        facet([(24,35),(16,43),(25,39),(28,32)],"fff1aa",2)
        facet([(-16,14),(-24,16),(-22,6),(-38,0),(-27,-5),(-37,-18),
               (-20,-16),(-25,-32),(-6,-27),(6,-37),(14,-23),(15,13)],BLUE,3)
        facet([(-38,0),(-22,6),(-14,4),(-28,-2)],CYAN,4)
        facet([(-37,-18),(-24,-7),(-14,-11),(-23,-13)],"2189ff",4)
        facet([(-25,-32),(-15,-19),(-6,-22),(6,-37),(-8,-29)],"3859ea",4)
        facet([(-25,2),(-17,16),(-5,24),(8,20),(17,10),(20,2),(32,-1),(36,3),
               (39,-5),(37,-14),(28,-19),(21,-34),(4,-30),(-6,-19),(-20,-15)],"147cc6",5)
        facet([(-21,3),(-14,13),(-2,16),(10,10),(18,0),(31,-6),(38,-3),(36,-12),
               (24,-14),(19,-27),(6,-23),(-4,-13),(-17,-10)],CYAN,6)
        facet([(-16,7),(-8,12),(3,10),(12,1),(1,3)],"acfbff",7)
        facet([(-7,1),(11,-3),(14,-8),(3,-7)],INK,8)
        facet([(-3,-1),(10,-4),(12,-7),(5,-6)],VIOLET,9)
        facet([(2,-3),(8,-4),(9,-6),(5,-5)],WHITE,10)
        facet([(22,-9),(30,-10),(33,-14),(27,-12)],INK,8)
        facet([(1,-11),(16,-14),(26,-16),(21,-27),(12,-27),(5,-19)],INK,8)
        facet([(7,-15),(17,-18),(20,-24),(12,-23)],"6123ba",9)
        facet([(10,-14),(16,-16),(13,-20)],WHITE,10)
        facet([(19,-25),(22,-21),(22,-26)],WHITE,10)
        facet([(-20,12),(-16,19),(-8,13),(0,30),(12,18),(21,22),(17,9),(9,4),(-6,11)],GOLD,11)
        facet([(-17,17),(-8,13),(0,30),(4,24),(-7,10)],"fff1aa",12)
        facet([(1,24),(13,14),(8,7),(-3,15)],"582bd3",13)
        facet([(1,24),(5,16),(-3,15)],"f560ff",14)
        facet([(1,24),(13,14),(5,16)],VIOLET,14)
        facet([(5,16),(13,14),(8,7)],"892aef",14)
        bloom(x+4*scale,y+16*scale,13*scale,VIOLET,z+.032,.64+.29*pulse)
        spark(x+4*scale,y+16*scale,max(1,(3+4*flash)*scale),WHITE,z+.037,.86+.14*pulse)

    if kind == 0:
        fill([(-60,-60),(60,-60),(60,60),(-60,60)],INK,.005)
        border=[(-46,-55),(46,-55),(55,-46),(55,46),(46,55),(-46,55),(-55,46),(-55,-46)]
        fill(border,"122955",.008)
        art.ring(border,2.7,rgb(AMBER),.010)
        for i in range(4):
            a=i*pi/2
            def turn(points):
                return [(x*cos(a)-y*sin(a),x*sin(a)+y*cos(a)) for x,y in points]
            line(turn([(24,54),(46,54),(54,46),(54,26)]),1.7,GOLD,.013)
            s=16+17*sin(phase-a)
            line(turn([(s-7,54),(s+7,54)]),1.15,WHITE,.016,.48+.45*pulse)
        circuit(0,0,45,.024)
        crest(0,-4,1.02,.084)

    elif kind == 1:
        bloom(0,0,36,CYAN,.001,.36+.18*pulse)
        disc(0,0,30.5,AMBER,.007)
        disc(0,0,29.4,GOLD,.008)
        disc(0,0,27.6,INK,.009)
        circuit(0,0,24,.015)
        crest(0,-2,.51,.074)
        rim=[(29*cos(phase+j*.055),29*sin(phase+j*.055)) for j in range(10)]
        line(rim,1.4,WHITE,.12,.72+.27*pulse)

    elif kind == 2:
        for strand,color in enumerate((VIOLET,CYAN,GOLD)):
            def point(u):
                envelope=sin(pi*u)**.9
                return -116+230*u, envelope*(10+2*strand)*sin(15*u-phase+strand*tau/3)
            for layer,(width,tint,opacity) in enumerate(((13,color,.10),(8,color,.20),
                                                       (3.5,color,.76),(1.3,WHITE,.89))):
                z=.02+strand*.022+layer*.004
                for i in range(54):
                    u,v=i/54,(i+1)/54
                    x,y=point(u)
                    xx,yy=point(v)
                    a,b=width*(.10+.90*u),width*(.10+.90*v)
                    fill([(x-.025,y-a),(xx+.025,yy-b),(xx+.025,yy+b),(x-.025,y+a)],
                         tint,z,opacity*v**.74*(.78+.22*pulse))
        for i in range(9):
            age=(phase/tau+i/9)%1
            alpha=sin(pi*age)**2
            x=106-210*age
            y=(4+17*age)*sin(i*2.3+4*age)
            color=(GOLD,CYAN,VIOLET)[i%3]
            z=.10+i*.002
            line([(x,y),(x+8*age,y-1.4)],.8+alpha,color,z,.52*alpha)
            spark(x,y,(1.2+i%3)*alpha+.4,WHITE,z+.0005,alpha)
        bloom(100,0,19,CYAN,.13,.65+.24*pulse,.54)
        line([(82,0),(110,0)],3.8,CYAN,.136,.86)
        line([(96,0),(112,0)],1.9,WHITE,.14)
        spark(108,0,4+4*flash,WHITE,.143)

    else:
        fill([(-120,-56),(120,-56),(120,56),(-120,56)],INK,.001)
        bloom(66,0,69,VIOLET,.004,.69+.15*pulse,.78)
        for sign in (-1,1):
            line([(-112,sign*47),(-90,sign*47),(-82,sign*51),(103,sign*51),(112,sign*43)],
                 1.1,GOLD,.010,.57)
        for i in range(23):
            x=-111+(i*47)%220
            y=-44+(i*31)%88
            strength=(.5+.5*cos(phase+i*1.29))**4
            spark(x,y,.9+i%3*.5,CYAN if i%2 else GOLD,.015+i*.0001,
                  (.14 if x<10 else .68)*strength+.06)
        circuit(67,0,41,.022)
        crest(67,-5,1.03,.083)
    return art
