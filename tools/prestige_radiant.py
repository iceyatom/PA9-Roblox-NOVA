"""Prestige 0–7 artwork. Coordinates describe editable Blender mesh faces."""

from math import cos, exp, pi, sin, tau

STEMS = {
    "00": "prestige-00-bronze-chevron-molten",
    "01": "prestige-01-silver-bullet-ion",
    "02": "prestige-02-emerald-dagger-radiant",
    "03": "prestige-03-sapphire-shield-radiant",
    "04": "prestige-04-amethyst-axe-radiant",
    "05": "prestige-05-ruby-warhammer-radiant",
    "06": "prestige-06-lightning-trident-radiant",
    "07": "prestige-07-crystal-scepter-radiant",
}

INK = "0b0918"
PEARL = "f8fdff"
GOLD = "ffba46"
STEEL = "a3b5d3"
# Saturated emission, second energy color, frame metal, shell, focal coordinates.
PALETTES = {
    "00": ("ff7128", "ffd47c", "ffba80", "4b241c", (0, 19)),
    "01": ("4fbbff", "9e86ff", "dfedff", "223055", (1, 1)),
    "02": ("13ff82", "a6ff45", "c8e9ce", "123534", (7, 4)),
    "03": ("277aff", "25efff", "c7dbff", "142858", (0, -4)),
    "04": ("bd35ff", "ff62db", "ead2ff", "332050", (9, 7)),
    "05": ("ff305b", "ff932d", "ffd274", "4b1a27", (4, 2)),
    "06": ("1ce4ff", "ffcf32", "ffd264", "123553", (0, 9)),
    "07": ("21ffd8", "9a6bff", "ffe095", "252348", (7, 12)),
}


def outline(radius, x=0, y=0, squash=1):
    return [(x+radius*cos(i*tau/64), y+radius*squash*sin(i*tau/64)) for i in range(64)]


def bevel(w,h,b):
    return [(-w+b,-h),(w-b,-h),(w,-h+b),(w,h-b),
            (w-b,h),(-w+b,h),(-w,h-b),(-w,-h+b)]


