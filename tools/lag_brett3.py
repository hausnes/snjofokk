"""Teiknar grafikken til brett 3, Feberdraumen. Same metode som lag_grafikk.py:
    python3 tools/lag_brett3.py
"""
import random

from PIL import Image, ImageDraw

from lag_grafikk import ASSETS, PALETTE, add_outline, pad_frames

K, W, R, D = (PALETTE[c] for c in "kwrd")
GOO, GOO_DARK, GOO_LIGHT = (124, 190, 66, 255), (76, 136, 52, 255), (196, 232, 116, 255)
PINK, PINK_DARK = (226, 96, 150, 255), (168, 52, 112, 255)
PORCELAIN, SHADE = (240, 244, 250, 255), (184, 198, 218, 255)


def sheet_of(frames: list) -> Image.Image:
    width, height = frames[0].size
    sheet = Image.new("RGBA", (width * len(frames), height))
    for index, frame in enumerate(frames):
        sheet.paste(frame, (index * width, 0))
    return sheet


def make_germ() -> Image.Image:
    """Basillen: stå, to steg, «a-a-a» og «tsjo!»."""
    frames = []
    for index in range(5):
        image = Image.new("RGBA", (24, 20))
        pen = ImageDraw.Draw(image)
        lean = {3: -2, 4: 2}.get(index, 0)  # bakover og framover
        for side, x in enumerate((8, 14)):
            lift = 1 if index == side + 1 else 0
            pen.rectangle((x, 15, x + 2, 18 - lift), fill=GOO_DARK)
        for x, tip in ((9, 7), (15, 17)):  # følehorn
            pen.line((x, 6, tip + lean, 2), fill=GOO_DARK)
            pen.point((tip + lean, 1), fill=PINK)
        pen.ellipse((5, 4 + (index == 4), 18, 16), fill=GOO)
        pen.arc((6, 5, 17, 15), 180, 260, fill=GOO_LIGHT)
        pen.point(((7, 12), (16, 7), (15, 13)), fill=GOO_DARK)
        if index == 3:  # attlatne auge og open munn
            pen.line((8, 8, 10, 8), fill=K)
            pen.line((13, 8, 15, 8), fill=K)
            pen.ellipse((9, 10, 14, 14), fill=D)
        elif index == 4:
            pen.line((8, 8, 10, 9), fill=K)
            pen.line((13, 9, 15, 8), fill=K)
            pen.ellipse((8, 10, 15, 16), fill=D)
            pen.rectangle((10, 14, 13, 18), fill=GOO_LIGHT)
        else:
            for x in (8, 13):
                pen.rectangle((x, 7, x + 2, 9), fill=W)
                pen.point((x + 1, 9), fill=K)
            pen.line((9, 12, 14, 12), fill=K)
            pen.point((12, 13), fill=GOO_LIGHT)  # snørr
        frames.append(add_outline(image))
    return sheet_of(frames)


def make_virus(size: int) -> Image.Image:
    """Viruset: ei piggete kule som snurrar litt når ho går."""
    import math
    frames = []
    center, radius = size / 2 - 0.5, size * 0.27
    for index in range(3):
        image = Image.new("RGBA", (size, size))
        pen = ImageDraw.Draw(image)
        for i in range(8):
            angle = math.tau * i / 8 + (0, 0.2, -0.2)[index]
            tip = center + math.cos(angle) * size * 0.4, center + math.sin(angle) * size * 0.4
            pen.line((center, center, *tip), fill=PINK_DARK)
            pen.rectangle((tip[0] - 0.5, tip[1] - 0.5, tip[0] + 0.5, tip[1] + 0.5), fill=PALETTE["y"])
        box = (center - radius, center - radius, center + radius, center + radius)
        pen.ellipse(box, fill=PINK)
        pen.arc(box, 180, 270, fill=(255, 176, 206, 255))
        c = int(center)
        for x in ((c - 3, c + 2) if size > 16 else (c - 1, c + 1)):
            pen.rectangle((x, c - 1, x + (1 if size > 16 else 0), c), fill=W)
            pen.point((x, c), fill=K)
        if size > 16:
            pen.line((c - 4, c - 3, c - 2, c - 2), fill=K)
            pen.line((c + 4, c - 3, c + 2, c - 2), fill=K)
            pen.line((c - 2, c + 3, c + 3, c + 3), fill=K)
        frames.append(add_outline(image))
    return sheet_of(frames)


