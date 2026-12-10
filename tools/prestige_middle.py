"""Editable Prestige 2–8 emblem geometry and animation, in atlas-cell coordinates."""

from math import cos, exp, hypot, pi, sin, tau

STEMS = {
    "02": "prestige-02-emerald-dagger",
    "03": "prestige-03-sapphire-shield",
    "04": "prestige-04-amethyst-axe",
    "05": "prestige-05-ruby-warhammer",
    "06": "prestige-06-lightning-trident",
    "07": "prestige-07-crystal-scepter",
    "08": "prestige-08-infernal-crown",
}

INK = "100d19"
WHITE = "fff9eb"
SILVER = "afb6c5"
GOLD = "edaa40"
# Shell, bevel, accent, hot tint, core position, tracer shape.
PALETTES = {
    "02": ("182820", "a7b7ab", "44ee8a", "e2ffcf", (4, 6), (3, 7)),
    "03": ("141e3a", "9faec9", "39bcff", "e7fbff", (0, 4), (5, 9)),
    "04": ("281738", SILVER, "b745ff", "fbaaff", (3, 6), (8, 14)),
    "05": ("301720", GOLD, "fa2144", "ffb059", (6, 11), (7, 12)),
    "06": ("171f32", GOLD, "20d7ff", "fff0a7", (1, 3), (4, 18)),
    "07": ("25213b", GOLD, "23edce", "b0fff1", (13, 18), (9, 10)),
    "08": ("35121c", "ffb733", "ff3821", "ffd262", (0, -8), (12, 14)),
}


def color(value):
    return tuple(int(value[i:i+2],16)/255 for i in (0,2,4))


def ring(x, y, radius, squash=1):
    return [(x+radius*cos(i*tau/64),y+squash*radius*sin(i*tau/64)) for i in range(64)]


def panel(x, y, cut):
    return [(-x+cut,-y),(x-cut,-y),(x,-y+cut),(x,y-cut),
            (x-cut,y),(-x+cut,y),(-x,y-cut),(-x,-y+cut)]


