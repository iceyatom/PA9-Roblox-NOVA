"""Build editable Blender loops and Roblox atlases.

Run: blender -b -t 8 -P tools/render_prestige.py
Optional Blender arguments after --: one or more rank keys (00 through 10 or master).
"""
import math
import sys
from functools import partial
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bronze_chevron import bronze_art
from celestial_dragon import dragon_art
from cosmic_star import cosmic_art
from prestige_middle import STEMS as MIDDLE_STEMS, middle_art
from prestige_radiant import STEMS as RADIANT_STEMS, radiant_art
from silver_bullet import silver_art
from void_phoenix import phoenix_art

OUT = Path(__file__).resolve().parents[1] / "assets" / "prestige"
OUT.mkdir(parents=True, exist_ok=True)
TAU = math.tau
FRAMES = 12
# x count, first y, image width, image height. Keep in sync with PrestigeVisuals.
CELLS = ((8, 2, 120, 120), (12, 250, 72, 72), (4, 326, 240, 64), (4, 530, 240, 112))
LAYOUT = ((0, 0), (136, 24), (0, 136), (0, 216))
THEMES = {
    "00": ("Bronze Chevron", "ff904b", "ffd39b", ("-79,-24 0,43 79,-24", "-61,-46 0,9 61,-46", "-44,-64 0,-24 44,-64")),
    "01": ("Silver Bullet", "a4c7ef", "e7f6ff", ("-27,-69 -27,34 -15,64 0,80 15,64 27,34 27,-69 -27,-69", "-27,-43 27,-43", "-13,-24 -13,31 0,59 13,31")),
    "02": ("Emerald Dagger", "38ec90", "c9ff9d", ("0,87 25,48 16,-28 0,-40 -16,-28 -25,48 0,87", "0,68 0,-80", "-47,-26 -22,-38 22,-38 47,-26", "-14,-80 0,-90 14,-80")),
    "03": ("Sapphire Shield", "4e9dff", "b9eaff", ("-69,64 69,64 59,-12 37,-50 0,-79 -37,-50 -59,-12 -69,64", "-48,44 48,44 39,-12 0,-50 -39,-12 -48,44", "0,38 26,8 0,-30 -26,8 0,38")),
    "04": ("Amethyst Axe", "cb71ff", "f2c7ff", ("0,75 0,-84", "0,60 41,76 73,49 77,14 46,24 0,17", "0,60 -41,76 -73,49 -77,14 -46,24 0,17", "-12,-63 12,-63 -12,-75 12,-75")),
    "05": ("Ruby Warhammer", "ff4968", "ffbaa3", ("-19,49 19,49 37,69 66,63 73,49 73,12 61,-4 36,1 19,15 -19,15 -36,1 -61,-4 -73,12 -73,49 -66,63 -37,69 -19,49", "-10,15 -10,-73 0,-85 10,-73 10,15", "-52,17 -52,52", "52,17 52,52")),
    "06": ("Lightning Trident", "ffd439", "fff7ac", ("-59,78 -53,20 -28,-8 28,-8 53,20 59,78", "0,85 0,-83", "-67,52 -59,78 -43,64", "-16,62 0,85 16,62", "43,64 59,78 67,52", "-22,-52 22,-18 3,-18 22,11")),
    "07": ("Crystal Scepter", "80f4fa", "e2e6ff", ("0,82 34,53 28,14 0,-6 -28,14 -34,53 0,82", "0,82 12,42 0,-6 -12,42 0,82", "-34,53 34,53", "-48,17 -30,-6 0,-17 30,-6 48,17", "0,-17 0,-84", "-9,-60 9,-60")),
    "08": ("Infernal Crown", "ff6835", "ffe077", ("-81,46 -52,18 -31,59 -11,32 0,83 11,32 31,59 52,18 81,46 55,-47 -55,-47 -81,46", "-55,-28 55,-28", "0,28 18,-5 0,-23 -18,-5 0,28")),
    "09": ("Void Phoenix", "aa62ff", "ff87d9", ("-4,-70 -14,-22 -84,44 -83,69 -60,45 -27,40 -2,13 10,61 37,72 26,52 22,15 40,40 68,48 86,72 79,38 22,-16 13,-47 21,-74", "-70,24 -29,10 -10,-12", "68,26 35,12 14,-12", "2,-28 2,-87")),
    "10": ("Celestial Dragon", "56baff", "f2d48b", ("-54,-4 -77,-32 -56,-66 9,-75 59,-46 66,-15 48,13 9,8 -20,-15 -22,-35 3,-43 30,-34", "-53,-4 -44,32 -17,55 5,60 -1,81 24,64 48,74 34,52 61,39 46,12 10,20", "4,54 34,44 15,36 -5,43", "-39,31 -66,63 -51,20")),
    "master": ("Cosmic Star", "c891ff", "96fcff", ("0,91 24,29 85,18 38,-21 55,-77 0,-46 -55,-77 -38,-21 -85,18 -24,29 0,91", "0,57 12,15 52,10 21,-11 32,-46 0,-26 -32,-46 -21,-11 -52,10 -12,15 0,57", "0,24 21,0 0,-24 -21,0 0,24")),
}

