"""Editable artwork geometry for the Prestige Zero bronze chevron atlas."""

from math import cos, pi, sin, tau


def bronze_art(draw, kind, phase):
    ink = (37, 17, 11)
    copper = (198, 89, 40)
    gold = (255, 171, 90)
    white = (255, 240, 216)
    art = draw()

    def pigment(rgb):
        return tuple(value / 255 for value in rgb)

    def fill(points, rgb, depth, opacity=1):
        art.fill(points, pigment(rgb), depth, opacity)

    def line(points, width, rgb, depth, opacity=1):
        art.line(points, width, pigment(rgb), depth, opacity)

    def spark(x, y, size, depth, opacity):
        art.sparkle(x, y, size, pigment(white), depth, opacity)

    def box(w, h, cut):
        if cut == 0:
            return [(-w, -h), (w, -h), (w, h), (-w, h)]
        return [(-w+cut, -h), (w-cut, -h), (w, -h+cut), (w, h-cut),
                (w-cut, h), (-w+cut, h), (-w, h-cut), (-w, -h+cut)]

    def disc(radius, x=0, y=0):
        return [(x+radius*cos(i*tau/80), y+radius*sin(i*tau/80)) for i in range(80)]

    def chevron(x, y, scale, depth, gleam):
        def face(points, rgb, layer, alpha=1):
            fill([(x+u*scale, y+v*scale) for u, v in points], rgb, depth+layer, alpha)

        face([(-51,-14), (0,33), (51,-14), (50,-26), (37,-36),
              (0,-7), (-37,-36), (-50,-26)], ink, 0)
        face([(-47,-15), (0,28), (47,-15), (45,-24), (35,-31),
              (0,-4), (-35,-31), (-46,-22)], (118, 45, 21), .01)
        face([(0,28), (47,-15), (35,-22), (0,5)], (171, 69, 37), .02)
        face([(-47,-15), (0,28), (0,5), (-35,-22)], copper, .02)
        face([(-47,-15), (0,28), (0,15), (-45,-16)], (250, 145, 67), .03)
        face([(-47,-15), (0,28), (0,25), (-45,-17)], gold, .04)
        face([(35,-22), (47,-15), (45,-24), (35,-31)], (92, 33, 17), .04)
        # The white reflection travels along the bright face, inside its bevel.
        u = -36 + 11*(1+sin(phase))
        v = .91*u + 24
        glint = [(u-2,v-1), (u+9,v+9), (u+12,v+9), (u+12,v+6),
                 (u+1,v-4), (u-2,v-4)]
        face(glint, white, .06, gleam)

    if kind == 0:
        fill(box(60, 60, 0), (28, 15, 13), .01)
        fill(box(59, 59, 10), (113, 48, 27), .02)
        fill([(-59,-49), (-59,49), (-49,59), (49,59), (57,51),
              (-45,51), (-51,45), (-51,-54)], (224, 125, 66), .03)
        fill(box(51, 51, 7), (24, 14, 14), .04)
        for step in range(15):
            fill(box(49-step*2.5, 49-step*2.5, 6), (126, 50, 29),
                 .05+step*.002, .036)
        for direction in (-1, 1):
            for offset in (0, 4):
                line([(-34,direction*(42+offset)), (-22,direction*(42+offset)),
                      (-17,direction*(39+offset)), (17,direction*(39+offset)),
                      (22,direction*(42+offset)), (34,direction*(42+offset))],
                     1, copper, .09+offset*.001, .65)
        chevron(0, 3, .9, .12, .82+.18*cos(phase))
        for x, y in ((-48, 48), (48, -48)):
            spark(x, y, 1.7 + 1.5*(1+sin(phase+x)), .25, .85)

    elif kind == 1:
        fill(disc(34), ink, .01)
        for radius, rgb, depth in ((32, copper, .02), (29, gold, .03), (26, ink, .04),
                                    (24, (116, 43, 22), .05), (20, (158, 62, 28), .06)):
            fill(disc(radius), rgb, depth)
        for i in range(3):
            angle = phase + i*tau/3
            arc = [(29*cos(angle+j*.09), 29*sin(angle+j*.09)) for j in range(8)]
            line(arc, 2.8, white, .08, 1-i*.25)
        chevron(0, 1, .45, .10, .65+.35*cos(phase))

    elif kind == 2:
        # Flight points right. Keep the widest end at the existing tracer anchor.
        def ribbon(v, offset):
            return -115+229*v, offset*sin(pi*v)**.8*sin(v*7-phase)

        for layer, (width, rgb, opacity, offset) in enumerate((
            (15, (174, 57, 22), .13, 6), (10, copper, .32, 5),
            (6, copper, .9, 4), (3, gold, .96, 4), (1.25, white, 1, 4),
        )):
            for i in range(48):
                v = i/48
                w = (i+1)/48
                x, y = ribbon(v, offset)
                u, z = ribbon(w, offset)
                a, b = width*v**1.3, width*w**1.3
                fill([(x-.06,y-a), (u+.06,z-b), (u+.06,z+b), (x-.06,y+a)],
                     rgb, .01+layer*.02, opacity*v**.52)
        for i in range(7):
            v = (phase/tau+i/7) % 1
            x = 111-216*v
            y = (-1)**i*(7+15*v)*sin(pi*v)
            size = .4+(3+i%3)*sin(pi*v)
            line([(x-size*2,y), (x,y)], .5+size*.35, gold, .13, .87*sin(pi*v))
        for i in range(3):
            v = (phase/tau+i/3) % 1
            x = 97-198*v
            line([(x-7,-10), (x+3,0), (x-7,10)], 3, gold, .15, sin(pi*v)**2)

    else:
        fill(box(120, 56, 0), (22, 13, 13), .01)
        # Keep the left half dark for the player name and stats.
        for i in range(22):
            radius = 53-i*2.1
            x = 64+3*cos(phase)
            fill(disc(radius, x, 0), (142, 52, 25), .02+i*.002, .064)
        for i in range(5):
            x = -4+i*18+6*sin(phase)
            line([(x-25,-53), (x+29,0), (x-25,53)], 1, copper, .071+i*.002, .25)
        for y in (-51, 51):
            line([(-115,y), (-86,y), (-79,y*.9), (28,y*.9), (36,y), (115,y)],
                 1, copper, .085, .57)
        chevron(66, 2, .81, .10, .76+.24*cos(phase))
        for i in range(10):
            v = (phase/tau+i/10) % 1
            x = 26 + (i*31)%83 + 7*sin(pi*v)
            y = -43+86*v
            spark(x, y, .5+1.2*sin(pi*v), .18, .64*sin(pi*v)**2)
    return art
