"""Lagar all lyd og musikk til Snjofokk som WAV-filer i assets/audio/.

Alt er rekna ut frå enkle bølgjeformer, slik lydbrikkene i gamle arkadespel
gjorde. Melodiane er skrivne for dette spelet. Krev berre Python:
    python3 tools/lag_lyd.py
"""
import math
import random
import wave
from array import array
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
RATE = 22050  # målingar per sekund
SEMITONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
rng = random.Random(24)


# --- Byggjeklossar ---

def frequency(note: str) -> float:
    """«A4» -> 440.0. «#» er halvtone opp, «b» er halvtone ned."""
    step = SEMITONES[note[0]] + note.count("#") - note[1:].count("b")
    midi = 12 * (int(note[-1]) + 1) + step
    return 440.0 * 2 ** ((midi - 69) / 12)


def oscillator(shape: str, phase: float) -> float:
    """phase går frå 0 til 1 gjennom éi svinging."""
    if shape == "square":
        return 1.0 if phase < 0.5 else -1.0
    if shape == "pulse":  # smal firkantbølgje, tynnare klang
        return 1.0 if phase < 0.25 else -1.0
    if shape == "triangle":
        return 4 * abs(phase - 0.5) - 1
    return math.sin(math.tau * phase)


def add_tone(buffer, start, length, freq, volume, shape="square", end_freq=None, decay=3.0):
    """Legg til ein tone. Han held fram frå byrjinga om han når slutten av bufferen,
    slik at musikk kan gå i ring utan hakk."""
    count, first = int(length * RATE), int(start * RATE)
    end_freq = end_freq or freq
    phase = 0.0
    for i in range(count):
        progress = i / count
        phase = (phase + freq * (end_freq / freq) ** progress / RATE) % 1.0
        # Kort inn- og uttoning hindrar klikk.
        envelope = min(1.0, i / 60, (count - i) / 120) * math.exp(-decay * progress)
        buffer[(first + i) % len(buffer)] += oscillator(shape, phase) * volume * envelope


def add_noise(buffer, start, length, volume, hold=1, end_hold=None, decay=5.0):
    """Støy. Større hold gir mørkare lyd, for kvar verdi varer lenger."""
    count, first = int(length * RATE), int(start * RATE)
    end_hold = end_hold or hold
    value, left = 0.0, 0.0
    for i in range(count):
        progress = i / count
        if left <= 0:
            value = rng.uniform(-1, 1)
            left += hold + (end_hold - hold) * progress
        left -= 1
        envelope = min(1.0, i / 20, (count - i) / 80) * math.exp(-decay * progress)
        buffer[(first + i) % len(buffer)] += value * volume * envelope


def silence(seconds: float) -> list:
    return [0.0] * int(seconds * RATE)


def save(name: str, buffer: list, peak: float = 0.8) -> None:
    top = max(abs(sample) for sample in buffer)
    data = array("h", (int(sample / top * peak * 32767) for sample in buffer))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data.tobytes())


# --- Lydeffektar ---

def make_effects() -> None:
    b = silence(0.13)
    add_noise(b, 0, 0.12, 0.5, 2, 5, 3)
    add_tone(b, 0, 0.12, 420, 0.35, "sine", 900)
    save("throw", b, 0.4)

    b = silence(0.12)
    add_noise(b, 0, 0.11, 0.6, 4, 2, 4)
    save("flyer", b, 0.25)

    b = silence(0.28)
    add_noise(b, 0, 0.12, 0.8, 5, 12)
    add_tone(b, 0.03, 0.22, 620, 0.5, "square", 150)
    save("hit", b, 0.6)

    b = silence(0.16)
    add_tone(b, 0, 0.15, 1900, 0.4, "sine", decay=6)
    add_tone(b, 0, 0.12, 2730, 0.3, "triangle", decay=7)
    save("clink", b, 0.35)

    b = silence(0.12)
    add_noise(b, 0, 0.06, 0.6, 4)
    add_tone(b, 0, 0.11, 300, 0.6, "square", 180)
    save("boss_hit", b, 0.5)

    b = silence(0.6)
    for i, note in enumerate(("E5", "C5", "G4", "C4")):
        add_tone(b, i * 0.11, 0.2, frequency(note), 0.5, "square", frequency(note) * 0.9)
    save("hurt", b, 0.65)

    b = silence(0.9)
    add_noise(b, 0, 0.88, 1.0, 6, 40, 4)
    add_tone(b, 0, 0.5, 130, 0.9, "sine", 35)
    save("explosion", b, 0.85)

    b = silence(0.8)  # fallande plystring frå kjempesnøballen
    add_tone(b, 0, 0.78, 1300, 0.5, "triangle", 320, 0.5)
    save("bomb", b, 0.35)

    b = silence(0.4)
    for i in range(4):
        add_tone(b, i * 0.1, 0.08, 520 if i % 2 else 390, 0.5, "pulse", decay=1)
    save("warning", b, 0.5)

    b = silence(0.42)
    for i, note in enumerate(("D5", "A5", "F#5", "D6")):
        add_tone(b, i * 0.07, 0.18, frequency(note), 0.4, "pulse")
    save("pickup", b, 0.45)

    b = silence(0.07)
    add_tone(b, 0, 0.06, 660, 0.5, "square")
    save("menu_move", b, 0.3)

    b = silence(0.24)
    add_tone(b, 0, 0.09, 660, 0.5, "square")
    add_tone(b, 0.08, 0.15, 990, 0.5, "square")
    save("menu_select", b, 0.4)


