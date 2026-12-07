#!/usr/bin/env python3
"""Original tracks in the style of the user's normal / mini-boss references.

The references are B minor (normal1, mini-boss) and E minor (normal2), with
modal/epic harmony and a simple lead.  These are NEW motifs in that language,
not transcriptions: no sampling, no copied melody, no noise beds.

Run:
    python -I tools/audio/reference_style_tracks.py

Outputs:
    audio/music/auditions/normal_ref_style.ogg
    audio/music/auditions/miniboss_ref_style.ogg
"""

from __future__ import annotations

import math
import os
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audition_music as am  # noqa: E402

OUT = os.path.join("audio", "music", "auditions")
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def note_name(m: int) -> str:
    return f"{NAMES[m % 12]}{m // 12 - 1}"


def bowed(freq: float, dur: float, amp: float = 1.0, cutoff: float = 700.0,
          vibrato: float = 0.0) -> np.ndarray:
    t = am.t_axis(dur)
    n = len(t)
    # slightly detuned saw pair, low-passed -> cello/viola-ish
    if vibrato > 0.0:
        f = freq * (1.0 + vibrato * np.sin(2 * math.pi * 4.8 * t))
        phase = 2.0 * math.pi * np.cumsum(f) / am.SR
        x = 0.55 * (2.0 * ((phase / (2 * math.pi)) % 1.0) - 1.0)
        phase2 = phase * 1.004
        x += 0.35 * (2.0 * ((phase2 / (2 * math.pi)) % 1.0) - 1.0)
    else:
        x = 0.55 * (2.0 * ((freq * t) % 1.0) - 1.0)
        x += 0.35 * (2.0 * ((freq * 1.004 * t) % 1.0) - 1.0)
    x = am.lowpass(x, cutoff)
    e = am.env_adsr(n, min(0.16, dur * 0.3), 0.18, 0.72, min(0.28, dur * 0.3))
    return x * e * amp


def brass(freq: float, dur: float, amp: float = 1.0, cutoff: float = 1100.0) -> np.ndarray:
    t = am.t_axis(dur)
    n = len(t)
    x = 0.7 * (2.0 * ((freq * t) % 1.0) - 1.0)
    x += 0.3 * np.sin(2 * math.pi * 2.0 * freq * t)
    x = am.lowpass(x, cutoff)
    e = am.env_adsr(n, min(0.05, dur * 0.2), 0.08, 0.72, min(0.16, dur * 0.25))
    return x * e * amp


