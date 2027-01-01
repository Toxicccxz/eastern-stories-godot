"""Synthesizes the fight's sounds (战斗拍数 C, DECISIONS「战斗拍数 C」) into game/assets/audio/battle/.

The project's first audio: short, project-made sounds built from sines and filtered noise
with the standard library alone, so they are reproducible and carry no outside licence
(docs/production/LICENSE_PROVENANCE.md). The game loads the .wav files through
BattleSounds (game/presentation/battle/battle_sounds.gd); rerun this after changing a
recipe. 44.1 kHz, 16-bit, mono, a fixed seed.

    py -3 -X utf8 tools/audio/synth_battle_sounds.py
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "game" / "assets" / "audio" / "battle"


def _env(t: float, attack: float, decay: float) -> float:
    """A fast rise over `attack`, then an exponential fall with the time constant `decay`."""
    if t < attack:
        return t / attack
    return math.exp(-(t - attack) / decay)


def _noise(rng: random.Random) -> float:
    return rng.uniform(-1.0, 1.0)


class LowPass:
    """One-pole low pass, the cutoff in Hz."""

    def __init__(self, cutoff: float) -> None:
        self.set(cutoff)
        self.y = 0.0

    def set(self, cutoff: float) -> None:
        x = math.exp(-2.0 * math.pi * cutoff / RATE)
        self.a = 1.0 - x
        self.b = x

    def step(self, x: float) -> float:
        self.y = self.a * x + self.b * self.y
        return self.y


class BandPass:
    """A low pass minus a lower low pass: noise with a band left."""

    def __init__(self, low: float, high: float) -> None:
        self.lo = LowPass(low)
        self.hi = LowPass(high)

    def step(self, x: float) -> float:
        return self.hi.step(x) - self.lo.step(x)


def render(seconds: float, sample) -> list[float]:
    count = int(RATE * seconds)
    out = []
    for i in range(count):
        out.append(sample(i / RATE))
    return out


def clapper(rng: random.Random) -> list[float]:
    """拍板: a woody clap — a sharp noise click and a damped 1.6 kHz knock."""
    band = BandPass(900.0, 5000.0)

    def sample(t: float) -> float:
        click = band.step(_noise(rng)) * _env(t, 0.001, 0.012) * 1.6
        knock = math.sin(2 * math.pi * 1600.0 * t) * _env(t, 0.001, 0.03) * 0.5
        body = math.sin(2 * math.pi * 420.0 * t) * _env(t, 0.002, 0.045) * 0.35
        return click + knock + body

    return render(0.09, sample)


def whoosh(rng: random.Random) -> list[float]:
    """挥空: filtered noise swelling and sweeping down (played faster for 快, slower for 重)."""
    band = BandPass(300.0, 1800.0)

    def sample(t: float) -> float:
        sweep = 2600.0 - 2000.0 * min(1.0, t / 0.16)
        band.hi.set(sweep)
        band.lo.set(max(120.0, sweep * 0.18))
        shape = math.sin(math.pi * min(1.0, t / 0.2)) ** 1.4
        return band.step(_noise(rng)) * shape * 1.8

    return render(0.2, sample)


def thud(rng: random.Random) -> list[float]:
    """命中闷响: a low thump, its pitch dropping, under a dull burst of noise."""
    low = LowPass(600.0)

    def sample(t: float) -> float:
        pitch = 70.0 + 90.0 * math.exp(-t / 0.02)
        body = math.sin(2 * math.pi * pitch * t) * _env(t, 0.002, 0.07)
        burst = low.step(_noise(rng)) * _env(t, 0.001, 0.025) * 1.2
        return body * 0.9 + burst

    return render(0.16, sample)


def crack(rng: random.Random) -> list[float]:
    """脆响, the layer a 克 hit adds: a short bright snap."""
    band = BandPass(2500.0, 9000.0)

    def sample(t: float) -> float:
        snap = band.step(_noise(rng)) * _env(t, 0.0005, 0.008) * 1.8
        ring = math.sin(2 * math.pi * 3400.0 * t) * _env(t, 0.0005, 0.012) * 0.4
        return snap + ring

    return render(0.05, sample)


def clang(rng: random.Random) -> list[float]:
    """格挡铿锵: three inharmonic metallic partials ringing out."""
    partials = [(1870.0, 1.0, 0.09), (2760.0, 0.6, 0.07), (4120.0, 0.35, 0.05), (610.0, 0.3, 0.12)]
    band = BandPass(1500.0, 7000.0)

    def sample(t: float) -> float:
        tone = sum(math.sin(2 * math.pi * f * t) * a * _env(t, 0.001, d) for f, a, d in partials) * 0.5
        strike = band.step(_noise(rng)) * _env(t, 0.0005, 0.006) * 1.2
        return tone + strike

    return render(0.28, sample)


def drum(rng: random.Random) -> list[float]:
    """低鼓, the layer under a 重 that lands: a deep drum with a dropping pitch."""
    low = LowPass(220.0)

    def sample(t: float) -> float:
        pitch = 48.0 + 70.0 * math.exp(-t / 0.05)
        body = math.sin(2 * math.pi * pitch * t) * _env(t, 0.003, 0.16)
        skin = low.step(_noise(rng)) * _env(t, 0.001, 0.03) * 0.8
        return body * 0.95 + skin

    return render(0.34, sample)


def seal(rng: random.Random) -> list[float]:
    """印章闷扣: a dull stamp — a muffled thump with a little paper noise."""
    low = LowPass(900.0)

    def sample(t: float) -> float:
        body = math.sin(2 * math.pi * (95.0 + 60.0 * math.exp(-t / 0.015)) * t) * _env(t, 0.002, 0.05)
        paper = low.step(_noise(rng)) * _env(t, 0.001, 0.02) * 0.7
        return body * 0.85 + paper

    return render(0.15, sample)


def brush(rng: random.Random) -> list[float]:
    """战斗观感 A, the ring drawn on the ground: a broad brush swept round — soft low noise that
    lands, runs and lifts, its bristles fluttering as it dries."""
    band = BandPass(180.0, 1500.0)
    grit = BandPass(1800.0, 5200.0)

    def sample(t: float) -> float:
        along = min(1.0, t / 0.42)
        sweep = 1700.0 - 900.0 * along
        band.hi.set(sweep)
        band.lo.set(max(140.0, sweep * 0.16))
        shape = math.sin(math.pi * along) ** 0.7 * (1.0 + 0.9 * math.exp(-t / 0.03))
        flutter = 1.0 + 0.35 * along * math.sin(2 * math.pi * (52.0 + 30.0 * along) * t)
        noise = _noise(rng)
        return (band.step(noise) * 1.7 + grit.step(noise) * 0.25 * along) * shape * flutter

    return render(0.45, sample)


def gong(rng: random.Random) -> list[float]:
    """The 切磋's ring closed: a bright gong — inharmonic partials, a slow shimmer."""
    partials = [(220.0, 1.0, 0.7), (331.0, 0.7, 0.55), (471.0, 0.5, 0.4), (612.0, 0.3, 0.3), (905.0, 0.18, 0.2)]
    band = BandPass(400.0, 3000.0)

    def sample(t: float) -> float:
        shimmer = 1.0 + 0.04 * math.sin(2 * math.pi * 5.5 * t)
        tone = sum(math.sin(2 * math.pi * f * shimmer * t) * a * _env(t, 0.004, d) for f, a, d in partials) * 0.45
        strike = band.step(_noise(rng)) * _env(t, 0.001, 0.01) * 0.8
        return tone + strike

    return render(0.9, sample)


