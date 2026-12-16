#!/usr/bin/env python3
"""Hurt / dash direction candidates for A/B listening.

Uses the sword/arrow spectral profiles from generate_sfx_drafts.py.
Output: docs/audio/previews/combat_draft/variants/ (with .gdignore).
Nothing is wired into the game.
"""
from __future__ import annotations

import hashlib
import shutil
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import generate_sfx_drafts as g  # noqa: E402

ROOT = HERE.parent.parent
OUT = ROOT / "docs" / "audio" / "previews" / "combat_draft" / "variants"
SWORD = Path.home() / "Desktop" / "sword.wav"
ARROW = Path.home() / "Desktop" / "arrow.mp3"
SR = g.SR


def voice_grunt(n: int, f0_start: float = 150.0, f0_end: float = 110.0) -> np.ndarray:
    t = np.arange(n) / SR
    f0 = f0_start + (f0_end - f0_start) * np.clip(t / max(t[-1], 1e-6), 0.0, 1.0)
    phase = 2.0 * np.pi * np.cumsum(f0) / SR
    saw = 2.0 * ((phase / (2.0 * np.pi)) % 1.0) - 1.0
    out = (g.band(saw, 560, 820) + 0.6 * g.band(saw, 1020, 1280) + 0.22 * g.band(saw, 2300, 2750))
    return g.normalize(out)


def hurt_dry(p):
    n = int(0.15 * SR)
    crack = g.highpass(g.shape_noise(n, p, g.rng_for("hurt_dry_crack"), pitch=1.15), 2200) * g.env_ad(n, 0.001, 0.040)
    breath = g.band(g.shape_noise(n, p, g.rng_for("hurt_dry_breath"), pitch=0.8), 500, 1600) * g.env_ad(n, 0.006, 0.070)
    body = g.modal(n, [120, 180], [0.050, 0.032], [1.0, 0.4], g.rng_for("hurt_dry_body"))
    return g.mix(0.15, [(crack, 0.9), (breath, 0.45), (body, 0.35)])


def hurt_voice(p):
    n = int(0.20 * SR)
    crack = g.highpass(g.shape_noise(n, p, g.rng_for("hurt_voice_crack"), pitch=1.1), 1800) * g.env_ad(n, 0.001, 0.050)
    grunt = g.lowpass(voice_grunt(n, 145, 110) * g.env_ad(n, 0.012, 0.115), 3200)
    body = g.modal(n, [105, 155], [0.060, 0.040], [1.0, 0.45], g.rng_for("hurt_voice_body"))
    return g.mix(0.20, [(crack, 0.45), (grunt, 0.90), (body, 0.35)])


def hurt_voice_more(p):
    n = int(0.24 * SR)
    crack = g.highpass(g.shape_noise(n, p, g.rng_for("hurt_voice_more_crack"), pitch=1.05), 1700) * g.env_ad(n, 0.001, 0.045)
    grunt = g.lowpass(voice_grunt(n, 135, 95) * g.env_ad(n, 0.010, 0.160), 2600)
    body = g.modal(n, [95, 140], [0.070, 0.045], [1.0, 0.35], g.rng_for("hurt_voice_more_body"))
    return g.mix(0.24, [(crack, 0.30), (grunt, 1.0), (body, 0.30)])


def hurt_voice_heavy(p):
    n = int(0.28 * SR)
    crack = g.highpass(g.shape_noise(n, p, g.rng_for("hurt_voice_heavy_crack"), pitch=0.95), 1500) * g.env_ad(n, 0.001, 0.050)
    grunt = g.lowpass(voice_grunt(n, 120, 85) * g.env_ad(n, 0.012, 0.200), 2200)
    body = g.modal(n, [75, 110, 155], [0.12, 0.08, 0.05], [1.0, 0.55, 0.25], g.rng_for("hurt_voice_heavy_body"))
    return g.mix(0.28, [(crack, 0.22), (grunt, 1.0), (body, 0.45)])


def hurt_soft(p):
    n = int(0.16 * SR)
    crack = g.lowpass(g.highpass(g.shape_noise(n, p, g.rng_for("hurt_soft"), pitch=0.9), 900), 4200) * g.env_ad(n, 0.004, 0.055)
    breath = g.band(g.shape_noise(n, p, g.rng_for("hurt_soft_breath"), pitch=0.7), 420, 1200) * g.env_ad(n, 0.010, 0.080)
    body = g.modal(n, [120, 175], [0.050, 0.030], [1.0, 0.35], g.rng_for("hurt_soft_body"))
    return g.mix(0.16, [(crack, 0.55), (breath, 0.55), (body, 0.40)])


def hurt_heavy(p):
    n = int(0.28 * SR)
    crack = g.highpass(g.shape_noise(n, p, g.rng_for("hurt_heavy"), pitch=0.85), 1400) * g.env_ad(n, 0.001, 0.060)
    body = g.modal(n, [65, 95, 140], [0.14, 0.10, 0.06], [1.0, 0.6, 0.3], g.rng_for("hurt_heavy_body"))
    breath = g.band(g.shape_noise(n, p, g.rng_for("hurt_heavy_breath"), pitch=0.55), 300, 900) * g.env_ad(n, 0.012, 0.14)
    return g.mix(0.28, [(crack, 0.45), (body, 1.0), (breath, 0.35)])