def rgb(hexcode):
    return tuple(int(hexcode[i:i + 2], 16) / 255 for i in (0, 2, 4))

def color(a, b, amount):
    return tuple(x + (y - x) * amount for x, y in zip(a, b))

def path(text):
    return [tuple(map(float, p.split(","))) for p in text.split()]

def circle(radius, x=0, y=0, count=56):
    return [(x + radius * math.cos(i * TAU / count), y + radius * math.sin(i * TAU / count)) for i in range(count)]

def corner_box(w, h, r):
    return [(-w + r, -h), (w - r, -h), (w, -h + r), (w, h - r),
            (w - r, h), (-w + r, h), (-w, h - r), (-w, -h + r)]

class Art:
    def __init__(self):
        self.faces = []

    def fill(self, points, paint, z, alpha=1):
        self.faces.append((points, (*paint, alpha), z))

    def line(self, points, width, paint, z, alpha=1):
        for (x, y), (u, v) in zip(points, points[1:]):
            n = math.hypot(u - x, v - y)
            a, b = (v - y) * width / (n * 2), (x - u) * width / (n * 2)
            self.fill([(x + a, y + b), (u + a, v + b), (u - a, v - b), (x - a, y - b)], paint, z, alpha)

    def ring(self, points, width, paint, z, alpha=1):
        self.line(points + points[:1], width, paint, z, alpha)

    def sparkle(self, x, y, size, paint, z, alpha=1):
        self.fill([(x, y + size), (x + size*.18, y + size*.14), (x + size*.65, y),
                   (x + size*.18, y - size*.14), (x, y - size), (x - size*.18, y - size*.14),
                   (x - size*.65, y), (x - size*.18, y + size*.14)], paint, z, alpha)

    def emblem(self, paths, x, y, size, main, hot, z, pulse):
        for motif in paths:
            pts = [(x + u * size / 180, y + v * size / 180) for u, v in motif]
            for layer, width, paint, alpha in ((0, 16, main, .12), (1, 9, main, .25),
                                                (2, 5, main, 1), (3, 2, hot, pulse)):
                self.line(pts, max(.45, width*size/110), paint, z + layer*.004, alpha)

    def insert(self, other, x, y):
        for points, paint, z in other.faces:
            self.faces.append(([(u + x, v + y) for u, v in points], paint, z))

    def object(self, name, scene, mat):
        vertices, polygons = [], []
        for points, _, z in self.faces:
            polygons.append(tuple(range(len(vertices), len(vertices) + len(points))))
            vertices.extend((x, y, z) for x, y in points)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], polygons)
        pigments = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="CORNER")
        linear = lambda x: x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4
        for polygon, (_, paint, _) in zip(mesh.polygons, self.faces):
            rgba = (*map(linear, paint[:3]), paint[3])
            for index in polygon.loop_indices:
                pigments.data[index].color = rgba
        obj = bpy.data.objects.new(name, mesh)
        obj.data.materials.append(mat)
        scene.collection.objects.link(obj)
        return obj

