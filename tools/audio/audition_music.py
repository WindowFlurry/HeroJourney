#!/usr/bin/env python3
"""Generate short, deterministic music auditions for HeroJourney.

No external audio libraries beyond numpy/scipy/soundfile.  OGG Vorbis is
written directly by libsndfile, so ffmpeg is not required for these sketches.

Run from the project root:
    python tools/audio/audition_music.py

Outputs:
    audio/music/auditions/grayfir_explore_A_chamber_folk.ogg
    audio/music/auditions/grayfir_explore_B_chip.ogg
    audio/music/auditions/grayfir_explore_C_dark_ambient.ogg
    audio/music/auditions/boss_moir_A_chamber_folk.ogg
"""

from __future__ import annotations

import math
import os
import wave

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
OUT_DIR = os.path.join("audio", "music", "auditions")


# ---------------------------------------------------------------------------
# Small synth helpers
# ---------------------------------------------------------------------------

def midi_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def t_axis(dur: float) -> np.ndarray:
    return np.arange(int(dur * SR), dtype=np.float64) / SR


def env_ad(n: int, attack: float, decay: float, curve: float = 2.0) -> np.ndarray:
    a = max(1, int(attack * SR))
    d = max(1, int(decay * SR))
    e = np.zeros(n, dtype=np.float64)
    a = min(a, n)
    e[:a] = np.linspace(0.0, 1.0, a, endpoint=False) ** 0.6
    tail = min(d, n - a)
    if tail > 0:
        e[a:a + tail] = np.exp(-curve * np.linspace(0.0, 1.0, tail))
    return e


def env_adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    a_n = max(1, int(a * SR))
    d_n = max(1, int(d * SR))
    r_n = max(1, int(r * SR))
    sus = max(0, n - a_n - d_n - r_n)
    parts = [
        np.linspace(0.0, 1.0, min(a_n, n), endpoint=False),
        np.linspace(1.0, s, min(d_n, max(0, n - a_n)), endpoint=False),
        np.full(sus, s),
        np.linspace(s, 0.0, min(r_n, max(0, n - a_n - d_n - sus)), endpoint=False),
    ]
    e = np.concatenate(parts)
    if len(e) < n:
        e = np.pad(e, (0, n - len(e)))
    return e[:n]


