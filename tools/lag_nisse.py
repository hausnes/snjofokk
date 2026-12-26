"""Teiknar nissen i alle stillingar, og lagar animasjonane hans for Godot.

I staden for eit rutenett per bilete er kvar stilling ei liste med tal: kvar er
hendene, føtene og luetippen? Då er ein ny animasjon berre nokre nye linjer.
    python3 tools/lag_nisse.py
Krev Pillow. Skriv assets/player.png, assets/player_frames.tres og assets/icon.png.
"""
from PIL import Image, ImageDraw

from lag_grafikk import ASSETS, PALETTE, SNOWBALL, add_outline, draw

# Kvart bilete er 32x40. Midten (16, 20) er posisjonen til nissen i spelet.
WIDTH, HEIGHT = 32, 40
PANTS = (58, 74, 104, 255)
CHEEK = (232, 150, 130, 255)
STAND = ((13, 28), (18, 28))  # venstre og høgre fot, slik me ser det på skjermen


def draw_legs(pen, feet, bob=0):
    for hip_x, (x, y) in zip((13, 18), feet):
        pen.line((hip_x, 24 + bob, x, y - 2), fill=PANTS, width=4)
        pen.rectangle((x - 2, y - 1, x + 1, y + 1), fill=PALETTE["b"])
        pen.line((x - 2, y - 2, x + 1, y - 2), fill=PALETTE["w"])  # ullkant på støvelen


def draw_arm(pen, shoulder, hand, color):
    pen.line((*shoulder, *hand), fill=color, width=3)
    x, y = hand
    pen.rectangle((x - 1, y - 1, x + 1, y + 1), fill=PALETTE["m"])


def draw_hat(pen, lean, top):
    """lean er kor langt tippen heng til sida og ned. top er øvste rad på kanten."""
    tip = (15.5 + lean[0], top - 8 + lean[1])
    pen.polygon(((10, top), (21, top), tip), fill=PALETTE["r"])
    pen.polygon(((17, top), (21, top), tip), fill=PALETTE["d"])
    pen.rectangle((10, top, 21, top + 1), fill=PALETTE["w"])
    pen.line((11, top + 1, 20, top + 1), fill=PALETTE["i"])
    pen.ellipse((tip[0] - 1.5, tip[1] - 1.5, tip[0] + 1.5, tip[1] + 1.5), fill=PALETTE["y"])


def pose(hands=((8, 23), (23, 23)), feet=None, bob=0, lean=(0, 0), scarf=0,
         front=False, hat_lift=0, eyes="open", upper=True, jump=0, ball=None):
    """Teikn éi stilling. feet=None betyr berre overkropp, upper=False berre bein."""
    image = Image.new("RGBA", (WIDTH, HEIGHT))
    pen = ImageDraw.Draw(image)
    if feet:
        draw_legs(pen, feet, bob)
    if upper:
        shoulders = ((10, 18 + bob), (21, 18 + bob))
        colors = (PALETTE["g"], PALETTE["s"])
        # Armar som er løfta, er bak hovudet. Dei andre er framfor kroppen.
        raised = [hand[1] < 16 + bob for hand in hands]
        for i in range(2):
            if raised[i]:
                draw_arm(pen, shoulders[i], hands[i], colors[i])
        # Ullgenser med mønster
        pen.rounded_rectangle((10, 15 + bob, 21, 25 + bob), 2, fill=PALETTE["g"])
        pen.rectangle((19, 17 + bob, 21, 24 + bob), fill=PALETTE["s"])
        for x in range(11, 21):
            pen.point((x, 20 + bob + x % 2), fill=PALETTE["y"])
        pen.line((11, 23 + bob, 20, 23 + bob), fill=PALETTE["r"])
        for i in range(2):
            if not raised[i]:
                draw_arm(pen, shoulders[i], hands[i], colors[i])

        top = 12 + bob
        if hat_lift:  # skalle med litt kvitt hår
            pen.ellipse((11, top - 3, 20, top + 6), fill=PALETTE["h"])
            pen.line((11, top + 1, 11, top + 3), fill=PALETTE["w"])
            pen.line((20, top + 1, 20, top + 3), fill=PALETTE["w"])
        if front:
            pen.rectangle((11, top + 1, 20, top + 5), fill=PALETTE["h"])
            for x in (13, 18):
                if eyes == "open":
                    pen.line((x, top + 2, x, top + 3), fill=PALETTE["k"])
                else:
                    pen.line((x - 1, top + 3, x + 1, top + 3), fill=PALETTE["k"])
            pen.point((11, top + 4), fill=CHEEK)
            pen.point((20, top + 4), fill=CHEEK)
            pen.polygon(((10, top + 5), (21, top + 5), (18, top + 11), (13, top + 11)), fill=PALETTE["w"])
            pen.line((14, top + 11, 17, top + 11), fill=PALETTE["i"])
            pen.line((14, top + 6, 17, top + 6), fill=PALETTE["d"])  # munn
            pen.rectangle((15, top + 3, 16, top + 4), fill=CHEEK)  # nase
        else:
            pen.rectangle((10, top + 1, 21, top + 3), fill=PALETTE["w"])  # hår
            pen.rectangle((11, top + 4, 20, top + 5), fill=PALETTE["y"])  # skjerf
            tail = {0: (12, 24), 1: (11, 23), 2: (9, 22)}[scarf]
            pen.line((13, top + 5, tail[0], tail[1] + bob), fill=PALETTE["y"], width=2)
        draw_hat(pen, lean, top - hat_lift)
    if ball:
        pen.ellipse((ball[0] - 2, ball[1] - 2, ball[0] + 2, ball[1] + 2), fill=PALETTE["w"])
    image = add_outline(image)
    if jump:
        moved = Image.new("RGBA", image.size)
        moved.paste(image, (0, -jump))
        return moved
    return image