def seal(key, face, edge, jewel, phase):
    """Draw the rank emblem and return the bevel paths for traveling highlights."""
    if key == "00":
        face([(-52,-11),(0,39),(52,-11),(49,-26),(35,-36),(0,-9),
              (-35,-36),(-49,-26)],"341717",0)
        face([(-49,-12),(0,35),(49,-12),(47,-23),(35,-31),(0,-4),(-35,-31),(-47,-23)],
             "8c391e",1)
        face([(-49,-12),(0,35),(0,18),(-39,-22)],"ffb071",2)
        face([(0,35),(49,-12),(39,-23),(0,18)],"d6753f",2)
        face([(-39,-22),(0,18),(0,-4),(-35,-31)],"b75532",3)
        face([(0,18),(39,-23),(35,-31),(0,-4)],"984525",3)
        face([(-37,-15),(0,24),(37,-15),(32,-18),(0,11),(-32,-18)],"ff9253",4)
        edge([(-47,-11),(0,34),(47,-11)],1.25,"ffdc9b",5)
        edge([(-31,-20),(0,10),(31,-20)],1.25,"ffefac",5)
        for i in range(2):
            wave=(.5+.5*cos(phase-i*.9))
            inset=(10+i*7)+wave*2
            edge([(-24+i*4,-24-inset*.23),(0,-6-inset*.54),(24-i*4,-24-inset*.23)],
                 2.9-i*.85,"ff8047",6+i,.23+.47*wave)
        jewel(0,20,7,8,"ffc35b",8)
        return [(-46,-11),(-23,11),(0,34),(23,11),(46,-11)], [(-32,-19),(0,11),(32,-19)]
    if key == "01":
        a=-.58
        def rotate(points):
            return [(x*cos(a)-y*sin(a),x*sin(a)+y*cos(a)) for x,y in points]
        def facet(points,tint,depth):
            face(rotate(points),tint,depth)
        facet([(-25,-37),(-22,-45),(22,-45),(25,-37),(20,-31),(20,10),
               (13,31),(0,46),(-13,31),(-20,10),(-20,-31)],"13182a",0)
        facet([(-20,-39),(20,-39),(17,-31),(17,9),(11,29),(0,42),
               (-11,29),(-17,9),(-17,-31)],"7e93b7",1)
        facet([(-17,9),(-11,29),(0,42),(2,21),(-5,10)],"e4f2ff",3)
        facet([(-5,10),(2,21),(0,42),(11,29),(17,9)],"aac2e4",3)
        facet([(-17,6),(-8,6),(-8,-30),(-17,-30)],"cde2ff",3)
        facet([(8,6),(17,6),(17,-30),(8,-30)],"a4bbde",3)
        facet([(-9,7),(9,7),(8,-29),(-8,-29)],"253c7c",4)
        facet([(-6,5),(6,3),(5,-25),(-5,-25)],"4cbbff",5)
        facet([(-6,5),(-1,-1),(1,-20),(-5,-25)],"baf2ff",6)
        for y in (-35,8):
            facet([(-18,y-2),(18,y-2),(18,y+2),(-18,y+2)],STEEL,7)
            edge(rotate([(-16,y+2),(12,y+2)]),1.4,PEARL,8)
        return rotate([(-15,-28),(-15,10),(-8,28),(0,42)]), rotate([(15,11),(13,-28),(-16,-36)])
    if key == "02":
        face([(-39,-37),(-33,-47),(-19,-44),(1,-21),(12,-28),(25,-16),(16,-10),
              (33,5),(45,42),(12,34),(-10,16),(-12,1),(-20,10),(-31,3),(-15,-14)],"163146",0)
        face([(-35,-37),(-25,-43),(-2,-18),(-9,-12)],"607996",1)
        face([(-13,-8),(-9,13),(13,34),(43,43),(32,11),(11,-10)],"22c958",2)
        face([(-13,-8),(-9,13),(13,34),(43,43),(11,11)],"7aff94",3)
        face([(11,-10),(11,11),(43,43),(32,11)],"08a66b",3)
        face([(-28,3),(-19,9),(-10,-2),(4,-5),(23,-16),(13,-25),(1,-16),(-11,-14)],STEEL,5)
        face([(-28,3),(-19,9),(-10,-2),(4,-5),(23,-16),(18,-16),(-11,-7)],PEARL,6)
        jewel(-4,-9,8,6,"05ff79",7)
        return [(-8,12),(13,34),(42,42)], [(39,40),(18,17),(-9,-10)]
    if key == "03":
        border=[(0,47),(18,31),(43,27),(44,10),(33,-19),(0,-47),(-33,-19),(-44,10),(-43,27),(-18,31)]
        face(border,STEEL,0)
        face([(0,47),(18,31),(43,27),(44,10),(33,-19),(0,-47),(0,34)],"6388c8",1)
        inner=[(u*.81,v*.82) for u,v in border]
        face(inner,"182ca2",2)
        face(inner[:6]+[(0,3)],"1f50db",3)
        face(inner[6:]+[(0,38),(0,4),(-17,-16)],"316aff",3)
        face([(-33,19),(-14,23),(-21,11),(-31,3)],"5f9fff",4)
        jewel(0,-5,22,26,"23dfff",5)
        return [(-43,27),(-18,31),(0,47),(18,31),(43,27)], [(29,-17),(0,-42),(-29,-17)]
    if key == "04":
        face([(-37,-41),(-26,-48),(3,-8),(-7,-4)],"6d28a9",0)
        edge([(-33,-39),(-8,-7)],3.2,"db91fb",1)
        face([(-7,14),(15,12),(29,23),(33,47),(46,33),(50,9),(42,-12),
              (19,-27),(24,-8),(18,0),(-2,-4)],"8724d0",2)
        face([(33,47),(46,33),(50,9),(42,-12),(19,-27),(32,-8),(41,10),(40,27)],"f88cff",3)
        face([(-25,10),(-15,24),(0,17),(12,22),(17,8),(31,2),(22,-8),(7,-5),(-5,-14)],STEEL,4)
        face([(-25,10),(-15,24),(0,17),(12,22),(7,10),(-8,4)],PEARL,5)
        jewel(3,8,11,12,"b722f7",6)
        return [(34,45),(46,32),(49,10),(41,-11),(21,-24)], [(-25,10),(-15,24),(3,16),(15,9)]
    if key == "05":
        face([(-36,-44),(-45,-35),(-12,0),(-2,-7)],"5b455f",0)
        edge([(-39,-35),(-11,-4)],3,"ab7e9a",1)
        face([(-26,13),(-16,33),(-2,39),(37,25),(48,11),(34,-15),(25,-22),(-15,-7)],"9e1435",2)
        face([(-26,13),(-16,33),(-2,39),(37,25),(11,7),(-15,1)],"ff3a63",3)
        face([(-15,1),(11,7),(37,25),(33,7),(24,-18)],"e01a51",3)
        for rim in ([(-29,14),(-20,34),(-8,42),(1,41),(-9,29),(-19,7)],
                    [(29,-21),(47,10),(41,22),(34,12),(23,-16)]):
            face(rim,GOLD,4)
            edge(rim[:3],2.1,"ffefbe",5)
        flicker=4*sin(phase)
        face([(1,31),(13,39),(18,49+flicker),(25,42),(35,43),(45,51-flicker),
              (43,34),(30,30),(19,25)],"ff6529",5)
        face([(14,36),(25,36),(41,45-flicker),(35,35),(24,29)],"ffbb4d",6)
        jewel(0,2,11,12,"ff235a",7)
        return [(-28,14),(-19,34),(-6,40),(26,29)], [(27,-20),(45,9),(40,17)]
    if key == "06":
        face([(-6,-46),(7,-46),(5,13),(-4,13)],"188fba",0)
        edge([(-1,-42),(-1,18)],2.9,"7bfbff",1)
        face([(-40,16),(-34,39),(-23,18),(-28,20),(-23,9),(-8,4),(-5,23),
              (-12,22),(0,48),(12,22),(5,23),(8,4),(23,9),(28,20),(23,18),
              (34,39),(40,16),(35,17),(29,-1),(0,-13),(-29,-1),(-35,17)],"d98a2e",2)
        edge([(-34,36),(-27,9),(-13,-1),(0,-9),(13,-1),(27,9),(34,36)],4.8,"ffe384",3)
        face([(-8,22),(0,48),(8,22),(3,24),(1,6),(-3,9),(-4,24)],"fff0a4",4)
        jewel(0,2,12,13,"26d9ff",5)
        for side in (-1,1):
            bolt=[(side*u,v+3*sin(phase+side)) for u,v in ((29,12),(39,20),(35,9),(43,12),(32,-3))]
            edge(bolt,4.2,"0cc6ff",6,.56)
            edge(bolt,1.15,PEARL,7)
        return [(0,9),(0,30),(0,45)], [(-35,27),(-25,8),(0,-9),(25,8),(35,27)]
    face([(-33,-47),(-23,-46),(7,-10),(-3,-3)],"9e37cf",0)
    edge([(-28,-43),(-9,-20),(5,-7)],3.3,"d092fb",1)
    face([(-19,8),(-15,24),(-2,31),(0,15),(16,3),(31,14),(38,27),(42,12),
          (33,-5),(12,-14),(-5,-16)],"bd722a",2)
    jewel(8,18,21,28,"20e3be",3)
    face([(-19,8),(-15,24),(-12,8),(3,-1),(11,9),(21,1),(33,10),(38,27),
          (39,11),(31,-1),(15,-10),(-4,-14)],GOLD,5)
    jewel(10,-2,7,10,"2dfbdb",6)
    for i,(x,y) in enumerate(((-23,22),(32,-10))):
        jewel(x+2*cos(phase+i),y+4*sin(phase+i*pi),4.8,8,"42fadd",7)
    return [(-13,24),(8,45),(29,20)], [(37,19),(31,2),(14,-8),(-4,-13)]


