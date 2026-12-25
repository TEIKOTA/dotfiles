"""画像を、半紙に墨で描いたような白黒にする（term-art の絵も同じ処理で作った）。
暗い背景は紙の白まで持ち上げ、形の陰影だけを墨の濃淡で残す。横長の絵は切りすぎず、上下を余白にする。ふちは紙の色へ溶かす。
使い方: ink.py <画像> <出力 .jpg>
"""
import sys
import cv2, numpy as np

PW_, PH_ = 800, 1180                              # 紙を正面から見た大きさ
st = lambda t: (lambda u: u * u * (3 - 2 * u))(np.clip(t, 0, 1))
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
def sumi(v):
    """0〜1 の明るさを墨の濃淡に変える（1 = 紙の白）"""
    v = cv2.bilateralFilter(v.astype("float32"), 7, .08, 5); lo, hi = np.percentile(v, (1, 99)); v = np.clip((v - lo) / max(hi - lo, .05), 0, 1)
    n = min(v.shape); near = cv2.dilate(cv2.GaussianBlur(v, (0, 0), n * .008), disk(max(2, int(n * .035))))
    white = cv2.GaussianBlur(near, (0, 0), n * .06)      # その場所での「白」
    lift = np.clip((v + .03) / (white * .92 + .07), 0, 1)        # まわりより暗い所だけが墨になる
    t = .35 + .6 * st((.72 - v.mean()) / .45)            # 暗い絵ほど強く持ち上げる
    r = np.maximum(v, .02) ** (1 - t) * np.maximum(lift, .02) ** t
    edge = np.clip(cv2.GaussianBlur(v, (0, 0), n * .006) - cv2.GaussianBlur(v, (0, 0), n * .0015), 0, 1); r = r * (1 - np.clip(edge * 3.2, 0, .6))
    k = np.log(.80) / np.log(np.clip(np.median(r), .05, .97)); return np.clip(r, 0, 1) ** np.clip(k, .28, 1.5)
def cut(e, size):                                 # 描き込みの多い所が残るように切る（中央に少し寄せる）
    n = len(e) - size; c = np.convolve(e, np.ones(size), "valid"); return int(np.argmax(c / c.max() - .12 * np.abs(np.linspace(-1, 1, n + 1)))) if n > 0 else 0
def ink_on_sheet(path):
    """紙を正面から見た大きさの、墨の濃淡（1 = 何も描いていない）"""
    v = cv2.imdecode(np.fromfile(path, "uint8"), 0)
    if v is None: sys.exit(f"画像として読めない: {path}")
    h, w = v.shape; a = w / h; full = PW_ / PH_
    tall = 1. if a <= .95 else float(np.clip(full / a * 1.42, .46, 1))   # 絵の高さ（紙の高さに対して）。横長ほど低くし、左右を少しだけ切る
    H_ = round(PH_ * tall); k = max(PW_ / w, H_ / h); v = cv2.resize(v, (max(PW_, round(w * k)), max(H_, round(h * k))), interpolation=cv2.INTER_AREA)
    d = cv2.blur(np.abs(cv2.Laplacian(cv2.GaussianBlur(v, (0, 0), 3), cv2.CV_32F)), (31, 31))
    x, y = cut(d.sum(0), PW_), cut(d.sum(1), H_); v = sumi(v[y:y + H_, x:x + PW_] / 255.)
    yy, xx = np.mgrid[0:H_, 0:PW_].astype("float32"); far = np.minimum(np.minimum(xx, PW_ - 1 - xx), np.minimum(yy, H_ - 1 - yy))
    n = sum(b * cv2.GaussianBlur(np.random.default_rng(int(r)).normal(0, 1, (H_, PW_)).astype("float32"), (0, 0), r) * r * 3.5 for r, b in ((36, 7), (12, 3), (4, 1.5)))
    out = np.ones((PH_, PW_), "float32"); top = round((PH_ - H_) * .44); out[top:top + H_] = 1 - (1 - v) * st((far + n - 14) / 120)
    return out


v = cv2.resize(ink_on_sheet(sys.argv[1]) * 255, (400, 590), interpolation=cv2.INTER_AREA).round().clip(0, 255).astype("uint8")
cv2.imwrite(sys.argv[2], v, [cv2.IMWRITE_JPEG_QUALITY, 84])