def mirror(frames):
    """Spegla utgåve: høgrekastet er venstrekastet snudd."""
    return [frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for frame in frames]


def legs(feet):
    return pose(feet=feet, upper=False)


def make_animations():
    """namn -> (bilete, bilete per sekund, går i ring)"""
    rest, down = (8, 23), (23, 23)
    throw_up = [
        pose(hands=((12, 5), down), lean=(3, 1), scarf=1, bob=-1),
        pose(hands=((8, 10), down), lean=(2, 0), scarf=2),
        pose(hands=((6, 18), down), lean=(-1, 0), scarf=1),
    ]
    throw_left = [
        pose(hands=((3, 9), (24, 21)), lean=(4, 2), scarf=1, bob=-1),
        pose(hands=((3, 15), (24, 22)), lean=(3, 1), scarf=2),
        pose(hands=((5, 20), down), lean=(-1, 0), scarf=1),
    ]
    throw_side = [
        pose(hands=((2, 17), (25, 20)), lean=(5, 3), scarf=0),
        pose(hands=((3, 20), (24, 22)), lean=(4, 2), scarf=1),
        pose(hands=((6, 22), down), lean=(-1, 0), scarf=1),
    ]
    throw_both = [
        pose(hands=((4, 8), (27, 8)), lean=(0, 0), scarf=1, bob=-1),
        pose(hands=((3, 14), (28, 14)), lean=(0, 1), scarf=2),
        pose(hands=((6, 20), (25, 20)), scarf=1),
    ]
    throw_giant = [
        pose(hands=((12, 3), (19, 3)), bob=-2, scarf=2),
        pose(hands=((9, 5), (22, 5)), bob=-1, lean=(0, 1), scarf=2),
        pose(hands=((6, 13), (25, 13)), bob=1, lean=(1, 2), scarf=1),
        pose(hands=((7, 20), (24, 20)), bob=1, lean=(1, 1)),
    ]

    # Halling: ned på huk, spark, sprett, snurr og lua i vêret.
    hips = ((7, 20), (24, 20))
    squat = dict(front=True, hands=((6, 21), (25, 21)), bob=3, feet=((11, 28), (20, 28)), lean=(0, 1))
    dance = [
        pose(front=True, hands=hips, feet=STAND),
        pose(**squat),
        pose(front=True, hands=((4, 13), (25, 21)), feet=((5, 22), (18, 28)), lean=(3, 1)),
        pose(**squat),
        pose(front=True, hands=((6, 21), (27, 13)), feet=((13, 28), (26, 22)), lean=(-3, 1)),
        pose(**squat),
        pose(front=True, hands=((5, 9), (26, 9)), feet=((11, 27), (20, 27)), jump=2),
        pose(front=True, hands=((4, 7), (27, 7)), feet=((9, 25), (22, 25)), jump=4, eyes="happy"),
        pose(**squat),
        pose(hands=((4, 17), (27, 17)), feet=STAND, scarf=2, lean=(-3, 1)),
        pose(front=True, hands=((4, 17), (27, 17)), feet=STAND, lean=(-3, 1)),
        pose(hands=((4, 17), (27, 17)), feet=STAND, scarf=2, lean=(-3, 1)),
        pose(front=True, hands=((8, 9), (23, 9)), feet=STAND, hat_lift=2, eyes="happy"),
        pose(front=True, hands=((5, 10), (26, 10)), feet=STAND, hat_lift=4, lean=(2, 1), eyes="happy"),
        pose(front=True, hands=((8, 9), (23, 9)), feet=STAND, hat_lift=2, eyes="happy"),
        pose(front=True, hands=((5, 9), (26, 9)), feet=STAND, eyes="happy"),
    ]
    defeat = [
        pose(front=True, hands=((4, 12), (27, 14)), feet=((12, 28), (20, 27)), hat_lift=3, lean=(3, 0)),
        pose(front=True, hands=((3, 18), (28, 18)), feet=((9, 27), (22, 27)), bob=2, hat_lift=2, eyes="shut"),
        pose(front=True, hands=((6, 27), (25, 27)), feet=((8, 29), (23, 29)), bob=5, lean=(4, 5), eyes="shut"),
    ]
    return {
        "legs_idle": ([legs(STAND)], 1, True),
        "legs_walk": ([legs(((13, 26), (18, 29))), legs(STAND), legs(((13, 29), (18, 26))), legs(STAND)], 10, True),
        "idle": ([pose(), pose(scarf=1), pose(bob=1, lean=(1, 0), scarf=1), pose(bob=1, lean=(1, 0))], 4, True),
        "walk": ([
            pose(hands=((8, 21), (23, 24)), lean=(2, 0), scarf=1),
            pose(hands=(rest, down), bob=-1, lean=(0, 0), scarf=2),
            pose(hands=((8, 24), (23, 21)), lean=(-2, 0), scarf=1),
            pose(hands=(rest, down), bob=-1, lean=(0, 0), scarf=0),
        ], 10, True),
        "throw_up_left": (throw_up, 16, False),
        "throw_up_right": (mirror(throw_up), 16, False),
        "throw_left": (throw_left, 16, False),
        "throw_right": (mirror(throw_left), 16, False),
        "throw_side_left": (throw_side, 16, False),
        "throw_side_right": (mirror(throw_side), 16, False),
        "throw_both": (throw_both, 16, False),
        "throw_giant": (throw_giant, 12, False),
        "hurt": ([
            pose(hands=((4, 9), (27, 9)), hat_lift=4, lean=(2, 0), scarf=2),
            pose(hands=((3, 12), (28, 12)), hat_lift=3, lean=(-2, 0), scarf=1),
            pose(hands=((5, 17), (26, 17)), bob=1, lean=(1, 1), scarf=2),
        ], 8, False),
        "cheer": ([
            pose(hands=((6, 8), (25, 8)), bob=-1, scarf=2),
            pose(hands=((5, 6), (26, 6)), bob=-2, lean=(0, -1), scarf=1),
            pose(hands=((6, 8), (25, 8)), bob=-1, scarf=2),
        ], 9, False),
        "dance": (dance, 8, True),
        "defeat": (defeat, 5, False),
    }