def emblem(key, face, stroke, gem, phase):
    """Draw the colored faces and the bevel paths of each reference emblem."""
    if key == "02":
        face([(-37,-39),(-11,-9),(-22,1),(-17,12),(-7,4),(-1,15),
              (15,33),(42,45),(37,12),(26,-1),(13,-12),(21,-19),
              (15,-26),(4,-19),(-24,-46)],INK,0)
        face([(-32,-35),(-8,-9),(0,-17),(-24,-41)],"485451",1)
        face([(-34,-34),(-25,-38),(-24,-43),(-31,-46),(-38,-41)],SILVER,2)
        face([(-8,-5),(0,16),(16,32),(39,41),(34,13),(23,0),(8,-10)],"148648",2)
        face([(-8,-5),(0,16),(16,32),(39,41),(13,13)],"67fda1",3)
        face([(8,-10),(13,13),(39,41),(23,0)],"28c369",3)
        face([(-20,1),(-16,9),(-8,1),(1,-5),(10,-6),(19,-18),(14,-22),(3,-15),(-10,-11)],SILVER,5)
        gem(0,-9,7,8,"35e77b",6)
        return [(0,16),(16,32),(39,41)], [(-17,5),(-8,-2),(1,-7)]

    if key == "03":
        outline=[(0,45),(17,33),(39,28),(41,16),(36,-4),(26,-22),(0,-44),
                 (-26,-22),(-36,-4),(-41,16),(-39,28),(-17,33)]
        face(outline,"687a9c",0)
        face(outline[6:]+[(0,45),(0,-38)],SILVER,1)
        face([(u*.83,v*.82) for u,v in outline],"15358e",2)
        face([(0,36),(14,27),(32,23),(33,12),(29,-2),(21,-18),(0,-36)],"122461",3)
        face([(0,36),(-14,27),(-32,23),(-33,12),(-28,-3),(0,8)],"235cc8",3)
        gem(0,1,15,21,"35d7ff",5)
        return [(0,45),(-17,33),(-39,28),(-41,16)], [(0,-44),(26,-22),(36,-4)]

    if key == "04":
        face([(-38,-39),(-8,0),(-1,-1),(-29,-45)],"5e3683",0)
        stroke([(-34,-37),(-8,-2)],2.7,SILVER,1)
        face([(-14,5),(-16,18),(3,27),(12,20),(24,25),(35,45),
              (46,31),(49,16),(45,0),(33,-14),(20,-22),(28,-3),(18,7),(2,-5)],"7921b0",2)
        face([(12,20),(24,25),(35,45),(46,31),(49,16),(45,0),(33,-14),(20,-22),
              (36,1),(40,15),(36,29)],"e47cff",3)
        face([(-25,11),(-14,23),(0,19),(12,25),(14,11),(26,3),(17,-6),(7,0),(-5,-11)],SILVER,4)
        face([(-25,11),(-14,23),(0,19),(12,25),(3,11),(-4,4),(-13,9)],"e9e4ee",5)
        gem(2,8,10,13,"c436ff",6)
        return [(20,-22),(33,-14),(45,0),(49,16),(46,31),(35,45)], [(-25,11),(-14,23),(0,19)]

    if key == "05":
        face([(-35,-45),(-42,-38),(-12,2),(-4,-4)],"514152",0)
        stroke([(-35,-40),(-10,-6)],2.4,"998694",1)
        face([(-25,9),(-22,23),(-10,37),(4,40),(37,24),(47,11),
              (37,-6),(26,-14),(-11,-4)],"8b142d",2)
        face([(-19,10),(-15,25),(3,36),(39,21),(15,8)],"fa3859",3)
        face([(-19,10),(15,8),(39,21),(32,1),(18,-9)],"bd1838",3)
        for points in ([(-29,9),(-25,24),(-10,38),(1,41),(5,34),(-10,26),(-18,6)],
                       [(22,-13),(29,3),(41,23),(48,17),(49,8),(37,-12),(29,-17)]):
            face(points,GOLD,4)
            stroke(points[:4],1.7,"ffe29b",5)
        flicker=sin(phase)*2.8
        face([(15,32),(19,43),(32,45+flicker),(26,40),(36,40),(45,48-flicker),(43,32),(34,28)],"f75f2b",5)
        face([(24,33),(26,40),(35,38),(42,43-flicker),(39,34),(34,30)],"ffc447",6)
        gem(-2,1,9,11,"ff3667",7)
        return [(-25,24),(-10,38),(1,41)], [(22,-13),(29,3),(41,23)]

    if key == "06":
        face([(-6,-44),(6,-44),(5,4),(-5,4)],"158bb9",0)
        stroke([(-4,-43),(-2,10)],2.7,"8affff",1)
        face([(-34,21),(-40,17),(-32,40),(-23,19),(-28,20),(-23,10),(-7,6),
              (-5,27),(-12,26),(0,47),(12,26),(5,27),(7,6),(23,10),
              (28,20),(23,19),(33,40),(41,17),(35,20),(30,1),(15,-5),
              (0,-13),(-15,-5),(-30,1)],"b87421",2)
        face([(-36,19),(-32,39),(-28,18),(-25,7),(-12,2),(0,-4),(12,2),(25,7),
              (30,19),(33,39),(37,19),(30,4),(14,-3),(0,-11),(-14,-3),(-30,4)],"ffd04a",3)
        face([(-9,26),(0,47),(9,26),(3,28),(2,2),(-5,4),(-3,28)],"ffe48b",4)
        gem(0,3,10,12,"32daff",6)
        bolt=[(-39,10),(-32,23),(-34,14),(-28,15),(-36,3)]
        for sign in (-1,1):
            stroke([(sign*u,v+2*sin(phase+sign)) for u,v in bolt],1.35,"43d5ff",8,.72+.27*cos(phase)**2)
        return [(0,8),(0,28),(0,44)], [(8,0),(29,7),(33,30)]

    if key == "07":
        face([(-35,-42),(-28,-47),(-2,-16),(5,-4),(-4,2),(-12,-11)],"7b36bb",0)
        stroke([(-32,-40),(-6,-10)],2.8,"bd79f2",1)
        face([(-8,0),(-15,14),(-3,30),(5,33),(-3,18),(4,8),(22,7),(34,18),(40,8),
              (33,-4),(14,-10),(2,-18),(-9,-12)],"a96725",2)
        gem(13,20,19,24,"25edce",3)
        face([(-14,3),(-17,19),(-7,14),(-2,4),(8,-1),(14,9),(20,-1),(30,4),(37,18),(42,7),
              (32,-4),(17,-10),(4,-16),(-12,-7)],GOLD,7)
        gem(11,-1,6,8,"56ffe2",8)
        for i,(x,y) in enumerate(((-20,27),(38,-12))):
            gem(x,y+2.3*sin(phase+i*pi),5,8,"37dec6",8)
        return [(13,44),(-6,20),(13,-4)], [(42,7),(32,-4),(17,-10),(4,-16)]

    # Five gold spires with ruby finials and a larger shield-cut stone.
    crown=[(-44,-18),(-51,12),(-33,0),(-29,23),(-14,8),(0,34),
           (14,8),(29,23),(33,0),(51,12),(44,-18),(34,-29),(-34,-29)]
    face(crown,"ad5c20",0)
    face([(-44,-11),(-48,9),(-33,-2),(-28,22),(-16,6),(0,33),
          (16,6),(28,22),(33,-2),(48,9),(44,-11),(24,-9),(0,2),(-24,-9)],"ffd04b",2)
    face([(-42,-12),(-25,-9),(0,3),(25,-9),(42,-12),(34,-26),(-34,-26)],"8d132a",3)
    stroke([(-34,-26),(-16,-23),(0,-25),(16,-23),(34,-26)],3.8,GOLD,4)
    gem(0,-9,17,20,"ff324d",7)
    for x,y,r in ((-47,13,5),(-28,23,7),(0,34,9),(28,23,7),(47,13,5)):
        gem(x,y,r,r*1.45,"ff2844",5)
    for direction in (-1,1):
        points=[(direction*(30+j*.48+4*sin(j*.25-phase)), -24+j*1.44) for j in range(23)]
        stroke(points,5.2,"ff421e",10,.59)
        stroke(points[5:],1.8,"ffb630",11,.85)
    return [(-43,-10),(-32,-2),(-28,19),(-15,6),(0,31)], [(1,31),(15,7),(29,19),(34,-1),(45,-10)]