# --- Musikk ---
# Ein melodi er ord på forma «tone:lengd», der lengda er i åttandedelar.
# «-» er pause. Kvar takt er åtte åttandedelar.

CHORDS = {
    "Dm": ("D", "F", "A"), "C": ("C", "E", "G"), "Am": ("A", "C", "E"),
    "Bb": ("Bb", "D", "F"), "Gm": ("G", "Bb", "D"), "A": ("A", "C#", "E"),
    "F": ("F", "A", "C"), "Em": ("E", "G", "B"), "G": ("G", "B", "D"),
    "D": ("D", "F#", "A"), "B": ("B", "D#", "F#"),
    "Cm": ("C", "Eb", "G"), "Ab": ("Ab", "C", "Eb"), "Eb": ("Eb", "G", "Bb"), "Fm": ("F", "Ab", "C"),
}

LEVEL = """
D5:1 F5:1 A5:2 G5:1 F5:1 E5:2 | E5:1 G5:1 C5:2 D5:1 E5:1 C5:2
D5:3 A4:1 D5:1 E5:1 F5:2      | E5:2 C5:1 A4:1 B4:2 -:2
D5:1 F5:1 Bb5:2 A5:1 G5:1 F5:2 | G5:2 E5:1 C5:1 E5:2 G5:2
A5:1 G5:1 D5:2 Bb4:1 D5:1 G5:2 | E5:2 C#5:2 A4:2 -:2
A5:3 F5:1 C5:2 F5:2           | G5:3 E5:1 C5:2 E5:2
Bb5:2 A5:1 G5:1 D5:2 G5:2     | F5:1 E5:1 D5:2 A4:4
D5:2 Bb4:1 D5:1 F5:2 D5:2     | C5:2 A4:1 C5:1 F5:2 A5:2
G5:1 A5:1 Bb5:2 G5:2 E5:2     | A5:2 E5:1 C#5:1 A4:4
"""
LEVEL_CHORDS = "Dm C Dm Am Bb C Gm A F C Gm Dm Bb F Gm A"

BOSS = """
E5:1 -:1 E5:1 F5:1 E5:2 B4:2   | G5:1 F#5:1 D#5:2 E5:4
E5:1 -:1 E5:1 F5:1 G5:2 Bb5:2  | A5:1 G5:1 F#5:2 D#5:4
C5:2 E5:1 G5:1 C6:3 B5:1       | A5:1 G5:1 D5:2 F#5:4
G5:1 E5:1 A5:1 E5:1 Bb5:1 E5:1 B5:2 | F#5:1 A5:1 D#5:2 B4:4
"""
BOSS_CHORDS = "Em Em Em B C D Em B"

MENU = """
B4:3 D5:1 G5:4      | F#5:2 E5:2 D5:4
E5:3 G5:1 C5:4      | D5:2 A4:2 B4:4
G5:2 E5:2 B4:4      | C5:2 E5:2 A5:4
G5:3 E5:1 C5:2 E5:2 | D5:6 -:2
"""
MENU_CHORDS = "G D C G Em Am C D"