def draw(kind, theme, t, seed):
    _, main, accent, paths = theme
    main, accent = rgb(main), rgb(accent)
    motifs = list(map(path, paths))
    void, white = rgb("080b18"), rgb("fff9fa")
    hot = color(accent, white, .35)
    pulse = .82 + .18*math.sin(t)
    a = Art()
    if kind == 0:
        a.fill([(-60,-60),(60,-60),(60,60),(-60,60)], color(void, main, .18), .0)
        a.fill(corner_box(57,57,10), color(void, main, .34), .05)
        a.fill(corner_box(52,52,8), color(void, main, .12), .1)
        for i in range(4):
            angle = i*TAU/4
            transform = lambda pts: [(x*math.cos(angle)-y*math.sin(angle), x*math.sin(angle)+y*math.cos(angle)) for x,y in pts]
            a.fill(transform([(22,55),(46,55),(55,46),(55,22),(46,37),(37,46)]), color(void,main,.56), .15)
            a.line(transform([(24,55),(45,55),(55,45),(55,24)]), 1.5, main, .23)
            k = .5+.5*math.sin(t+angle)
            a.line(transform([(29,55),(45,55),(55,45),(55,29)]), 4, main, .21, .35+.36*k)
            a.line(transform([(5,48),(28,48),(33,42)]), 1, accent, .26, .3+.5*k)
        for radius in range(36, 0, -2):
            a.fill(circle(radius), main, .29+(36-radius)*.001, .035)
        a.ring(corner_box(47,47,13), 1, main, .34, .38)
        a.emblem(motifs, 0, 0, 76, main, hot, .5, pulse)
        for i in range(4):
            angle = t + i*TAU/4
            x,y = 46*math.cos(angle),46*math.sin(angle)
            a.sparkle(x,y,3+.8*math.sin(t+i),hot,.7)
    elif kind == 1:
        for radius in range(35, 0, -1):
            a.fill(circle(radius), color(void,main,.3+.33*radius/35), .0+(.002*(35-radius)))
        a.ring(circle(33), 1.6, main, .12)
        a.fill(circle(28), color(void,main,.16), .14)
        for i in range(10):
            angle=i*TAU/10+t
            pts=[(math.cos(angle+u)*r,math.sin(angle+u)*r) for u,r in ((-.21,30),(.14,30),(.13,34),(-.12,34))]
            a.fill(pts, color(main,hot,.35+.35*math.sin(i)), .21, .89)
        a.emblem(motifs, 0, 0, 43, main, hot, .37, pulse)
        a.sparkle(29*math.cos(t),29*math.sin(t),3,white,.6)
    elif kind == 2:
        for j in range(3):
            def ribbon(i):
                u=i/54
                return -116+232*u, math.sin(u*(7+seed%4)+j*2-t)*17*math.sin(math.pi*u)**.75
            for layer, half, paint, strength in ((0, 9, main, .09), (1, 6, main, .17), (2, 3.8, main, .55),
                                                  (3, 1.45, accent, .86), (4, .65, hot, .93)):
                for i in range(54):
                    u=(i+.5)/54
                    taper=.18+.82*u
                    (x,y),(x2,y2)=ribbon(i),ribbon(i+1)
                    h=half*taper
                    a.fill([(x-.04,y-h),(x2+.04,y2-h),(x2+.04,y2+h),(x-.04,y+h)],
                           paint,.05+j*.012+layer*.055,strength*taper)
        for i in range(6):
            u=(t/TAU+i/6)%1
            x=-105+210*u
            y=(10+7*(i%2))*math.sin(i*2+TAU*u)
            s=(2.2+i%3)*math.sin(math.pi*u)
            a.sparkle(x,y,s,hot,.65,.35+.55*u)
        a.emblem(motifs, 92, 0, 23, main, hot, .54, pulse)
    else:
        a.fill([(-120,-56),(120,-56),(120,56),(-120,56)],void,.0)
        for i in range(22):
            r=77-i*2.7
            pts=[(max(-120,min(120,x)),max(-56,min(56,y))) for x,y in circle(r,77,0)]
            a.fill(pts,main,.05+i*.001,.026)
        for i in range(8):
            shift=6*math.sin(t+i*.6)
            pts=[(-117,-45+i*8),(-77,-45+i*8),(-46,-29+i*5+shift),
                 (3,-35+i*9+shift),(50,-47+i*9),(118,-47+i*9)]
            a.line(pts,2,main,.11+i*.001,.14)
            a.line(pts,.65,accent,.14+i*.001,.2)
        a.ring(corner_box(117,53,8),1,main,.21,.66)
        for i in range(18):
            x=(i*91+seed*23)%218-109 + 2*math.sin(t+i)
            y=(i*37+seed*11)%91-45 + 2*math.cos(t+i)
            a.sparkle(x,y,1.3+.7*(1+math.sin(t+i)),accent,.24,.4+.3*math.sin(t+i))
        a.ring(circle(41,72,0),.7,accent,.30,.5)
        a.ring(circle(45,72,0),1,main,.32)
        a.emblem(motifs,72,0,76,main,hot,.40,pulse)
    return a