def middle_art(art_type, key, kind, phase):
    art = art_type()
    shell, bevel, accent, hot, (core_x,core_y), (bend,frequency) = PALETTES[key]
    tier = 0 if key in ("02","03") else 2 if key=="08" else 1
    progress = phase/tau
    pulse = .5+.5*cos(phase)

    def fill(points, tint, z, opacity=1):
        art.fill(points,color(tint),z,opacity)

    def line(points, width, tint, z, opacity=1):
        art.line(points,width,color(tint),z,opacity)

    def spark(x,y,radius,z,opacity,tint=WHITE):
        art.sparkle(x,y,radius,color(tint),z,opacity)

    def glow(x,y,radius,tint,z,strength,squash=1):
        previous=0
        for i in range(1,20):
            u=1-i/20
            opacity=strength*(exp(-4*u*u)-exp(-4))
            points=ring(x,y,radius*u,squash)
            if kind==3:
                points=[(min(120,a),max(-56,min(56,b))) for a,b in points]
            fill(points,tint,z+i*.00012,(opacity-previous)/(1-previous))
            previous=opacity

    def traveling(points, position, width, tint, z, strength):
        lengths=[hypot(b[0]-a[0],b[1]-a[1]) for a,b in zip(points,points[1:])]
        length=sum(lengths)
        start=max(0,position*length-width*1.7)
        stop=min(length,position*length+width*1.7)
        distance=0
        for a,b,span in zip(points,points[1:],lengths):
            lower,upper=max(start,distance),min(stop,distance+span)
            if lower<upper:
                section=[(a[0]+(b[0]-a[0])*(t-distance)/span,
                          a[1]+(b[1]-a[1])*(t-distance)/span) for t in (lower,upper)]
                line(section,width*.56,tint,z,strength)
            distance+=span

    def badge(x,y,scale,z):
        def transform(points):
            return [(x+a*scale,y+b*scale) for a,b in points]

        def face(points,tint,layer):
            fill(transform(points),tint,z+layer*.002)

        def stroke(points,width,tint,layer,alpha=1):
            line(transform(points),width*scale,tint,z+layer*.002,alpha)

        def gem(a,b,rx,ry,tint,layer):
            top,right,bottom,left=(a,b+ry),(a+rx,b),(a,b-ry),(a-rx,b)
            center=(a,b-.16*ry)
            face([(a,b+ry+1.7),(a+rx+1.7,b),(a,b-ry-1.7),(a-rx-1.7,b)],INK,layer)
            face([top,right,bottom,left],tint,layer+.24)
            fill(transform([top,left,center]),hot,z+(layer+.46)*.002,.76)
            fill(transform([right,bottom,center]),INK,z+(layer+.46)*.002,.37)

        target=(x+core_x*scale,y+core_y*scale)
        if tier:
            glow(*target,(39 if tier==2 else 29)*scale,accent,z-.008,.56+.27*pulse)
        paths=emblem(key,face,stroke,gem,phase)
        for i,path in enumerate(paths):
            path=transform(path)
            line(path,(1.5+1.4*tier)*scale,accent,z+.028,.19+.14*pulse)
            heading=.5+.5*sin(phase+i*pi)
            traveling(path,heading,max(1.3,4.6*scale),WHITE,z+.033,.78+.20*pulse)
            flash=(.5+.5*cos(phase-i*2.8))**14
            if flash>.03:
                spark(*path[1],(1.5+(2.5+tier)*flash)*scale,z+.035,flash)
        if tier:
            glow(*target,(17+7*tier)*scale,accent,z+.038,.50+.33*pulse)
            glow(*target,(7+2*tier)*scale,hot,z+.043,.39+.30*pulse)
            spark(*target,(2+1.3*tier+1.2*pulse)*scale,z+.047,.76+.22*pulse)

    def embers(x,y,scale,z):
        for i in range((2,6,11)[tier]):
            age=(progress+i*.173)%1
            alpha=sin(pi*age)**2
            angle=i*2.399+age*.55
            radius=(16+27*age)*scale
            dx,dy=cos(angle),sin(angle)
            px,py=x+radius*dx,y+radius*dy
            if tier==2:
                line([(px-7*scale*dx,py-7*scale*dy),(px,py)],1.4*scale,accent,z+i*.0002,.56*alpha)
                for echo in (1,2):
                    spark(px-echo*4*scale*dx,py-echo*4*scale*dy,scale,z+.004+echo*.0002,
                          alpha*.48/echo,hot)
            spark(px,py,(1.2+tier*.6)*scale,z+.006+i*.0002,alpha*(.6+.14*tier),hot)

    if kind==0:
        fill(panel(60,60,0),INK,.001)
        outer=panel(57,57,9)
        fill(outer,bevel,.004)
        fill(panel(53,53,8),shell,.006)
        fill(panel(49,49,7),INK,.007,.54)
        glow(0,0,55,accent,.009,.11+tier*.17+.07*pulse)
        for i in range(4):
            a=i*pi/2
            seam=[(-21,55),(-48,55),(-55,48),(-55,25)]
            seam=[(x*cos(a)-y*sin(a),x*sin(a)+y*cos(a)) for x,y in seam]
            line(seam,.8,hot,.013,.45)
            wave=(progress+i*.25)%1
            traveling(seam,wave,3.8,hot,.017,(.5 if not tier else .86)*sin(pi*wave)**.5)
        badge(0,0,.94,.033)
        embers(0,0,1,.085)
    elif kind==1:
        if tier:
            glow(0,0,35.8,accent,.002,.25+tier*.10+.13*pulse)
        fill(ring(0,0,31),bevel,.006)
        fill(ring(0,0,28.2),shell,.008)
        fill(ring(0,0,25.6),INK,.009,.37)
        arc=[(29.5*cos(phase+j*.064),29.5*sin(phase+j*.064)) for j in range(10)]
        line(arc,1.25,hot,.014,.74+.25*pulse)
        badge(0,0,.48,.022)
        embers(0,0,.55,.074)
    elif kind==2:
        for strand in range(tier+1):
            points=[]
            for j in range(55):
                u=j/54
                rise=sin(pi*u)**.82*bend
                y=rise*sin(frequency*u-phase+strand*2.15)
                if key=="06":
                    y+=rise*.56*sin(u*67-phase*2)
                points.append((-116+230*u,y))
            tint=hot if strand==1 else accent
            layers=((7+tier*2,tint,.11+tier*.06),(3.5+tier,tint,.47),
                    (1.8+tier*.42,bevel if not tier else tint,.87),(.65+tier*.32,WHITE,.78))
            for layer,(width,paint,strength) in enumerate(layers):
                for j,((x,y),(xx,yy)) in enumerate(zip(points,points[1:])):
                    u=(j+1)/54
                    r=width*(.13+.87*u)
                    light=.78+.22*sin(u*15-phase+strand)**2
                    fill([(x-.02,y-r),(xx+.02,yy-r),(xx+.02,yy+r),(x-.02,y+r)],
                         paint,.005+strand*.017+layer*.003,strength*u**.8*light)
            traveling(points,.12+.79*(.5+.5*sin(phase+strand)),4+tier*2,WHITE,.062+strand*.002,.93)
        for i in range((2,6,11)[tier]):
            age=(progress+i*.17)%1
            alpha=sin(pi*age)**2
            x=109-215*age
            y=(3+(6+tier*5)*age)*sin(i*2.399+age*5)
            if tier:
                line([(x,y),(x+8+4*tier,y+.8)],.85,accent,.071+i*.0002,alpha*.57)
            spark(x,y,(1.1+i%3*.55+tier*.6),.076+i*.0002,alpha,hot)
        if tier:
            glow(102,0,17,accent,.088,.54+.23*pulse,.66)
            line([(101,0),(114,0)],1+tier*.65,WHITE,.094,.85+.14*pulse)
    else:
        fill(panel(120,56,0),INK,.001)
        glow(68,-3,69,accent,.004,.17+tier*.22,.76)
        for sign in (-1,1):
            seam=[(-112,sign*43),(-101,sign*49),(-52,sign*49),(-38,sign*46),(109,sign*46)]
            line(seam,1,bevel,.010,.52)
            wave=(progress+(sign+1)*.25)%1
            traveling(seam,wave,5+2*tier,hot,.013,.65+.3*pulse)
        badge(68,-1,.81,.029)
        embers(69,0,.91,.081)
    return art
