#!/usr/bin/env python3
"""Rework of the 普通.mp3 reference into a HeroJourney-style BGM segment.

Source analysis: ~15.6 s, 117.45 BPM, B minor, Bm-C#m-Em-F#m-G, bright
(centroid ~1.65 kHz).  This version keeps B minor but slows to 84 BPM,
uses the game's chamber palette (lute/harp, low strings, frame drum, soft
flute), and leaves the 500-2k band to the melody.

Run from the project root:
    python tools/audio/rework_normal.py
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
import soundfile as sf
import librosa

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import audition_music as am  # noqa: E402

OUT_DIR = os.path.join("audio", "music", "auditions")
SR = am.SR
BPM = 84.0
BEAT = 60.0 / BPM
BAR = 4.0 * BEAT
BARS = 24
TAIL = 2.4

# B minor / natural minor.  Chord = (pad/arpeggio tones, bass midi).
CHORDS = {
    "Bm": ([47, 50, 54, 59], 35),    # B2 D3 F#3 B3 / B1
    "G":  ([43, 47, 50, 55], 31),    # G2 B2 D3 G3 / G1
    "D":  ([50, 54, 57, 62], 38),    # D3 F#3 A3 D4 / D2
    "A":  ([45, 49, 52, 57], 33),    # A2 C#3 E3 A3 / A1
    "Em": ([40, 43, 47, 52], 40),    # E2 G2 B2 E3 / E2
    "F#m": ([42, 45, 49, 54], 42),   # F#2 A2 C#3 F#3 / F#2
    "F#": ([42, 46, 49, 54], 42),    # F#2 A#2 C#3 F#3 / F#2
}

PROGRESSION = [
    "Bm", "Bm", "G", "F#m",
    "Bm", "Bm", "G", "G", "D", "D", "A", "F#m",
    "G", "G", "D", "D", "Em", "Em", "F#m", "Bm",
    "Bm", "G", "Em", "F#",
]

# (bar 0-based, beat offset, midi, duration in beats)
MELODY = [
    # pickup into A
    (3, 3.0, 54, 1.0),
    # A
    (4, 0.0, 59, 1.0), (4, 1.0, 62, 0.5), (4, 1.5, 64, 0.5), (4, 2.0, 66, 2.0),
    (5, 0.0, 66, 0.5), (5, 0.5, 64, 0.5), (5, 1.0, 62, 1.0), (5, 2.0, 59, 2.0),
    (6, 0.0, 55, 1.0), (6, 1.0, 59, 0.5), (6, 1.5, 62, 0.5), (6, 2.0, 64, 2.0),
    (7, 0.0, 62, 1.0), (7, 1.0, 59, 1.0), (7, 2.0, 57, 2.0),
    (8, 0.0, 62, 1.0), (8, 1.0, 66, 0.5), (8, 1.5, 64, 0.5), (8, 2.0, 62, 2.0),
    (9, 0.0, 61, 1.0), (9, 1.0, 59, 1.0), (9, 2.0, 57, 2.0),
    (10, 0.0, 64, 1.0), (10, 1.0, 62, 0.5), (10, 1.5, 61, 0.5), (10, 2.0, 59, 2.0),
    (11, 0.0, 57, 1.0), (11, 1.0, 54, 3.0),
    # B
    (12, 0.0, 55, 1.0), (12, 1.0, 59, 1.0), (12, 2.0, 62, 2.0),
    (13, 0.0, 64, 1.0), (13, 1.0, 62, 0.5), (13, 1.5, 59, 0.5), (13, 2.0, 62, 2.0),
    (14, 0.0, 66, 1.0), (14, 1.0, 64, 0.5), (14, 1.5, 62, 0.5), (14, 2.0, 57, 2.0),
    (15, 0.0, 59, 2.0), (15, 2.0, 62, 2.0),
    (16, 0.0, 64, 1.0), (16, 1.0, 67, 0.5), (16, 1.5, 66, 0.5), (16, 2.0, 64, 2.0),
    (17, 0.0, 62, 1.0), (17, 1.0, 59, 1.0), (17, 2.0, 55, 2.0),
    (18, 0.0, 57, 1.0), (18, 1.0, 61, 0.5), (18, 1.5, 64, 0.5), (18, 2.0, 66, 2.0),
    (19, 0.0, 59, 4.0),
    # transition / turnaround
    (20, 0.0, 66, 0.5), (20, 0.5, 64, 0.5), (20, 1.0, 62, 1.0), (20, 2.0, 59, 2.0),
    (21, 0.0, 62, 1.0), (21, 1.0, 59, 3.0),
    (22, 0.0, 64, 1.0), (22, 1.0, 62, 1.0), (22, 2.0, 61, 2.0),
    (23, 0.0, 54, 2.0),
]

# Intro high harp/pluck cells (bar, beat, midi)
INTRO_PLUCKS = [
    (0, 0.0, 47), (0, 1.5, 54), (0, 2.5, 59),
    (1, 0.0, 47), (1, 2.0, 50),
    (2, 0.0, 43), (2, 1.5, 47), (2, 2.5, 50),
    (3, 0.0, 42), (3, 1.5, 47),
]

DRUM_BARS = {
    # bar -> list of (beat, amp, pitch)
    0: [(0.0, 0.20, 86)],
    2: [(0.0, 0.20, 86), (2.0, 0.10, 110)],
    4: [(0.0, 0.24, 84), (2.0, 0.14, 100)],
    5: [(0.0, 0.20, 86), (2.0, 0.12, 104)],
    6: [(0.0, 0.22, 84), (2.0, 0.14, 100)],
    7: [(0.0, 0.22, 84), (2.0, 0.14, 100), (3.5, 0.07, 138)],
    12: [(0.0, 0.25, 82), (2.0, 0.15, 98), (3.5, 0.08, 136)],
    16: [(0.0, 0.24, 84), (2.0, 0.14, 100)],
    18: [(0.0, 0.24, 84), (2.0, 0.14, 100), (3.5, 0.08, 136)],
    20: [(0.0, 0.22, 84), (2.0, 0.14, 100)],
    23: [(0.0, 0.20, 84), (2.0, 0.16, 96), (3.0, 0.12, 110), (3.5, 0.16, 128)],
}
# keep a soft pulse through the A/B sections on beats 1 and 3
for _b in range(4, 24):
    if _b not in DRUM_BARS:
        DRUM_BARS[_b] = [(0.0, 0.20, 86), (2.0, 0.13, 100)]

BELLS = [(4, 2.0, 78), (11, 2.0, 73), (19, 0.0, 71), (23, 0.0, 66)]


def chord(name: str):
    return CHORDS[name]


def build() -> tuple[np.ndarray, dict]:
    total = BAR * BARS + TAIL
    mix = np.zeros((int(total * SR), 2), dtype=np.float64)
    rng = np.random.default_rng(20261212)

    # --- low strings / drone + plucked bass --------------------------------
    for i, name in enumerate(PROGRESSION):
        tones, bass = chord(name)
        at = i * BAR
        drone_low = am.pad_note(am.midi_hz(bass), BAR + 0.5, amp=0.16, detune_cents=2)
        am.place(mix, am.lowpass(drone_low, 150), at, gain=1.0, pan=0.0)
        drone = am.pad_note(am.midi_hz(bass + 12), BAR + 0.5, amp=0.22, detune_cents=5)
        am.place(mix, am.lowpass(drone, 420), at, gain=1.0, pan=0.0)
        for b, m in ((0.0, bass), (2.0, bass + 7)):
            p = am.additive_pluck(am.midi_hz(m), BEAT * 1.5, amp=0.34, brightness=0.28)
            am.place(mix, am.lowpass(p, 320), at + b * BEAT, gain=0.85, pan=0.0)
        # soft pad/choir, low register, one chord per bar
        for j, m in enumerate(tones):
            pad = am.pad_note(am.midi_hz(m), BAR + 0.3, amp=0.035, detune_cents=4)
            am.place(mix, am.lowpass(pad, 1300), at, gain=1.0,
                     pan=(-0.22 + j * 0.14))
        if 12 <= i <= 19:  # B section: a quiet upper pad for lift
            for j, m in enumerate(tones[1:]):
                pad = am.pad_note(am.midi_hz(m + 12), BAR + 0.2, amp=0.025, detune_cents=3)
                am.place(mix, am.lowpass(pad, 1800), at, gain=1.0,
                         pan=(0.18 - j * 0.12))

    # --- lute/harp arpeggio, kept below the melody -------------------------
    for i, name in enumerate(PROGRESSION):
        tones, _ = chord(name)
        at = i * BAR
        pattern = [tones[0], tones[2], tones[1], tones[2]]
        for k, m in enumerate(pattern):
            p = am.additive_pluck(am.midi_hz(m), BEAT * 0.9, amp=0.085, brightness=0.42)
            am.place(mix, am.lowpass(p, 2500), at + k * BEAT, gain=0.8,
                     pan=(-0.16 if k % 2 else 0.16))
        p_hi = am.additive_pluck(am.midi_hz(tones[2] + 24), BEAT * 0.7, amp=0.055, brightness=0.80)
        am.place(mix, am.lowpass(p_hi, 6000), at + 3.0 * BEAT, gain=0.8,
                 pan=(0.22 if i % 2 else -0.22))

    # --- intro harp figures ------------------------------------------------
    for bar_i, b, m in INTRO_PLUCKS:
        p = am.additive_pluck(am.midi_hz(m), BEAT * 1.1, amp=0.20, brightness=0.5)
        am.place(mix, am.lowpass(p, 3000), bar_i * BAR + b * BEAT, gain=0.8, pan=0.1)
        # faint octave shimmer, not a competing lead
        p2 = am.additive_pluck(am.midi_hz(m + 12), BEAT * 0.8, amp=0.06, brightness=0.55)
        am.place(mix, am.lowpass(p2, 4200), bar_i * BAR + b * BEAT, gain=0.6, pan=-0.2)

    # --- melody: flute + soft lute doubling --------------------------------
    for bar_i, b, m, dur in MELODY:
        at = bar_i * BAR + b * BEAT
        length = max(0.15, dur * BEAT * 0.96)
        f = am.flute(am.midi_hz(m + 12), length + 0.08, amp=0.50)
        am.place(mix, f, at, gain=1.0, pan=0.04)
        p = am.additive_pluck(am.midi_hz(m + 12), min(length, 1.1), amp=0.14, brightness=0.80)
        am.place(mix, am.lowpass(p, 5200), at, gain=0.7, pan=-0.05)
        p_hi = am.additive_pluck(am.midi_hz(m + 24), min(length, 0.9), amp=0.045, brightness=0.70)
        am.place(mix, am.lowpass(p_hi, 6000), at, gain=0.65, pan=0.24)

    # --- frame drum --------------------------------------------------------
    for bar_i, hits in DRUM_BARS.items():
        for b, amp, pitch in hits:
            d = am.frame_drum(amp=amp, pitch=pitch)
            am.place(mix, d, bar_i * BAR + b * BEAT, gain=0.9, pan=0.02)

    # --- occasional low bell (oath / relic color) --------------------------
    for bar_i, b, m in BELLS:
        x = am.bell(am.midi_hz(m), 1.6, amp=0.12)
        am.place(mix, am.lowpass(x, 2400), bar_i * BAR + b * BEAT, gain=0.7, pan=0.12)

    # --- air bed -----------------------------------------------------------
    wind = am.lowpass(rng.normal(0, 0.05, mix.shape[0]), 380)
    mix[:, 0] += wind * 0.55
    mix[:, 1] += wind * 0.55

    # --- space -------------------------------------------------------------
    ir = am.room_ir(1.15, 2.4, seed=9)
    for c in range(2):
        mix[:, c] = am.reverb(mix[:, c], ir, wet=0.17)
    # Keep the high end open but not bright; the melody owns 500-2k.
    for c in range(2):
        mix[:, c] = am.lowpass(mix[:, c], 7500)
        mix[:, c] = am.highpass(mix[:, c], 28)
        air = am.highpass(mix[:, c], 900)
        mix[:, c] += air * 0.07

    mix = am.normalize(mix, -1.4)
    meta = {
        "source": "普通.mp3",
        "source_analysis": {
            "duration_s": 15.576,
            "bpm": 117.45,
            "key": "B minor",
            "progression": ["Bm", "C#m", "Em", "F#m", "G"],
        },
        "rework": {
            "bpm": BPM,
            "bars": BARS,
            "key": "B minor / natural minor",
            "progression": PROGRESSION,
            "duration_s": round(len(mix) / SR, 3),
            "palette": ["low strings drone", "lute/harp", "soft flute", "frame drum", "low pad", "bell"],
        },
    }
    return mix, meta


def measure(buf: np.ndarray, path: str) -> dict:
    mono = buf.mean(axis=1)
    S = np.abs(librosa.stft(mono, n_fft=2048)) ** 2
    freqs = librosa.fft_frequencies(sr=SR, n_fft=2048)
    total = S.sum() + 1e-12
    bands = [(20, 80), (80, 250), (250, 800), (800, 2500), (2500, 6000), (6000, 12000)]
    pct = {}
    for a, b in bands:
        mask = (freqs >= a) & (freqs < b)
        pct[f"{a}-{b}"] = round(float(S[mask].sum() / total * 100.0), 2)
    rms = float(np.sqrt(np.mean(buf ** 2)))
    peak = float(np.max(np.abs(buf)))
    centroid = float(librosa.feature.spectral_centroid(y=mono, sr=SR)[0].mean())
    rolloff = float(librosa.feature.spectral_rolloff(y=mono, sr=SR, roll_percent=0.85)[0].mean())
    info = {
        "path": path,
        "duration_s": round(len(buf) / SR, 3),
        "peak_dbfs": round(20 * np.log10(max(peak, 1e-9)), 2),
        "rms_dbfs": round(20 * np.log10(max(rms, 1e-9)), 2),
        "centroid_hz": round(centroid, 1),
        "rolloff85_hz": round(rolloff, 1),
        "band_pct": pct,
    }
    return info


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    mix, meta = build()
    wav = os.path.join(OUT_DIR, "normal_rework_v1.wav")
    ogg = os.path.join(OUT_DIR, "normal_rework_v1.ogg")
    sf.write(wav, mix.astype(np.float32), SR, subtype="PCM_16")
    am.write_ogg(ogg, mix)
    info = measure(mix, wav)
    meta["measure"] = info
    with open(os.path.join(OUT_DIR, "normal_rework_v1.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
    print(json.dumps(info, ensure_ascii=False, indent=2))
    print("wrote", wav, ogg)


if __name__ == "__main__":
    main()
