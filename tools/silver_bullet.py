"""Geometry and loop poses for the Prestige 1 Silver Bullet cosmetics."""

from math import cos, pi, sin, tau


def silver_art(art_type, kind, phase):
    art = art_type()
    ink = (14, 17, 24)
    slate = (57, 66, 83)
    shade = (106, 117, 138)
    silver = (178, 189, 208)
    highlight = (232, 238, 248)
    blue = (137, 193, 238)
    white = (249, 252, 255)

    def pigment(rgb):
        return tuple(channel / 255 for channel in rgb)

    def fill(points, paint, z, alpha=1):
        art.fill(points, pigment(paint), z, alpha)

    def line(points, width, paint, z, alpha=1):
        art.line(points, width, pigment(paint), z, alpha)

    def spark(x, y, size, z, alpha):
        art.sparkle(x, y, size, pigment(white), z, alpha)

    def box(w, h, cut=0):
        if cut == 0:
            return [(-w,-h), (w,-h), (w,h), (-w,h)]
        return [(-w+cut,-h), (w-cut,-h), (w,-h+cut), (w,h-cut),
                (w-cut,h), (-w+cut,h), (-w,h-cut), (-w,-h+cut)]

    def circle(radius, x=0, y=0):
        return [(x+radius*cos(i*tau/80), y+radius*sin(i*tau/80)) for i in range(80)]

    def cartridge(x, y, scale, z):
        # The casing, dark collar, and ogive follow the shapes in the rank emblem.
        angle = pi/4

        def transform(points):
            return [(x+scale*(u*cos(angle)+v*sin(angle)),
                     y+scale*(v*cos(angle)-u*sin(angle))) for u, v in points]

        def face(points, paint, depth):
            fill(transform(points), paint, z+depth)

        face([(-20,-42), (-16,-47), (16,-47), (20,-42), (20,14),
              (18,29), (14,40), (8,48), (2,52), (-2,52), (-8,48),
              (-14,40), (-18,29), (-20,14)], ink, 0)
        face([(-16,-31), (16,-31), (16,8), (-16,8)], silver, .01)
        face([(8,-31), (16,-31), (16,8), (12,8)], shade, .02)
        face([(-16,-31), (-11,-31), (-9,8), (-16,8)], highlight, .02)
        face([(-16,-41), (-13,-43), (13,-43), (16,-41), (16,-35), (-16,-35)], shade, .01)
        face([(-16,-35), (16,-35), (16,-38), (-16,-38)], highlight, .02)
        face([(-16,5), (16,5), (16,8), (-16,8)], highlight, .03)
        face([(-16,12), (16,12), (15,25), (11,36), (6,44), (0,48),
              (-6,44), (-11,36), (-15,25)], silver, .01)
        face([(0,48), (6,44), (11,36), (15,25), (16,12), (7,12), (5,29)], shade, .02)
        face([(0,48), (-6,44), (-11,36), (-15,25), (-16,12), (-9,12), (-4,32)], highlight, .02)
        sweep = sin(phase)*5
        line(transform([(-8+sweep,-23), (-7+sweep,-6)]), scale*4, white, z+.04, .85)
        line(transform([(-8+sweep,-28), (-8+sweep,-26)]), scale*3, white, z+.04, .7)
        line(transform([(-7+sweep*.4,18), (-4+sweep*.4,29)]), scale*2, white, z+.04, .8)

    if kind == 0:
        fill(box(60,60), ink, .01)
        fill(box(58,58,9), shade, .02)
        fill([(-58,-49), (-58,49), (-49,58), (49,58), (55,52),
              (-46,52), (-51,46), (-51,-55)], silver, .03)
        fill(box(51,51,8), (25, 32, 46), .04)
        for i in range(12):
            fill(box(48-i*2,48-i*2,8), blue, .05+i*.002, .033)
        for sign in (-1, 1):
            y = sign*44
            line([(-41,y-sign*5), (-34,y), (34,y), (41,y-sign*5)], 1.3, shade, .08)
        x = 22*sin(phase)
        line([(x-14,54), (x+14,54)], 3.5, blue, .09, .3)
        line([(x-8,55), (x+8,55)], 1.2, white, .1, .86)
        cartridge(0, 0, .99, .12)
        spark(42, -43, 2.8, .2, max(0, cos(phase-1.0))**5)

    elif kind == 1:
        fill(circle(34), ink, .01)
        for radius, paint, z in ((32,silver,.02), (29,highlight,.03),
                                 (26,slate,.04), (22,shade,.05)):
            fill(circle(radius), paint, z)
        angle = phase - pi/4
        arc = [(30*cos(angle+i*.08), 30*sin(angle+i*.08)) for i in range(13)]
        line(arc, 3, blue, .06, .55)
        line(arc[3:10], 1.25, white, .07)
        cartridge(0, 0, .49, .10)

    elif kind == 2:
        # A tapered wake with a highlight that runs down its center.
        def center(u):
            return 4*sin(pi*u)*sin(tau*u-phase)

        for layer, (width, paint, opacity) in enumerate(((13,blue,.11), (8,blue,.23),
                                                          (3.3,silver,.78), (1.3,white,.94))):
            for i in range(44):
                u, v = i/44, (i+1)/44
                x, end_x = -113+226*u, -113+226*v
                y, end_y = center(u), center(v)
                a, b = width*u**1.3, width*v**1.3
                intensity = .74+.26*cos(tau*u-phase)**6
                fill([(x-.06,y-a), (end_x+.06,end_y-b), (end_x+.06,end_y+b), (x-.06,y+a)],
                     paint, .01+layer*.025, opacity*v**.6*intensity)
        for i in range(2):
            progress = (phase/tau+i*.5) % 1
            x = 99-175*progress
            y = (-1)**i*(8+10*progress)
            sparkle = sin(pi*progress)**4
            line([(x-12,y), (x,y)], 1.4, blue, .12, .70*sparkle)
            spark(x, y, 2.3, .14, sparkle)

    else:
        fill(box(120,56), (17, 22, 33), .01)
        # Keep the lighting and the emblem to the right of the player details.
        for i in range(16):
            fill(circle(45-i*2.2, 70+3*sin(phase), 1), blue, .02+i*.002, .034)
        for y in (-50, 50):
            line([(-116,y), (-43,y), (-34,y*.86), (23,y*.86), (33,y), (116,y)], 1, shade, .06)
        for i in range(3):
            x = 20+i*10
            line([(x,-53), (x+75,53)], 1, blue, .08+i*.002, .17)
        cartridge(70, -1, .98, .11)
        spark(92, 26, 3.2, .18, max(0, cos(phase))**4)
        spark(49, -29, 2.5, .18, max(0, -cos(phase))**4)
    return art
