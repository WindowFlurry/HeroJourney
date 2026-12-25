"""Short, non-looping equipment and spell foley. No voice or musical source."""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / 'audio/sfx/combat'
random = np.random.default_rng(317)


def noise(t, width):
    kernel = np.hanning(width)
    signal = np.convolve(random.normal(size=t.size), kernel / kernel.sum(), 'same')
    return signal / signal.std()


def metal(t, modes, decay):
    return sum(np.sin(2 * np.pi * f * t) for f in modes) * np.exp(-t / decay) / len(modes)


def after(x, seconds):
    n = int(seconds * SR)
    return np.pad(x[:-n], (n, 0))


def save(name, y):
    y[:32] *= np.linspace(0, 1, 32)
    y[-500:] *= np.linspace(1, 0, 500)
    pcm = np.rint(y * (22500 / max(abs(y)))).astype('<i2')
    with wave.open(str(OUT / (name + '.wav')), 'wb') as file:
        file.setparams((2, 2, SR, 0, 'NONE', 'not compressed'))
        file.writeframes(np.repeat(pcm, 2).tobytes())


if __name__ == '__main__':
    t = np.arange(int(SR * 0.28)) / SR
    cloth = noise(t, 25) + 0.22 * noise(t, 7)
    save('roll_cloth', cloth * np.sin(np.pi * t / 0.28)**2 * (1 + 0.45 * np.cos(t * 48))
         + after(noise(t, 145) * np.exp(-t * 54), 0.215))
    t = np.arange(int(SR * 0.18)) / SR
    latch = metal(t, [958, 1719, 3581, 4025], 0.021) + 0.28 * noise(t, 6) * np.exp(-t * 230)
    save('trap_set', latch * 0.62 + after(latch, 0.061))
    save('trap_snap', latch + after(metal(t, [418, 681, 1562, 2705], 0.036), 0.012)
         + 0.35 * noise(t, 52) * np.exp(-t * 68))
    t = np.arange(int(SR * 0.36)) / SR
    ice = 0.2 * noise(t, 9) * np.exp(-t * 16)
    for offset in [0.001, 0.024, 0.065, 0.096, 0.137]:
        ice += after(metal(t, random.uniform(1100, 5750, 6), 0.043), offset) * (1 - 4 * offset)
    save('frost_crack', ice)
    t = np.arange(int(SR * 0.52)) / SR
    save('meteor_fall', (noise(t, 80) + 0.27 * noise(t, 12)) * np.sin(np.pi * t / 0.52)**2
         + 0.14 * np.sin(2 * np.pi * (830*t - 585*t*t)) * np.sin(np.pi * t / 0.52))
    save('meteor_impact', np.sin(2 * np.pi * (53*t + 2.7*(1-np.exp(-46*t)))) * np.exp(-t*10)
         + 0.68*noise(t, 90)*np.exp(-t*8) + 0.38*noise(t, 8)*np.exp(-t*24))
