#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy"]
# ///
"""herdr の効果音を作る（herdr/.config/herdr の sounds と muted の mp3）。要 uv・ffmpeg・lame。

曲はどちらもベートーヴェン（著作権は切れている）。終わった = 歓喜の歌の結び、返事待ち = 運命の出だし。
音はグランドピアノ（ヤマハ C5）の録音: Salamander Grand Piano, Alexander Holm, CC BY 3.0
  https://github.com/sfzinstruments/SalamanderGrandPiano （mp3 は Tone.js の配布版）
  音の高さ・長さ・音量を変え、重ねて残響の尾を切っている。
変えるときは TUNES を直して実行する。herdr の読み直しは要らない。
"""
import subprocess
import urllib.request
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "herdr/.config/herdr"
CACHE = Path.home() / ".cache/herdr-sounds"
SOURCE = "https://tonejs.github.io/audio/salamander/"
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
TAIL = .4  # 最後の音のあとに残す響き（秒）
# (1 拍の秒数, [(音+音:拍数 の列, 強さ), ...])
TUNES = {
    "done": (.14, [("C5:1 C5:1 D5:1 E5:1 D5:1.5 C5:.5 C5:2.5", 1),
                   ("C3+G4:2 G3+F4:2 G3+F4:2 C3+E4+G4:2.5", .5)]),
    "request": (.125, [("G4+G3:1 G4+G3:1 G4+G3:1 D#4+D#3:5.5", 1)]),
}


def number(note):
    return NAMES.index(note[:-1]) + 12 * (int(note[-1]) + 1)


def sample(num):
    """録音は短 3 度おき（C, D#, F#, A）。いちばん近いものを使い、残りの半音 1 つ以内は再生の速さで合わせる"""
    base = round(num / 3) * 3
    name = NAMES[base % 12].replace("#", "s") + str(base // 12 - 1)
    path = CACHE / f"{name}.mp3"
    if not path.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(f"{SOURCE}{name}.mp3") as r:
            path.write_bytes(r.read())
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-t", "4", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)
    level = np.abs(x).max(axis=1)
    x = x[max(0, np.argmax(level > level.max() * .02) - 60):]  # 頭の無音を落とし、拍をそろえる
    at = np.arange(0, len(x) - 1, 2 ** ((num - base) / 12))
    return np.stack([np.interp(at, np.arange(len(x)), x[:, c]) for c in (0, 1)], axis=1)


def render(beat, voices):
    notes, end = [], 0
    for line, vel in voices:
        t = 0
        for token in line.split():
            names, beats = token.split(":")
            length = float(beats) * beat
            notes += [(number(n), t, length, vel) for n in names.split("+")]
            t += length
        end = max(end, t)
    buf = np.zeros((int(SR * (end + TAIL)), 2))
    for num, start, length, vel in notes:
        s = int(start * SR)
        x = sample(num)[:len(buf) - s]
        over = np.arange(len(x)) / SR - length
        if start + length < end - 1e-6:  # 途中の音は鍵盤を離したように止め、最後の音は響かせる
            x = x * np.where(over > 0, np.exp(-over * 14), 1)[:, None]
        buf[s:s + len(x)] += vel * x
    fade = int(SR * TAIL)
    buf[-fade:] *= (np.cos(np.linspace(0, np.pi, fade)) / 2 + .5)[:, None]
    # いちばん大きい 50ms の実効値で音量をそろえる。山は 0.85 まで
    w = SR // 20
    loud = max(np.sqrt((buf[i:i + w] ** 2).mean()) for i in range(0, len(buf) - w, w // 2))
    return buf * min(.2 / loud, .85 / np.abs(buf).max())


def save(path, buf):
    path.parent.mkdir(exist_ok=True)
    subprocess.run(["lame", "--quiet", "-r", "-s", "44.1", "-b", "160", "-", path],
                   input=(buf * 32767).astype("<i2").tobytes(), check=True)


for name, (beat, voices) in TUNES.items():
    save(OUT / "sounds" / f"{name}.mp3", render(beat, voices))
    save(OUT / "muted" / f"{name}.mp3", np.zeros((SR // 10, 2)))
