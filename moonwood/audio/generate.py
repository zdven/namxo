#!/usr/bin/env python3
from math import exp, pi, sin
from pathlib import Path
from random import Random
from struct import pack
import subprocess
import tempfile
import wave

HERE = Path(__file__).resolve().parent
RATE = 24000
TAU = 2 * pi


def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def ogg(name, frames):
    with tempfile.TemporaryDirectory() as d:
        source = str(Path(d) / "audio.wav")
        with wave.open(source, "wb") as out:
            out.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            out.writeframes(b"".join(
                pack("<hh", *(int(max(-0.98, min(0.98, sample)) * 32767) for sample in pair))
                for pair in frames
            ))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", source,
                        "-c:a", "libvorbis", "-q:a", "4", str(HERE / (name + ".ogg"))], check=True)


def ambience():
    rng = Random(62179)
    period = 32.0
    chords = [(38, 50, 57, 60), (34, 46, 53, 57), (41, 53, 60, 64), (36, 48, 55, 62)]
    bells = [(2.1, 69), (6.5, 72), (11.5, 65), (14.8, 69),
             (18.0, 72), (22.6, 76), (25.2, 74), (29.15, 67)]
    drift = 0.0
    for i in range(int(period * RATE)):
        t = i / RATE
        drift = drift * 0.984 + rng.uniform(-1, 1) * 0.016
        seam = min(1, t / 0.35, (period - t) / 0.35)
        pad_l = pad_r = 0.0
        for j, chord in enumerate(chords):
            dt = (t - (j * 8 - 1.2)) % period
            if dt > 10.4:
                continue
            env = min(1, dt / 2.4, (10.4 - dt) / 2.4)
            env = env * env * (3 - 2 * env)
            for k, midi in enumerate(chord):
                f = freq(midi)
                wobble = 0.19 * sin(TAU * 0.27 * dt + k)
                p = TAU * f * dt + wobble
                level = 0.065 if k == 0 else 0.038
                pad_l += env * level * (sin(p) + 0.27 * sin(p * 2.0 + 0.29))
                pad_r += env * level * (sin(p + 0.21 * k) + 0.23 * sin(p * 2.0 + 0.33))
        for when, midi in bells:
            dt = (t - when) % period
            if dt < 3.4:
                e = min(1, dt * 37) * exp(-2.0 * dt) * min(1, (3.4 - dt) * 3.0)
                p = TAU * freq(midi) * dt
                pad_l += 0.047 * e * (sin(p) + 0.22 * sin(2.71 * p))
                pad_r += 0.040 * e * (sin(p + 0.19) + 0.20 * sin(2.71 * p))
        wind = drift * seam * (0.19 + 0.13 * sin(TAU * t / period * 3))
        yield pad_l + wind, pad_r + wind * 0.76


def footstep():
    rng = Random(619)
    n = 0.0
    for i in range(4320):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        n = n * 0.8 + 0.2 * noise
        e = min(1, t * 420) * exp(-30 * t) * min(1, (0.18 - t) * 30)
        s = e * (n * 0.95 + noise * 0.22 + sin(TAU * (82 * t - 65 * t * t)) * 0.13)
        yield s, s * 0.88


def shrine():
    tones = [(0.00, 69), (0.14, 74), (0.29, 76), (0.44, 81)]
    for i in range(RATE * 2):
        t = i / RATE
        left = right = 0.0
        for when, midi in tones:
            d = t - when
            if d >= 0:
                env = min(1, d * 55) * exp(-3.5 * d) * min(1, (2 - t) * 8)
                p = TAU * freq(midi) * d
                left += 0.19 * env * (sin(p) + 0.23 * sin(2.01 * p))
                right += 0.17 * env * (sin(p + 0.18) + 0.23 * sin(2.01 * p + 0.14))
        yield left, right


if __name__ == "__main__":
    ogg("moonwood", ambience())
    ogg("step", footstep())
    ogg("shrine", shrine())
