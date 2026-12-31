"""Create original short arcade effects (mono PCM; no external recording)."""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 24000
OUT = Path(__file__).resolve().parents[1] / "assets/audio"
rng = np.random.default_rng(1068)

def noise(t, low, high):
    n = sosfilt(butter(2, [low, high], fs=RATE, btype='bandpass', output='sos'),
                rng.standard_normal(len(t)))
    return n / max(np.max(np.abs(n)), 1e-6)

def finish(name, x, t, peak):
    # Short edge fades avoid clicks from truncating the waveform.
    x *= np.minimum(1, t / .0006) * np.minimum(1, np.maximum(0, (t[-1]-t) / .012))
    x = x / max(np.max(np.abs(x)), 1e-6) * peak
    with wave.open(str(OUT / name), "wb") as f:
        f.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        f.writeframes(np.round(x * 32767).astype('<i2').tobytes())

# A compact, percussive arcade report whose tail overlaps a stream of
# repeated effects without sustaining a tone.
t = np.arange(int(RATE*.175)) / RATE
phase = 2 * np.pi * (105*t + 29*(1-np.exp(-30*t))/30)
x = (.82 * noise(t, 750, 8000) * np.exp(-t*98)
     + .71 * noise(t, 105, 1200) * np.exp(-t*43)
     + .28 * np.sin(phase) * np.exp(-t*55)
     + .10 * noise(t, 280, 2600) * np.exp(-t*23))
finish("pulso.wav", x, t, .94)

# Softer, lower, shorter non-graphic impact; a muted thud rather than
# another sharp report, so the two remain audibly distinct.
t = np.arange(int(RATE*.135)) / RATE
phase = 2*np.pi*(88*t + 74*(1-np.exp(-36*t))/36)
x = (.54*np.sin(phase)*np.exp(-t*43)
     + .39*noise(t, 125, 600)*np.exp(-t*32)
     + .22*noise(t, 420, 1800)*np.exp(-t*74))
finish("impacto.wav", x, t, .88)

t = np.arange(int(RATE*.32)) / RATE
phase = 2*np.pi*(55*t + 35*(1-np.exp(-16*t))/16)
x = (.55*np.sin(phase)*np.exp(-t*17)
     + .48*noise(t, 130, 2200)*np.exp(-t*22)
     + .17*noise(t, 650, 5200)*np.exp(-t*55))
finish("onda.wav", x, t, .87)
