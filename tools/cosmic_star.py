"""Animated plasma artwork for the Prestige Master cosmetic atlas."""

from math import cos, exp, pi, sin, tau


INK = (12, 6, 27)
VIOLET = (105, 29, 242)
MAGENTA = (255, 36, 202)
CYAN = (13, 226, 255)
GOLD = (255, 189, 64)
WHITE = (252, 251, 255)
PALE_GOLD = (255, 243, 171)


def cosmic_art(art_type, kind, phase):
    art = art_type()
    progress = phase / tau
    crest = (.5 + .5*cos(phase - tau*5/12))**6
    release = (progress - 5/12) % 1

    def paint(rgb):
        return tuple(channel / 255 for channel in rgb)

    def fill(points, rgb, depth, alpha=1):
        art.fill(points, paint(rgb), depth, alpha)

    def line(points, width, rgb, depth, alpha=1):
        art.line(points, width, paint(rgb), depth, alpha)

    def disc(x, y, radius, rgb, depth, alpha=1, squash=1):
        points = [(x+radius*cos(i*tau/72), y+squash*radius*sin(i*tau/72)) for i in range(72)]
        if kind == 3:
            points = [(min(120,u), max(-56,min(56,v))) for u,v in points]
        fill(points, rgb, depth, alpha)

    def spark(x, y, size, rgb, depth, alpha):
        art.sparkle(x, y, size, paint(rgb), depth, alpha)

    def panel(w, h, bevel):
        return [(-w+bevel,-h), (w-bevel,-h), (w,-h+bevel), (w,h-bevel),
                (w-bevel,h), (-w+bevel,h), (-w,h-bevel), (-w,-h+bevel)]

    def bloom(x, y, radius, rgb, depth, strength, squash=1):
        # Each concentric layer contributes only the difference in opacity.
        previous = 0
        for i in range(24):
            u = 1-i/24
            opacity = strength*(exp(-4*u*u)-exp(-4))
            if i:
                disc(x, y, radius*u, rgb, depth+i*.0001,
                     (opacity-previous)/(1-previous), squash)
            previous = opacity

    def jewel(x, y, scale, depth, wings=False):
        def local(points):
            return [(x+u*scale, y+v*scale) for u, v in points]

        if wings:
            for side in (-1, 1):
                for feather in range(3):
                    tip_y = 25-feather*13
                    quill = [(side*10,-11-feather*3), (side*22,1-feather*7),
                             (side*39,tip_y), (side*37,tip_y-12),
                             (side*29,tip_y-21), (side*18,-17-feather*3)]
                    fill(local(quill), (146, 65, 28), depth+feather*.001)
                    fill(local(quill[:4]), GOLD, depth+.004+feather*.001)
                    line(local(quill[1:3]), .9*scale, PALE_GOLD, depth+.008+feather*.001, .9)
            for i, (u, v) in enumerate(((-28,26), (0,39), (28,26))):
                v += 2*sin(phase+i*1.7)
                gem = [(u,v+6), (u+4,v), (u,v-7), (u-4,v)]
                fill(local(gem), VIOLET, depth+.010)
                fill(local([gem[0], gem[1], (u,v-1), gem[3]]), CYAN, depth+.011)
                fill(local([(u,v-1), gem[2], gem[3]]), MAGENTA, depth+.012)

        points = [((30 if not i%2 else 13)*cos(pi/2+i*pi/5),
                   (30 if not i%2 else 13)*sin(pi/2+i*pi/5)) for i in range(10)]
        facets = [CYAN, (52, 240, 255), (24, 145, 246), VIOLET, (228, 48, 244),
                  MAGENTA, (182, 33, 244), VIOLET, (108, 75, 241), (56, 183, 255)]
        fill(local([(1.10*u,1.10*v) for u,v in points]), (83,34,45), depth+.014)
        fill(local(points), GOLD, depth+.015)
        inner = [(u*.82,v*.82) for u,v in points]
        for i, rgb in enumerate(facets):
            fill(local([(0,0), inner[i], inner[(i+1)%10]]), rgb, depth+.016)
        line(local(points[:3]), .8*scale, PALE_GOLD, depth+.017)
        line(local(points[6:10]), .65*scale, PALE_GOLD, depth+.017)
        bloom(x,y,17*scale,CYAN,depth+.018,.54+.2*crest)
        spark(x,y,(5+4*crest)*scale,WHITE,depth+.022,.90+.10*crest)

    def plasma(x, y, scale, depth, flare_radius):
        bloom(x,y,51*scale,VIOLET,depth,.55+.18*crest)
        for side, rgb in ((-1, MAGENTA), (1, CYAN)):
            bloom(x+side*11*scale,y+side*3*scale,36*scale,rgb,
                  depth+.025+(side+1)*.002,.63+.16*crest)

        # Twist two differently inclined ribbons around the bright center.
        for index, rgb in enumerate((CYAN, MAGENTA)):
            tilt = (-.42 if index == 0 else .54) + .09*sin(phase+index)
            angle = phase + pi*index
            orbit = []
            for i in range(39):
                a = angle + i*4.9/38
                u = (30+2*crest)*cos(a)
                v = (13+2*crest)*sin(a) + 2*sin(3*a+phase)
                orbit.append((x+(u*cos(tilt)-v*sin(tilt))*scale,
                              y+(u*sin(tilt)+v*cos(tilt))*scale))
            z = depth+.057+index*.014
            line(orbit, 11*scale, rgb, z, .09+.07*crest)
            line(orbit, 6*scale, rgb, z+.002, .18+.12*crest)
            line(orbit[8:-1], 2.8*scale, rgb, z+.003, .83)
            line(orbit[23:36], 1.15*scale, WHITE, z+.006, .64+.33*crest)
            for echo in (1, 2, 3):
                tx, ty = orbit[29-echo*3]
                spark(tx,ty,(2.5-echo*.52)*scale,rgb,z+.007+echo*.0001,.48/echo)
            sx, sy = orbit[29]
            spark(sx, sy, (2.5+1.4*crest)*scale, GOLD, z+.009, .72+.22*crest)

        r = (5.5+4*crest)*scale
        disc(x, y, r*2, CYAN, depth+.092, .26+.16*crest)
        disc(x, y, r*1.35, (172, 239, 255), depth+.096, .78)
        disc(x, y, r, WHITE, depth+.100)

        # A soft expanding halo and a handful of four-point glints at the crest.
        travel = min(release/.49, 1)
        alpha = sin(pi*travel)**2
        radius = (13+(flare_radius-13)*travel)*scale
        halo = [(x+radius*cos(a*tau/64), y+radius*sin(a*tau/64)) for a in range(65)]
        line(halo, 3.2*scale, CYAN, depth+.104, .20*alpha)
        line(halo, 1*scale, WHITE, depth+.106, .64*alpha)
        for i in range(6):
            age = min(1, max(0, (release-i*.026)/.42))
            opacity = sin(pi*age)**2
            angle = i*tau/6 + .24 + .30*age
            distance = (14 + (flare_radius-14)*age)*scale
            spark(x+distance*cos(angle), y+distance*sin(angle), (1.8+i%3)*scale,
                  WHITE if i%2 == 0 else GOLD, depth+.11+i*.001, opacity)

    if kind == 0:
        fill([(-60,-60), (60,-60), (60,60), (-60,60)], INK, .01)
        fill(panel(58,58,13), (117,58,18), .02)
        fill(panel(56,56,12), GOLD, .03)
        fill(panel(52,52,11), (51,20,77), .04)
        fill(panel(49,49,9), INK, .05)
        for side, rgb in ((-1, MAGENTA), (1, CYAN)):
            points = [(side*47,-20), (side*47,34), (side*34,47), (side*11,47)]
            line(points, 5, rgb, .055+(side+1)*.001, .27+.24*crest)
            line(points, 1.4, rgb, .058+(side+1)*.001, .7)
        offset = 27*cos(phase)
        line([(offset-9,-55), (offset+9,-55)], 1.7, WHITE, .061, .60+.34*crest)
        plasma(0, 0, 1.17, .07, 40)
        jewel(0, -2, 1.03, .19, wings=True)

    elif kind == 1:
        bloom(0,0,36,CYAN,.005,.28+.15*crest)
        disc(0, 0, 30.5, (116,58,26), .02)
        disc(0, 0, 29.8, GOLD, .03)
        disc(0, 0, 27.9, INK, .04)
        plasma(0, 0, .69, .05, 36)
        jewel(0, -1, .60, .18)
        rim = [(30*cos(phase+i*.09), 30*sin(phase+i*.09)) for i in range(9)]
        line(rim, 1.5, WHITE, .20, .74+.24*crest)

    elif kind == 2:
        # Counterflow gives the wake bright braids and a tapered tail.
        for strand in range(3):
            rgb = (VIOLET, CYAN, MAGENTA)[strand]
            angle = phase + strand*tau/3
            for layer, (width, base, strength) in enumerate(((11,rgb,.20), (6,rgb,.36),
                                                               (2.7,rgb,.88), (1,WHITE,.93))):
                z = .02+strand*.028+layer*.005
                for i in range(52):
                    u, v = i/52, (i+1)/52
                    x, xx = -115+228*u, -115+228*v
                    y = (11+3*crest)*sin(pi*u)**.78*sin(12*u-angle)
                    yy = (11+3*crest)*sin(pi*v)**.78*sin(12*v-angle)
                    a, b = width*(.13+.87*u), width*(.13+.87*v)
                    fill([(x-.07,y-a), (xx+.07,yy-b), (xx+.07,yy+b), (x-.07,y+a)],
                         base, z, strength*u**.73*(.72+.27*crest))
        for i in range(8):
            u = (progress+i/8) % 1
            x = 106-204*u
            y = (9+13*u)*sin(i*2.4+phase)
            for echo in (1, 2, 3):
                spark(x+echo*4,y-echo*.6,2.1-echo*.45,CYAN if i%2 else MAGENTA,
                      .11+i*.001+echo*.0001,sin(pi*u)**2*.42/echo)
            spark(x, y, (2.1+i%3)*sin(pi*u)+.35, GOLD if i%3 == 0 else WHITE,
                  .12+i*.001, sin(pi*u)**2*(.47+.53*crest))
        disc(106, 0, 8.8+2.7*crest, CYAN, .135, .28, .63)
        disc(107, 0, 4.8+2.2*crest, WHITE, .14, .84+.16*crest, .72)

    else:
        fill([(-120,-56), (120,-56), (120,56), (-120,56)], INK, .01)
        bloom(63,-5,71,MAGENTA,.014,.42+.12*crest,.78)
        for side in (-1, 1):
            points = [(-115,side*49), (-86,side*49), (-73,side*45), (30,side*45),
                      (43,side*50), (114,side*50)]
            line(points, 1, GOLD, .06+side*.001, .48)
        for i in range(17):
            x = -107+(i*53)%218
            y = -42+(i*31)%86
            glimmer = .25+.75*(.5+.5*sin(phase+i*1.4))**3
            spark(x, y, .85+(i%3)*.65, GOLD if i%5 == 0 else CYAN,
                  .07+i*.0003, glimmer*(.18 if x<7 else .58))
        plasma(64, 1, 1.21, .08, 39)
        jewel(64, -3, 1.14, .20, wings=True)
    return art
