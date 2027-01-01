"""Render original mono foley offline. NumPy is not needed by Godot."""
from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
rng = np.random.default_rng(2841)
rate = 24000
t = np.arange(int(.48*rate))/rate
# bass weight, surface grit, cloth, decay
profiles = {
    "road": (1., .20, .20, .069),
    "concrete": (1., .13, .19, .06),
    "wall": (.88, .11, .26, .078),
    "soil": (.83, .035, .30, .092),
    "prop": (.78, .17, .25, .054),
    "body": (.97, .018, .30, .081),
    "drag": (0., .31, .64, .17),
}

def band(lo, hi):
    freq = np.fft.rfftfreq(len(t),1/rate)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(t))) *
                     (1-np.exp(-(freq/lo)**4))*np.exp(-(freq/hi)**2))
    return x/x.std()

def env(delay, rise, tail):
    u = np.maximum(t-delay,0)
    return (1-np.exp(-u/rise))*np.exp(-u/tail)

def render(kind):
    weight, grit, fabric, tail = profiles[kind]
    tail *= rng.uniform(.87,1.13)
    # One broad, low compression with soft tissue and cloth. No pitched
    # oscillator or series of short percussive onsets on the way down.
    mass = band(32,103)*env(0,.005,tail)
    tissue = band(84,230)*env(.002,.006,tail*.63)
    x = weight*(mass+.38*tissue)
    x += weight*.12*band(185,490)*env(.009,.008,.042)
    rustle = fabric*band(115,740)+grit*.53*band(640,2700)
    if kind == "drag":
        x += rustle*env(0,.038,.22)*(.84+.14*band(2,12))
    else:
        x += rustle*env(rng.uniform(.004,.018),.012,tail*1.19)
    x *= np.minimum(1,(.48-t)*24)
    x -= x.mean()
    return (x/max(abs(x))*23400).astype("<i2")

if __name__ == "__main__":
    for kind in profiles:
        for take in range(3):
            path = ROOT / "assets/audio" / f"contact_{kind}_{take}.wav"
            with wave.open(str(path),"wb") as w:
                w.setparams((1,2,rate,0,"NONE","NONE"))
                w.writeframes(render(kind).tobytes())
