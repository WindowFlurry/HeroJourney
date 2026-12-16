#!/usr/bin/env python3
"""Generate a draft SFX set modelled on the user's sword.wav / arrow.mp3.

Nothing here is wired into the game. Output goes to a folder with .gdignore
so Godot never imports it; the files are for listening only.

The two references are analysed for spectral colour and envelope, then every
other cue is built from those colours plus modal rings / low thumps so the set
keeps one palette. Every file is 44.1 kHz stereo, 16-bit, peak-normalised.

Usage:
    python -I tools/audio/generate_sfx_drafts.py \
        --sword "C:/Users/Lenovo/Desktop/sword.wav" \
        --arrow "C:/Users/Lenovo/Desktop/arrow.mp3"
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import shutil
import zlib
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DEFAULT_OUT = ROOT / "docs" / "audio" / "previews" / "combat_draft"


# ---------------------------------------------------------------- helpers
def rng_for(name: str) -> np.random.Generator:
    seed = zlib.crc32(name.encode("utf-8"))
    return np.random.default_rng(seed)


def load_mono(path: Path) -> np.ndarray:
    y, sr = sf.read(str(path), always_2d=True)
    y = y.mean(axis=1).astype(np.float64)
    if sr != SR:
        g = np.gcd(int(sr), SR)
        y = signal.resample_poly(y, SR // g, int(sr) // g)
    return y


def spectral_profile(path: Path, start: float, end: float) -> tuple[np.ndarray, np.ndarray]:
    y = load_mono(path)
    a = max(0, int(start * SR))
    b = min(len(y), int(end * SR))
    seg = y[a:b]
    seg = seg * np.hanning(len(seg))
    mag = np.abs(np.fft.rfft(seg))
    freqs = np.fft.rfftfreq(len(seg), 1.0 / SR)
    # Smooth in log-frequency so the noise colour is stable.
    logf = np.log2(np.maximum(freqs, 20.0))
    bins = np.linspace(logf.min(), logf.max(), 160)
    idx = np.digitize(logf, bins)
    smooth = np.zeros(len(bins))
    for i in range(len(bins)):
        m = idx == i
        if m.any():
            smooth[i] = mag[m].mean()
    smooth = np.maximum(smooth, 1e-9)
    smooth /= smooth.max()
    freqs_out = 2.0 ** bins
    return freqs_out, smooth


def shape_noise(n: int, profile: tuple[np.ndarray, np.ndarray], rng: np.random.Generator, pitch: float = 1.0) -> np.ndarray:
    freqs, mag = profile
    w = rng.normal(size=n)
    W = np.fft.rfft(w)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    shaped = np.interp(np.log2(np.maximum(f / max(pitch, 0.01), 20.0)), np.log2(freqs), mag)
    out = np.fft.irfft(W * np.maximum(shaped, 1e-6), n)
    return normalize(out)


def normalize(x: np.ndarray) -> np.ndarray:
    peak = float(np.max(np.abs(x))) if len(x) else 0.0
    if peak < 1e-12:
        return x
    return x / peak


def env_ad(n: int, attack: float, decay: float, hold: float = 0.0) -> np.ndarray:
    a = max(1, int(attack * SR))
    h = max(0, int(hold * SR))
    d = max(1, n - a - h)
    ea = np.sin(np.linspace(0.0, np.pi / 2.0, a)) ** 2
    eh = np.ones(h)
    ed = np.exp(-np.linspace(0.0, 5.0, d))
    e = np.concatenate([ea, eh, ed])
    if len(e) < n:
        e = np.pad(e, (0, n - len(e)))
    return e[:n]


def env_swell(n: int, attack: float, decay: float) -> np.ndarray:
    a = max(1, int(attack * SR))
    d = max(1, n - a)
    ea = np.sin(np.linspace(0.0, np.pi / 2.0, a)) ** 2
    ed = np.exp(-np.linspace(0.0, 4.5, d))
    return np.concatenate([ea, ed])[:n]


def sine_sweep(n: int, f0: float, f1: float, curve: float = 1.0) -> np.ndarray:
    t = np.arange(n) / SR
    u = np.linspace(0.0, 1.0, n) ** curve
    f = f0 + (f1 - f0) * u
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    return np.sin(phase)


def modal(n: int, freqs, decays, amps=None, rng: np.random.Generator | None = None) -> np.ndarray:
    rng = rng or np.random.default_rng(0)
    t = np.arange(n) / SR
    out = np.zeros(n)
    amps = amps or [1.0] * len(freqs)
    for f, d, a in zip(freqs, decays, amps):
        if f >= SR * 0.45:
            continue
        out += a * np.sin(2.0 * np.pi * f * t + rng.uniform(0, 2 * np.pi)) * np.exp(-t / max(d, 1e-3))
    return normalize(out)


def band(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
    hi = min(hi, SR * 0.45)
    lo = max(lo, 10.0)
    if lo >= hi:
        return x
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lowpass(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, min(hz, SR * 0.45), btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def highpass(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, max(hz, 10.0), btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def stereoize(x: np.ndarray, width: float = 0.0) -> np.ndarray:
    left = x
    right = x
    if width > 0.0:
        d = max(1, int(0.004 * SR * width))
        right = np.concatenate([np.zeros(d), x[:-d]]) * 0.92 + x * 0.08
    return np.stack([left, right], axis=1)


def whoosh(name: str, dur: float, profile, attack: float, decay: float, pitch: float = 1.0, width: float = 0.65, thump: float = 0.0) -> np.ndarray:
    n = int(dur * SR)
    rng = rng_for(name)
    l = shape_noise(n, profile, rng, pitch)
    r = shape_noise(n, profile, rng, pitch)
    e = env_swell(n, attack, decay)
    air = np.stack([l, r], axis=1) * e[:, None]
    if thump > 0.0:
        low = sine_sweep(n, 95.0, 55.0, 1.4) * env_ad(n, 0.004, 0.12) * thump
        air += stereoize(low, 0.0)
    return air


def mix(dur: float, layers) -> np.ndarray:
    n = int(dur * SR)
    out = np.zeros((n, 2))
    for layer, gain in layers:
        if layer.ndim == 1:
            layer = stereoize(layer)
        if len(layer) < n:
            layer = np.pad(layer, ((0, n - len(layer)), (0, 0)))
        out += layer[:n] * gain
    return out


def finish(x: np.ndarray, peak_db: float = -3.0, fade: float = 0.003) -> np.ndarray:
    x = np.nan_to_num(x)
    x = x - x.mean(axis=0, keepdims=True)
    f = max(1, int(fade * SR))
    if len(x) > 2 * f:
        x[:f] *= np.linspace(0.0, 1.0, f)[:, None]
        x[-f:] *= np.linspace(1.0, 0.0, f)[:, None]
    peak = float(np.max(np.abs(x)))
    if peak > 1e-12:
        x *= (10.0 ** (peak_db / 20.0)) / peak
    return np.clip(x, -1.0, 1.0)


# ---------------------------------------------------------------- cue builders
def build_swing_axe(p): return whoosh("swing_axe", 0.26, p, 0.03, 0.24, pitch=0.52, width=0.8, thump=0.35)
def build_swing_fist(p): return whoosh("swing_fist", 0.10, p, 0.006, 0.09, pitch=0.78, width=0.45)
def build_enemy_strike(p): return mix(0.18, [(whoosh("enemy_strike", 0.18, p, 0.012, 0.16, pitch=0.55, width=0.7), 1.0), (sine_sweep(int(0.18*SR), 90, 55, 1.3) * env_ad(int(0.18*SR), 0.003, 0.1), 0.35)])
def build_staff_cast(_p): return whoosh("staff_cast", 0.26, ARROW_PROFILE, 0.035, 0.22, pitch=1.3, width=0.75)
def build_bow_release(_p):
    n = int(0.17 * SR)
    string = modal(n, [180, 260, 390, 620], [0.09, 0.07, 0.05, 0.03], [1.0, 0.7, 0.45, 0.2], rng_for("bow_release"))
    whoosh_layer = whoosh("bow_air", 0.17, ARROW_PROFILE, 0.004, 0.13, pitch=1.0, width=0.6)
    return mix(0.17, [(string, 0.35), (whoosh_layer, 0.85)])


def build_hit_blade(p):
    n = int(0.15 * SR)
    noise = band(shape_noise(n, p, rng_for("hit_blade"), pitch=1.05), 900, 9000) * env_ad(n, 0.001, 0.09)
    ring = modal(n, [1500, 2100, 2800, 3900], [0.06, 0.05, 0.035, 0.02], [1.0, 0.7, 0.45, 0.25], rng_for("hit_blade_ring"))
    return mix(0.15, [(noise, 0.9), (ring, 0.7)])


def build_hit_blunt(p):
    n = int(0.15 * SR)
    noise = lowpass(shape_noise(n, p, rng_for("hit_blunt"), pitch=0.25), 900) * env_ad(n, 0.0015, 0.09)
    body = modal(n, [78, 118, 165], [0.11, 0.08, 0.05], [1.0, 0.55, 0.3], rng_for("hit_blunt_body"))
    return mix(0.15, [(noise, 0.7), (body, 1.0)])


def build_hit_fist(p):
    n = int(0.10 * SR)
    noise = lowpass(shape_noise(n, p, rng_for("hit_fist"), pitch=0.35), 1100) * env_ad(n, 0.002, 0.06)
    body = modal(n, [92, 142], [0.07, 0.045], [1.0, 0.5], rng_for("hit_fist_body"))
    return mix(0.10, [(noise, 0.6), (body, 1.0)])


def build_hit_arrow(_p):
    n = int(0.12 * SR)
    noise = highpass(shape_noise(n, ARROW_PROFILE, rng_for("hit_arrow"), pitch=1.15), 1800) * env_ad(n, 0.001, 0.06)
    ring = modal(n, [2600, 3900, 5200], [0.035, 0.025, 0.015], [1.0, 0.5, 0.25], rng_for("hit_arrow_ring"))
    return mix(0.12, [(noise, 1.0), (ring, 0.5)])


def build_hit_magic(p):
    n = int(0.17 * SR)
    crackle = np.zeros(n)
    rng = rng_for("hit_magic")
    for _ in range(26):
        i = rng.integers(0, max(1, n - 80))
        crackle[i:i+40] += rng.normal(size=40) * rng.uniform(0.3, 1.0)
    crackle = highpass(crackle, 1400)
    sweep = sine_sweep(n, 520, 1700, 0.7) * env_ad(n, 0.01, 0.13)
    return mix(0.17, [(crackle, 0.8), (sweep, 0.45)])


def build_enemy_cast(p):
    n = int(0.22 * SR)
    air = whoosh("enemy_cast_air", 0.22, p, 0.03, 0.18, pitch=0.62, width=0.7)
    pulse = sine_sweep(n, 82, 48, 1.3) * env_ad(n, 0.004, 0.14)
    return mix(0.22, [(air, 1.0), (pulse, 0.5)])


def voice_grunt(n: int, f0_start: float = 135.0, f0_end: float = 95.0) -> np.ndarray:
    # A short, muffled "ugh": glottal saw gliding down through three formants.
    t = np.arange(n) / SR
    f0 = f0_start + (f0_end - f0_start) * np.clip(t / max(t[-1], 1e-6), 0.0, 1.0)
    phase = 2.0 * np.pi * np.cumsum(f0) / SR
    saw = 2.0 * ((phase / (2.0 * np.pi)) % 1.0) - 1.0
    out = band(saw, 560, 820) + 0.6 * band(saw, 1020, 1280) + 0.22 * band(saw, 2300, 2750)
    return normalize(out)


def build_hurt(p):
    n = int(0.20 * SR)
    # Chosen direction "voice": a short impact plus a clear, moderately muffled grunt.
    crack = highpass(shape_noise(n, p, rng_for("hurt_voice_crack"), pitch=1.1), 1800) * env_ad(n, 0.001, 0.050)
    grunt = lowpass(voice_grunt(n, 145, 110) * env_ad(n, 0.012, 0.115), 3200)
    body = modal(n, [105, 155], [0.060, 0.040], [1.0, 0.45], rng_for("hurt_voice_body"))
    return mix(0.20, [(crack, 0.45), (grunt, 0.90), (body, 0.35)])


def build_hurt_shield(_p):
    n = int(0.19 * SR)
    ring = modal(n, [2500, 3700, 5200], [0.06, 0.045, 0.025], [1.0, 0.6, 0.3], rng_for("shield"))
    click = highpass(shape_noise(n, SWORD_PROFILE, rng_for("shield_click"), pitch=1.1), 2200) * env_ad(n, 0.001, 0.04)
    return mix(0.19, [(ring, 0.7), (click, 0.5)])


def build_hit(p):
    return mix(0.14, [(build_hit_blade(p), 0.55), (build_hit_blunt(p), 0.8)])


def build_punch(p):
    return build_hit_fist(p)


def build_pickup(_p):
    n = int(0.18 * SR)
    ring = modal(n, [1760, 2640, 3520], [0.055, 0.04, 0.022], [1.0, 0.6, 0.3], rng_for("pickup"))
    click = highpass(shape_noise(n, SWORD_PROFILE, rng_for("pickup_click"), pitch=1.15), 2500) * env_ad(n, 0.001, 0.03)
    return mix(0.18, [(ring, 0.8), (click, 0.35)])


def build_craft(_p):
    n = int(0.34 * SR)
    hammer = modal(n, [82, 120, 170], [0.10, 0.07, 0.04], [1.0, 0.6, 0.3], rng_for("craft_body"))
    anvil = modal(n, [1100, 1680, 2400, 3300], [0.12, 0.09, 0.06, 0.03], [1.0, 0.65, 0.4, 0.2], rng_for("craft_ring"))
    return mix(0.34, [(hammer, 0.9), (anvil, 0.55)])


def build_door(p):
    n = int(0.46 * SR)
    rng = rng_for("door")
    creak = band(shape_noise(n, p, rng, pitch=0.35), 280, 1300)
    am = 0.55 + 0.45 * np.sin(2.0 * np.pi * 6.5 * np.arange(n) / SR + rng.uniform(0, 6.28))
    creak = creak * am * env_swell(n, 0.05, 0.30)
    latch_n = int(0.05 * SR)
    latch = highpass(shape_noise(latch_n, p, rng, pitch=1.1), 1800) * env_ad(latch_n, 0.001, 0.025)
    latch_pad = np.zeros((n, 2))
    at = int(0.27 * SR)
    latch_pad[at:at+latch_n] = stereoize(latch)
    return mix(0.46, [(stereoize(creak), 0.7), (latch_pad, 0.6)])


def build_warn(_p):
    n = int(0.26 * SR)
    a = sine_sweep(int(0.07 * SR), 980, 880, 1.0) * env_ad(int(0.07 * SR), 0.002, 0.05)
    b = sine_sweep(int(0.07 * SR), 760, 680, 1.0) * env_ad(int(0.07 * SR), 0.002, 0.05)
    out = np.zeros(n)
    out[:len(a)] += a
    at = int(0.10 * SR)
    out[at:at+len(b)] += b * 0.8
    return stereoize(out)


def build_charge(p):
    n = int(0.44 * SR)
    rng = rng_for("charge")
    air = band(shape_noise(n, p, rng, pitch=0.8), 250, 3000)
    lfo = 0.6 + 0.4 * np.sin(2.0 * np.pi * 9.0 * np.arange(n) / SR)
    air = air * lfo * np.linspace(0.0, 1.0, n) ** 1.5 * env_ad(n, 0.10, 0.30)
    low = sine_sweep(n, 78, 130, 0.8) * env_ad(n, 0.08, 0.30) * 0.4
    return mix(0.44, [(stereoize(air, 0.4), 1.0), (low, 0.5)])


def build_heal(_p):
    n = int(0.36 * SR)
    t = np.arange(n) / SR
    tone = (0.6 * np.sin(2 * np.pi * 523.25 * t) + 0.35 * np.sin(2 * np.pi * 659.25 * t) + 0.25 * np.sin(2 * np.pi * 783.99 * t))
    tone *= env_ad(n, 0.035, 0.32)
    tone = lowpass(tone, 3800)
    shimmer = highpass(shape_noise(n, SWORD_PROFILE, rng_for("heal"), pitch=1.3), 3000) * env_ad(n, 0.02, 0.12) * 0.25
    return mix(0.36, [(tone, 0.9), (shimmer, 0.35)])


def build_enemy_death(p):
    n = int(0.58 * SR)
    fall = sine_sweep(n, 220, 55, 0.8) * env_ad(n, 0.01, 0.36) * 0.8
    ash = lowpass(shape_noise(n, p, rng_for("death"), pitch=0.3), 1600) * env_swell(n, 0.02, 0.40) * 0.6
    thud = modal(n, [58, 82, 110], [0.18, 0.12, 0.07], [1.0, 0.6, 0.3], rng_for("death_thud"))
    return mix(0.58, [(fall, 0.7), (stereoize(ash, 0.3), 0.5), (thud, 0.6)])


def build_crow(_p):
    n = int(0.52 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for start, length, f0 in [(0.02, 0.17, 465.0), (0.24, 0.19, 415.0)]:
        a = int(start * SR)
        b = min(n, a + int(length * SR))
        m = b - a
        tt = np.arange(m) / SR
        vibrato = 1.0 + 0.035 * np.sin(2 * np.pi * 23.0 * tt)
        f = f0 * vibrato
        phase = 2 * np.pi * np.cumsum(f) / SR
        voice = 0.6 * np.sin(phase) + 0.3 * np.sin(2 * phase) + 0.15 * np.sin(3 * phase)
        voice = band(voice, 500, 3200)
        out[a:b] += voice * env_ad(m, 0.015, length * 0.8)
    return stereoize(normalize(out))


def build_danger(p):
    n = int(1.20 * SR)
    t = np.arange(n) / SR
    drone = (np.sin(2 * np.pi * 55 * t) + 0.7 * np.sin(2 * np.pi * 58.5 * t) + 0.35 * np.sin(2 * np.pi * 110 * t))
    drone *= np.linspace(0.0, 1.0, n) ** 1.4 * env_ad(n, 0.25, 0.85)
    rumble = lowpass(shape_noise(n, p, rng_for("danger"), pitch=0.18), 220) * env_swell(n, 0.25, 0.9) * 0.7
    return mix(1.20, [(stereoize(drone, 0.0), 0.65), (stereoize(rumble, 0.5), 0.55)])


def build_ref_sword(path: Path):
    y = load_mono(path)
    n = min(len(y), int(0.42 * SR))
    y = y[:n]
    return stereoize(normalize(y))


def build_ref_arrow(path: Path):
    y = load_mono(path)
    n = min(len(y), int(0.45 * SR))
    y = y[:n]
    return stereoize(normalize(y))


# ---------------------------------------------------------------- main
CUES = [
    # name, category, builder, duration budget
    ("swing_axe", "玩家挥击", build_swing_axe, 0.26),
    ("swing_fist", "玩家挥击", build_swing_fist, 0.10),
    ("bow_release", "玩家远程", build_bow_release, 0.17),
    ("staff_cast", "玩家远程", build_staff_cast, 0.26),
    ("hit_blade", "命中", build_hit_blade, 0.15),
    ("hit_blunt", "命中", build_hit_blunt, 0.15),
    ("hit_fist", "命中", build_hit_fist, 0.10),
    ("hit_arrow", "命中", build_hit_arrow, 0.12),
    ("hit_magic", "命中", build_hit_magic, 0.17),
    ("hit", "命中", build_hit, 0.14),
    ("punch", "玩家挥击", build_punch, 0.10),
    ("hurt", "玩家受伤", build_hurt, 0.25),
    ("hurt_shield", "玩家受伤", build_hurt_shield, 0.19),
    ("charge", "蓄力", build_charge, 0.44),
    ("heal", "回复", build_heal, 0.36),
    ("pickup", "拾取", build_pickup, 0.18),
    ("craft", "制作", build_craft, 0.34),
    ("door", "门", build_door, 0.46),
    ("warn", "提示", build_warn, 0.26),
    ("enemy_strike", "敌人", build_enemy_strike, 0.18),
    ("enemy_cast", "敌人", build_enemy_cast, 0.22),
    ("enemy_death", "敌人", build_enemy_death, 0.58),
    ("crow", "环境", build_crow, 0.52),
    ("danger", "危险", build_danger, 1.20),
]


def load_stereo(path: Path) -> np.ndarray:
    y, sr = sf.read(str(path), always_2d=True)
    y = y.astype(np.float64)
    if sr != SR:
        g = np.gcd(int(sr), SR)
        y = signal.resample_poly(y, SR // g, int(sr) // g, axis=0)
    return y


def write_layer_demos(out: Path, rows) -> None:
    """A/B: swing only, hit only, equal stack, hit-led, 60 ms offset."""
    demos = [
        ("sword", "swing_sword.wav", "hit_blade.wav", [
            ("swing_only", 0, 0, 0),
            ("hit_only", 0, 0, 0),
            ("stack_equal", 0, 0, 0),
            ("stack_hit_led", -8, 0, 0),
            ("stack_offset60", -4, 0, 60),
        ]),
        ("axe", "swing_axe.wav", "hit_blunt.wav", [
            ("stack_equal", 0, 0, 0),
            ("stack_hit_led", -8, 0, 0),
        ]),
        ("fist", "swing_fist.wav", "hit_fist.wav", [
            ("stack_equal", 0, 0, 0),
        ]),
    ]
    for weapon, swing_name, hit_name, variants in demos:
        swing = load_stereo(out / swing_name)
        hit = load_stereo(out / hit_name)
        for variant, swing_gain, hit_gain, offset_ms in variants:
            if variant == "swing_only":
                audio = finish(swing.copy())
            elif variant == "hit_only":
                audio = finish(hit.copy())
            else:
                offset = int(offset_ms * SR / 1000.0)
                n = max(len(swing), offset + len(hit))
                buf = np.zeros((n, 2))
                buf[:len(swing)] += swing * (10.0 ** (swing_gain / 20.0))
                buf[offset:offset + len(hit)] += hit * (10.0 ** (hit_gain / 20.0))
                audio = finish(buf)
            name = f"layer_{weapon}_{variant}"
            path = out / f"{name}.wav"
            sf.write(str(path), audio, SR, subtype="PCM_16")
            peak = 20 * np.log10(max(float(np.max(np.abs(audio))), 1e-9))
            rms = 20 * np.log10(max(float(np.sqrt(np.mean(audio ** 2))), 1e-9))
            rows.append({"name": name, "category": "叠加测试", "file": path.name,
                         "duration": round(len(audio) / SR, 3), "budget": None,
                         "peak_db": round(peak, 2), "rms_db": round(rms, 2)})
            print(f"{path.name:28s} {len(audio)/SR:5.3f}s  peak {peak:6.2f} dBFS  rms {rms:6.2f} dBFS")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--sword", default=str(Path.home() / "Desktop" / "sword.wav"))
    ap.add_argument("--arrow", default=str(Path.home() / "Desktop" / "arrow.mp3"))
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    args = ap.parse_args()

    sword = Path(args.sword)
    arrow = Path(args.arrow)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / ".gdignore").write_text("", encoding="utf-8")

    global SWORD_PROFILE, ARROW_PROFILE
    SWORD_PROFILE = spectral_profile(sword, 0.0, 0.36)
    ARROW_PROFILE = spectral_profile(arrow, 0.05, 0.45)

    # Reference copies so the audition folder is self-contained.
    shutil.copy2(sword, out / "reference_sword.wav")
    shutil.copy2(arrow, out / "reference_arrow.mp3")

    rows = []
    for name, category, builder, budget in CUES:
        audio = finish(builder(SWORD_PROFILE), peak_db=-3.0)
        path = out / f"{name}.wav"
        sf.write(str(path), audio, SR, subtype="PCM_16")
        peak = 20 * np.log10(max(float(np.max(np.abs(audio))), 1e-9))
        rms = 20 * np.log10(max(float(np.sqrt(np.mean(audio ** 2))), 1e-9))
        rows.append({"name": name, "category": category, "file": path.name,
                     "duration": round(len(audio) / SR, 3), "budget": budget,
                     "peak_db": round(peak, 2), "rms_db": round(rms, 2)})
        print(f"{path.name:24s} {len(audio)/SR:5.3f}s  peak {peak:6.2f} dBFS  rms {rms:6.2f} dBFS")

    # Gamed-ready trims of the two references (silence removed, short fade).
    for name, src, dur, category in [
        ("sword", sword, 0.42, "玩家挥击"),
        ("swing_sword", sword, 0.32, "玩家挥击"),
        ("arrow", arrow, 0.45, "投射"),
    ]:
        y = load_mono(src)
        n = min(len(y), int(dur * SR))
        audio = finish(stereoize(normalize(y[:n])), peak_db=-3.0)
        path = out / f"{name}.wav"
        sf.write(str(path), audio, SR, subtype="PCM_16")
        peak = 20 * np.log10(max(float(np.max(np.abs(audio))), 1e-9))
        rms = 20 * np.log10(max(float(np.sqrt(np.mean(audio ** 2))), 1e-9))
        rows.append({"name": name, "category": category, "file": path.name,
                     "duration": round(len(audio) / SR, 3), "budget": dur,
                     "peak_db": round(peak, 2), "rms_db": round(rms, 2)})
        print(f"{path.name:24s} {len(audio)/SR:5.3f}s  peak {peak:6.2f} dBFS  rms {rms:6.2f} dBFS")

    # dash: keep the shipped game version; the user prefers it over the drafts.
    dash_src = ROOT / "audio" / "sfx" / "dash.wav"
    if dash_src.exists():
        shutil.copy2(dash_src, out / "dash.wav")
        audio, audio_sr = sf.read(str(dash_src), always_2d=True)
        peak = 20 * np.log10(max(float(np.max(np.abs(audio))), 1e-9))
        rms = 20 * np.log10(max(float(np.sqrt(np.mean(audio ** 2))), 1e-9))
        rows.append({"name": "dash", "category": "移动", "file": "dash.wav",
                     "duration": round(len(audio) / audio_sr, 3), "budget": None,
                     "peak_db": round(peak, 2), "rms_db": round(rms, 2)})
        print(f"dash.wav                 {len(audio)/audio_sr:5.3f}s  peak {peak:6.2f} dBFS  rms {rms:6.2f} dBFS  (old game version, {audio_sr}Hz)")

    # The user's two reference files are part of the listening set.
    for src, name, category in [(sword, "reference_sword.wav", "参考"), (arrow, "reference_arrow.mp3", "参考")]:
        info = sf.info(str(src))
        rows.append({"name": name, "category": category, "file": name,
                     "duration": round(info.duration, 3), "budget": None,
                     "peak_db": None, "rms_db": None})

    write_layer_demos(out, rows)

    (out / "manifest.json").write_text(json.dumps({"generated_from": [str(sword), str(arrow)], "cues": rows}, ensure_ascii=False, indent=2), encoding="utf-8")
    write_index(out, rows)
    print(f"\nDRAFT_DIR {out}")
    print(f"files: {len(rows)}")


def write_index(out: Path, rows) -> None:
    groups: dict[str, list] = {}
    for row in rows:
        groups.setdefault(row["category"], []).append(row)
    stamp_time = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    def stamped(file_name: str) -> str:
        path = out / file_name
        tag = hashlib.md5(path.read_bytes()).hexdigest()[:8] if path.exists() else "0"
        return f"{file_name}?v={tag}"

    parts = [f"""<!doctype html><meta charset="utf-8"><title>HeroJourney SFX draft</title>