def reed(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    """Dark, nasal reed (duduk/oboe-ish) for tense leads; no breath noise."""
    t = am.t_axis(dur)
    n = len(t)
    x = 0.60 * (2.0 * ((freq * t) % 1.0) - 1.0)
    x += 0.40 * np.sign(np.sin(2 * math.pi * freq * t))
    x = am.lowpass(am.highpass(x, 350), 2200)
    x *= 1.0 + 0.05 * np.sin(2 * math.pi * 5.3 * t)
    e = am.env_adsr(n, min(0.05, dur * 0.2), 0.08, 0.78, min(0.14, dur * 0.25))
    return x * e * amp


def chant(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    """Low male-choir / plainchant lead: dark formants, slow attack."""
    t = am.t_axis(dur)
    n = len(t)
    x = 0.60 * (2.0 * ((freq * t) % 1.0) - 1.0)
    x += 0.40 * (2.0 * ((freq * 1.005 * t) % 1.0) - 1.0)
    body = am.lowpass(am.highpass(x, 280), 1600)
    formant = am.lowpass(am.highpass(x, 650), 1150)
    x = body + 0.45 * formant
    x *= 1.0 + 0.012 * np.sin(2 * math.pi * 4.2 * t)
    e = am.env_adsr(n, min(0.18, dur * 0.35), 0.20, 0.78, min(0.30, dur * 0.35))
    return x * e * amp


# Chord tones for a 2-bar block.  B minor language: i - VI - III - V.
CHORDS = {
    "Bm": [47, 50, 54, 59],   # B2 D3 F#3 B3
    "G":  [43, 47, 50, 55],   # G2 B2 D3 G3
    "D":  [50, 54, 57, 62],   # D3 F#3 A3 D4
    "F#m": [42, 45, 49, 54],  # F#2 A2 C#3 F#3
    "F#": [42, 46, 49, 54],   # F#2 A#2 C#3 F#3 (harmonic-minor V)
    "F#7": [42, 46, 49, 52],  # F#2 A#2 C#3 E3 (dominant 7)
    "Em": [40, 43, 47, 52],   # E2 G2 B2 E3
    "A":  [45, 49, 52, 57],   # A2 C#3 E3 A3
    "C":  [48, 52, 55, 60],   # C3 E3 G3 C4 (Neapolitan bII in B minor)
}

# Original motifs, B minor.  (bar, beat, midi, beats); midi 0 = rest.
NORMAL_MELODY = [
    (1, 0, 66, 1), (1, 1, 71, 1), (1, 2, 69, 1), (1, 3, 66, 1),
    (2, 0, 64, 2), (2, 2, 62, 2),
    (3, 0, 62, 1), (3, 1, 64, 1), (3, 2, 66, 1), (3, 3, 69, 1),
    (4, 0, 71, 2), (4, 2, 66, 2),
    (5, 0, 67, 1), (5, 1, 66, 1), (5, 2, 64, 1), (5, 3, 62, 1),
    (6, 0, 64, 2), (6, 2, 66, 2),
    (7, 0, 66, 4),
    (8, 0, 0, 4),
    (9, 0, 74, 1), (9, 1, 73, 1), (9, 2, 71, 1), (9, 3, 69, 1),
    (10, 0, 71, 2), (10, 2, 66, 2),
    (11, 0, 69, 1), (11, 1, 71, 1), (11, 2, 73, 1), (11, 3, 74, 1),
    (12, 0, 76, 2), (12, 2, 73, 2),
    (13, 0, 74, 1), (13, 1, 73, 1), (13, 2, 71, 1), (13, 3, 69, 1),
    (14, 0, 71, 2), (14, 2, 66, 2),
    (15, 0, 69, 1), (15, 1, 66, 1), (15, 2, 64, 1), (15, 3, 62, 1),
    (16, 0, 66, 4),
]

MINIBOSS_MELODY = [
    (1, 0, 74, 1), (1, 1, 78, 1), (1, 2, 76, 1), (1, 3, 74, 1),
    (2, 0, 71, 1), (2, 1, 73, 1), (2, 2, 74, 1), (2, 3, 78, 1),
    (3, 0, 76, 2), (3, 2, 74, 2),
    (4, 0, 73, 4),
    (5, 0, 74, 1), (5, 1, 78, 1), (5, 2, 81, 1), (5, 3, 78, 1),
    (6, 0, 76, 1), (6, 1, 74, 1), (6, 2, 73, 1), (6, 3, 71, 1),
    (7, 0, 73, 2), (7, 2, 74, 2),
    (8, 0, 78, 4),
    (9, 0, 81, 1), (9, 1, 78, 1), (9, 2, 76, 1), (9, 3, 74, 1),
    (10, 0, 73, 1), (10, 1, 74, 1), (10, 2, 76, 1), (10, 3, 78, 1),
    (11, 0, 81, 2), (11, 2, 78, 2),
    (12, 0, 76, 2), (12, 2, 74, 2),
    (13, 0, 73, 1), (13, 1, 71, 1), (13, 2, 69, 1), (13, 3, 71, 1),
    (14, 0, 73, 2), (14, 2, 74, 2),
    (15, 0, 78, 1), (15, 1, 76, 1), (15, 2, 74, 1), (15, 3, 73, 1),
    (16, 0, 74, 4),
]

# 2 bars per chord, 8 blocks = 16 bars.
NORMAL_CHORDS = ["Bm", "G", "D", "F#m", "Bm", "G", "Em", "F#m"]
MINIBOSS_CHORDS = ["Bm", "G", "D", "F#", "Bm", "G", "Em", "F#"]

# Tighter, tenser mini-boss rewrite: 128 BPM, continuous 16ths, F#7 dominant.
MINIBOSS_CHORDS_V2 = ["Bm", "F#", "G", "D", "Bm", "F#", "Em", "F#7"]
MINIBOSS_MELODY_V2 = [
    (1, 0, 78, 0.5), (1, 0.5, 76, 0.5), (1, 1, 74, 0.5), (1, 1.5, 73, 0.5),
    (1, 2, 71, 1), (1, 3, 70, 0.5), (1, 3.5, 71, 0.5),
    (2, 0, 73, 1), (2, 1, 74, 1), (2, 2, 78, 2),
    (3, 0, 78, 0.5), (3, 0.5, 79, 0.5), (3, 1, 78, 0.5), (3, 1.5, 76, 0.5),
    (3, 2, 74, 1), (3, 3, 73, 1),
    (4, 0, 71, 2), (4, 2, 73, 1), (4, 3, 74, 1),
    (5, 0, 74, 0.5), (5, 0.5, 76, 0.5), (5, 1, 78, 0.5), (5, 1.5, 79, 0.5),
    (5, 2, 81, 1), (5, 3, 79, 1),
    (6, 0, 78, 2), (6, 2, 76, 1), (6, 3, 74, 1),
    (7, 0, 76, 0.5), (7, 0.5, 78, 0.5), (7, 1, 79, 0.5), (7, 1.5, 81, 0.5),
    (7, 2, 83, 2),
    (8, 0, 81, 1), (8, 1, 79, 1), (8, 2, 78, 2),
    (9, 0, 83, 0.5), (9, 0.5, 81, 0.5), (9, 1, 78, 0.5), (9, 1.5, 76, 0.5),
    (9, 2, 74, 1), (9, 3, 73, 1),
    (10, 0, 71, 2), (10, 2, 73, 1), (10, 3, 74, 1),
    (11, 0, 78, 0.5), (11, 0.5, 76, 0.5), (11, 1, 74, 0.5), (11, 1.5, 73, 0.5),
    (11, 2, 71, 1), (11, 3, 70, 1),
    (12, 0, 71, 2), (12, 2, 73, 1), (12, 3, 74, 1),
    (13, 0, 76, 0.5), (13, 0.5, 74, 0.5), (13, 1, 73, 0.5), (13, 1.5, 71, 0.5),
    (13, 2, 69, 1), (13, 3, 71, 1),
    (14, 0, 73, 2), (14, 2, 74, 1), (14, 3, 76, 1),
    (15, 0, 74, 0.5), (15, 0.5, 73, 0.5), (15, 1, 71, 0.5), (15, 1.5, 70, 0.5),
    (15, 2, 71, 2),
    (16, 0, 71, 4),
]


def place_chord_block(mix: np.ndarray, start: float, bar: float, beat: float,
                      chord: str, amp_pad: float, amp_bass: float,
                      bowed_bass: bool) -> None:
    tones = CHORDS[chord]
    for j, m in enumerate(tones):
        x = am.pad_note(am.midi_hz(m), bar * 2 + 0.6,
                        amp=amp_pad / (1 + j * 0.18), detune_cents=7)
        am.place(mix, am.lowpass(x, 1500), start, gain=1.0,
                 pan=(-0.25 + j * 0.16))
    root = tones[0] - 12
    for b, m in [(0.0, root), (2.0, root), (3.0, root + 7)]:
        if bowed_bass:
            x = bowed(am.midi_hz(m), beat * 1.4, amp=amp_bass, cutoff=420)
        else:
            x = am.additive_pluck(am.midi_hz(m), beat * 1.2, amp=amp_bass,
                                  brightness=0.28)
            x = am.lowpass(x, 420)
        am.place(mix, x, start + b * beat, gain=1.0)
    # lute arpeggio, 8th notes (clean, no noise)
    pattern = [tones[0] + 12, tones[2] + 12, tones[1] + 12, tones[3] + 12,
               tones[2] + 12, tones[1] + 12, tones[3] + 12, tones[2] + 12]
    for k, m in enumerate(pattern):
        x = am.additive_pluck(am.midi_hz(m), beat * 0.85, amp=0.20,
                              brightness=0.55)
        am.place(mix, x, start + k * beat * 0.5, gain=0.8,
                 pan=(-0.18 if k % 2 else 0.18))


def compose_normal(path: str) -> None:
    bpm = 112.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 2.0
    mix = np.zeros((int(total * am.SR), 2), dtype=np.float64)

    # chord blocks
    for i, chord in enumerate(NORMAL_CHORDS):
        start = i * bar * 2
        place_chord_block(mix, start, bar, beat, chord, amp_pad=0.18,
                          amp_bass=0.42, bowed_bass=False)

    # lead: flute in the low-mid register, clean
    for bar_i, b, m, dur_beats in NORMAL_MELODY:
        if m == 0:
            continue
        x = am.flute(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.48,
                     vibrato=0.0035)
        am.place(mix, x, (bar_i - 1) * bar + b * beat, gain=0.95, pan=0.06)

    # frame drum: marching but not busy
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            am.place(mix, am.frame_drum(amp=0.20, pitch=86), at, gain=0.85)
        elif b % 4 in (1, 3):
            am.place(mix, am.frame_drum(amp=0.09, pitch=130), at, gain=0.6,
                     pan=0.12)
    # low pulse every 2 bars
    for i in range(bars // 2):
        am.place(mix, am.kick(amp=0.10, dur=0.28), i * bar * 2, gain=0.7)

    # bell accent at phrase ends
    for bar_i in (8, 16):
        am.place(mix, am.bell(am.midi_hz(66), 2.2, amp=0.12),
                 (bar_i - 1) * bar + 2 * beat, gain=0.7, pan=0.10)

    ir = am.room_ir(1.0, 2.4, seed=21)
    for c in range(2):
        mix[:, c] = am.reverb(mix[:, c], ir, wet=0.14)
    am.write_ogg(path, am.normalize(mix, -1.2))


def compose_miniboss(path: str) -> None:
    bpm = 116.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 2.0
    mix = np.zeros((int(total * am.SR), 2), dtype=np.float64)

    for i, chord in enumerate(MINIBOSS_CHORDS):
        start = i * bar * 2
        place_chord_block(mix, start, bar, beat, chord, amp_pad=0.20,
                          amp_bass=0.50, bowed_bass=True)

    # driving low ostinato, 8th notes
    for i, chord in enumerate(MINIBOSS_CHORDS):
        root = CHORDS[chord][0] - 12
        for k in range(16):
            m = [root, root, root + 7, root, root + 3, root, root + 7, root][k % 8]
            x = am.additive_pluck(am.midi_hz(m), beat * 0.40, amp=0.32,
                                  brightness=0.22)
            am.place(mix, am.lowpass(x, 380), i * bar * 2 + k * beat * 0.5,
                     gain=0.85)

    # lead: flute + brass doubling on phrase peaks
    for bar_i, b, m, dur_beats in MINIBOSS_MELODY:
        if m == 0:
            continue
        at = (bar_i - 1) * bar + b * beat
        x = am.flute(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.46,
                     vibrato=0.004)
        am.place(mix, x, at, gain=0.95, pan=0.05)
        if dur_beats >= 2:
            y = brass(am.midi_hz(m - 12), dur_beats * beat * 0.95, amp=0.16,
                      cutoff=1000)
            am.place(mix, y, at, gain=0.8, pan=-0.08)

    # taiko/frame drum: 1 and 3 heavy, 2 and 4 light, offbeat tom
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            am.place(mix, am.frame_drum(amp=0.26, pitch=68), at, gain=0.95)
        elif b % 4 in (1, 3):
            am.place(mix, am.frame_drum(amp=0.12, pitch=120), at, gain=0.7,
                     pan=0.10)
        am.place(mix, am.frame_drum(amp=0.06, pitch=180),
                 at + beat * 0.5, gain=0.5, pan=0.18)
    for i in range(bars // 2):
        am.place(mix, am.kick(amp=0.14, dur=0.30), i * bar * 2, gain=0.8)

    # bell / choir accent at the two phrase ends
    for bar_i in (8, 16):
        am.place(mix, am.bell(am.midi_hz(74), 2.4, amp=0.14),
                 (bar_i - 1) * bar + 0.0, gain=0.75, pan=0.12)

    ir = am.room_ir(1.4, 1.8, seed=31)
    for c in range(2):
        mix[:, c] = am.reverb(mix[:, c], ir, wet=0.18)
    am.write_ogg(path, am.normalize(mix, -1.2))


def compose_miniboss_v2(path: str) -> None:
    """Tighter, tenser, louder mini-boss: 128 BPM, 16th ostinato, F#7."""
    bpm = 128.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 1.6
    mix = np.zeros((int(total * am.SR), 2), dtype=np.float64)

    # Harmony + sustained pad + bass; less air, more low-mid pressure.
    for i, chord in enumerate(MINIBOSS_CHORDS_V2):
        start = i * bar * 2
        place_chord_block(mix, start, bar, beat, chord, amp_pad=0.19,
                          amp_bass=0.48, bowed_bass=True)

    # Continuous 16th-note low ostinato, short and tight.
    for i, chord in enumerate(MINIBOSS_CHORDS_V2):
        root = CHORDS[chord][0] - 12
        pattern = [root, root, root + 7, root, root + 3, root, root + 7, root + 6]
        for k in range(32):
            m = pattern[k % 8]
            x = am.additive_pluck(am.midi_hz(m), beat * 0.22, amp=0.27,
                                  brightness=0.20)
            am.place(mix, am.lowpass(x, 360),
                     i * bar * 2 + k * beat * 0.25, gain=0.9)

    # Brass stabs on every chord change; tighter than v1.
    for i, chord in enumerate(MINIBOSS_CHORDS_V2):
        root = CHORDS[chord][0] - 12
        for b in (0.0, 2.0):
            x = brass(am.midi_hz(root), beat * 0.32, amp=0.20, cutoff=1300)
            am.place(mix, x, i * bar * 2 + b * beat, gain=0.85, pan=-0.10)

    # Lead: flute plus a low brass shadow on longer notes.
    for bar_i, b, m, dur_beats in MINIBOSS_MELODY_V2:
        at = (bar_i - 1) * bar + b * beat
        x = am.flute(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.50,
                     vibrato=0.0045)
        am.place(mix, x, at, gain=0.95, pan=0.05)
        if dur_beats >= 1.0:
            y = brass(am.midi_hz(m - 12), dur_beats * beat * 0.92, amp=0.15,
                      cutoff=1100)
            am.place(mix, y, at, gain=0.8, pan=-0.08)

    # Percussion: every beat kick, backbeat, 16th tom, clean clock tick.
    for b in range(bars * 4):
        at = b * beat
        am.place(mix, am.kick(amp=0.17 if b % 4 in (0, 2) else 0.08,
                              dur=0.28), at, gain=0.9)
        if b % 4 in (1, 3):
            am.place(mix, am.frame_drum(amp=0.13, pitch=120), at,
                     gain=0.75, pan=0.10)
        for sub in (0.25, 0.75):
            am.place(mix, am.frame_drum(amp=0.035, pitch=190),
                     at + beat * sub, gain=0.55, pan=0.18)
        # clean high tick, no noise
        am.place(mix, am.bell(am.midi_hz(93), 0.07, amp=0.018),
                 at + beat * 0.5, gain=0.6, pan=-0.12)

    # Phrase marks.
    for bar_i in (8, 16):
        am.place(mix, am.bell(am.midi_hz(78), 1.8, amp=0.13),
                 (bar_i - 1) * bar, gain=0.75, pan=0.12)

    ir = am.room_ir(1.1, 2.0, seed=41)
    for c in range(2):
        mix[:, c] = am.reverb(mix[:, c], ir, wet=0.14)

    # Soft-limit upward until it is clearly louder than the normal track
    # (normal is RMS -16.0 dBFS; target mini-boss about -13.5 dBFS).
    target_rms = 10 ** (-13.5 / 20.0)
    drive = 1.0
    y = mix
    for _ in range(8):
        y = np.tanh(mix * drive) / np.tanh(drive)
        peak = np.max(np.abs(y)) + 1e-12
        y *= (10 ** (-0.8 / 20.0)) / peak
        if np.sqrt(np.mean(y * y)) >= target_rms:
            break
        drive *= 1.15
    am.write_ogg(path, y)


def compose_miniboss_v3(path: str) -> None:
    """v2 rhythm/harmony, but the light flute lead is replaced by low bowed
    strings + dark reed; adds b2 (C natural) tension and removes the high tick."""
    bpm = 128.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 1.6
    mix = np.zeros((int(total * am.SR), 2), dtype=np.float64)

    for i, chord in enumerate(MINIBOSS_CHORDS_V2):
        start = i * bar * 2
        place_chord_block(mix, start, bar, beat, chord, amp_pad=0.19,
                          amp_bass=0.48, bowed_bass=True)
        # sustained low string root for weight
        root = CHORDS[chord][0] - 12
        am.place(mix, bowed(am.midi_hz(root), bar * 2, amp=0.18, cutoff=300,
                            vibrato=0.002), start, gain=0.85)

    # Continuous 16th low ostinato.
    for i, chord in enumerate(MINIBOSS_CHORDS_V2):
        root = CHORDS[chord][0] - 12
        pattern = [root, root, root + 7, root, root + 3, root, root + 7, root + 6]
        for k in range(32):
            m = pattern[k % 8]
            x = am.additive_pluck(am.midi_hz(m), beat * 0.22, amp=0.26,
                                  brightness=0.18)
            am.place(mix, am.lowpass(x, 340),
                     i * bar * 2 + k * beat * 0.25, gain=0.9)

    # Dark lead: bowed cello/viola an octave below the written line, plus a
    # quiet reed at pitch for edge.  A few C naturals (b2) add Phrygian tension.
    b2_positions = {(1, 1.5), (3, 3), (9, 1.5), (11, 1.5), (15, 0.5)}
    for bar_i, b, m, dur_beats in MINIBOSS_MELODY_V2:
        if (bar_i, b) in b2_positions:
            m = 72  # C5
        at = (bar_i - 1) * bar + b * beat
        x = bowed(am.midi_hz(m - 12), dur_beats * beat * 1.03, amp=0.56,
                  cutoff=950, vibrato=0.0045)
        am.place(mix, x, at, gain=0.95, pan=0.02)
        y = reed(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.20)
        am.place(mix, y, at, gain=0.85, pan=0.08)
        if dur_beats >= 1.0:
            z = brass(am.midi_hz(m - 12), dur_beats * beat * 0.92, amp=0.13,
                      cutoff=1000)
            am.place(mix, z, at, gain=0.8, pan=-0.08)

    # Brass stabs at every chord change.
    for i, chord in enumerate(MINIBOSS_CHORDS_V2):
        root = CHORDS[chord][0] - 12
        for b in (0.0, 2.0):
            x = brass(am.midi_hz(root), beat * 0.32, amp=0.21, cutoff=1250)
            am.place(mix, x, i * bar * 2 + b * beat, gain=0.85, pan=-0.10)

    # Heavier percussion: every-beat kick, backbeat, low 16th tom; no high tick.
    for b in range(bars * 4):
        at = b * beat
        am.place(mix, am.kick(amp=0.18 if b % 4 in (0, 2) else 0.09,
                              dur=0.28), at, gain=0.9)
        if b % 4 in (1, 3):
            am.place(mix, am.frame_drum(amp=0.14, pitch=110), at,
                     gain=0.75, pan=0.10)
        for sub in (0.25, 0.75):
            am.place(mix, am.frame_drum(amp=0.045, pitch=85),
                     at + beat * sub, gain=0.6, pan=0.18)

    # Low phrase bell, not a bright clock tick.
    for bar_i in (8, 16):
        am.place(mix, am.bell(am.midi_hz(66), 1.8, amp=0.12),
                 (bar_i - 1) * bar, gain=0.7, pan=0.10)

    ir = am.room_ir(0.9, 2.2, seed=51)
    for c in range(2):
        mix[:, c] = am.reverb(mix[:, c], ir, wet=0.12)

    # Slightly louder than v2, still no clipping.
    target_rms = 10 ** (-12.8 / 20.0)
    drive = 1.0
    y = mix
    for _ in range(8):
        y = np.tanh(mix * drive) / np.tanh(drive)
        peak = np.max(np.abs(y)) + 1e-12
        y *= (10 ** (-0.8 / 20.0)) / peak
        if np.sqrt(np.mean(y * y)) >= target_rms:
            break
        drive *= 1.15
    am.write_ogg(path, y)


MEDIEVAL_CHORDS = ["Bm", "C", "Bm", "F#", "Bm", "C", "Em", "F#7"]

# Tense low-register line: b2 (C), tritone (F), chromatic neighbours.
MEDIEVAL_MELODY = [
    (1, 0, 59, 1), (1, 1, 60, 0.5), (1, 1.5, 59, 0.5), (1, 2, 53, 1), (1, 3, 52, 1),
    (2, 0, 51, 2), (2, 2, 52, 2),
    (3, 0, 59, 1), (3, 1, 60, 1), (3, 2, 62, 1), (3, 3, 60, 1),
    (4, 0, 59, 2), (4, 2, 54, 2),
    (5, 0, 55, 1), (5, 1, 54, 1), (5, 2, 53, 1), (5, 3, 52, 1),
    (6, 0, 51, 2), (6, 2, 52, 2),
    (7, 0, 53, 1), (7, 1, 52, 1), (7, 2, 51, 1), (7, 3, 48, 1),
    (8, 0, 47, 4),
    (9, 0, 59, 1), (9, 1, 60, 1), (9, 2, 62, 1), (9, 3, 63, 1),
    (10, 0, 64, 2), (10, 2, 63, 2),
    (11, 0, 62, 1), (11, 1, 60, 1), (11, 2, 59, 1), (11, 3, 58, 1),
    (12, 0, 59, 2), (12, 2, 54, 2),
    (13, 0, 55, 1), (13, 1, 54, 1), (13, 2, 53, 1), (13, 3, 52, 1),
    (14, 0, 51, 2), (14, 2, 52, 2),
    (15, 0, 53, 1), (15, 1, 52, 1), (15, 2, 51, 1), (15, 3, 60, 1),
    (16, 0, 59, 4),
]


def add_dark_block(mix: np.ndarray, start: float, bar: float, beat: float,
                   chord: str) -> None:
    """Low choir/organ pad + bowed bass + low plucked drone; no bright arpeggio."""
    tones = CHORDS[chord]
    for j, m in enumerate(tones):
        x = am.pad_note(am.midi_hz(m), bar * 2 + 0.5,
                        amp=0.15 / (1 + j * 0.20), detune_cents=10)
        am.place(mix, am.lowpass(x, 1200), start, gain=1.0,
                 pan=(-0.30 + j * 0.20))
    root = tones[0] - 12
    am.place(mix, bowed(am.midi_hz(root), bar * 2, amp=0.24, cutoff=280,
                        vibrato=0.0015), start, gain=0.9)
    for b in range(4):
        y = am.additive_pluck(am.midi_hz(root), beat * 0.60, amp=0.17,
                              brightness=0.15)
        am.place(mix, am.lowpass(y, 300), start + b * beat, gain=0.8)


def _medieval_mix(bars: int, lead: str = "none") -> np.ndarray:
    bpm = 124.0
    beat = 60.0 / bpm
    bar = 4 * beat
    total = bar * bars + 1.5
    n = int(total * am.SR)
    skeleton = np.zeros((n, 2), dtype=np.float64)
    lead_bus = np.zeros((n, 2), dtype=np.float64)

    for i, chord in enumerate(MEDIEVAL_CHORDS):
        start = i * bar * 2
        add_dark_block(skeleton, start, bar, beat, chord)
        # 16th-note low ostinato; b2 + tritone in the figure.
        root = CHORDS[chord][0]
        pattern = [root, root, root + 6, root, root + 1, root, root + 7, root]
        for k in range(32):
            m = pattern[k % 8]
            x = am.additive_pluck(am.midi_hz(m), beat * 0.20, amp=0.30,
                                  brightness=0.14)
            am.place(skeleton, am.lowpass(x, 380),
                     start + k * beat * 0.25, gain=0.9)

    # Timpani / war drum: heavy 1 & 3, tabor 2 & 4, low 16ths.
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            am.place(skeleton, am.kick(amp=0.24, dur=0.48), at, gain=0.95)
        else:
            am.place(skeleton, am.frame_drum(amp=0.14, pitch=100), at,
                     gain=0.75, pan=0.10)
        for sub in (0.25, 0.75):
            am.place(skeleton, am.frame_drum(amp=0.045, pitch=78),
                     at + beat * sub, gain=0.6, pan=0.18)

    # Timpani roll at each 8-bar phrase end.
    for bar_i in (8, 16):
        base = (bar_i - 1) * bar + 2 * beat
        for k in range(8):
            am.place(skeleton, am.kick(amp=0.06 + 0.015 * k, dur=0.20),
                     base + k * beat * 0.125, gain=0.8)

    # Lead bus.  Kept separate so a light sidechain can make it audible
    # without changing the approved skeleton.
    if lead == "brass":
        for bar_i, b, m, dur_beats in MEDIEVAL_MELODY:
            at = (bar_i - 1) * bar + b * beat
            x = brass(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.64,
                      cutoff=900)
            am.place(lead_bus, x, at, gain=0.95, pan=0.02)
            y = bowed(am.midi_hz(m - 12), dur_beats * beat * 1.02, amp=0.13,
                      cutoff=520, vibrato=0.0030)
            am.place(lead_bus, y, at, gain=0.75, pan=-0.05)
    elif lead == "strings":
        for bar_i, b, m, dur_beats in MEDIEVAL_MELODY:
            at = (bar_i - 1) * bar + b * beat
            x = bowed(am.midi_hz(m), dur_beats * beat * 1.03, amp=0.64,
                      cutoff=760, vibrato=0.0042)
            am.place(lead_bus, x, at, gain=0.95, pan=0.02)
            y = brass(am.midi_hz(m - 12), dur_beats * beat * 0.95, amp=0.13,
                      cutoff=900)
            am.place(lead_bus, y, at, gain=0.75, pan=-0.05)
    elif lead == "chant":
        for bar_i, b, m, dur_beats in MEDIEVAL_MELODY:
            at = (bar_i - 1) * bar + b * beat
            x = chant(am.midi_hz(m), dur_beats * beat * 1.05, amp=0.60)
            am.place(lead_bus, x, at, gain=0.95, pan=0.04)
            y = bowed(am.midi_hz(m - 12), dur_beats * beat * 1.02, amp=0.20,
                      cutoff=500, vibrato=0.0025)
            am.place(lead_bus, y, at, gain=0.80, pan=-0.05)
    elif lead == "mixed":
        for bar_i, b, m, dur_beats in MEDIEVAL_MELODY:
            at = (bar_i - 1) * bar + b * beat
            x = brass(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.56,
                      cutoff=900)
            am.place(lead_bus, x, at, gain=0.95, pan=0.02)
            y = bowed(am.midi_hz(m - 12), dur_beats * beat * 1.02, amp=0.26,
                      cutoff=520, vibrato=0.0030)
            am.place(lead_bus, y, at, gain=0.85, pan=-0.05)

    if lead != "none":
        # 22% sidechain duck on the skeleton under the lead; small enough
        # to keep the approved tension, enough to hear the melody.
        from scipy.signal import lfilter
        env = np.max(np.abs(lead_bus), axis=1)
        env = env / (np.max(env) + 1e-9)
        a = 1.0 - np.exp(-1.0 / (0.08 * am.SR))
        env_s = lfilter([a], [1.0, -(1.0 - a)], env)
        duck = 1.0 - 0.22 * env_s
        mix = skeleton * duck[:, None] + lead_bus
    else:
        mix = skeleton

    ir = am.room_ir(1.2, 1.9, seed=61)
    for c in range(2):
        mix[:, c] = am.reverb(mix[:, c], ir, wet=0.16)
    return mix


def _limit(path: str, mix: np.ndarray, target_rms_db: float = -12.5) -> None:
    target_rms = 10 ** (target_rms_db / 20.0)
    drive = 1.0
    y = mix
    for _ in range(8):
        y = np.tanh(mix * drive) / np.tanh(drive)
        peak = np.max(np.abs(y)) + 1e-12
        y *= (10 ** (-0.8 / 20.0)) / peak
        if np.sqrt(np.mean(y * y)) >= target_rms:
            break
        drive *= 1.15
    am.write_ogg(path, y)


def compress(x: np.ndarray, threshold_db: float = -22.0, ratio: float = 3.5,
             attack: float = 0.008, release: float = 0.12,
             makeup_db: float = 6.0) -> np.ndarray:
    """Simple stereo feed-forward compressor; no saturation, no clipping."""
    env = np.max(np.abs(x), axis=1)
    a_att = 1.0 - np.exp(-1.0 / (attack * am.SR))
    a_rel = 1.0 - np.exp(-1.0 / (release * am.SR))
    env_s = np.empty_like(env)
    prev = 0.0
    for i in range(env.size):
        target = env[i]
        coeff = a_att if target > prev else a_rel
        prev += coeff * (target - prev)
        env_s[i] = prev
    thresh = 10 ** (threshold_db / 20.0)
    gain = np.ones_like(env_s)
    mask = env_s > thresh
    gain[mask] = (thresh / env_s[mask]) ** (1.0 - 1.0 / ratio)
    return x * gain[:, None] * (10 ** (makeup_db / 20.0))


def limit_peaks(x: np.ndarray, ceiling_db: float = -0.3,
                lookahead: float = 0.008, release: float = 0.08) -> np.ndarray:
    """Look-ahead peak limiter: only pulls down transients, no saturation."""
    from scipy.ndimage import maximum_filter1d
    ceiling = 10 ** (ceiling_db / 20.0)
    env = np.max(np.abs(x), axis=1)
    win = max(1, int(lookahead * am.SR))
    env = maximum_filter1d(env, size=win, mode="nearest")
    target_gain = np.minimum(1.0, ceiling / (env + 1e-12))
    a_att = 1.0 - np.exp(-1.0 / (0.003 * am.SR))
    a_rel = 1.0 - np.exp(-1.0 / (release * am.SR))
    g = np.empty_like(target_gain)
    prev = 1.0
    for i in range(target_gain.size):
        tgt = target_gain[i]
        coeff = a_att if tgt < prev else a_rel
        prev += coeff * (tgt - prev)
        g[i] = prev
    return x * g[:, None]


def _master_clean(path: str, mix: np.ndarray, target_rms_db: float = -9.0,
                  write_wav: bool = False) -> None:
    """Compress + peak-normalize; raises loudness without tanh distortion."""
    target_rms = 10 ** (target_rms_db / 20.0)
    y = mix
    for makeup in (4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0):
        y = compress(mix, threshold_db=-26.0, ratio=5.0,
                     attack=0.006, release=0.12, makeup_db=makeup)
        # Two look-ahead limiter passes tame kick peaks without tanh distortion.
        y = limit_peaks(y)
        y = limit_peaks(y)
        peak = np.max(np.abs(y)) + 1e-12
        y *= (10 ** (-0.3 / 20.0)) / peak
        if np.sqrt(np.mean(y * y)) >= target_rms:
            break
    am.write_ogg(path, y)
    if write_wav:
        wav_path = os.path.splitext(path)[0] + ".wav"
        sf.write(wav_path, y.astype(np.float32), am.SR, format="WAV",
                 subtype="PCM_16")


def kick_tight(dur: float = 0.50, amp: float = 1.0) -> np.ndarray:
    """Acoustic timpani: gentle pitch drop, soft mallet, no click/zap."""
    t = am.t_axis(dur)
    f = 58.0 + 26.0 * np.exp(-16.0 * t)
    phase = 2.0 * math.pi * np.cumsum(f) / am.SR
    body = np.sin(phase) * np.exp(-7.0 * t)
    attack = np.clip(t / 0.004, 0.0, 1.0)
    thump = np.sin(2 * math.pi * 170.0 * t) * np.exp(-35.0 * t) * 0.10 * attack
    return (body + thump) * amp


def tom(freq: float = 90.0, dur: float = 0.25, amp: float = 1.0) -> np.ndarray:
    """Acoustic tom/tabor: stable-ish low pitch, soft attack, no click/noise."""
    t = am.t_axis(dur)
    f = freq * (1.0 + 0.20 * np.exp(-14.0 * t))
    phase = 2.0 * math.pi * np.cumsum(f) / am.SR
    body = np.sin(phase) * np.exp(-12.0 * t)
    attack = np.clip(t / 0.003, 0.0, 1.0)
    thump = np.sin(2 * math.pi * 150.0 * t) * np.exp(-45.0 * t) * 0.05 * attack
    return (body + thump) * amp


def pluck_clean(freq: float, dur: float, amp: float = 1.0,
                brightness: float = 0.2) -> np.ndarray:
    """Additive pluck with no pick-noise burst."""
    t = am.t_axis(dur)
    out = np.zeros(len(t), dtype=np.float64)
    for h in range(1, 11):
        f = freq * h
        if f > am.SR * 0.42:
            break
        out += (1.0 / (h ** (1.30 - 0.20 * brightness))) * \
            np.sin(2 * math.pi * f * t + (h * 0.37) % (2 * math.pi)) * \
            np.exp(-(3.0 + h * 0.60) * t)
    e = am.env_ad(len(t), 0.002, dur, 1.0)
    return out * e * amp


def sub_sine(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    t = am.t_axis(dur)
    x = np.sin(2 * math.pi * freq * t)
    e = am.env_adsr(len(t), min(0.12, dur * 0.2), 0.15, 0.80, min(0.25, dur * 0.2))
    return x * e * amp


def bandpass(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return am.lowpass(am.highpass(x, lo), hi)


def compose_skeleton_refined(path: str, master: bool = True) -> None:
    """Approved skeleton, but with a tighter low end and no noise beds."""
    bpm = 124.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 1.2
    n = int(total * am.SR)
    music = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)
    kick_bus = np.zeros((n, 2), dtype=np.float64)

    for i, chord in enumerate(MEDIEVAL_CHORDS):
        start = i * bar * 2
        tones = CHORDS[chord]
        root = tones[0] - 12
        # Sub weight: clean sine, slow attack.
        am.place(music, sub_sine(am.midi_hz(root), bar * 2, amp=0.26),
                 start, gain=0.9)
        # Low choir/pad: high-passed to keep it out of the sub range.
        for j, m in enumerate(tones):
            x = am.pad_note(am.midi_hz(m), bar * 2 + 0.4,
                            amp=0.15 / (1 + j * 0.20), detune_cents=8)
            am.place(music, am.lowpass(am.highpass(x, 140.0), 900.0), start,
                     gain=1.0, pan=(-0.30 + j * 0.20))
        # 16th ostinato: clean pluck, no pick noise.
        root_pl = tones[0]
        pattern = [root_pl, root_pl, root_pl + 6, root_pl,
                   root_pl + 1, root_pl, root_pl + 7, root_pl]
        for k in range(32):
            m = pattern[k % 8]
            x = pluck_clean(am.midi_hz(m), beat * 0.20, amp=0.28,
                            brightness=0.12)
            am.place(music, am.lowpass(x, 350.0),
                     start + k * beat * 0.25, gain=0.9)

    # Tonal drums only (no noise-based frame drum).
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            am.place(drums, kick_tight(amp=0.26), at, gain=0.95)
            am.place(kick_bus, kick_tight(amp=0.26), at, gain=0.95)
        else:
            am.place(drums, tom(100.0, amp=0.16), at, gain=0.80, pan=0.10)
        for sub in (0.25, 0.75):
            am.place(drums, tom(78.0, dur=0.14, amp=0.045),
                     at + beat * sub, gain=0.65, pan=0.18)

    for bar_i in (8, 16):
        base = (bar_i - 1) * bar + 2 * beat
        for k in range(8):
            am.place(drums, kick_tight(dur=0.22, amp=0.06 + 0.015 * k),
                     base + k * beat * 0.125, gain=0.8)

    # Remove any residual high-frequency synth/codec fizz from the drum bus.
    drums = am.lowpass(drums, 1600.0)
    # Static balance: tame the kick peaks and lift the sustained body, so the
    # final peak-normalized mix is louder without clipping or pumping.
    drums *= 0.75
    music *= 1.35

    # No sidechain: the previous ducking added a pump on every kick that
    # could read as an electrical "zap".  Keep the buses static.
    mix = music + drums

    # No master EQ/filters: the IIR shelf/band-pass could ring on every kick.
    # The sub/pad/ostinato gains already give a clean low end.

    # Dry: no noise-based reverb tail; compressor instead of tanh saturation.
    if master:
        _master_clean(path, mix, -8.5, write_wav=True)
    else:
        am.write_ogg(path, am.normalize(mix, -1.0))


def compose_medieval_skeleton(path: str) -> None:
    # 8 bars, no lead: only drone + ostinato + drums, to judge tension.
    mix = _medieval_mix(8, lead="none")
    _limit(path, mix, -13.0)


def compose_medieval_full(path: str, lead: str = "mixed") -> None:
    mix = _medieval_mix(16, lead=lead)
    _limit(path, mix, -12.5)


def soft_pulse(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    """Pure sine pulse with a soft attack; no harmonics, no noise, no chirp."""
    t = am.t_axis(dur)
    x = np.sin(2 * math.pi * freq * t)
    e = am.env_adsr(len(t), min(0.008, dur * 0.2), min(0.05, dur * 0.3),
                    0.35, min(0.04, dur * 0.3))
    return x * e * amp


def kick_clean(dur: float = 0.45, amp: float = 1.0) -> np.ndarray:
    """Fixed-pitch low drum: 55 Hz + 110 Hz sines, soft attack, no sweep."""
    t = am.t_axis(dur)
    env = am.env_adsr(len(t), 0.010, 0.08, 0.55, 0.14)
    body = np.sin(2 * math.pi * 55.0 * t) + 0.35 * np.sin(2 * math.pi * 110.0 * t)
    return body * env * amp


def tom_clean(freq: float = 80.0, dur: float = 0.30, amp: float = 1.0) -> np.ndarray:
    """Fixed-pitch tom: sine + octave, soft attack, no sweep/no noise."""
    t = am.t_axis(dur)
    env = am.env_adsr(len(t), 0.008, 0.06, 0.50, 0.10)
    body = np.sin(2 * math.pi * freq * t) + 0.25 * np.sin(2 * math.pi * 2 * freq * t)
    return body * env * amp


def compose_skeleton_clean(path_wav: str, body_gain: float = 1.15,
                           drum_gain: float = 1.0) -> None:
    """Final clean skeleton: pure tones only, no master processing."""
    bpm = 124.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 1.2
    n = int(total * am.SR)
    music = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)

    for i, chord in enumerate(MEDIEVAL_CHORDS):
        start = i * bar * 2
        tones = CHORDS[chord]
        root = tones[0] - 12
        # Sustained sub + pad (pure sines).
        am.place(music, sub_sine(am.midi_hz(root), bar * 2, amp=0.30),
                 start, gain=0.9)
        for j, m in enumerate(tones):
            x = am.pad_note(am.midi_hz(m), bar * 2 + 0.4,
                            amp=0.16 / (1 + j * 0.20), detune_cents=8)
            am.place(music, x, start, gain=1.0, pan=(-0.30 + j * 0.20))
        # 16th-note pure-sine pulse; b2 + tritone colour, no harmonics/noise.
        root_pl = tones[0]
        pattern = [root_pl, root_pl, root_pl + 6, root_pl,
                   root_pl + 1, root_pl, root_pl + 7, root_pl]
        for k in range(32):
            m = pattern[k % 8]
            am.place(music, soft_pulse(am.midi_hz(m), beat * 0.22, amp=0.10),
                     start + k * beat * 0.25, gain=0.85)

    # Fixed-pitch drums.
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            am.place(drums, kick_clean(amp=0.30), at, gain=0.95)
        else:
            am.place(drums, tom_clean(100.0, amp=0.16), at, gain=0.80, pan=0.10)

    mix = music * body_gain + drums * drum_gain

    # No compressor, no limiter, no EQ: only peak normalization.
    y = am.normalize(mix, -0.3)
    sf.write(path_wav, y.astype(np.float32), am.SR, format="WAV",
             subtype="PCM_16")
    ogg_path = os.path.splitext(path_wav)[0] + ".ogg"
    am.write_ogg(ogg_path, y)


def horn_clean(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    """Pure additive horn/reed: no noise, no filter, no high-frequency fizz."""
    t = am.t_axis(dur)
    n = len(t)
    vib = 0.0045 * np.sin(2 * math.pi * 4.8 * t)
    phase = 2 * math.pi * np.cumsum(freq * (1.0 + vib)) / am.SR
    x = (0.60 * np.sin(phase)
         + 0.25 * np.sin(2 * phase)
         + 0.12 * np.sin(3 * phase)
         + 0.06 * np.sin(4 * phase))
    e = am.env_adsr(n, min(0.03, dur * 0.2), 0.08, 0.75, min(0.14, dur * 0.25))
    return x * e * amp


def string_clean(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    """Pure low-string shadow: sine + octave, slow attack, no noise."""
    t = am.t_axis(dur)
    n = len(t)
    vib = 0.0030 * np.sin(2 * math.pi * 4.2 * t)
    phase = 2 * math.pi * np.cumsum(freq * (1.0 + vib)) / am.SR
    x = np.sin(phase) + 0.28 * np.sin(2 * phase)
    e = am.env_adsr(n, min(0.08, dur * 0.25), 0.10, 0.78, min(0.20, dur * 0.3))
    return x * e * amp


def compose_skeleton_melody(path_wav: str) -> None:
    """Clean skeleton + a clear mid-register lead melody (pure tones only)."""
    bpm = 124.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 16
    total = bar * bars + 1.2
    n = int(total * am.SR)
    music = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)
    lead = np.zeros((n, 2), dtype=np.float64)

    for i, chord in enumerate(MEDIEVAL_CHORDS):
        start = i * bar * 2
        tones = CHORDS[chord]
        root = tones[0] - 12
        am.place(music, sub_sine(am.midi_hz(root), bar * 2, amp=0.28),
                 start, gain=0.9)
        for j, m in enumerate(tones):
            x = am.pad_note(am.midi_hz(m), bar * 2 + 0.4,
                            amp=0.10 / (1 + j * 0.20), detune_cents=8)
            am.place(music, x, start, gain=1.0, pan=(-0.30 + j * 0.20))
        root_pl = tones[0]
        pattern = [root_pl, root_pl, root_pl + 6, root_pl,
                   root_pl + 1, root_pl, root_pl + 7, root_pl]
        for k in range(32):
            m = pattern[k % 8]
            am.place(music, soft_pulse(am.midi_hz(m), beat * 0.22, amp=0.07),
                     start + k * beat * 0.25, gain=0.80)

    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            am.place(drums, kick_clean(amp=0.30), at, gain=0.95)
        else:
            am.place(drums, tom_clean(100.0, amp=0.16), at, gain=0.80, pan=0.10)

    # Lead an octave above the earlier low line: B4-C5 register, clear of the
    # low drone/pulse.  Horn lead + low-string shadow.
    for bar_i, b, m, dur_beats in MEDIEVAL_MELODY:
        at = (bar_i - 1) * bar + b * beat
        x = horn_clean(am.midi_hz(m + 12), dur_beats * beat * 1.02, amp=0.62)
        am.place(lead, x, at, gain=0.95, pan=0.04)
        y = string_clean(am.midi_hz(m), dur_beats * beat * 1.02, amp=0.26)
        am.place(lead, y, at, gain=0.85, pan=-0.06)

    mix = music * 1.10 + drums + lead

    y = am.normalize(mix, -0.3)
    sf.write(path_wav, y.astype(np.float32), am.SR, format="WAV",
             subtype="PCM_16")
    ogg_path = os.path.splitext(path_wav)[0] + ".ogg"
    am.write_ogg(ogg_path, y)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    compose_normal(os.path.join(OUT, "normal_ref_style.ogg"))
    compose_miniboss(os.path.join(OUT, "miniboss_ref_style.ogg"))
    compose_miniboss_v2(os.path.join(OUT, "miniboss_ref_style_v2.ogg"))
    compose_miniboss_v3(os.path.join(OUT, "miniboss_ref_style_v3.ogg"))
    compose_skeleton_refined(os.path.join(OUT, "miniboss_dark_skeleton_refined.ogg"))
    compose_medieval_skeleton(os.path.join(OUT, "miniboss_dark_skeleton.ogg"))
    compose_medieval_full(os.path.join(OUT, "miniboss_medieval_dark.ogg"), "mixed")
    compose_medieval_full(os.path.join(OUT, "miniboss_medieval_brass.ogg"), "brass")
    compose_medieval_full(os.path.join(OUT, "miniboss_medieval_strings.ogg"), "strings")
    compose_medieval_full(os.path.join(OUT, "miniboss_medieval_chant.ogg"), "chant")


if __name__ == "__main__":
    main()
