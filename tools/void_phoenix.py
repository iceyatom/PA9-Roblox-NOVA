"""Animated Void Phoenix artwork in the Prestige atlas coordinate system."""

from math import cos, exp, pi, sin, tau

INK = (11, 6, 26)
PURPLE = (130, 33, 231)
PINK = (255, 38, 193)
GOLD = (255, 193, 56)
CREAM = (255, 230, 149)
CYAN = (18, 225, 255)
WHITE = (249, 253, 255)


def phoenix_art(art_type, kind, phase):
    art = art_type()
    cycle = phase/tau
    breath = (.5+.5*cos(phase))**2
    flare = (.5+.5*cos(phase-tau/3))**12

    def rgb(color):
        return tuple(channel/255 for channel in color)

    def fill(points, color, z, alpha=1):
        art.fill(points, rgb(color), z, alpha)

    def line(points, width, color, z, alpha=1):
        art.line(points, width, rgb(color), z, alpha)

    def spark(x, y, size, color, z, alpha=1):
        art.sparkle(x, y, size, rgb(color), z, alpha)

    def disc(x, y, radius, color, z, alpha=1, squash=1):
        points = [(x+radius*cos(i*tau/64), y+radius*squash*sin(i*tau/64)) for i in range(64)]
        if kind == 3:
            points = [(min(120,u),max(-56,min(56,v))) for u,v in points]
        fill(points, color, z, alpha)

    def glow(x, y, radius, color, z, strength, squash=1):
        previous = 0
        for i in range(1, 24):
            u = 1-i/24
            opacity = strength*(exp(-4*u*u)-exp(-4))
            disc(x,y,radius*u,color,z+i*.00014,(opacity-previous)/(1-previous),squash)
            previous = opacity

    def curve(start, *segments):
        points = [start]
        for control,end in segments:
            x,y = points[-1]
            for i in range(1, 9):
                u = i/8
                points.append(((1-u)**2*x+2*(1-u)*u*control[0]+u*u*end[0],
                               (1-u)**2*y+2*(1-u)*u*control[1]+u*u*end[1]))
        return points

    def phoenix(x, y, scale, z):
        def body(points, color, layer, alpha=1):
            fill([(x+a*scale,y+b*scale) for a,b in points],color,z+layer*.001,alpha)

        for side in (-1,1):
            angle = .13*sin(phase) + .045*sin(2*phase)
            c,s = cos(angle),sin(angle)

            def wing(points):
                return [(x+side*(a*c-b*s)*scale,y+(a*s+b*c)*scale) for a,b in points]

            feathers = (
                (curve((5,-16),((34,-35),(46,-16)),((29,-20),(17,0)),((10,-2),(5,-16))),
                 curve((13,-15),((27,-26),(42,-17)),((28,-20),(19,-7)),((14,-8),(13,-15))), (208,18,166)),
                (curve((7,-10),((42,-24),(55,1)),((58,7),(57,15)),((42,2),(29,6)),((19,6),(7,-10))),
                 curve((19,-7),((44,-15),(55,10)),((44,3),(35,4)),((25,4),(19,-7))), PINK),
                (curve((8,-1),((49,-5),(53,30)),((54,36),(50,39)),((42,23),(26,20)),((13,14),(8,-1))),
                 curve((21,3),((48,5),(50,35)),((42,22),(27,17)),((22,12),(21,3))), (176,37,247)),
            )
            for i,(outline,facet,color) in enumerate(feathers):
                layer=z+.006+i*.004
                fill(wing(outline), (68,15,111), layer)
                fill(wing(facet), color, layer+.001)
                line(wing(outline[2:15]), max(.55,1.65*scale), color, layer+.002, .65+.3*breath)

            sweep = curve((8,-9),((25,-13),(22,9)),((48,27),(36,50)),
                          ((36,31),(16,15)),((13,7),(14,1)),((15,-5),(8,-9)))
            fill(wing(sweep), (174,75,20), z+.021)
            spine = curve((10,-7),((24,-8),(19,10)),((41,29),(36,47)))
            line(wing(spine), 2.7*scale, GOLD, z+.022)
            index = round((.5+.5*cos(phase+side*pi/2))*(len(spine)-8))
            line(wing(spine[index:index+8]), max(.55,1.25*scale), CREAM,z+.023,.77+.23*breath)
            sx,sy=wing(spine[index+6:index+7])[0]
            spark(sx,sy,max(.9,scale*(1.5+4*flare)),WHITE,z+.026,.82)

        flicker=sin(phase+.8)*3
        body(curve((-10,-11),((-19,-29),(-6,-39)),((-17,-34),(-12,-48)),
                   ((-4,-40),(flicker,-54)),((21,-31),(12,-18)),((6,-13),(-10,-11))),GOLD,25)
        body(curve((-8,-12),((-15,-31),(-4,-37)),((-12,-36),(-10,-43)),
                   ((-1,-36),(flicker,-49)),((16,-29),(10,-18)),((6,-13),(-8,-12))),PURPLE,27)
        body(curve((-1,-14),((-9,-29),(3,-35)),((0,-41),(flicker,-46)),
                   ((12,-29),(6,-17)),((3,-14),(-1,-14))),PINK,29)
        body(curve((-14,-16),((-20,-7),(-12,5)),((-5,17),(-12,20)),
                   ((-21,22),(-22,31)),((-14,27),(-7,31)),((3,39),(13,32)),
                   ((21,29),(17,23)),((10,25),(6,17)),((4,9),(15,1)),
                   ((20,-10),(10,-16)),((1,-23),(-14,-16))),(90,20,153),30)
        body(curve((-13,-10),((-12,3),(-6,10)),((2,19),(-5,22)),
                   ((-15,24),(-17,28)),((-8,24),(0,30)),((9,34),(14,29)),
                   ((4,24),(2,15)),((-1,7),(10,1)),((13,-9),(5,-16)),
                   ((-4,-18),(-13,-10))),PINK,32)
        body([(10,30),(19,29),(23,25),(20,21),(18,25),(9,24)],GOLD,34)
        body([(15,29),(20,28),(22,25),(18,27)],CREAM,35)
        body([(4,29),(9,29),(10,27),(7,26)],WHITE,36)
        body([(0,13),(15,-2),(0,-22),(-15,-2)],GOLD,39)
        body([(0,9),(11,-2),(0,-17),(-11,-2)],(8,95,156),40)
        body([(0,9),(0,-4),(-11,-2)],(160,252,255),41)
        body([(0,9),(11,-2),(0,-4)],CYAN,41)
        body([(-11,-2),(0,-4),(0,-17)],(18,166,221),41)
        glow(x,y-2*scale,19*scale,CYAN,z+.043,.50+.34*breath)
        spark(x,y-2*scale,max(1,(3.5+4*flare)*scale),WHITE,z+.048,.86+.13*breath)

    if kind == 0:
        fill([(-60,-60),(60,-60),(60,60),(-60,60)],INK,.001)
        glow(0,-3,58,PURPLE,.005,.78+.13*breath)
        for i in range(4):
            a=i*pi/2
            def turn(points):
                return [(u*cos(a)-v*sin(a),u*sin(a)+v*cos(a)) for u,v in points]
            track=turn([(-54,31),(-54,48),(-48,54),(-26,54)])
            line(track,3.4,(104,38,137),.011)
            line(track,1.25,GOLD,.014)
            sx,sy=turn([(-41+9*sin(phase-a),54)])[0]
            spark(sx,sy,2+2*flare,WHITE,.018,.72)
        phoenix(0,0,.92,.030)

    elif kind == 1:
        glow(0,0,36,PINK,.002,.42+.19*breath)
        disc(0,0,30.4,(105,38,143),.008)
        disc(0,0,29.4,GOLD,.010)
        disc(0,0,27.9,INK,.012)
        glow(0,-1,27,PURPLE,.015,.80)
        phoenix(0,1,.46,.021)
        arc=[(29*cos(phase+j*.074),29*sin(phase+j*.074)) for j in range(11)]
        line(arc,2.8,PINK,.080,.64)
        line(arc[4:],1.25,WHITE,.082,.94)

    elif kind == 2:
        # A hot spine with two curling tongues and a staggered ember wake.
        for i,(color,side) in enumerate(((PURPLE,-1),(PINK,1),(CYAN,0))):
            points=[]
            for j in range(59):
                u=j/58
                radius=sin(pi*u)**.81
                points.append((-116+231*u,side*radius*(14+4*sin(14*u-phase))
                               +radius*(2.5+abs(side)*2)*sin(9*u-phase+i)))
            for layer,(width,tint,alpha) in enumerate(((12,color,.095),(7,color,.22),
                                                       (3.6,color,.75),(1.30,WHITE,.90))):
                for j,((x,y),(xx,yy)) in enumerate(zip(points,points[1:])):
                    u=j/58
                    r=width*(.16+.84*u)
                    fill([(x-.035,y-r),(xx+.035,yy-r),(xx+.035,yy+r),(x-.035,y+r)],
                         tint,.01+i*.022+layer*.003,alpha*(.15+.85*u**.8))
        for i in range(12):
            age=(cycle+i/12)%1
            x=108-221*age
            y=(5+18*age)*sin(i*2.4+age*6)
            alpha=sin(pi*age)**1.8
            color=(PINK,PURPLE,GOLD)[i%3]
            depth=.083+i*.0015
            line([(x,y),(x+6+3*age,y+1.5)],1.25,color,depth,.60*alpha)
            spark(x,y,(1.3+i%4*.55)*alpha+.4,CREAM,depth+.0008,.95*alpha)
        glow(104,0,15,CYAN,.106,.70+.20*breath,.65)
        line([(94,0),(114,0)],2.1,WHITE,.113)
        spark(108,0,3.7+3*flare,WHITE,.116)

    else:
        fill([(-120,-56),(120,-56),(120,56),(-120,56)],INK,.001)
        glow(65,-8,72,PURPLE,.006,.74+.12*breath,.75)
        for side in (-1,1):
            line([(-114,side*42),(-101,side*49),(-72,side*49),(43,side*49),(57,side*46)],
                 .85,GOLD,.013,.53)
        for i in range(21):
            age=(cycle+i/21)%1
            x=-108+(i*53)%212+4*sin(age*tau+i)
            y=-47+91*age
            alpha=sin(pi*age)**2*(.18 if x<22 else .56)
            spark(x,y,.8+i%4*.43,GOLD if i%3==0 else PINK,.016+i*.0002,alpha)
        phoenix(66,2,.87,.036)
    return art