def setup_scene(scene, width, height):
    scene.render.engine="CYCLES"
    scene.cycles.samples=96
    scene.cycles.use_denoising=False
    scene.cycles.transparent_max_bounces=32
    scene.render.film_transparent=True
    scene.render.resolution_x=width
    scene.render.resolution_y=height
    scene.render.resolution_percentage=100
    scene.render.image_settings.color_mode="RGBA"
    scene.render.image_settings.file_format="PNG"
    scene.render.fps=8
    scene.view_settings.view_transform="Standard"
    camera=bpy.data.objects.new("Orthographic artwork camera",bpy.data.cameras.new("Orthographic artwork camera"))
    scene.collection.objects.link(camera)
    camera.data.type="ORTHO"
    camera.data.ortho_scale=max(width,height)
    camera.location=(width/2,-height/2,300)
    scene.camera=camera

def material():
    mat=bpy.data.materials.new("Emissive alloy and tinted radiance")
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    nodes.clear()
    v=nodes.new("ShaderNodeVertexColor")
    v.layer_name="Pigment"
    emission=nodes.new("ShaderNodeEmission")
    clear=nodes.new("ShaderNodeBsdfTransparent")
    mix=nodes.new("ShaderNodeMixShader")
    output=nodes.new("ShaderNodeOutputMaterial")
    link=mat.node_tree.links.new
    link(v.outputs["Color"],emission.inputs["Color"])
    link(v.outputs["Alpha"],mix.inputs[0])
    link(clear.outputs[0],mix.inputs[1])
    link(emission.outputs[0],mix.inputs[2])
    link(mix.outputs[0],output.inputs["Surface"])
    return mat

def build(key, theme):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name=theme[0]
    setup_scene(scene, 252, 340)
    scene.frame_end=FRAMES
    mat=material()
    atlas=Art()
    custom_draw={"00": bronze_art, "01": silver_art, "09": phoenix_art, "10": dragon_art, "master": cosmic_art}.get(key)
    if key in RADIANT_STEMS:
        custom_draw=partial(radiant_art,key=key)
    elif key in MIDDLE_STEMS:
        custom_draw=partial(middle_art,key=key)
    for kind, (columns, first_y, w, h) in enumerate(CELLS):
        for frame in range(FRAMES):
            phase=TAU*frame/FRAMES
            pose=custom_draw(Art,kind=kind,phase=phase) if custom_draw else draw(kind,theme,phase,list(THEMES).index(key))
            x, y=LAYOUT[kind]
            view=Art()
            view.insert(pose,x+w/2,-y-h/2)
            piece=("Square skin","Circular bullet","Tracer wake","Player background")[kind]
            obj=view.object(f"{piece} | Pose {frame+1:02}",scene,mat)
            obj.hide_render=obj.hide_viewport=True
            if frame>0:
                obj.keyframe_insert("hide_render",frame=frame)
                obj.keyframe_insert("hide_viewport",frame=frame)
            obj.hide_render=obj.hide_viewport=False
            obj.keyframe_insert("hide_render",frame=frame+1)
            obj.keyframe_insert("hide_viewport",frame=frame+1)
            if frame+1<FRAMES:
                obj.hide_render=obj.hide_viewport=True
                obj.keyframe_insert("hide_render",frame=frame+2)
                obj.keyframe_insert("hide_viewport",frame=frame+2)
            atlas.insert(pose,2+(frame%columns)*(w+4)+w/2,-first_y-(frame//columns)*(h+4)-h/2)
    scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version=0
    stem={
        "00": "prestige-00-bronze-chevron",
        "01": "prestige-01-silver-bullet",
        **MIDDLE_STEMS,
        **RADIANT_STEMS,
        "09": "prestige-09-void-phoenix",
        "10": "prestige-10-celestial-dragon",
        "master": "prestige-master-cosmic-plasma",
    }.get(key,f"prestige-{key}")
    source=OUT/f"{stem}.blend"
    if not custom_draw:
        bpy.ops.wm.save_as_mainfile(filepath=str(source))
    export=bpy.data.scenes.new("Roblox texture atlas")
    setup_scene(export,1024,1024)
    atlas.object("All four sampled animation loops",export,mat)
    export.render.filepath=str(OUT/f"{stem}.png")
    if custom_draw:
        bpy.ops.wm.save_as_mainfile(filepath=str(source))
    bpy.ops.render.render(write_still=True,scene=export.name)

keys=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else THEMES
for key in keys:
    build(key,THEMES[key])