def radiant_art(art_type, key, kind, phase):
    art=art_type()
    accent,secondary,metal,shell,(fx,fy)=PALETTES[key]
    cycle=phase/tau
    beat=(.5+.5*cos(phase))**3
    flash=(.5+.5*cos(phase-tau/3))**16

    def rgb(value):
        return tuple(int(value[i:i+2],16)/255 for i in (0,2,4))

    def fill(p,c,z,a=1):
        art.fill(p,rgb(c),z,a)

    def line(p,w,c,z,a=1):
        art.line(p,w,rgb(c),z,a)

    def spark(x,y,r,c,z,a=1):
        art.sparkle(x,y,r,rgb(c),z,a)

    def glow(x,y,r,c,z,strength,squash=1):
        previous=0
        for i in range(1,24):
            u=1-i/24
            opacity=strength*(exp(-4*u*u)-exp(-4))
            points=outline(r*u,x,y,squash)
            if kind==3:
                points=[(min(120,a),max(-56,min(56,b))) for a,b in points]
            fill(points,c,z+i*.0001,(opacity-previous)/(1-previous))
            previous=opacity

    def embers(x,y,r,z):
        for i in range(10):
            age=(cycle+i*.193)%1
            alpha=sin(pi*age)**2
            a=i*2.399+age*.72
            dx,dy=cos(a),sin(a)
            d=r*(.49+.51*age)
            u,v=x+d*dx,y+d*dy
            c=secondary if i%3==0 else accent
            line([(u-r*.16*dx,v-r*.16*dy),(u,v)],.80,c,z+i*.0002,.65*alpha)
            for ghost in (2,1):
                q=r*ghost*.12
                spark(u-q*dx,v-q*dy,r*.025,c,z+.003+ghost*.0002,.44*alpha/ghost)
            spark(u,v,r*(.027+.015*(i%3)),PEARL,z+.006+i*.0002,alpha)

    def orbit(x,y,r,z):
        for i,c in enumerate((accent,secondary)):
            positions=[]
            for j in range(49):
                a=(1-2*i)*phase+j*.079+i*pi
                u,v=r*cos(a),r*.79*sin(a)
                tilt=.38 if i==0 else -.54
                positions.append((x+u*cos(tilt)-v*sin(tilt),y+u*sin(tilt)+v*cos(tilt)))
            zz=z+i*.011
            line(positions,r*.28,c,zz,.11+.08*beat)
            line(positions[7:],r*.16,c,zz+.002,.21+.11*beat)
            line(positions[9:],r*.061,c,zz+.004,.82)
            line(positions[25:43],max(.55,r*.025),PEARL,zz+.005,.66+.32*beat)
            px,py=positions[44]
            spark(px,py,r*(.058+.10*flash),PEARL,zz+.008,.76+.24*flash)

    def badge(x,y,s,z):
        def at(points):
            return [(x+u*s,y+v*s) for u,v in points]
        def face(points,c,i):
            fill(at(points),c,z+i*.003)
        def edge(points,w,c,i,a=1):
            line(at(points),w*s,c,z+i*.003,a)
        def jewel(u,v,w,h,c,i):
            north,east,south,west=(u,v+h),(u+w,v),(u,v-h),(u-w,v)
            face([(u,v+h+1.4),(u+w+1.4,v),(u,v-h-1.4),(u-w-1.4,v)],"141128",i)
            face([north,east,south,west],c,i+.18)
            fill(at([north,west,(u,v-1)]),PEARL,z+(i+.39)*.003,.70)
            fill(at([east,south,(u,v-1)]),shell,z+(i+.39)*.003,.59)
        a,b=x+fx*s,y+fy*s
        glow(a,b,48*s,accent,z-.021,.70+.21*beat)
        orbit(x,y,44*s,z-.018)
        for i,path in enumerate(seal(key,face,edge,jewel,phase)):
            p=at(path)
            zz=z+.026+i*.003
            line(p,6.5*s,accent,zz,.22+.12*beat)
            line(p,2.2*s,secondary,zz+.0018,.61+.26*beat)
            lengths=[((u-q)**2+(v-r)**2)**.5 for (u,v),(q,r) in zip(p,p[1:])]
            distance=(.5+.5*sin(phase+i*pi))*sum(lengths)
            for (u,v),(q,r),span in zip(p,p[1:],lengths):
                if distance<=span:
                    t=distance/span
                    xx,yy=u+(q-u)*t,v+(r-v)*t
                    f=4.5*s/span
                    line([(xx-(q-u)*f,yy-(r-v)*f),(xx+(q-u)*f,yy+(r-v)*f)],1.35*s,
                         PEARL,zz+.003,.92)
                    spark(xx,yy,(1.9+4.1*flash)*s,PEARL,zz+.004,.82+.17*flash)
                    break
                distance-=span
        glow(a,b,27*s,secondary,z+.037,.60+.27*beat)
        glow(a,b,12*s,accent,z+.042,.72+.23*beat)
        fill(outline((2.8+2.2*beat)*s,a,b),PEARL,z+.046,.94)
        spark(a,b,(4.2+6*flash)*s,PEARL,z+.048,.83+.17*flash)

    if kind==0:
        fill(bevel(60,60,0),INK,.001)
        fill(bevel(58,58,12),shell,.003)
        for i in range(4):
            angle=i*pi/2
            def rotate(p):
                return [(u*cos(angle)-v*sin(angle),u*sin(angle)+v*cos(angle)) for u,v in p]
            if key=="01":
                plate=[(-58,45),(-45,58),(-11,58),(-22,54),(-43,53),(-53,43),(-54,22),(-58,13)]
            elif key=="00":
                plate=[(-58,43),(-43,58),(-20,58),(-33,52),(-47,47),(-52,33),(-58,20)]
            else:
                plate=[(-57,44),(-44,57),(-16,57),(-33,52),(-47,47),(-52,30),(-57,17)]
            fill(rotate(plate),metal,.006)
            line(rotate([(-52,16),(-52,36),(-36,52),(-11,52)]),1.4,accent,.011,.82)
            travel=(cycle+.25*i)%1
            yy=18+23*travel
            spark(*rotate([(-54,yy)])[0],2.65+2*flash,PEARL,.015,sin(pi*travel)**.6)
        glow(0,-1,58,accent,.017,.51+.31*beat)
        badge(0,0,.90,.061)
        embers(0,0,47,.143)
    elif kind==1:
        glow(0,0,35.8,accent,.001,.43+.23*beat)
        fill(outline(31),metal,.007)
        fill(outline(29.4),shell,.008)
        fill(outline(27.2),INK,.009)
        rim=[(30*cos(phase+j*.076),30*sin(phase+j*.076)) for j in range(16)]
        line(rim,2.1,secondary,.013)
        line(rim[7:],.92,PEARL,.016)
        badge(0,0,.52,.053)
        embers(0,0,28,.130)
    elif kind==2:
        frequency={"00":10,"01":19,"02":11,"03":8,"04":16,"05":12,"06":13,"07":18}[key]
        for i,c in enumerate((accent,secondary,accent)):
            path=[]
            for j in range(61):
                u=j/60
                wave=sin(frequency*u-phase+i*2.3)
                if key=="06":
                    wave=.62*wave+.38*sin(69*u+2*phase+i)
                elif key=="01":
                    wave*=.56
                elif key=="00":
                    wave=.78*wave+.22*sin(u*25-2*phase+i)
                path.append((-116+230*u,(.32+.68*u)*sin(pi*u)**.66*(11+i*3)*wave))
            for layer,(width,tint,alpha) in enumerate(((13,c,.13),(8.5,c,.28),
                                                       (3.4,c,.92),(1.20,PEARL,.95))):
                for j,((x,y),(xx,yy)) in enumerate(zip(path,path[1:])):
                    u=(j+1)/60
                    w=width*(.14+.86*u)
                    fill([(x-.03,y-w),(xx+.03,yy-w),(xx+.03,yy+w),(x-.03,y+w)],tint,
                         .004+i*.017+layer*.002,alpha*u**.7*(.69+.31*beat))
        for i in range(12):
            age=(cycle+i/12)%1
            alpha=sin(pi*age)**2
            x=110-218*age
            y=(6+16*age)*sin(i*2.4+age*5)
            d=.066+i*.0008
            line([(x,y),(x+5+8*age,y*.90)],1.40,secondary,d,.63*alpha)
            spark(x+4,y*.94,1.65,accent,d+.0002,.38*alpha)
            spark(x,y,1.8+i%4*.61,PEARL,d+.0004,alpha)
        glow(101,0,18,accent,.087,.76+.19*beat,.67)
        glow(107,0,10,secondary,.091,.65+.25*beat,.59)
        line([(92,0),(114,0)],2.4+1.5*beat,PEARL,.097)
        spark(109,0,3.9+4.1*flash,PEARL,.102)
    else:
        fill(bevel(120,56,0),INK,.001)
        glow(67,-1,72,accent,.004,.66+.18*beat,.78)
        for s in (-1,1):
            line([(-112,s*42),(-99,s*50),(-62,s*50),(-43,s*46),(100,s*46),(111,s*37)],
                 1.1,metal,.010,.64)
            xx=-92+186*(.5+.5*sin(phase+s*pi/2))
            line([(xx-7,s*46),(xx+7,s*46)],1.2,secondary,.014,.60+.39*beat)
        badge(65,-1,.85,.056)
        embers(65,0,46,.143)
    return art
