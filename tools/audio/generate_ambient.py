"""Generate seamless looping 16 s ambient layers for the three-level atmosphere pass.

Outputs mono 16-bit 44.1 kHz WAV files into audio/ambient/, RMS-aligned (~-29 dBFS):
- ambient_waves.wav           Red Ash Coast: surf swells + hiss + low rumble
- ambient_coast_highland.wav  Red Ash Coast: plateau wind + ember rumble / sparse crackles
- ambient_abbey_wind.wav      Oathbreak Abbey: outdoor night wind with low moan
- ambient_abbey_hall.wav      Oathbreak Abbey: indoor low organ-like hall drone

Periodic FFT-shaped noise and integer-cycle LFOs / quantized partials keep the loop point
seamless. Run: python tools/audio/generate_ambient.py
"""

from __future__ import annotations

import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "audio", "ambient")

SR = 44100
DURATION = 16.0
N = int(SR * DURATION)
PEAK = 0.55
TARGET_DB = -29.0


def shaped_noise(rng: np.random.Generator, n: int, sr: int, bands: list[tuple[float, float, float]]) -> np.ndarray:
    """Periodic noise: random phases shaped by (lo_hz, hi_hz, gain) bands."""
    freqs = np.fft.rfftfreq(n, 1.0 / sr)
    spec = np.zeros(freqs.shape, dtype=np.complex128)
    phases = rng.uniform(0.0, 2.0 * np.pi, freqs.shape)
    for lo, hi, gain in bands:
        mask = (freqs >= lo) & (freqs < hi)
        tilt = 1.0 / (1.0 + (freqs[mask] - lo) / max(hi - lo, 1.0) * 1.6)
        spec[mask] += gain * tilt * np.exp(1j * phases[mask])
    signal = np.fft.irfft(spec, n=n)
    signal /= max(np.max(np.abs(signal)), 1e-9)
    return signal.astype(np.float64)


def normalize(signal: np.ndarray, target_db: float = TARGET_DB) -> np.ndarray:
    rms = np.sqrt(np.mean(signal * signal))
    target_rms = 10.0 ** (target_db / 20.0)
    signal = signal * (target_rms / max(rms, 1e-9))
    peak = np.max(np.abs(signal))
    if peak > PEAK:
        signal *= PEAK / peak
    # Smooth the loop seam with a short zero-crossing envelope.
    fade = 220
    signal[:fade] *= np.linspace(0.0, 1.0, fade)
    signal[-fade:] *= np.linspace(1.0, 0.0, fade)
    return signal


def build_waves() -> np.ndarray:
    """Coast surf: three swells per loop with surf body, crest hiss and rumble."""
    rng = np.random.default_rng(20261221)
    t = np.arange(N) / SR
    swell = (0.5 + 0.5 * np.cos(2.0 * np.pi * 3.0 * t / DURATION)) ** 2.2
    swell_wide = (0.5 + 0.5 * np.cos(2.0 * np.pi * 3.0 * t / DURATION - 0.55)) ** 1.4
    low_surf = shaped_noise(rng, N, SR, [(70.0, 420.0, 1.0), (420.0, 1600.0, 0.55)])
    mid_surf = shaped_noise(rng, N, SR, [(300.0, 2600.0, 1.0)])
    hiss = shaped_noise(rng, N, SR, [(2200.0, 7500.0, 1.0)])
    rumble = shaped_noise(rng, N, SR, [(38.0, 110.0, 1.0)])
    air = shaped_noise(rng, N, SR, [(160.0, 900.0, 1.0)])
    signal = (
        low_surf * (0.42 + 0.58 * swell_wide) * 0.62
        + mid_surf * (0.20 + 0.80 * swell) * 0.34
        + hiss * (swell ** 3.0) * 0.075
        + rumble * 0.30
        + air * 0.22
    )
    return normalize(signal)


def build_abbey_wind() -> np.ndarray:
    """Outdoor abbey night wind: broad gusts with a soft hollow moan."""
    rng = np.random.default_rng(20261222)
    t = np.arange(N) / SR
    gust_a = (0.5 + 0.5 * np.cos(2.0 * np.pi * 2.0 * t / DURATION - 0.7)) ** 1.5
    gust_b = (0.5 + 0.5 * np.cos(2.0 * np.pi * 3.0 * t / DURATION + 0.9)) ** 1.8
    wind_low = shaped_noise(rng, N, SR, [(95.0, 360.0, 1.0), (360.0, 1050.0, 0.45)])
    wind_mid = shaped_noise(rng, N, SR, [(260.0, 1700.0, 1.0)])
    hiss = shaped_noise(rng, N, SR, [(1500.0, 4600.0, 1.0)])
    moan_noise = shaped_noise(rng, N, SR, [(62.0, 142.0, 1.0)])
    # Faint pitched moan that stays periodic (integer cycles per 16 s).
    moan_tone = np.sin(2.0 * np.pi * 82.5 * t) * 0.5 + np.sin(2.0 * np.pi * 123.75 * t + 0.6) * 0.22
    moan_tone *= 0.5 + 0.5 * np.cos(2.0 * np.pi * 1.0 * t / DURATION + 0.4)
    moan_env = 0.5 + 0.5 * np.cos(2.0 * np.pi * 2.0 * t / DURATION - 1.1)
    signal = (
        wind_low * (0.34 + 0.66 * gust_a) * 0.68
        + wind_mid * (0.18 + 0.82 * gust_b) * 0.30
        + hiss * (gust_b ** 2.0) * 0.035
        + moan_noise * (0.35 + 0.65 * moan_env) * 0.42
        + moan_tone * 0.075
    )
    return normalize(signal, -29.5)


