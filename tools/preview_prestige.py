"""Generate an animated proof sheet and verify the Blender atlas cells."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont
from prestige_middle import STEMS as MIDDLE_STEMS
from prestige_radiant import STEMS as RADIANT_STEMS

ASSETS = Path(__file__).resolve().parents[1] / "assets" / "prestige"
KEYS = [f"{i:02}" for i in range(11)] + ["master"]
NAMES = ("Bronze Chevron", "Silver Bullet", "Emerald Dagger", "Sapphire Shield",
         "Amethyst Axe", "Ruby Warhammer", "Lightning Trident", "Crystal Scepter",
         "Infernal Crown", "Void Phoenix", "Celestial Dragon", "Cosmic Star")
CELLS = ((8, 2, 120, 120), (12, 250, 72, 72), (4, 326, 240, 64), (4, 530, 240, 112))

def cells(atlas, layout):
    columns, y_start, width, height = layout
    for frame in range(12):
        x = 2 + (frame % columns) * (width + 4)
        y = y_start + (frame // columns) * (height + 4)
        yield atlas.crop((x, y, x + width, y + height))

def proof_sheet(rank_key=None, middle=False, radiant=False, early=False):
    if rank_key:
        keys = [rank_key]
    elif early:
        keys = ["01", "02"]
    elif radiant:
        keys = [key for key in RADIANT_STEMS if key in MIDDLE_STEMS]
    elif middle:
        keys = list(MIDDLE_STEMS)
    else:
        keys = KEYS
    stems = {
        "00": "prestige-00-bronze-chevron",
        "01": "prestige-01-silver-bullet",
        **MIDDLE_STEMS,
        **RADIANT_STEMS,
        "09": "prestige-09-void-phoenix",
        "10": "prestige-10-celestial-dragon",
        "master": "prestige-master-cosmic-plasma",
    }
    atlases = []
    for key in keys:
        stem = stems.get(key, f"prestige-{key}")
        atlas = Image.open(ASSETS / f"{stem}.png").convert("RGBA")
        assert atlas.size == (1024, 1024)
        crops = [list(cells(atlas, layout)) for layout in CELLS]
        if key in MIDDLE_STEMS or key in RADIANT_STEMS:
            # Preserve a clear gutter beyond the renderer's one-pixel antialias fringe.
            gutters = Image.new("L", atlas.size, 255)
            mask = ImageDraw.Draw(gutters)
            for columns, y_start, width, height in CELLS:
                for i in range(12):
                    x = 2 + i % columns * (width + 4)
                    y = y_start + i // columns * (height + 4)
                    mask.rectangle((x-1,y-1,x+width,y+height), fill=0)
            assert not Image.composite(atlas.getchannel("A"), Image.new("L", atlas.size), gutters).getbbox(), key
        for kind, poses in enumerate(crops):
            for pose in poses:
                alpha = pose.getchannel("A")
                assert alpha.getbbox() is not None
                if kind == 0:
                    assert alpha.getextrema()[0] >= 170, (key, kind, alpha.getextrema())
                elif kind == 1:
                    for x, y in ((0, 0), (0, 71), (71, 0), (71, 71)):
                        assert alpha.getpixel((x, y)) == 0
                    assert alpha.getpixel((36, 36)) == 255
            assert all(ImageChops.difference(a.convert("RGB"), b.convert("RGB")).getbbox()
                       for a, b in zip(poses, poses[1:] + poses[:1]))
        atlases.append(crops)

    font = ImageFont.truetype("segoeuib.ttf", 17)
    small = ImageFont.truetype("segoeui.ttf", 13)
    frames = []
    for index in range(12):
        rows = (len(keys)+2)//3
        board = Image.new("RGBA", (20+400*min(3,len(keys)), 18+158*rows), "#0b101c")
        draw = ImageDraw.Draw(board)
        for n, pack in enumerate(atlases):
            x, y = 16 + n % 3 * 400, 14 + n // 3 * 158
            draw.rounded_rectangle((x, y, x + 387, y + 145), radius=9, fill="#131c2b", outline="#284351")
            rank_index = KEYS.index(keys[n])
            draw.text((x + 13, y + 11), NAMES[rank_index], fill="#edf2ff", font=font)
            rank = "Master" if keys[n] == "master" else f"Prestige {rank_index}"
            draw.text((x + 373, y + 13), rank, anchor="ra", fill="#82f5ee", font=small)
            for kind, (dx, dy, width, height) in enumerate(((13, 43, 72, 72), (95, 51, 51, 51), (155, 65, 101, 27), (263, 48, 111, 52))):
                tile = pack[kind][index].resize((width, height), Image.Resampling.LANCZOS)
                board.alpha_composite(tile, (x + dx, y + dy))
                label = ("Skin", "Bullet Skin", "Tracer", "Background")[kind]
                draw.text((x + dx + width / 2, y + 121), label, anchor="ma", fill="#9ca8bc", font=small)
        frames.append(board.convert("RGB"))
    stem = (stems.get(rank_key, f"prestige-{rank_key}") + "-preview" if rank_key
            else "prestige-01-to-02-preview" if early else "prestige-02-to-07-radiant-preview" if radiant
            else "prestige-02-to-08-preview" if middle else "prestige-preview")
    frames[0].save(ASSETS / f"{stem}.png")
    frames[0].save(ASSETS / f"{stem}.gif", save_all=True, append_images=frames[1:], duration=125, loop=0)
    print(f"Verified {len(keys) * 48} populated atlas cells with frame-to-frame motion.")

if __name__ == "__main__":
    from argparse import ArgumentParser

    parser = ArgumentParser(description=__doc__)
    rank = parser.add_mutually_exclusive_group()
    rank.add_argument("--rank", choices=KEYS)
    rank.add_argument("--zero", dest="rank", action="store_const", const="00")
    rank.add_argument("--middle", action="store_true", help="Show Prestige 2 through 8.")
    rank.add_argument("--radiant", action="store_true", help="Show the new Prestige 2 through 7 sets.")
    rank.add_argument("--early", action="store_true", help="Show the Prestige 1 and 2 sets.")
    args = parser.parse_args()
    proof_sheet(args.rank, args.middle, args.radiant, args.early)