def save_animations(animations):
    """Eitt biletark med éi rad per animasjon, og ei .tres-fil som Godot les.

    Fila opnar du i editoren ved å klikke på Body i figure.tscn. Då viser
    SpriteFrames-panelet nedst alle animasjonane.
    """
    columns = max(len(frames) for frames, _, _ in animations.values())
    sheet = Image.new("RGBA", (columns * WIDTH, len(animations) * HEIGHT))
    textures, entries = [], []
    for row, (name, (frames, fps, loop)) in enumerate(animations.items()):
        parts = []
        for column, frame in enumerate(frames):
            x, y = column * WIDTH, row * HEIGHT
            sheet.paste(frame, (x, y))
            key = f"{name}_{column}"
            textures.append(f'[sub_resource type="AtlasTexture" id="{key}"]\n'
                            f'atlas = ExtResource("1")\nregion = Rect2({x}, {y}, {WIDTH}, {HEIGHT})\n')
            parts.append(f'{{\n"duration": 1.0,\n"texture": SubResource("{key}")\n}}')
        entries.append(f'{{\n"frames": [{", ".join(parts)}],\n"loop": {str(loop).lower()},\n'
                       f'"name": &"{name}",\n"speed": {float(fps)}\n}}')
    sheet.save(ASSETS / "player.png")
    (ASSETS / "player_frames.tres").write_text(
        f'[gd_resource type="SpriteFrames" load_steps={len(textures) + 2} format=3]\n\n'
        '[ext_resource type="Texture2D" path="res://assets/player.png" id="1"]\n\n'
        + "\n".join(textures) + "\n[resource]\nanimations = [" + ", ".join(entries) + "]\n")


def make_app_icon() -> Image.Image:
    """Appikonet: nissen med ein snøball på nattehimmel, skalert opp til 1024."""
    image = Image.new("RGBA", (32, 32))
    pen = ImageDraw.Draw(image)
    pen.rounded_rectangle((1, 1, 30, 30), 6, fill=(40, 46, 92, 255))
    pen.rectangle((1, 24, 30, 25), fill=PALETTE["w"])
    pen.rounded_rectangle((1, 24, 30, 30), 6, fill=PALETTE["w"])
    for x, y in ((5, 6), (24, 15), (4, 17), (9, 3), (27, 21)):
        pen.point((x, y), fill=PALETTE["w"])
    nisse = pose(front=True, hands=((8, 23), (24, 10)), feet=STAND, lean=(-2, 0))
    image.alpha_composite(nisse.crop((2, 2, 30, 32)), (1, 0))
    image.alpha_composite(draw(SNOWBALL), (21, 1))
    return image.resize((1024, 1024), Image.Resampling.NEAREST)


if __name__ == "__main__":
    save_animations(make_animations())
    make_app_icon().save(ASSETS / "icon.png")
    print("Lagra nissen i", ASSETS)
