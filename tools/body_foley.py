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
    # Damped pressure transient with a falling centre frequency.
    f = rng.uniform(41,56)
    low = np.sin(2*np.pi*(f*t-.73*np.exp(-t*53)))
    x = weight*(low*.92+band(38,144)*.57)*env(0,.002,tail)
    x += weight*.38*band(120,390)*env(.002,.002,.026)
    for _ in range(6):
        x += weight*.095*band(260,970)*env(rng.uniform(.003,.056),.001,.011)
    # Several folds compress in succession. A slide has no impact onset.
    for i in range(4):
        offset = rng.uniform(.0,.021)+i*(.076 if not weight else .034)
        x += (fabric*band(180,1150)+grit*band(900,4800))*env(offset,.013,tail*.65)
    x *= np.minimum(1,(.48-t)*24)
    x -= x.mean()
    return (x/max(abs(x))*23400).astype("<i2")

if __name__ == "__main__":
    for kind in profiles:
        for take in range(3):
            path = ROOT / "assets/audio" / f"fall_{kind}_{take}.wav"
            with wave.open(str(path),"wb") as w:
                w.setparams((1,2,rate,0,"NONE","NONE"))
                w.writeframes(render(kind).tobytes())