def build_abbey_hall() -> np.ndarray:
    """Indoor abbey hall drone: low organ-like D minor cluster with slow breathing."""
    rng = np.random.default_rng(20261223)
    t = np.arange(N) / SR
    # Every partial is an integer number of cycles per 16 s loop (multiples of 1/16 Hz),
    # so the waveform closes seamlessly. Slight detune pairs give slow beating.
    partials = [
        (73.4375, 0.50, 0.0625, 0.0),    # D2
        (73.3125, 0.36, 0.1250, 1.1),    # D2 detuned pair
        (110.0000, 0.32, 0.1250, 0.5),   # A2
        (110.1250, 0.24, 0.0625, 1.8),
        (146.8125, 0.20, 0.1875, 0.9),   # D3
        (174.6250, 0.16, 0.1250, 2.1),   # F3 (minor colour)
        (220.0625, 0.09, 0.1875, 0.3),   # A3
        (293.7500, 0.045, 0.2500, 1.4),  # D4
    ]
    signal = np.zeros(N, dtype=np.float64)
    for freq, amp, lfo_cycles, phase in partials:
        cycle_beats = 2.0 * np.pi * freq * t
        lfo = 0.80 + 0.20 * np.cos(2.0 * np.pi * lfo_cycles * t / DURATION + phase)
        # Soft second harmonic for an organ-ish reed colour.
        signal += amp * lfo * (np.sin(cycle_beats + phase) + 0.18 * np.sin(2.0 * cycle_beats + phase * 1.3))
    air = shaped_noise(rng, N, SR, [(120.0, 780.0, 1.0)])
    air_lfo = 0.55 + 0.45 * np.cos(2.0 * np.pi * 2.0 * t / DURATION + 0.3)
    signal = signal / max(np.max(np.abs(signal)), 1e-9) * 0.72 + air * air_lfo * 0.16
    return normalize(signal, -29.0)


def build_coast_highland() -> np.ndarray:
    """Coast plateau: gusting wind over low ember rumble with sparse crackles."""
    rng = np.random.default_rng(20261224)
    t = np.arange(N) / SR
    gust = (0.5 + 0.5 * np.cos(2.0 * np.pi * 2.0 * t / DURATION - 0.3)) ** 1.6
    wind = shaped_noise(rng, N, SR, [(130.0, 520.0, 1.0), (520.0, 1800.0, 0.48)])
    hiss = shaped_noise(rng, N, SR, [(1400.0, 4000.0, 1.0)])
    rumble = shaped_noise(rng, N, SR, [(40.0, 112.0, 1.0)])
    rumble_lfo = 0.62 + 0.38 * np.cos(2.0 * np.pi * 1.0 * t / DURATION + 0.8)
    signal = (
        wind * (0.30 + 0.70 * gust) * 0.66
        + hiss * (gust ** 2.2) * 0.035
        + rumble * rumble_lfo * 0.46
    )
    # Sparse ember crackles: short high-passed noise pops, placed away from the seam.
    crackle_count = 18
    for i in range(crackle_count):
        center = 0.6 + (DURATION - 1.2) * ((i * 0.61803398875 + 0.17) % 1.0)
        dur = rng.uniform(0.018, 0.055)
        length = int(dur * SR)
        start = int(center * SR)
        if start + length >= N:
            continue
        burst = rng.normal(0.0, 1.0, length)
        # simple high-pass difference and exponential decay
        burst = np.diff(burst, prepend=burst[0])
        burst *= np.exp(-np.linspace(0.0, 5.0, length))
        burst *= rng.uniform(0.06, 0.16)
        signal[start:start + length] += burst
    return normalize(signal, -29.5)


def write_wav(path: str, signal: np.ndarray) -> None:
    pcm = np.clip(signal * 32767.0, -32768.0, 32767.0).astype("<i2")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    rms_db = 20.0 * np.log10(max(np.sqrt(np.mean(signal * signal)), 1e-9))
    print(f"AMBIENT_OK {os.path.basename(path)} dur={DURATION:.0f}s rms={rms_db:.1f}dB peak={np.max(np.abs(signal)):.3f}")


def main() -> None:
    outputs = {
        "ambient_waves.wav": build_waves(),
        "ambient_coast_highland.wav": build_coast_highland(),
        "ambient_abbey_wind.wav": build_abbey_wind(),
        "ambient_abbey_hall.wav": build_abbey_hall(),
    }
    for name, signal in outputs.items():
        write_wav(os.path.join(OUT_DIR, name), signal)


if __name__ == "__main__":
    main()
