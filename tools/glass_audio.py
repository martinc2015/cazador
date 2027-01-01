"""Offline original glass foley. Regenerate with python tools/glass_audio.py."""
from pathlib import Path
import wave
import numpy as np

RATE = 32000
rng = np.random.default_rng(63018)
OUT = Path(__file__).resolve().parents[1] / "assets/audio"
# Duration, micro-fractures, scale of fragments, scatter envelope.
EVENTS = {
    "pin": (.14, 5, .67, .024), "crack": (.29, 16, .52, .165),
    "partial": (.59, 40, .87, .41), "collapse": (1.17, 107, 1.13, .91),
    "cascade": (1.91, 226, 1.32, 1.54), "skip": (.28, 7, .76, .17),
    "slide": (.35, 22, .45, .32)
}


def render(name, duration, count, size, tail, variant=""):
    signal = np.zeros(int(duration * RATE))
    for i in range(count):
        onset = 0 if not i else tail * rng.random() ** 1.55
        start = int(onset * RATE)
        n = min(int(RATE * .3), len(signal) - start)
        t = np.arange(n) / RATE
        radius = size * rng.uniform(.57, 1.18)
        f = rng.uniform(1800, 3900) / radius
        noise = rng.normal(size=n)
        crunch = np.diff(noise, prepend=0) * np.exp(-t / rng.uniform(.0015, .005))
        wavelet = crunch * .29
        if name != "slide":
            # Short, inharmonic flexural modes. No sustained ringing.
            for mode in (1., 1.53, 2.32, 3.68):
                freq = mode * f * rng.uniform(.93, 1.07)
                if freq < RATE * .45:
                    decay = radius * rng.uniform(.009, .046) / mode
                    wavelet += np.sin(t * 2 * np.pi * freq) * np.exp(-t / decay) * .42 / mode
        amplitude = rng.uniform(.35, .94) * np.exp(-onset / tail)
        signal[start:start+n] += amplitude * wavelet
    signal *= np.minimum(1, np.arange(len(signal))[::-1] / 300)
    pcm = np.rint(24000 * signal / np.max(abs(signal))).astype("<i2")
    with wave.open(str(OUT / f"glass_{name}{variant}.wav"), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        out.writeframes(pcm.tobytes())


if __name__ == "__main__":
    for key, params in EVENTS.items():
        render(key, *params)
    for key, (length, n, scale, scatter) in EVENTS.items():
        render(key, length, n + 2, scale * .92, scatter * .87, "_b")