def additive_pluck(freq: float, dur: float, amp: float = 1.0,
                   brightness: float = 1.0, detune: float = 0.0) -> np.ndarray:
    """Plucked-string-ish additive note (cheap and deterministic)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n, dtype=np.float64)
    base = freq * (1.0 + detune)
    for h in range(1, 13):
        f = base * h
        if f > SR * 0.42:
            break
        h_amp = (1.0 / (h ** (1.25 - 0.25 * brightness)))
        decay = 3.2 + h * 0.55
        phase = (h * 0.37) % (2 * math.pi)
        out += h_amp * np.sin(2 * math.pi * f * t + phase) * np.exp(-decay * t)
    # short noise pick attack
    pick_n = min(n, int(0.012 * SR))
    if pick_n > 0:
        rng = np.random.default_rng(int(freq * 1000) & 0xFFFF)
        out[:pick_n] += rng.normal(0, 0.18, pick_n) * np.linspace(1, 0, pick_n) ** 2
    e = env_ad(n, 0.002, dur, 1.0)
    out *= e
    return out * amp


def flute(freq: float, dur: float, amp: float = 1.0,
          vibrato: float = 0.004) -> np.ndarray:
    t = t_axis(dur)
    n = len(t)
    f = freq * (1.0 + vibrato * np.sin(2 * math.pi * 5.1 * t))
    phase = 2 * math.pi * np.cumsum(f) / SR
    tone = np.sin(phase) + 0.08 * np.sin(2 * phase) + 0.03 * np.sin(3 * phase)
    rng = np.random.default_rng(int(freq * 977) & 0xFFFF)
    breath = rng.normal(0, 0.035, n)
    # gentle low-passed breath
    sos = butter(2, 4200 / (SR / 2), btype="low", output="sos")
    breath = sosfilt(sos, breath)
    e = env_adsr(n, min(0.10, dur * 0.25), 0.10, 0.72, min(0.18, dur * 0.35))
    return (tone * 0.55 + breath) * e * amp


def pad_note(freq: float, dur: float, amp: float = 1.0,
             detune_cents: float = 7.0) -> np.ndarray:
    t = t_axis(dur)
    n = len(t)
    out = np.zeros(n, dtype=np.float64)
    for cents in (-detune_cents, 0.0, detune_cents):
        f = freq * (2 ** (cents / 1200.0))
        # soft saw-ish sum, low-passed later
        out += 0.5 * np.sin(2 * math.pi * f * t)
        out += 0.18 * np.sin(2 * math.pi * 2 * f * t + 0.5)
        out += 0.10 * np.sin(2 * math.pi * 3 * f * t + 1.1)
    e = env_adsr(n, min(0.9, dur * 0.35), 0.6, 0.55, min(1.2, dur * 0.4))
    return out * e * amp / 3.0


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = butter(order, max(20.0, cutoff) / (SR / 2), btype="low", output="sos")
    return sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = butter(order, max(20.0, cutoff) / (SR / 2), btype="high", output="sos")
    return sosfilt(sos, x)


def square(freq: float, dur: float, duty: float = 0.5, amp: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    ph = (freq * t) % 1.0
    x = np.where(ph < duty, 1.0, -1.0)
    # soften the edges a little
    sos = butter(2, 7000 / (SR / 2), btype="low", output="sos")
    return sosfilt(sos, x) * amp


def triangle(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    ph = (freq * t) % 1.0
    x = 2.0 * np.abs(2.0 * ph - 1.0) - 1.0
    return x * amp


def bell(freq: float, dur: float, amp: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    out = np.zeros(len(t), dtype=np.float64)
    ratios = [1.0, 2.01, 2.98, 4.07, 5.43]
    for i, r in enumerate(ratios):
        out += (0.7 ** i) * np.sin(2 * math.pi * freq * r * t) * np.exp(-(2.5 + i * 1.8) * t)
    return out * amp


def kick(dur: float = 0.35, amp: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    f = 120.0 * np.exp(-28.0 * t) + 44.0
    phase = 2 * math.pi * np.cumsum(f) / SR
    body = np.sin(phase) * np.exp(-9.0 * t)
    return body * amp


def snare(dur: float = 0.22, amp: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    rng = np.random.default_rng(42)
    noise = highpass(rng.normal(0, 1, len(t)), 1200)
    noise *= np.exp(-18.0 * t)
    body = np.sin(2 * math.pi * 185 * t) * np.exp(-22.0 * t)
    return (0.7 * noise + 0.35 * body) * amp


def hat(dur: float = 0.08, amp: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    rng = np.random.default_rng(77)
    n = highpass(rng.normal(0, 1, len(t)), 6500)
    return n * np.exp(-55.0 * t) * amp


def frame_drum(dur: float = 0.28, amp: float = 1.0, pitch: float = 92.0) -> np.ndarray:
    t = t_axis(dur)
    rng = np.random.default_rng(11)
    noise = lowpass(rng.normal(0, 1, len(t)), 900) * np.exp(-16.0 * t)
    body = np.sin(2 * math.pi * pitch * t) * np.exp(-18.0 * t)
    return (0.55 * noise + 0.45 * body) * amp


def room_ir(seconds: float = 0.9, decay: float = 2.8, seed: int = 7) -> np.ndarray:
    n = int(seconds * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(seed)
    ir = rng.normal(0, 1, n) * np.exp(-decay * t)
    ir[: int(0.008 * SR)] *= np.linspace(0, 1, int(0.008 * SR))
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    return ir


def reverb(x: np.ndarray, ir: np.ndarray, wet: float = 0.18) -> np.ndarray:
    y = fftconvolve(x, ir, mode="full")[: len(x)]
    return (1.0 - wet) * x + wet * y


def place(buf: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0,
          pan: float = 0.0) -> None:
    """Add mono x into stereo buf at time `at` seconds."""
    start = int(at * SR)
    if start >= buf.shape[0] or start + len(x) <= 0:
        return
    x = x[: buf.shape[0] - start]
    if len(x) <= 0:
        return
    l = math.sqrt(0.5 * (1.0 - pan))
    r = math.sqrt(0.5 * (1.0 + pan))
    buf[start:start + len(x), 0] += x * gain * l
    buf[start:start + len(x), 1] += x * gain * r


def normalize(buf: np.ndarray, peak_db: float = -1.0) -> np.ndarray:
    peak = np.max(np.abs(buf)) + 1e-12
    target = 10 ** (peak_db / 20.0)
    return buf * (target / peak)


def write_ogg(path: str, buf: np.ndarray) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # libsndfile in this environment crashes when a whole long OGG is written
    # in one call; writing in 1-second blocks is stable and keeps the file valid.
    block = SR
    # NOTE: libsndfile's Vorbis compression_level is inverted: lower = better
    # quality / higher bitrate.  0.0 gives roughly 160-170 kbps here and avoids
    # the transient "fizz" heard at 0.9 (~42 kbps).
    with sf.SoundFile(path, "w", samplerate=SR, channels=buf.shape[1],
                      format="OGG", subtype="VORBIS",
                      compression_level=0.0) as f:
        for i in range(0, len(buf), block):
            f.write(buf[i:i + block].astype(np.float32))
    info = sf.info(path)
    peak = np.max(np.abs(buf))
    rms = np.sqrt(np.mean(buf ** 2))
    print(f"{path}: {info.duration:.2f}s, peak {20*math.log10(max(peak,1e-9)):.1f} dBFS, "
          f"rms {20*math.log10(max(rms,1e-9)):.1f} dBFS")


# ---------------------------------------------------------------------------
# Musical material
# ---------------------------------------------------------------------------

# Grayfir: D dorian, 76 BPM, 8 bars.  Warm but slightly overcast.
GRAYFIR_CHORDS = [
    # (root_midi, [chord tones midi], bass midi)
    (50, [50, 53, 57, 60], 38),   # Dm7
    (50, [50, 53, 57, 60], 38),
    (46, [46, 50, 53, 57], 34),   # Bbmaj7
    (46, [46, 50, 53, 57], 34),
    (41, [41, 45, 48, 52], 29),   # Fmaj
    (41, [41, 45, 48, 52], 29),
    (48, [48, 52, 55, 59], 36),   # Cmaj
    (48, [48, 52, 55, 59], 36),
]

# A simple 4-note "oathfire" cell: D F G A
GRAYFIR_MELODY = [
    # (bar, beat, midi, beats)
    (1, 0.0, 74, 1.0), (1, 1.0, 77, 0.5), (1, 1.5, 79, 0.5), (1, 2.0, 81, 2.0),
    (2, 0.0, 77, 0.5), (2, 0.5, 74, 0.5), (2, 1.0, 72, 1.0), (2, 2.0, 69, 2.0),
    (3, 0.0, 74, 1.0), (3, 1.0, 77, 0.5), (3, 1.5, 79, 0.5), (3, 2.0, 82, 1.5),
    (3, 3.5, 81, 0.5),
    (4, 0.0, 77, 1.0), (4, 1.0, 74, 1.0), (4, 2.0, 72, 2.0),
    (5, 0.0, 69, 1.0), (5, 1.0, 72, 0.5), (5, 1.5, 74, 0.5), (5, 2.0, 77, 2.0),
    (6, 0.0, 76, 1.0), (6, 1.0, 74, 1.0), (6, 2.0, 72, 2.0),
    (7, 0.0, 74, 0.5), (7, 0.5, 72, 0.5), (7, 1.0, 69, 1.0), (7, 2.0, 67, 2.0),
    (8, 0.0, 69, 4.0),
]


def render_grayfir_style_a(path: str) -> None:
    bpm = 76.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 8
    total = bar * bars + 2.2
    mix = np.zeros((int(total * SR), 2), dtype=np.float64)
    # Pad: one chord per 2 bars, soft and low.
    for i, (root, tones, bass) in enumerate(GRAYFIR_CHORDS):
        if i % 2 != 0:
            continue
        dur = bar * 2 + 0.8
        for j, m in enumerate(tones):
            x = pad_note(midi_hz(m - 12), dur, amp=0.22 / (1 + j * 0.15), detune_cents=6)
            place(mix, lowpass(x, 1800), i * bar, gain=1.0, pan=(-0.25 + j * 0.16))
    # Bass: root on beats 1 and 3, with an octave lift on beat 3.
    for i, (root, tones, bass) in enumerate(GRAYFIR_CHORDS):
        for b, m in [(0.0, bass), (2.0, bass + 12)]:
            x = additive_pluck(midi_hz(m), beat * 1.6, amp=0.55, brightness=0.35)
            place(mix, lowpass(x, 500), i * bar + b * beat, gain=0.9, pan=0.0)
    # Pluck arpeggio: 8th notes, chord tones, gentle.
    for i, (root, tones, bass) in enumerate(GRAYFIR_CHORDS):
        pattern = [tones[0], tones[2], tones[1], tones[3], tones[2], tones[1], tones[3], tones[2]]
        for k, m in enumerate(pattern):
            x = additive_pluck(midi_hz(m + 12), beat * 0.9, amp=0.26, brightness=0.75)
            place(mix, x, i * bar + k * beat * 0.5, gain=0.8, pan=(-0.18 if k % 2 else 0.18))
    # Flute melody.
    for bar_i, b, m, dur_beats in GRAYFIR_MELODY:
        x = flute(midi_hz(m), dur_beats * beat * 1.05, amp=0.50)
        place(mix, x, (bar_i - 1) * bar + b * beat, gain=0.9, pan=0.08)
    # Frame drum: soft 1 and 3, light offbeat.
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            place(mix, frame_drum(amp=0.18, pitch=88), at, gain=0.8, pan=0.0)
        elif b % 4 == 3:
            place(mix, frame_drum(amp=0.07, pitch=120), at, gain=0.6, pan=0.12)
    # Air / wind bed.
    rng = np.random.default_rng(123)
    wind = lowpass(rng.normal(0, 0.06, mix.shape[0]), 650)
    mix[:, 0] += wind
    mix[:, 1] += wind
    # Small room.
    ir = room_ir(0.9, 2.6, seed=3)
    for c in range(2):
        mix[:, c] = reverb(mix[:, c], ir, wet=0.16)
    write_ogg(path, normalize(mix, -1.2))


def render_grayfir_style_b(path: str) -> None:
    """Chiptune / 8-bit take: pulse lead, triangle bass, noise drums."""
    bpm = 84.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 8
    total = bar * bars + 1.6
    mix = np.zeros((int(total * SR), 2), dtype=np.float64)

    # Pulse arpeggio 16ths.
    for i, (root, tones, bass) in enumerate(GRAYFIR_CHORDS):
        pattern = [tones[0], tones[2], tones[1], tones[3],
                   tones[2], tones[3], tones[1], tones[2],
                   tones[0], tones[2], tones[1], tones[3],
                   tones[2], tones[1], tones[3], tones[2]]
        for k, m in enumerate(pattern):
            x = square(midi_hz(m + 12), beat * 0.22, duty=0.25, amp=0.16)
            place(mix, x, i * bar + k * beat * 0.25, gain=0.7, pan=(-0.2 if k % 2 else 0.2))

    # Triangle bass.
    for i, (root, tones, bass) in enumerate(GRAYFIR_CHORDS):
        for b, m in [(0.0, bass), (1.5, bass + 7), (2.0, bass + 12), (3.5, bass + 7)]:
            x = triangle(midi_hz(m), beat * 0.45, amp=0.45)
            place(mix, x, i * bar + b * beat, gain=0.8, pan=0.0)

    # Pulse melody, 25% duty with slight vibrato.
    for bar_i, b, m, dur_beats in GRAYFIR_MELODY:
        t = t_axis(dur_beats * beat * 0.92)
        vib = 0.006 * np.sin(2 * math.pi * 5.5 * t)
        ph = (midi_hz(m) * (1 + vib) * t) % 1.0
        x = np.where(ph < 0.25, 1.0, -1.0)
        x = lowpass(x, 6000) * env_adsr(len(t), 0.008, 0.04, 0.65, 0.06) * 0.22
        place(mix, x, (bar_i - 1) * bar + b * beat, gain=0.9, pan=0.0)

    # Noise drums: kick on 1/3, snare on 2/4, hats on 8ths.
    for b in range(bars * 4):
        at = b * beat
        if b % 4 in (0, 2):
            place(mix, kick(amp=0.30), at, gain=0.9)
        if b % 4 in (1, 3):
            place(mix, snare(amp=0.22), at, gain=0.8, pan=0.05)
        place(mix, hat(amp=0.08), at + beat * 0.5, gain=0.6, pan=0.18)

    # A little stereo width without reverb.
    mix[:, 1] = np.roll(mix[:, 1], int(0.006 * SR))
    write_ogg(path, normalize(mix, -1.2))


def render_grayfir_style_c(path: str) -> None:
    """Dark ambient / low strings take: slow, spacious, less melodic."""
    bpm = 60.0
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 8
    total = bar * bars + 3.0
    mix = np.zeros((int(total * SR), 2), dtype=np.float64)

    # Low drone.
    t = t_axis(total)
    drone = (np.sin(2 * math.pi * midi_hz(38) * t) * 0.10 +
             np.sin(2 * math.pi * midi_hz(45) * t) * 0.07 +
             np.sin(2 * math.pi * midi_hz(50) * t) * 0.05)
    drone *= np.clip(t / 3.0, 0, 1)
    mix[:, 0] += drone
    mix[:, 1] += drone

    # Sparse pad chords: Dm / Bb / Gm / A.
    chords = [
        [38, 41, 45, 50],  # Dm
        [34, 38, 41, 46],  # Bb
        [31, 34, 38, 43],  # Gm
        [33, 37, 40, 45],  # A
    ]
    for i in range(bars):
        tones = chords[i % len(chords)]
        dur = bar * 2 + 1.2
        for j, m in enumerate(tones):
            x = pad_note(midi_hz(m), dur, amp=0.16 / (1 + j * 0.2), detune_cents=9)
            place(mix, lowpass(x, 1100), i * bar, gain=1.0, pan=(-0.3 + j * 0.2))

    # Bell motif, very sparse.
    bell_notes = [(1, 0.0, 74, 2.0), (2, 2.0, 77, 2.0), (4, 0.0, 72, 2.0),
                  (5, 2.0, 69, 2.0), (7, 0.0, 74, 2.0), (8, 2.0, 67, 3.0)]
    for bar_i, b, m, dur_beats in bell_notes:
        place(mix, bell(midi_hz(m), dur_beats * beat * 1.6, amp=0.18),
              (bar_i - 1) * bar + b * beat, gain=0.8, pan=0.1)

    # Wind.
    rng = np.random.default_rng(321)
    wind = lowpass(rng.normal(0, 0.05, mix.shape[0]), 420)
    mix[:, 0] += wind
    mix[:, 1] += wind

    # Long hall.
    ir = room_ir(2.6, 1.1, seed=9)
    for c in range(2):
        mix[:, c] = reverb(mix[:, c], ir, wet=0.34)

    write_ogg(path, normalize(mix, -1.2))


def render_boss_moir_style_a(path: str) -> None:
    """Boss Moir, 6/8, D minor, bell/choir/drum.  Same chamber-folk palette."""
    bpm = 92.0
    beat = 60.0 / bpm
    bar = 6 * beat  # 6/8
    bars = 8
    total = bar * bars + 2.4
    mix = np.zeros((int(total * SR), 2), dtype=np.float64)

    chords = [
        [38, 41, 45, 50],  # Dm
        [38, 41, 45, 50],
        [34, 38, 41, 46],  # Bb
        [34, 38, 41, 46],
        [31, 34, 38, 43],  # Gm
        [31, 34, 38, 43],
        [33, 37, 40, 45],  # A
        [33, 37, 40, 45],
    ]

    # Low choir/pad.
    for i, tones in enumerate(chords):
        for j, m in enumerate(tones):
            x = pad_note(midi_hz(m), bar + 0.8, amp=0.18 / (1 + j * 0.2), detune_cents=8)
            place(mix, lowpass(x, 1400), i * bar, gain=0.9, pan=(-0.3 + j * 0.2))

    # Bass ostinato: root, fifth, root, flat-6.
    for i, tones in enumerate(chords):
        root = tones[0]
        for k, m in enumerate([root, root + 7, root, root + 8, root + 7, root]):
            x = additive_pluck(midi_hz(m - 12), beat * 0.55, amp=0.38, brightness=0.25)
            place(mix, lowpass(x, 420), i * bar + k * beat, gain=0.8)

    # Bell motif: D F A, with a tritone tension in the second half.
    motif = [(1, 0.0, 74), (1, 2.0, 77), (1, 4.0, 81),
             (2, 0.0, 80), (2, 2.0, 77), (2, 4.0, 74),
             (3, 0.0, 74), (3, 2.0, 77), (3, 4.0, 82),
             (4, 0.0, 81), (4, 2.0, 77), (4, 4.0, 74),
             (5, 0.0, 70), (5, 2.0, 74), (5, 4.0, 79),
             (6, 0.0, 77), (6, 2.0, 74), (6, 4.0, 70),
             (7, 0.0, 69), (7, 2.0, 73), (7, 4.0, 76),
             (8, 0.0, 74), (8, 3.0, 77)]
    for bar_i, b, m in motif:
        place(mix, bell(midi_hz(m), beat * 1.8, amp=0.22),
              (bar_i - 1) * bar + b * beat, gain=0.9, pan=0.12)

    # Drums: low frame drum on 1 and 4, tick on 2/3/5.
    for i in range(bars):
        base = i * bar
        for b in [0.0, 3.0]:
            place(mix, frame_drum(amp=0.22, pitch=70), base + b * beat, gain=0.9)
        for b in [1.0, 2.0, 4.0, 5.0]:
            place(mix, frame_drum(amp=0.06, pitch=150), base + b * beat, gain=0.5, pan=0.2)

    # Air.
    rng = np.random.default_rng(999)
    wind = lowpass(rng.normal(0, 0.035, mix.shape[0]), 900)
    mix[:, 0] += wind
    mix[:, 1] += wind

    ir = room_ir(1.6, 1.6, seed=5)
    for c in range(2):
        mix[:, c] = reverb(mix[:, c], ir, wet=0.22)

    write_ogg(path, normalize(mix, -1.2))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    render_grayfir_style_a(os.path.join(OUT_DIR, "grayfir_explore_A_chamber_folk.ogg"))
    render_grayfir_style_b(os.path.join(OUT_DIR, "grayfir_explore_B_chip.ogg"))
    render_grayfir_style_c(os.path.join(OUT_DIR, "grayfir_explore_C_dark_ambient.ogg"))
    render_boss_moir_style_a(os.path.join(OUT_DIR, "boss_moir_A_chamber_folk.ogg"))


if __name__ == "__main__":
    main()