# Gåvelageret om natta: snikande, i c-moll.
LEVEL2 = """
C5:1 -:1 Eb5:1 G5:1 F5:1 Eb5:1 D5:2  | C5:1 Eb5:1 D5:1 B4:1 C5:2 G4:2
Ab4:1 C5:1 Eb5:2 D5:1 C5:1 Bb4:2     | B4:2 D5:1 F5:1 Eb5:1 D5:1 G4:2
C5:1 -:1 Eb5:1 G5:1 Ab5:1 G5:1 F5:2  | Eb5:1 G5:1 Bb5:2 G5:2 Eb5:2
F5:1 Ab5:1 G5:1 F5:1 Eb5:2 C5:2      | D5:2 B4:2 G4:2 -:2
Ab5:3 G5:1 Eb5:2 C5:2                | Bb5:3 Ab5:1 F5:2 D5:2
G5:2 Eb5:1 D5:1 C5:2 Eb5:2           | G5:1 F5:1 Eb5:1 D5:1 C5:4
F5:2 C5:1 F5:1 Ab5:2 F5:2            | Eb5:2 G4:1 C5:1 Eb5:2 G5:2
D5:1 F5:1 Ab5:2 G5:1 F5:1 D5:2       | B4:2 D5:2 G4:4
"""
LEVEL2_CHORDS = "Cm Cm Ab G Cm Eb Fm G Ab Bb Cm Cm Fm Cm Bb G"

# Overpakkaren: ei maskin i høgt tempo.
BOSS2 = """
D5:1 D5:1 -:1 Ab5:1 G5:1 F5:1 D5:2   | D5:1 D5:1 -:1 A5:1 Bb5:1 A5:1 F5:2
G5:1 F5:1 E5:1 C#5:1 D5:2 A4:2       | E5:1 G5:1 C#5:1 E5:1 A4:4
Bb4:2 D5:1 F5:1 Bb5:3 A5:1           | G5:1 Bb5:1 E5:2 C5:4
F5:1 D5:1 G5:1 D5:1 Ab5:1 D5:1 A5:2  | C#5:1 E5:1 G5:1 Bb5:1 A5:4
"""
BOSS2_CHORDS = "Dm Dm Gm A Bb C Dm A"


# Feberdraumen: sjangler opp og ned i halvtonar.
LEVEL3 = """
A4:2 Bb4:1 B4:1 C5:2 B4:1 Bb4:1      | A4:2 E5:2 Eb5:1 D5:1 C5:2
D5:2 Eb5:1 E5:1 F5:2 E5:1 Eb5:1      | D5:2 A5:2 Ab5:1 G5:1 F5:2
G5:3 F#5:1 F5:2 E5:2                 | Eb5:3 D5:1 C5:2 Bb4:2
A4:1 C5:1 E5:2 G#5:1 A5:1 E5:2       | C#5:2 E5:1 G5:1 A4:4
F5:2 E5:1 F5:1 A5:2 F5:2             | E5:2 D#5:1 E5:1 G5:2 E5:2
D5:2 C#5:1 D5:1 F5:2 D5:2            | C5:2 B4:1 C5:1 E5:4
Bb4:2 D5:1 F5:1 A5:1 G5:1 F5:2       | G4:2 Bb4:1 D5:1 F5:1 E5:1 D5:2
E5:1 F5:1 E5:1 Eb5:1 E5:2 C5:2       | C#5:1 D5:1 C#5:1 C5:1 A4:4
"""
LEVEL3_CHORDS = "Am Am Dm Dm C Eb Am A F C Dm Am Bb Gm Am A"

# Omgangssjuka: ein polka som ikkje veit å gje seg.
BOSS3 = """
G5:1 D5:1 G5:1 D5:1 Bb5:1 A5:1 G5:2   | F#5:1 D5:1 F#5:1 D5:1 A5:1 G5:1 F#5:2
G5:1 Bb5:1 A5:1 G5:1 F5:1 Eb5:1 D5:2  | Eb5:1 D5:1 C5:1 Bb4:1 A4:2 D5:2
Bb5:1 F5:1 Bb5:1 F5:1 D6:1 C6:1 Bb5:2 | A5:1 F5:1 A5:1 F5:1 C6:1 Bb5:1 A5:2
G5:1 G#5:1 A5:1 Bb5:1 B5:1 C6:1 C#6:2 | D6:2 A5:1 F#5:1 D5:4
"""
BOSS3_CHORDS = "Gm D Gm Cm Bb F Gm D"


