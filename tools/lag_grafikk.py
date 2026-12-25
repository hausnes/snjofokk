"""Teiknar pikselgrafikken til Snjofokk som PNG-filer i assets/.

Kvart teikn i tekstrutenetta er éin piksel. Endre rutenetta og køyr:
    python3 tools/lag_grafikk.py
Krev Pillow (pip install pillow).
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parent.parent / "assets"

PALETTE = {
    ".": (0, 0, 0, 0),          # gjennomsiktig
    "k": (38, 34, 58, 255),     # omriss
    "r": (196, 54, 62, 255),    # lue
    "d": (138, 34, 56, 255),    # skugge på lua
    "g": (112, 124, 146, 255),  # ullgenser
    "s": (78, 88, 112, 255),    # skugge på genseren
    "y": (236, 186, 76, 255),   # mønster og dusk
    "m": (62, 132, 116, 255),   # vottar
    "b": (92, 62, 52, 255),     # bukse og støvlar
    "w": (255, 255, 255, 255),  # snø
    "i": (168, 200, 228, 255),  # snøskugge
    "p": (134, 82, 160, 255),   # lilla dress
    "q": (90, 52, 118, 255),    # skugge på dressen
    "h": (240, 196, 160, 255),  # hud
    "o": (226, 104, 52, 255),   # oransje skrift
    "t": (150, 164, 184, 255),  # stål
    "u": (92, 104, 130, 255),   # mørkt stål
}

# Nissen sett bakfrå, for han går oppover skjermen.
BODY = """
.......kk.......
......kyyk......
......kyyk......
.....krrdk......
.....krrrdk.....
....krrrrdk.....
....krrrrrdk....
...krrrrrrddk...
...kyyyyyyyyk...
..kkggggggggkk..
.kggggggggggssk.
.kgkygygygygksk.
.kgkgygygygskgk.
.kmkggggggsskmk.
.kmkggggggsskmk.
..kkbbbbbbbbkk..
"""
LEGS = [
    # ståande
    """
...kbbbkkbbbk...
...kbbbkkbbbk...
...kbbbkkbbbk...
....kkk..kkk....
""",
    # venstre fot fram
    """
...kbbbkkbbbk...
...kbbbkkbbbk...
....kkk.kbbbk...
.........kkk....
""",
    # høgre fot fram
    """
