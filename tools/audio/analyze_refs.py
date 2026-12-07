#!/usr/bin/env python3
"""Analyze the user's reference BGM clips and render inspection sheets.

Outputs two PNGs under docs/audio/reference_analysis/:
  normal.png    - 普通.mp3 + 普通2.mp3
  miniboss.png  - 小boss.mp3 + 小boss2.mp3

Each row: waveform, log-mel spectrogram, chroma, and pyin f0 contour.
"""

import os
import sys

import librosa
import librosa.display
import matplotlib
import matplotlib.pyplot as plt
import numpy as np
from scipy.ndimage import median_filter

matplotlib.use("Agg")

OUT = "docs/audio/reference_analysis"
NOTES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def note_name(m):
    return f"{NOTES[int(m) % 12]}{int(m) // 12 - 1}"


def render_pair(paths, labels, out_path, title):
    fig, axes = plt.subplots(2, 4, figsize=(22, 12), constrained_layout=True)
    fig.suptitle(title, fontsize=18)
    for row, (path, label) in enumerate(zip(paths, labels)):
        y, sr = librosa.load(path, sr=22050, mono=True, duration=30)
        y = y / max(np.max(np.abs(y)), 1e-9)
        t = np.arange(len(y)) / sr

        ax = axes[row, 0]
        ax.plot(t, y, linewidth=0.4)
        ax.set_title(f"{label}  waveform")
        ax.set_xlim(0, t[-1])
        ax.set_xlabel("s")

        ax = axes[row, 1]
        S = librosa.feature.melspectrogram(y=y, sr=sr, n_mels=128, fmax=8000)
        S_db = librosa.power_to_db(S, ref=np.max)
        img = librosa.display.specshow(S_db, sr=sr, x_axis="time", y_axis="log",
                                       ax=ax, cmap="magma")
        ax.set_title(f"{label}  log-mel")
        fig.colorbar(img, ax=ax, format="%+2.0f dB")

        ax = axes[row, 2]
        chroma = librosa.feature.chroma_cqt(y=y, sr=sr)
        img = librosa.display.specshow(chroma, sr=sr, x_axis="time", y_axis="chroma",
                                       ax=ax, cmap="coolwarm")
        ax.set_title(f"{label}  chroma")
        fig.colorbar(img, ax=ax)

        ax = axes[row, 3]
        harm, _ = librosa.effects.hpss(y)
        f0, _, _ = librosa.pyin(harm, fmin=librosa.note_to_hz("C3"),
                                fmax=librosa.note_to_hz("C6"), sr=sr,
                                frame_length=2048)
        times = librosa.times_like(f0, sr=sr)
        midi = librosa.hz_to_midi(f0)
        midi = median_filter(midi, size=5)
        ax.plot(times, midi, linewidth=0.9, color="tab:cyan")
        ax.set_ylim(45, 86)
        ax.set_yticks([48, 55, 60, 64, 67, 72, 76, 79, 84])
        ax.set_yticklabels([note_name(m) for m in [48, 55, 60, 64, 67, 72, 76, 79, 84]])
        ax.set_title(f"{label}  pyin f0")
        ax.set_xlabel("s")
        ax.grid(alpha=0.25)
        # mark estimated key
        MAJ = np.array([6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88])
        MIN = np.array([6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17])
        prof = chroma.mean(axis=1)
        scores = []
        for i in range(12):
            scores.append(("maj", NOTES[i], float(np.corrcoef(np.roll(MAJ, i), prof)[0, 1])))
            scores.append(("min", NOTES[i], float(np.corrcoef(np.roll(MIN, i), prof)[0, 1])))
        scores.sort(key=lambda x: -x[2])
        top = scores[0]
        ax.text(0.01, 0.98, f"key: {top[1]} {top[0]} ({top[2]:.2f})",
                transform=ax.transAxes, va="top", fontsize=10,
                bbox=dict(facecolor="black", alpha=0.5, edgecolor="none"))
    os.makedirs(OUT, exist_ok=True)
    fig.savefig(out_path, dpi=90)
    plt.close(fig)
    print("wrote", out_path)


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--default":
        base = r"C:/Users/Lenovo/Desktop"
        render_pair(
            [os.path.join(base, "普通.mp3"), os.path.join(base, "普通2.mp3")],
            ["normal1", "normal2"],
            os.path.join(OUT, "normal.png"),
            "Normal BGM references",
        )
        render_pair(
            [os.path.join(base, "小boss.mp3"), os.path.join(base, "小boss2.mp3")],
            ["miniboss1", "miniboss2"],
            os.path.join(OUT, "miniboss.png"),
            "Mini-boss BGM references",
        )
    else:
        print("run: python -I tools/audio/analyze_refs.py --default")


if __name__ == "__main__":
    main()
