"""半紙用の絵（1 枚）を、人物が持つ紙に刷り込んで背景画像にする。
使い方: compose.py <絵> <出力先フォルダ>（絵を - にすると白紙のまま）
出力: final-{dark,light}.png = 背景用 / person-{dark,light}.png = 人物だけ（透過。intro.py が動かす）
parts/ = 共通の部品（scene = 名前の模様、paper = 白紙を持った人物、hand = 指、alpha = 人物の形）
"""
import json, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.realpath(__file__))
P = json.load(open(f"{HERE}/parts/parts.json"))
part = lambda n: np.asarray(Image.open(f"{HERE}/parts/{n}.png").convert("L"), "float32") / 255
rgb = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], "float32")


def on_paper(ink, size):
    """正面から見た絵を、紙の四隅に合わせて傾ける（3 倍で描いて縮め、縁をなめらかに）"""
    k, (w, h) = 3, ink.size
    a, b = [], []
    for (X, Y), (x, y) in zip(np.array(P["quad"]) * k, ((0, 0), (w, 0), (w, h), (0, h))):
        a += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]
        b += [x, y]
    m = np.linalg.solve(np.array(a), np.array(b))
    big = ink.transform((size[0] * k, size[1] * k), Image.Transform.PERSPECTIVE, tuple(m), Image.Resampling.BILINEAR, fillcolor=255)
    return np.asarray(big.resize(size, Image.Resampling.BOX), "float32") / 255


def main(src, out):
    paper, hand, alpha = part("paper"), part("hand"), part("alpha")[..., None]
    ink = on_paper(Image.new("L", (400, 590), 255) if src == "-" else Image.open(src).convert("L"), paper.shape[::-1])
    photo = paper * (1 - P["density"] * (1 - ink) * (1 - hand))     # 紙の影と光を通し、指は手前に残す
    g = (np.clip((photo - .06) / .84, 0, 1) ** .9)[..., None]
    x, y = P["x"] - P["margin"], P["y"] - P["margin"]
    box = (x, y, x + paper.shape[1], y + paper.shape[0])
    os.makedirs(out, exist_ok=True)
    for n, (lo, hi) in P["tone"].items():
        tone = rgb(lo) + (rgb(hi) - rgb(lo)) * g
        scene = Image.open(f"{HERE}/parts/scene-{n}.png").convert("RGB")
        old = np.asarray(scene.crop(box), "float32")
        scene.paste(Image.fromarray((old * (1 - alpha) + tone * alpha).round().clip(0, 255).astype("uint8")), box)
        scene.save(f"{out}/final-{n}.png", compress_level=3)
        Image.fromarray(np.concatenate([tone, alpha * 255], 2).round().clip(0, 255).astype("uint8")).save(f"{out}/person-{n}.png")


main(*sys.argv[1:3])