def make_spew_drone() -> Image.Image:
    """Spydrona. Bilete 0-1: med full bøtte, bilete 2-3: tom."""
    frames = []
    for index in range(4):
        image = Image.new("RGBA", (28, 24))
        pen = ImageDraw.Draw(image)
        for center in (6, 21):
            reach = 4 if index % 2 == 0 else 2
            pen.line((center - reach, 2, center + reach, 2), fill=PALETTE["t"])
            pen.line((center, 3, center, 6), fill=PALETTE["u"])
        pen.line((6, 7, 21, 7), fill=PALETTE["u"], width=2)
        pen.rounded_rectangle((7, 3, 20, 12), 3, fill=(170, 200, 130, 255))  # uvel i andletet
        for x in (9, 15):
            pen.rectangle((x, 5, x + 3, 7), fill=W)
            pen.point((x + 1 + index % 2, 7), fill=K)
            pen.line((x, 4, x + 3, 4), fill=GOO_DARK)
        if index < 2:
            pen.line((12, 10, 15, 10), fill=K)
            pen.polygon(((8, 15), (19, 15), (17, 22), (10, 22)), fill=PALETTE["t"])
            pen.ellipse((8, 13, 19, 17), fill=GOO)
            pen.line((10, 14, 13, 14), fill=GOO_LIGHT)
        else:
            pen.ellipse((11, 9, 16, 12), fill=D)
            pen.rectangle((13, 12, 14, 15 + index % 2), fill=GOO)
            pen.polygon(((9, 17), (18, 17), (17, 22), (10, 22)), fill=PALETTE["t"])
        frames.append(add_outline(image))
    return sheet_of(frames)


def make_paper_roll() -> Image.Image:
    frame = Image.new("RGBA", (18, 18))
    pen = ImageDraw.Draw(frame)
    pen.ellipse((1, 1, 16, 16), fill=PORCELAIN)
    pen.arc((3, 3, 14, 14), 20, 160, fill=SHADE)
    pen.ellipse((5, 5, 12, 12), fill=(150, 112, 84, 255))
    pen.ellipse((6, 6, 11, 11), fill=K)
    pen.point(((7, 8), (10, 8)), fill=PALETTE["y"])
    pen.rectangle((13, 13, 16, 16), fill=PORCELAIN)
    frame = add_outline(frame)
    return pad_frames(sheet_of([frame.rotate(-90 * index) for index in range(4)]), 4)


def make_thermometer() -> Image.Image:
    """Febertermometeret. Kvikksølvet stig gjennom fire bilete før strålen kjem."""
    frames = []
    for index in range(4):
        image = Image.new("RGBA", (20, 32))
        pen = ImageDraw.Draw(image)
        pen.rounded_rectangle((6, 1, 13, 23), 3, fill=PORCELAIN)
        pen.ellipse((3, 17, 16, 30), fill=R)
        pen.arc((5, 19, 14, 28), 180, 260, fill=(255, 150, 140, 255))
        pen.rectangle((9, 17 - index * 5, 10, 20), fill=R)
        for y in (5, 9, 13):
            pen.point((12, y), fill=K)
        for x in (6, 11):
            pen.rectangle((x, 22, x + 2, 24), fill=W)
            pen.point((x + 1, 24), fill=K)
        pen.line((5, 21, 8, 21 + (index == 3)), fill=K)
        pen.line((14, 21, 11, 21 + (index == 3)), fill=K)
        pen.line((8, 27, 11, 27), fill=K)
        frames.append(add_outline(image))
    return sheet_of(frames)


