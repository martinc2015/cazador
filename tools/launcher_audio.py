"""Original launcher pressure and gas beds. Render offline with NumPy."""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets/audio"
RATE = 24000


def render(blast):
    rng = np.random.default_rng(823 if blast else 824)
    seconds = 5.6 if blast else 1.5
    t = np.arange(int(RATE * seconds)) / RATE

    def noise(n):
        a = np.repeat(rng.normal(size=len(t)//n+1), n)[:len(t)]
        return np.convolve(a, np.ones(n)/n, "same")

    hz, tail = (38, .43) if blast else (62, .165)
    pressure = np.sin(6.283*(hz*t-1.6*np.exp(-t*47)))
    dry = (pressure + .65*noise(67))*np.exp(-t/tail)
    dry += noise(3)*np.exp(-t/.063)*1.6
    dry += noise(17)*np.exp(-t/(.42 if blast else .18))
    if blast:
        dry += noise(130)*np.exp(-t/1.31)*.68 + noise(7)*.048*np.exp(-t/3.)

    # Only the continuous pressure/gas bed feeds the diffuse reflections.
    # No discrete debris, mechanical taps, delayed attacks or circular wrap.
    length = int(.72*RATE)
    u = np.arange(length)/RATE
    room = rng.normal(size=length)*np.exp(-u*6)*np.minimum(1,u*20)
    room = np.convolve(room, np.ones(12)/12, "same")
    room *= .19 / np.linalg.norm(room)
    n = len(t)+length
    wet = np.fft.irfft(np.fft.rfft(dry,n)*np.fft.rfft(room,n), n)[:len(t)]
    x = np.tanh(.62*(dry+wet))*np.minimum(1,t*2000)*np.minimum(1,(seconds-t)*9)
    return (x*25800).astype("<i2")


if __name__ == "__main__":
    for name in ["pressure", "exhaust"]:
        with wave.open(str(OUT / f"launcher_{name}.wav"), "wb") as w:
            w.setparams((1,2,RATE,0,"NONE","NONE"))
            w.writeframes(render(name=="pressure").tobytes())