VARIANTS = [
    ("hurt", "dry", hurt_dry, -3.0, "更短更干：0.15s，高频冲击 + 紧气息，几乎不闷"),
    ("hurt", "voice_heavy", hurt_voice_heavy, -3.0, "人声为主：0.28s，低音闷哼 + 身体声"),
    ("hurt", "heavy", hurt_heavy, -3.0, "纯冲击重版：0.28s，无 formant，低频更多"),
]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").write_text("", encoding="utf-8")
    g.SWORD_PROFILE = g.spectral_profile(SWORD, 0.0, 0.36)
    g.ARROW_PROFILE = g.spectral_profile(ARROW, 0.05, 0.45)
    rows = []
    for kind, name, builder, peak_db, desc in VARIANTS:
        p = g.SWORD_PROFILE if kind == "hurt" else g.ARROW_PROFILE
        audio = g.finish(builder(p), peak_db=peak_db)
        file_name = f"{kind}_{name}.wav"
        sf.write(str(OUT / file_name), audio, SR, subtype="PCM_16")
        peak = 20 * np.log10(max(float(np.max(np.abs(audio))), 1e-9))
        rms = 20 * np.log10(max(float(np.sqrt(np.mean(audio ** 2))), 1e-9))
        rows.append((kind, name, file_name, len(audio) / SR, peak, rms, desc))
        print(f"{file_name:18s} {len(audio)/SR:5.3f}s  peak {peak:6.2f} dBFS  rms {rms:6.2f} dBFS  {desc}")
    write_page(rows)


def write_page(rows) -> None:
    import datetime
    parts = [f"""<!doctype html><meta charset="utf-8"><title>hurt / dash 方向候选</title>
<style>
body{{background:#171512;color:#e8ddc8;font:14px/1.6 "Microsoft YaHei",sans-serif;margin:24px;max-width:980px}}
h1{{font-size:20px;color:#f0c987}} h2{{font-size:16px;color:#d8a85c;margin-top:26px}}
table{{width:100%;border-collapse:collapse}} td,th{{padding:6px 8px;border-bottom:1px solid #3a3228;text-align:left;vertical-align:middle}}
th{{color:#9d8f78;font-weight:normal}} audio{{width:320px;height:32px}} .note{{color:#9d8f78}}
.ref{{color:#9d8f78}} .pick{{color:#8fd18a}}
</style><h1>hurt / dash 修改方向候选</h1>
<p class="note">页面版本：{datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')}。独立文件名，不受 index.html 缓存影响。先听旧版和当前版，再听候选，告诉我编号或方向。</p>
"""]
    old = {"hurt": ("0.260s", "-6.97", "-16.77"), "dash": ("0.200s", "-7.85", "-20.92")}
    main_hurt = OUT.parent / "hurt.wav"
    if main_hurt.exists():
        compare_dir = OUT.parent / "compare"
        compare_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(main_hurt, compare_dir / "new_hurt_draft.wav")
        y, sr = sf.read(str(main_hurt), always_2d=True)
        cd = f"{len(y) / sr:.3f}s"
        cp = f"{20 * np.log10(max(float(np.max(np.abs(y))), 1e-9)):.2f}"
        cr = f"{20 * np.log10(max(float(np.sqrt(np.mean(y ** 2))), 1e-9)):.2f}"
        tag = hashlib.md5(main_hurt.read_bytes()).hexdigest()[:8]
    else:
        cd, cp, cr, tag = "?", "?", "?", "0"
    parts.append('<h2>玩家受击 hurt</h2><table><tr><th>候选</th><th>时长</th><th>峰值</th><th>RMS</th><th>方向</th><th>试听</th></tr>')
    od, op, orm = old["hurt"]
    parts.append(f'<tr><td class="ref">旧版（游戏）</td><td>{od}</td><td>{op}</td><td>{orm}</td><td>当前游戏里的声音</td><td><audio controls preload="none" src="../compare/old_hurt_game.wav"></audio></td></tr>')
    parts.append(f'<tr><td class="pick">已选用：voice</td><td>{cd}</td><td>{cp}</td><td>{cr}</td><td>主草稿 hurt.wav，人声闷哼</td><td><audio controls preload="none" src="../compare/new_hurt_draft.wav?v={tag}"></audio></td></tr>')
    for k, name, file_name, dur, peak, rms, desc in rows:
        parts.append(f'<tr><td class="pick">{name}</td><td>{dur:.3f}s</td><td>{peak:.1f}</td><td>{rms:.1f}</td><td>{desc}</td><td><audio controls preload="none" src="{file_name}"></audio></td></tr>')
    parts.append("</table>")
    parts.append('<h2>冲刺 dash</h2><p class="note">已确定使用游戏旧版，不再修改。</p><table><tr><th>版本</th><th>时长</th><th>峰值</th><th>RMS</th><th>试听</th></tr>')
    dd, dp, dr = old["dash"]
    parts.append(f'<tr><td class="ref">旧版（游戏，采用）</td><td>{dd}</td><td>{dp}</td><td>{dr}</td><td><audio controls preload="none" src="../compare/old_dash_game.wav"></audio></td></tr></table>')
    (OUT / "variants.html").write_text("\n".join(parts), encoding="utf-8")


if __name__ == "__main__":
    main()