def scrape(rng: random.Random) -> list[float]:
    """The 死斗's ring closed: steel drawn over stone — band noise sweeping down."""
    band = BandPass(800.0, 3000.0)

    def sample(t: float) -> float:
        sweep = 3000.0 - 2200.0 * min(1.0, t / 0.45)
        band.hi.set(sweep)
        band.lo.set(max(300.0, sweep * 0.35))
        rasp = 1.0 + 0.5 * math.sin(2 * math.pi * 38.0 * t)
        shape = math.sin(math.pi * min(1.0, t / 0.5)) ** 0.8
        return band.step(_noise(rng)) * shape * rasp * 1.5

    return render(0.5, sample)


def slice_(rng: random.Random) -> list[float]:
    """战斗演出 C, a blade's layer over a hit: air split by an edge — 2–6 kHz band noise, a thin ring."""
    band = BandPass(2000.0, 6000.0)

    def sample(t: float) -> float:
        hiss = band.step(_noise(rng)) * _env(t, 0.002, 0.035) * 1.6
        ring = math.sin(2 * math.pi * 2200.0 * t) * _env(t, 0.001, 0.05) * 0.35
        return hiss + ring

    return render(0.12, sample)


def thock(rng: random.Random) -> list[float]:
    """战斗演出 C, a blunt weapon's layer over a hit: a wooden knock — low-passed noise and a 180 Hz body."""
    low = LowPass(900.0)

    def sample(t: float) -> float:
        body = math.sin(2 * math.pi * 180.0 * t) * _env(t, 0.001, 0.035)
        knock = low.step(_noise(rng)) * _env(t, 0.0005, 0.012) * 1.3
        return body * 0.8 + knock

    return render(0.1, sample)