def make_fever_effects() -> None:
    b = silence(0.32)  # a-TSJO!
    add_tone(b, 0, 0.09, 420, 0.25, "triangle", 620)
    add_noise(b, 0.09, 0.22, 0.9, 2, 7, 3)
    add_tone(b, 0.09, 0.12, 700, 0.35, "pulse", 260)
    save("sneeze", b, 0.5)

    b = silence(0.26)  # klask
    add_noise(b, 0, 0.1, 0.8, 9, 22)
    add_tone(b, 0.02, 0.22, 210, 0.6, "sine", 70)
    save("splat", b, 0.5)

    b = silence(0.75)  # brekning: grov tone som skjelv nedover
    for i in range(9):
        add_tone(b, i * 0.07, 0.09, 150 - i * 7 + (i % 2) * 28, 0.5, "pulse", decay=1)
    add_noise(b, 0.1, 0.6, 0.25, 12, 26, 2)
    save("burp", b, 0.6)

    b = silence(1.9)  # toalettet blir trekt ned
    add_noise(b, 0, 1.4, 0.8, 2, 16, 1.2)
    for i in range(7):
        add_tone(b, 1.0 + i * 0.12, 0.12, 170 - i * 9, 0.4, "sine", 330 - i * 20, 1)
    save("flush", b, 0.55)


def make_song(name, melody, chords, bpm, lead, drums=True, driving=False, peak=0.6):
    eighth = 60 / bpm / 2
    chords = chords.split()
    bars = [bar.split() for line in melody.strip().splitlines() for bar in line.split("|")]
    assert len(bars) == len(chords), name
    buffer = silence(len(bars) * 8 * eighth)

    for index, (bar, chord) in enumerate(zip(bars, chords)):
        start = index * 8 * eighth
        position = 0
        for word in bar:
            note, length = word.split(":")
            if note != "-":
                at, duration = start + position * eighth, int(length) * eighth
                add_tone(buffer, at, duration * 0.95, frequency(note), 0.30, lead, decay=1.6)
                # Svakt ekko, ein og ein halv åttandedel seinare.
                add_tone(buffer, at + 1.5 * eighth, duration * 0.8, frequency(note), 0.07, lead)
            position += int(length)
        assert position == 8, (name, index + 1, position)

        root, third, fifth = CHORDS[chord]
        bass = (root,) * 8 if driving else (root, root, fifth, root, root, root, fifth, third)
        for i, tone in enumerate(bass):
            if drums or i % 4 == 0:  # menyen har lange, rolege basstonar
                length = eighth * (0.85 if drums else 3.8)
                add_tone(buffer, start + i * eighth, length, frequency(tone + "2"), 0.42, "triangle", decay=1)
        for i in range(16 if drums else 8):  # brotne akkordar
            step = eighth * (0.5 if drums else 1)
            tone = (root, third, fifth, third)[i % 4]
            add_tone(buffer, start + i * step, step * 0.9, frequency(tone + "4"), 0.08, "pulse" if drums else "sine")

        if not drums:
            continue
        for i in range(8):
            at = start + i * eighth
            add_noise(buffer, at, 0.05, 0.09)  # bjøller
            if i % 4 == 0 or (driving and i % 4 == 3):
                add_tone(buffer, at, 0.14, 150, 0.6, "sine", 45)
            if i % 4 == 2:
                add_noise(buffer, at, 0.13, 0.26, 3)
    save(name, buffer, peak)


def make_jingle(name, words, lead="square"):
    notes = [word.split(":") for word in words.split()]
    unit = 0.13
    buffer = silence(sum(int(length) for _, length in notes) * unit + 0.3)
    position = 0
    for note, length in notes:
        add_tone(buffer, position * unit, int(length) * unit, frequency(note), 0.4, lead, decay=1.5)
        add_tone(buffer, position * unit, int(length) * unit, frequency(note) / 2, 0.3, "triangle", decay=1.5)
        position += int(length)
    save(name, buffer, 0.6)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    make_effects()
    make_song("music_menu", MENU, MENU_CHORDS, 96, "triangle", drums=False)
    make_song("music_level", LEVEL, LEVEL_CHORDS, 132, "pulse")
    make_song("music_boss", BOSS, BOSS_CHORDS, 164, "square", driving=True)
    make_jingle("win", "D5:1 F#5:1 A5:2 B5:1 A5:1 F#5:1 A5:1 D6:5")
    make_jingle("game_over", "A4:2 F4:2 E4:1 C#4:2 D4:5", "pulse")
    make_song("music_level2", LEVEL2, LEVEL2_CHORDS, 118, "square")
    make_song("music_boss2", BOSS2, BOSS2_CHORDS, 172, "pulse", driving=True)
    laser = silence(0.3)
    add_tone(laser, 0, 0.28, 1500, 0.5, "pulse", 220, 2)
    save("laser", laser, 0.45)
    make_fever_effects()
    make_song("music_level3", LEVEL3, LEVEL3_CHORDS, 108, "triangle")
    make_song("music_boss3", BOSS3, BOSS3_CHORDS, 156, "square", driving=True)
    print("Lagra lyd i", OUT)