<style>
body{{background:#171512;color:#e8ddc8;font:14px/1.5 "Microsoft YaHei",sans-serif;margin:24px;max-width:980px}}
h1{{font-size:20px;color:#f0c987}} h2{{font-size:16px;color:#d8a85c;margin-top:28px}}
table{{width:100%;border-collapse:collapse}} td,th{{padding:5px 8px;border-bottom:1px solid #3a3228;text-align:left}}
th{{color:#9d8f78;font-weight:normal}} audio{{width:320px;height:32px}}
.note{{color:#9d8f78}} .warn{{color:#f0a060}} .ref{{color:#7ab0d8}}
</style><h1>HeroJourney 战斗音效草稿</h1>
<p class="note">页面版本：{stamp_time}。仅试听，未接入游戏。脚本：tools/audio/generate_sfx_drafts.py。
参考：reference_sword.wav / reference_arrow.mp3。所有生成文件 44.1kHz 立体声 16bit，默认峰值 -3dBFS；dash 使用游戏旧版，不再修改。
叠加测试中 <b>layer_*_stack_hit_led</b> 是采用方案：命中时挥击压低 8dB。小怪预警音已移除。</p>
<p class="warn">注意：游戏内仍是旧音效（audio/sfx/hurt.wav、dash.wav），本页的草稿没有接入游戏。每个音频 URL 已带文件哈希，若仍听到旧声音请 Ctrl+F5 或换无痕窗口。</p>"""]
    for category in ["参考", "叠加测试", "玩家挥击", "玩家远程", "投射", "命中", "玩家受伤", "移动", "蓄力", "回复", "拾取", "制作", "门", "提示", "敌人", "环境", "危险"]:
        if category not in groups:
            continue
        parts.append(f"<h2>{category}</h2><table><tr><th>名称</th><th>时长</th><th>峰值</th><th>RMS</th><th>试听</th></tr>")
        for r in groups[category]:
            dur = f"{r['duration']:.3f}s"
            peak = "-" if r["peak_db"] is None else f"{r['peak_db']:.1f} dBFS"
            rms = "-" if r["rms_db"] is None else f"{r['rms_db']:.1f} dBFS"
            cls = ' class="ref"' if category == "参考" else ""
            parts.append(f'<tr><td{cls}>{r["name"]}</td><td>{dur}</td><td>{peak}</td><td>{rms}</td>'
                         f'<td><audio controls preload="none" src="{stamped(r["file"])}"></audio></td></tr>')
        parts.append("</table>")
    (out / "index.html").write_text("\n".join(parts), encoding="utf-8")


if __name__ == "__main__":
    main()