def make_pills() -> Image.Image:
    """Pilleglas. Toler alt, som hylla på brett 2."""
    image = Image.new("RGBA", (24, 34))
    pen = ImageDraw.Draw(image)
    pen.rounded_rectangle((3, 9, 20, 32), 2, fill=PALETTE["o"])
    pen.line((5, 11, 5, 30), fill=(250, 160, 104, 255))
    pen.rounded_rectangle((2, 1, 21, 9), 2, fill=PORCELAIN)
    for x in range(5, 20, 3):
        pen.line((x, 3, x, 7), fill=SHADE)
    pen.rectangle((3, 14, 20, 26), fill=W)
    pen.rectangle((10, 16, 13, 24), fill=R)  # raudt kryss
    pen.rectangle((7, 19, 16, 21), fill=R)
    return add_outline(image)


def make_tissues() -> Image.Image:
    """Lommetørkle i øskje. Kan knusast, som pappeskene."""
    image = Image.new("RGBA", (36, 24))
    pen = ImageDraw.Draw(image)
    pen.polygon(((10, 9), (13, 1), (18, 5), (23, 0), (26, 9)), fill=PORCELAIN)
    pen.line((18, 5, 17, 9), fill=SHADE)
    pen.rectangle((2, 9, 33, 22), fill=(96, 168, 208, 255))
    pen.rectangle((2, 9, 33, 11), fill=(140, 204, 234, 255))
    for x in (7, 17, 27):
        pen.ellipse((x - 2, 14, x + 2, 18), fill=W)
        pen.point((x, 16), fill=PINK)
    return add_outline(image)


def make_puddle() -> Image.Image:
    image = Image.new("RGBA", (40, 20))
    pen = ImageDraw.Draw(image)
    for box in ((4, 4, 34, 16), (1, 8, 16, 15), (22, 7, 38, 18)):
        pen.ellipse(box, fill=GOO_DARK)
    for box in ((6, 5, 32, 14), (3, 9, 15, 13), (24, 8, 36, 16)):
        pen.ellipse(box, fill=GOO)
    pen.line((11, 7, 18, 7), fill=GOO_LIGHT)
    pen.line((27, 11, 30, 11), fill=GOO_LIGHT)
    pen.point(((20, 11), (14, 11)), fill=PALETTE["o"])  # det er alltid gulrot
    return image


def make_drop(size: int) -> Image.Image:
    image = Image.new("RGBA", (size, size))
    pen = ImageDraw.Draw(image)
    pen.ellipse((1, 1, size - 2, size - 2), fill=GOO)
    pen.point(((3, 3), (4, 3), (3, 4)), fill=GOO_LIGHT)
    return add_outline(image)


def make_goo_ball() -> Image.Image:
    image = Image.new("RGBA", (26, 26))
    pen = ImageDraw.Draw(image)
    pen.ellipse((3, 3, 22, 22), fill=GOO)
    pen.arc((4, 4, 21, 21), 20, 120, fill=GOO_DARK, width=3)
    pen.arc((6, 6, 18, 18), 190, 260, fill=GOO_LIGHT, width=2)
    for at in ((10, 14), (16, 10), (14, 18)):
        pen.rectangle((*at, at[0] + 1, at[1] + 1), fill=PALETTE["o"])
    return add_outline(image)


def make_fever_floor() -> Image.Image:
    """Rosa draumegolv som kan gjentakast saumlaust."""
    size, rng = 64, random.Random(40)
    image = Image.new("RGBA", (size, size), (206, 146, 172, 255))
    pen = ImageDraw.Draw(image)
    for color, count in (((198, 134, 162, 255), 5), ((216, 160, 184, 255), 5)):
        for _ in range(count):
            x, y, r = rng.randrange(size), rng.randrange(size), rng.randint(5, 10)
            for dx in (-size, 0, size):  # same boble på båe sider av skøyten
                for dy in (-size, 0, size):
                    pen.ellipse((x + dx - r, y + dy - r * 0.6, x + dx + r, y + dy + r * 0.6), outline=color, width=2)
    return image


