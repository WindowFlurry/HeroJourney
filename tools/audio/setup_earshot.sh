#!/usr/bin/env bash
# Install earshot + a bundled ffmpeg into a user-local venv.
# Nothing is installed into the project; the game only consumes rendered files.
set -euo pipefail

VENV="$HOME/.earshot-venv"
BIN="$HOME/.earshot-bin"
PY="$VENV/Scripts/python.exe"

if [ ! -x "$PY" ]; then
  python -m venv "$VENV"
fi

"$PY" -m pip install --upgrade pip
"$PY" -m pip install "earshot @ git+https://github.com/Leonxlnx/earshot" imageio-ffmpeg

mkdir -p "$BIN"
FF="$("$PY" -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())")"
cp -f "$FF" "$BIN/ffmpeg.exe"

export PATH="$BIN:$VENV/Scripts:$PATH"
echo "--- earshot doctor ---"
earshot doctor || true
echo "--- earshot version ---"
earshot --version || true