...kbbbkkbbbk...
...kbbbkkbbbk...
...kbbbk.kkk....
....kkk.........
""",
]
# Reklameseljaren sett framanfrå, med plakat på magen.
SELLER = """
....kkkkkkkk....
...kppppppppk...
...kqqqqqqqqkk..
..kkkkkkkkkkkk..
...khhhhhhhhk...
...khkhhhhkhk...
...khhhhhhhhk...
...khkwwwwkhk...
....khhhhhhk....
..kkkkkkkkkkkk..
.kpkyyyyyyyykpk.
.kpkyoyyyoyykpk.
.kpkyyyyoyyykpk.
.khkyyyoyyyykhk.
..kkyyoyyyoykk..
...kkkkkkkkkk...
"""
# Robotnissen: stålhovud, raude auge og strekkode på magen.
ROBOT = """
......kyyk......
.......kk.......
...kooooooook...
...ktttttttuk...
...ktrrttrruk...
...ktttttttuk...
...ktkkkkktuk...
....kkkkkkkk....
..kkookkkkookk..
.ktkooooooooktk.
.ktkowkwkwkoktk.
.ktkowkwkwkoktk.
.ktkooooooooktk.
.kukooooooookuk.
..kkddddddddkk..
...kkkkkkkkkk...
"""
# Ikon for tinga ein kan plukke opp, same rekkjefølgje som Kind i pickup.gd.
ICONS = ["""
............
...wwwww....
...rrrrr....
...ggggg....
...ggggg....
...rrrrr....
...ggggg....
...ggggggg..
...gggggggg.
...sgggggrr.
....ssssrr..
............
""", """
............
...mmmmm....
..mmmmmmm...
..mmmmmmm...
..mmymymm.m.
..mmmymmmmm.
..mmymymmmm.
..mmmmmmmm..
..mmmmmmm...
...wwwww....
...wwwww....
............
""", """
............
..oo........
...o........
...o........
...o...ooo..
...oooooo...
...o.o..o...
...o.o..o...
...o.o..o..w
wwwwwwwwwww.
............
............
""", """
............
...w..w.....
....w..w....
...w..w.....
.rrrrrrrr...
.rbbbbbbrrr.
.rrrrrrrr.r.
.rwrwrwrr.r.
.rrrrrrrrrr.
.rrrrrrrr...
..rrrrrr....
............
""", """
............
....wwww....
..wwwwwwww..
..wwwwwwwi..
.wwwwwwwwii.
.wwwwwwwwii.
.wwwwwwwiii.
.wwwwwwiiii.
..wwwiiiii..
..iiiiiiii..
....iiii....
............
"""]
FLYER = """
kkkkkkk.
kyyyyyk.
kyoyoyk.
kyyoyyk.
kyoyoyk.
kyyyyyk.
kkkkkkk.
........
"""
SHARD = """
...kk...
..kiik..
.kiwwik.
kiwwiiik
kiiwiiik
.kiiiik.
..kiik..
...kk...
"""
SNOWBALL = """
..kkkk..
.kwwwwk.
kwwwwwik
kwwwwwik
kwwwwiik
kwwwiiik
.kiiiik.
..kkkk..
"""


def draw(text: str) -> Image.Image:
    rows = text.split()
    width = len(rows[0])
    assert all(len(row) == width for row in rows), "Alle rader må vere like lange"
    image = Image.new("RGBA", (width, len(rows)))
    image.putdata([PALETTE[char] for row in rows for char in row])
    return image


def make_walker(body: str) -> Image.Image:
    """Legg bileta ved sida av kvarandre i eitt «sprite sheet»."""
    frames = [draw(body + legs) for legs in LEGS]
    width, height = frames[0].size
    sheet = Image.new("RGBA", (width * len(frames), height))
    for index, frame in enumerate(frames):
        sheet.paste(frame, (index * width, 0))
    return sheet


def add_outline(image: Image.Image) -> Image.Image:
    """Set mørk kant på gjennomsiktige pikslar som grensar til figuren."""
    result = image.copy()
    for y in range(image.height):
        for x in range(image.width):
            if image.getpixel((x, y))[3]:
                continue
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                inside = 0 <= nx < image.width and 0 <= ny < image.height
                if inside and image.getpixel((nx, ny))[3]:
                    result.putpixel((x, y), PALETTE["k"])
                    break
    return result


def make_tree() -> Image.Image:
    """Ei gran: tre trekantar oppå kvarandre, med snø på kantane."""
    image = Image.new("RGBA", (24, 34))
    pen = ImageDraw.Draw(image)
    pen.rectangle((10, 28, 13, 32), fill=PALETTE["b"])
    for top, height, half in ((12, 16, 10), (6, 14, 8), (1, 11, 6)):
        for row in range(height):
            reach = round(half * row / (height - 1))
            y = top + row
            pen.line((11 - reach, y, 12 + reach, y), fill=(44, 104, 92, 255))
            pen.line((12 + reach // 2, y, 12 + reach, y), fill=(32, 76, 78, 255))
            # Snøen ligg tjukkast på venstre side.
            pen.line((11 - reach, y, 11 - reach + reach // 3, y), fill=PALETTE["w"])
    return add_outline(image)


def make_logs() -> Image.Image:
    """Ein vedstabel med snø på toppen."""
    image = Image.new("RGBA", (32, 20))
    pen = ImageDraw.Draw(image)
    for y, offset in ((13, 0), (8, 3)):
        for x in range(1 + offset, 27 - offset, 6):
            pen.ellipse((x, y, x + 5, y + 5), fill=(206, 158, 104, 255), outline=PALETTE["b"])
            pen.point((x + 2, y + 2), fill=PALETTE["b"])
    pen.rounded_rectangle((3, 3, 28, 8), 3, fill=PALETTE["w"])
    pen.line((5, 8, 26, 8), fill=PALETTE["i"])
    return add_outline(image)


def make_boss() -> Image.Image:
    """Direktør Rabatt i pansra handlevogn. Bilete 0: lokket att, bilete 1: ope."""
    steel, dark, light = (150, 164, 184, 255), (92, 104, 130, 255), (206, 218, 232, 255)
    sheet = Image.new("RGBA", (128, 56))
    for index in range(2):
        image = Image.new("RGBA", (64, 56))
        pen = ImageDraw.Draw(image)
        if index == 1:  # direktøren stikk opp
            pen.rounded_rectangle((18, 17, 45, 30), 4, fill=(40, 128, 132, 255))  # dress
            pen.polygon(((29, 18), (34, 18), (32, 28)), fill=PALETTE["y"])  # slips
            pen.rounded_rectangle((24, 5, 39, 19), 4, fill=PALETTE["h"])
            for x in range(23, 41, 4):  # piggete hår
                pen.polygon(((x, 7), (x + 3, 7), (x + 1, 1)), fill=PALETTE["w"])
            pen.rectangle((25, 9, 30, 12), fill=PALETTE["k"])  # solbriller
            pen.rectangle((33, 9, 38, 12), fill=PALETTE["k"])
            pen.line((25, 9, 38, 9), fill=PALETTE["k"])
            pen.line((28, 16, 35, 16), fill=PALETTE["d"])
        else:  # stålkuppel
            pen.pieslice((13, 8, 50, 44), 180, 360, fill=steel)
            pen.arc((17, 11, 46, 40), 190, 250, fill=light, width=2)
            pen.rectangle((29, 5, 34, 8), fill=dark)
        for x in (3, 49):  # belte
            pen.rounded_rectangle((x, 28, x + 11, 53), 3, fill=(58, 54, 78, 255))
            for y in range(31, 52, 4):
                pen.line((x + 2, y, x + 9, y), fill=dark)
        pen.rectangle((10, 26, 53, 47), fill=steel)  # korga
        for x in range(13, 53, 4):
            pen.line((x, 28, x, 46), fill=dark)
        pen.line((10, 26, 53, 26), fill=light)
        pen.rectangle((20, 30, 43, 45), fill=PALETTE["o"])  # prosentskilt
        pen.line((27, 42, 36, 33), fill=PALETTE["w"], width=2)
        pen.rectangle((25, 33, 28, 36), fill=PALETTE["w"])
        pen.rectangle((35, 39, 38, 42), fill=PALETTE["w"])
        sheet.paste(add_outline(image), (index * 64, 0))
    return sheet


def make_icons() -> Image.Image:
    """Ikona på mørke fliser med gul kant, så dei skil seg ut frå snøen."""
    sheet = Image.new("RGBA", (16 * len(ICONS), 16))
    pen = ImageDraw.Draw(sheet)
    for index, icon in enumerate(ICONS):
        x = index * 16
        pen.rounded_rectangle((x, 0, x + 15, 15), 3, fill=(52, 58, 98, 255), outline=PALETTE["y"])
        sheet.alpha_composite(draw(icon), (x + 2, 2))
    return sheet


def make_drone() -> Image.Image:
    """Pakkedronen. Bilete 0-1: med kjempesnøball, bilete 2-3: utan."""
    sheet = Image.new("RGBA", (28 * 4, 24))
    for index in range(4):
        image = Image.new("RGBA", (28, 24))
        pen = ImageDraw.Draw(image)
        for center in (6, 21):  # rotorane vekslar mellom brei og smal
            reach = 4 if index % 2 == 0 else 2
            pen.line((center - reach, 2, center + reach, 2), fill=PALETTE["t"])
            pen.line((center, 3, center, 6), fill=PALETTE["u"])
        pen.line((6, 7, 21, 7), fill=PALETTE["u"], width=2)
        pen.rounded_rectangle((8, 4, 19, 11), 2, fill=PALETTE["o"])
        pen.rectangle((12, 7, 15, 9), fill=PALETTE["y"])
        if index < 2:
            pen.ellipse((8, 12, 19, 22), fill=PALETTE["w"])
            pen.arc((8, 12, 19, 22), 0, 120, fill=PALETTE["i"], width=2)
        else:
            pen.line((9, 12, 7, 15), fill=PALETTE["u"])
            pen.line((18, 12, 20, 15), fill=PALETTE["u"])
        sheet.paste(add_outline(image), (index * 28, 0))
    return sheet


def make_shadow() -> Image.Image:
    image = Image.new("RGBA", (18, 6))
    ImageDraw.Draw(image).ellipse((0, 0, 17, 5), fill=(60, 80, 130, 90))
    return image


def make_kicksled() -> Image.Image:
    """Sparken sett bakfrå, teikna rundt nissen."""
    image = Image.new("RGBA", (24, 28))
    pen = ImageDraw.Draw(image)
    for x in (2, 20):
        pen.line((x, 1, x, 26), fill=PALETTE["o"], width=2)
    pen.line((2, 13, 21, 13), fill=PALETTE["o"], width=2)
    return add_outline(image)


# --- Brett 2: Gåvelageret ---

def make_floor() -> Image.Image:
    """Lagergolv om natta: store plater med skøytar og litt slitasje."""
    image = Image.new("RGBA", (64, 64), (100, 106, 140, 255))
    pen = ImageDraw.Draw(image)
    rng = random.Random(5)
    for _ in range(40):
        x, y = rng.randrange(64), rng.randrange(64)
        pen.point((x, y), fill=rng.choice([(110, 117, 152, 255), (92, 98, 131, 255)]))
    for at in (0, 32):
        pen.line((0, at, 63, at), fill=(84, 90, 122, 255))
        pen.line((0, at + 1, 63, at + 1), fill=(112, 119, 154, 255))
    pen.line((0, 0, 0, 31), fill=(84, 90, 122, 255))
    pen.line((32, 32, 32, 63), fill=(84, 90, 122, 255))
    return image


def draw_parcel(pen, box, color, ribbon) -> None:
    x0, y0, x1, y1 = box
    pen.rectangle(box, fill=color, outline=PALETTE["k"])
    middle = (x0 + x1) // 2
    pen.line((middle, y0 + 1, middle, y1 - 1), fill=ribbon)


def make_shelf() -> Image.Image:
    """Lagerhylle med pakkar. Toler alt."""
    image = Image.new("RGBA", (24, 34))
    pen = ImageDraw.Draw(image)
    pen.rectangle((2, 2, 21, 31), fill=(58, 60, 92, 255))
    draw_parcel(pen, (4, 4, 11, 11), PALETTE["r"], PALETTE["y"])
    draw_parcel(pen, (12, 6, 19, 11), PALETTE["m"], PALETTE["w"])
    draw_parcel(pen, (4, 15, 9, 21), PALETTE["y"], PALETTE["r"])
    draw_parcel(pen, (10, 14, 19, 21), PALETTE["p"], PALETTE["w"])
    draw_parcel(pen, (5, 24, 15, 30), PALETTE["o"], PALETTE["w"])
    for y in (2, 12, 22, 31):
        pen.line((2, y, 21, y), fill=PALETTE["t"])
    for x in (2, 21):
        pen.line((x, 1, x, 32), fill=PALETTE["t"])
    return add_outline(image)


def make_boxes() -> Image.Image:
    """Stabel med pappesker. Kan sprengjast."""
    image = Image.new("RGBA", (32, 20))
    pen = ImageDraw.Draw(image)
    card, tape = (196, 148, 96, 255), (232, 200, 150, 255)
    for box in ((2, 8, 15, 18), (16, 8, 29, 18), (8, 1, 22, 9)):
        draw_parcel(pen, box, card, tape)
        pen.line((box[0] + 1, box[1] + 1, box[2] - 1, box[1] + 1), fill=tape)
    return add_outline(image)


def make_belt() -> Image.Image:
    """Éi rute samleband. Pilene viser retninga, og biletet kan gjentakast."""
    image = Image.new("RGBA", (16, 32), (52, 52, 78, 255))
    pen = ImageDraw.Draw(image)
    for y in (0, 29):
        pen.rectangle((0, y, 15, y + 2), fill=PALETTE["u"])
        pen.line((0, y, 15, y), fill=PALETTE["t"])
    for offset in range(5):  # pil mot høgre
        for y in (11 + offset, 20 - offset):
            pen.line((5 + offset, y, 6 + offset, y), fill=PALETTE["y"])
    pen.line((0, 3, 0, 28), fill=(42, 42, 64, 255))
    return image


def make_tape_roll() -> Image.Image:
    """Teiprullen i fire kvartomdreiingar."""
    frame = Image.new("RGBA", (18, 18))
    pen = ImageDraw.Draw(frame)
    pen.ellipse((1, 1, 16, 16), fill=(214, 178, 112, 255))
    pen.arc((3, 3, 14, 14), 200, 320, fill=(240, 214, 160, 255))
    pen.ellipse((5, 5, 12, 12), fill=PALETTE["d"])
    pen.point((7, 8), fill=PALETTE["w"])  # sinte auge inni rullen
    pen.point((10, 8), fill=PALETTE["w"])
    pen.rectangle((13, 13, 16, 16), fill=(214, 178, 112, 255))  # laus teipende
    frame = add_outline(frame)
    sheet = Image.new("RGBA", (72, 18))
    for index in range(4):
        sheet.paste(frame.rotate(-90 * index), (index * 18, 0))
    return sheet


def make_scanner() -> Image.Image:
    """Skannaren: eit raudt auge på stativ."""
    image = Image.new("RGBA", (18, 24))
    pen = ImageDraw.Draw(image)
    for foot in (3, 9, 14):
        pen.line((9, 13, foot, 22), fill=PALETTE["u"], width=2)
    pen.rounded_rectangle((2, 2, 15, 13), 3, fill=PALETTE["t"])
    pen.rectangle((4, 4, 13, 11), fill=PALETTE["k"])
    pen.ellipse((6, 5, 11, 10), fill=PALETTE["r"])
    pen.point((7, 6), fill=PALETTE["w"])
    return add_outline(image)


def make_packer() -> Image.Image:
    """Overpakkaren: brei pakkemaskin med skjene til luka."""
    image = Image.new("RGBA", (208, 58))
    pen = ImageDraw.Draw(image)
    pen.rounded_rectangle((3, 10, 204, 48), 6, fill=PALETTE["m"])
    pen.rectangle((3, 14, 204, 19), fill=(84, 158, 140, 255))
    pen.rectangle((10, 40, 197, 52), fill=(46, 48, 74, 255))  # skjena
    pen.line((10, 40, 197, 40), fill=PALETTE["t"])
    for x in range(14, 196, 8):  # varselstriper
        pen.line((x, 51, x + 4, 47), fill=PALETTE["y"], width=2)
    for x in (18, 172):  # rullar med gåvepapir
        pen.ellipse((x, 1, x + 17, 18), fill=PALETTE["r"])
        pen.ellipse((x + 5, 6, x + 12, 13), fill=PALETTE["y"])
    for x in (78, 114):  # sinte lampeauge
        pen.rectangle((x, 24, x + 15, 32), fill=PALETTE["k"])
        pen.rectangle((x + 4, 27, x + 11, 30), fill=PALETTE["y"])
    pen.line((76, 20, 93, 25), fill=PALETTE["k"], width=2)
    pen.line((131, 20, 114, 25), fill=PALETTE["k"], width=2)
    for x in (30, 48, 150, 168):  # sløyfer
        pen.polygon(((x, 24), (x, 32), (x + 5, 28)), fill=PALETTE["r"])
        pen.polygon(((x + 10, 24), (x + 10, 32), (x + 5, 28)), fill=PALETTE["r"])
    return add_outline(image)


def make_hatch() -> Image.Image:
    """Luka på Overpakkaren. Bilete 0: att, bilete 1: open."""
    sheet = Image.new("RGBA", (72, 22))
    for index in range(2):
        image = Image.new("RGBA", (36, 22))
        pen = ImageDraw.Draw(image)
        pen.rounded_rectangle((1, 1, 34, 20), 3, fill=PALETTE["t"])
        if index == 0:
            for y in (6, 10, 14):
                pen.line((5, y, 30, y), fill=PALETTE["u"])
        else:
            pen.rectangle((4, 4, 31, 17), fill=PALETTE["d"])
            pen.ellipse((11, 4, 24, 17), fill=PALETTE["o"])
            pen.ellipse((14, 7, 21, 14), fill=PALETTE["y"])
        sheet.paste(add_outline(image), (index * 36, 0))
    return sheet


def make_gift() -> Image.Image:
    """Gåva som dett ned frå Overpakkaren."""
    image = Image.new("RGBA", (22, 22))
    pen = ImageDraw.Draw(image)
    pen.rectangle((2, 6, 19, 20), fill=PALETTE["r"])
    pen.rectangle((9, 6, 12, 20), fill=PALETTE["y"])
    pen.rectangle((2, 12, 19, 14), fill=PALETTE["y"])
    pen.ellipse((4, 1, 10, 6), outline=PALETTE["y"])
    pen.ellipse((11, 1, 17, 6), outline=PALETTE["y"])
    return add_outline(image)


def make_app_icon() -> Image.Image:
    """Appikonet: nissen og ein snøball på nattehimmel, skalert opp til 1024."""
    image = Image.new("RGBA", (32, 32))
    pen = ImageDraw.Draw(image)
    pen.rounded_rectangle((1, 1, 30, 30), 6, fill=(40, 46, 92, 255))
    pen.rectangle((1, 24, 30, 25), fill=PALETTE["w"])
    pen.rounded_rectangle((1, 24, 30, 30), 6, fill=PALETTE["w"])
    for x, y in ((5, 6), (24, 15), (4, 17), (14, 4), (27, 21)):
        pen.point((x, y), fill=PALETTE["w"])
    image.alpha_composite(draw(BODY + LEGS[0]), (6, 8))
    image.alpha_composite(draw(SNOWBALL), (20, 5))
    return image.resize((1024, 1024), Image.Resampling.NEAREST)


def make_giant_snowball() -> Image.Image:
    image = Image.new("RGBA", (26, 26))
    pen = ImageDraw.Draw(image)
    pen.ellipse((1, 1, 24, 24), fill=PALETTE["i"])
    pen.ellipse((2, 2, 20, 20), fill=PALETTE["w"])
    for x, y in ((8, 13), (14, 7), (16, 17), (10, 19)):
        pen.line((x, y, x + 2, y), fill=PALETTE["i"])
    return add_outline(image)


def make_marker() -> Image.Image:
    """Stipla ring som viser kvar kjempesnøballen landar."""
    image = Image.new("RGBA", (72, 72))
    pen = ImageDraw.Draw(image)
    for angle in range(0, 360, 30):
        pen.arc((2, 2, 69, 69), angle, angle + 18, fill=PALETTE["r"], width=2)
    pen.line((32, 35, 39, 35), fill=PALETTE["r"], width=2)
    pen.line((35, 32, 35, 39), fill=PALETTE["r"], width=2)
    return image


def make_blast() -> Image.Image:
    """Fire bilete: eksplosjonen veks, og løyser seg så opp i snøfnugg."""
    sheet = Image.new("RGBA", (72 * 4, 72))
    rng = random.Random(7)
    for index, (radius, hole) in enumerate(((18, 0), (33, 0), (34, 18), (34, 29))):
        frame = Image.new("RGBA", (72, 72))
        for y in range(72):
            for x in range(72):
                distance = ((x - 35.5) ** 2 + (y - 35.5) ** 2) ** 0.5
                if not hole <= distance <= radius:
                    continue
                if index >= 2 and rng.random() < 0.3 * (index - 1):
                    continue
                color = "k" if distance > radius - 1.5 else "i" if distance > radius - 7 else "w"
                frame.putpixel((x, y), PALETTE[color])
        sheet.paste(frame, (index * 72, 0))
    return sheet


def make_font() -> None:
    """Lagar ein pikselfont: eitt bilete, og ei .fnt-fil som seier kvar teikna er."""
    cell = 7  # høgda på kvart teikn; Å treng plass til ringen
    glyphs = {}
    for line in FONT.strip().splitlines():
        char, pattern = line.split()
        glyphs[char] = pattern.split("/")
    sheet = Image.new("RGBA", (256, cell + 1))
    lines = []
    x = 0
    for char, rows in glyphs.items():
        width = len(rows[0])
        assert all(len(row) == width for row in rows), char
        for y, row in enumerate(rows):
            for dx, pixel in enumerate(row):
                if pixel == "#":
                    sheet.putpixel((x + dx, cell - len(rows) + y), PALETTE["w"])
        # Små bokstavar brukar same teikn som store.
        for code in {ord(char), ord(char.lower())}:
            lines.append(f"char id={code} x={x} y=0 width={width} height={cell} "
                         f"xoffset=0 yoffset=0 xadvance={width + 1} page=0 chnl=15")
        x += width + 1
    lines.append("char id=32 x=250 y=0 width=1 height=1 xoffset=0 yoffset=0 xadvance=3 page=0 chnl=15")
    sheet.save(ASSETS / "font.png")
    (ASSETS / "font.fnt").write_text("\n".join([
        'info face="Snjofokk" size=8 bold=0 italic=0 charset="" unicode=1 stretchH=100 '
        'smooth=0 aa=1 padding=0,0,0,0 spacing=1,1',
        f"common lineHeight=9 base={cell} scaleW=256 scaleH={cell + 1} pages=1 packed=0",
        'page id=0 file="font.png"',
        f"chars count={len(lines)}",
        *lines,
    ]) + "\n")


def make_snow() -> Image.Image:
    """Ei snøflis som kan gjentakast saumlaust, difor % size."""
    size = 64
    rng = random.Random(24)  # fast frø gir same bilete kvar gong
    image = Image.new("RGBA", (size, size), (222, 234, 246, 255))
    for _ in range(12):  # små snøfonner
        x, y, length = rng.randrange(size), rng.randrange(size), rng.randint(4, 10)
        for step in range(length):
            image.putpixel(((x + step) % size, y), (240, 247, 253, 255))
            image.putpixel(((x + step + 1) % size, (y + 1) % size), (196, 214, 234, 255))
    return image


# Eitt teikn per linje. «/» skil radene.
FONT = """
A .#./#.#/###/#.#/#.#
B ##./#.#/##./#.#/##.
C .##/#../#../#../.##
D ##./#.#/#.#/#.#/##.
E ###/#../##./#../###
F ###/#../##./#../#..
G .##/#../#.#/#.#/.##
H #.#/#.#/###/#.#/#.#
I #/#/#/#/#
J ..#/..#/..#/#.#/.#.
K #.#/#.#/##./#.#/#.#
L #../#../#../#../###
M #...#/##.##/#.#.#/#...#/#...#
N #..#/##.#/#.##/#..#/#..#
O ###/#.#/#.#/#.#/###
P ##./#.#/##./#../#..
Q ###/#.#/#.#/###/..#
R ##./#.#/##./#.#/#.#
S .##/#../.#./..#/##.
T ###/.#./.#./.#./.#.
U #.#/#.#/#.#/#.#/###
V #.#/#.#/#.#/#.#/.#.
W #...#/#...#/#.#.#/##.##/#...#
X #.#/#.#/.#./#.#/#.#
Y #.#/#.#/.#./.#./.#.
Z ###/..#/.#./#../###
Æ .####/#.#../####./#.#../#.###
Ø .###./#..##/#.#.#/##..#/.###.
Å .#./.../.#./#.#/###/#.#/#.#
0 ###/#.#/#.#/#.#/###
1 .#./##./.#./.#./###
2 ##./..#/.#./#../###
3 ##./..#/.#./..#/##.
4 #.#/#.#/###/..#/..#
5 ###/#../##./..#/##.
6 .##/#../###/#.#/###
7 ###/..#/.#./.#./.#.
8 ###/#.#/###/#.#/###
9 ###/#.#/###/..#/##.
. #
, .#/#.
! #/#/#/./#
: #/./#/.
"""


if __name__ == "__main__":
    ASSETS.mkdir(exist_ok=True)
    make_walker(BODY).save(ASSETS / "player.png")
    make_walker(SELLER).save(ASSETS / "seller.png")
    make_tree().save(ASSETS / "tree.png")
    make_logs().save(ASSETS / "logs.png")
    draw(FLYER).save(ASSETS / "flyer.png")
    draw(SHARD).save(ASSETS / "shard.png")
    make_boss().save(ASSETS / "boss.png")
    make_giant_snowball().save(ASSETS / "giant_snowball.png")
    make_marker().save(ASSETS / "marker.png")
    make_blast().save(ASSETS / "blast.png")
    make_walker(ROBOT).save(ASSETS / "robot.png")
    make_icons().save(ASSETS / "pickups.png")
    make_drone().save(ASSETS / "drone.png")
    make_shadow().save(ASSETS / "shadow.png")
    make_kicksled().save(ASSETS / "kicksled.png")
    make_font()
    for name, make in {
        "floor": make_floor, "shelf": make_shelf, "boxes": make_boxes, "belt": make_belt,
        "tape_roll": make_tape_roll, "scanner": make_scanner, "packer": make_packer,
        "hatch": make_hatch, "gift": make_gift,
    }.items():
        make().save(ASSETS / f"{name}.png")
    make_app_icon().save(ASSETS / "icon.png")
    draw(SNOWBALL).save(ASSETS / "snowball.png")
    make_snow().save(ASSETS / "snow.png")
    print("Lagra grafikk i", ASSETS)