def make_sickness() -> Image.Image:
    """Omgangssjuka. Kolonnar: kinna fulle, open munn, treft. Rader: omgang 1-3."""
    width, height = 76, 68
    sheet = Image.new("RGBA", (width * 3, height * 3))
    skins = ((178, 206, 120, 255), (150, 196, 84, 255), (124, 176, 52, 255))
    for row, skin in enumerate(skins):
        shade = tuple(int(c * 0.72) for c in skin[:3]) + (255,)
        for column in range(3):
            image = Image.new("RGBA", (width, height))
            pen = ImageDraw.Draw(image)
            pen.rounded_rectangle((20, 4, 55, 26), 3, fill=SHADE)  # sisterna
            pen.line((22, 6, 53, 6), fill=W)
            pen.rectangle((56, 9, 62, 11), fill=PALETTE["y"])  # handtaket
            for x in (17, 52):  # hjul
                pen.ellipse((x, 58, x + 7, 65), fill=K)
                pen.point((x + 3, 61), fill=PALETTE["t"])
            pen.polygon(((14, 42), (61, 42), (52, 60), (23, 60)), fill=PORCELAIN)  # skåla
            pen.line((24, 57, 51, 57), fill=SHADE, width=2)
            pen.ellipse((8, 34, 67, 48), fill=PORCELAIN)
            pen.arc((8, 34, 67, 48), 0, 180, fill=SHADE, width=2)
            # Sjølve sjuka
            pen.ellipse((14, 10, 61, 44), fill=skin)
            pen.ellipse((10, 24, 65, 45), fill=skin)
            pen.arc((16, 12, 59, 42), 185, 250, fill=GOO_LIGHT, width=2)
            for at in ((16, 32), (56, 28), (52, 36), (21, 38)):
                pen.rectangle((*at, at[0] + 2, at[1] + 1), fill=shade)
            pen.rounded_rectangle((26, 3, 49, 14), 5, fill=(110, 176, 222, 255))  # ispose på hovudet
            pen.rectangle((34, 0, 41, 4), fill=W)
            pen.line((29, 7, 34, 7), fill=W)
            for x in (25, 43):  # auge med posar under
                pen.ellipse((x, 17, x + 8, 25), fill=W)
                pen.arc((x - 1, 18, x + 9, 28), 20, 160, fill=shade, width=2)
                if column == 2:
                    pen.line((x + 1, 19, x + 7, 23), fill=K)
                    pen.line((x + 7, 19, x + 1, 23), fill=K)
                else:
                    pen.rectangle((x + 3, 20, x + 5, 23), fill=R if row == 2 else K)
                    pen.pieslice((x, 16, x + 8, 25), 180, 360, fill=shade)
            if column == 0:  # held att
                pen.ellipse((13, 26, 25, 37), fill=GOO_LIGHT)
                pen.ellipse((50, 26, 62, 37), fill=GOO_LIGHT)
                pen.line((32, 33, 35, 31, 38, 33, 41, 31, 44, 33), fill=K)
            else:
                pen.ellipse((26, 27, 49, 45), fill=D)
                pen.rectangle((31, 28, 34, 30), fill=W)
                pen.rectangle((41, 28, 44, 30), fill=W)
                pen.ellipse((30, 36, 45, 45), fill=GOO if column == 1 else PALETTE["r"])
            if row >= 1:  # det renn over
                for x, drop in ((16, 52), (30, 50), (57, 53))[:row + 1]:
                    pen.rectangle((x, 43, x + 3, drop), fill=GOO)
                    pen.point((x + 1, 44), fill=GOO_LIGHT)
            sheet.paste(add_outline(image), (column * width, row * height))
    return sheet


if __name__ == "__main__":
    for name, image in {
        "germ": make_germ(), "virus": make_virus(24), "virus_small": pad_frames(make_virus(14), 3),
        "spew_drone": make_spew_drone(), "paper_roll": make_paper_roll(), "thermometer": make_thermometer(),
        "pills": make_pills(), "tissues": make_tissues(), "puddle": make_puddle(),
        "snot": make_drop(10), "goo": make_drop(8), "goo_ball": make_goo_ball(),
        "fever_floor": make_fever_floor(), "sickness": make_sickness(),
    }.items():
        image.save(ASSETS / f"{name}.png")
    print("Lagra grafikken til brett 3 i", ASSETS)