RECIPES = {
    "clapper": clapper,
    "whoosh": whoosh,
    "thud": thud,
    "crack": crack,
    "clang": clang,
    "drum": drum,
    "seal": seal,
    "brush": brush,
    "gong": gong,
    "scrape": scrape,
    "slice": slice_,
    "thock": thock,
}


def write(path: Path, samples: list[float], peak: float = 0.85) -> None:
    top = max(abs(s) for s in samples) or 1.0
    gain = peak / top
    # A short fade at the end, so no file ends on a click.
    tail = min(len(samples), int(RATE * 0.008))
    data = bytearray()
    for i, s in enumerate(samples):
        if i >= len(samples) - tail:
            s *= (len(samples) - i) / tail
        value = max(-1.0, min(1.0, s * gain))
        data += struct.pack("<h", int(value * 32767))
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(bytes(data))


def street_chimes() -> None:
    """Hour calls on the Effects bus (SharedUiMessageLog), separate from battle."""
    folder = OUT.parent / "streets"
    folder.mkdir(parents=True, exist_ok=True)
    partials = [(137, .75, 1.1), (138, .28, 1.2), (274, .53, .94), (397, .32, .65), (633, .21, .5), (1041, .1, .19)]
    bell = render(4.6, lambda t: sum(math.sin(2 * math.pi * f * t) * a * _env(t, .008, d)
                                    for f, a, d in partials))
    write(folder / "temple_bell.wav", bell)
    beats = [0.0] * (RATE * 3)
    for at, strength in [(0, 1), (.62, .64), (1.0, .8), (1.71, 1)]:
        for i, s in enumerate(drum(random.Random(at))):
            for delay, gain in [(0, 1), (.13, .16), (.28, .08)]:
                beats[int((at + delay) * RATE) + i] += s * strength * gain
    write(folder / "gate_drums.wav", beats)


def chant() -> None:
    """Wordless unison under the offering. VoxelSceneSound cuts it on the monks' page."""
    # Each voice opens from a nasal hum to a vowel, a little out of step with
    # its neighbours. Broad resonances give the harmonics their vowel colour.
    rng = random.Random("chant")
    samples = [0.0] * (RATE * 5)
    for voice, pitch in enumerate((100.0, 102.7, 103.2, 105.5, 153.1)):
        start = voice * 0.027
        for step, vowel in enumerate((420, 590, 345, 475, 550, 365, 480, 380)):
            hz = pitch * (1.0, 1.0, 0.939, 1.0, 1.0, 0.89, 0.939, 1.0)[step]
            length = rng.uniform(0.51, 0.56)
            phase = rng.uniform(0, math.tau)
            tone = []
            for harmonic in range(1, 17):
                f = harmonic * hz
                weight = (0.9 / harmonic + 0.46 * math.exp(-((f - vowel) / 117)**2)
                          + 0.19 * math.exp(-((f - 930) / 179)**2))
                tone.append((harmonic, weight))
            offset = int(start * RATE)
            for i in range(int((length + 0.085) * RATE)):
                t = i / RATE
                phase += math.tau * hz / RATE * (1 - 0.061 * math.exp(-22 * t) - 0.018 * t)
                mouth = min(1.0, t * 9, max(0.0, length - t) * 6)
                wavelet = sum(w * math.sin(h * phase) for h, w in tone)
                envelope = min(1.0, t * 20, (length + 0.085 - t) * 9)
                samples[offset + i] += envelope * (0.78 * math.sin(phase) + wavelet * mouth)
            start += length
    for delay, weight in [(0.042, 0.33), (0.091, 0.24), (0.155, 0.22)]:
        lag = round(RATE * delay)
        for i in range(lag, len(samples)):
            samples[i] += weight * samples[i - lag]
    write(OUT.parent / "scene" / "chant.wav", samples)


def main() -> None:
    chant()
    street_chimes()
    OUT.mkdir(parents=True, exist_ok=True)
    for name, recipe in RECIPES.items():
        samples = recipe(random.Random(name))
        write(OUT / f"{name}.wav", samples)
        print(f"{name}.wav  {len(samples) / RATE:.3f} s")


if __name__ == "__main__":
    main()
