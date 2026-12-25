#!/usr/bin/env python3
"""Ghostty を開いた直後に 1 回だけ、人物を下から背景画像の位置まで飛び上がらせる。
背景画像そのものは動かせないので、同じ見た目を kitty の画像命令で上に描き、着地したら消して背景に引き継ぐ。
開くたびに絵も替える: 先に次の絵へ進め、画面を覆っている間に Ghostty へ読み直しの合図を送る。
"""
import base64, fcntl, json, math, os, signal, struct, subprocess, sys, termios, time

HERE = os.path.dirname(os.path.realpath(__file__))
NOW = os.path.expanduser("~/.local/state/term-bg/current")   # 今の絵（term-bg が張り替える）
W, H = 3840, 2160                    # 画像の大きさ
PX, PY, PW, PH, M = (json.load(open(f"{HERE}/parts/parts.json"))[k] for k in ("x", "y", "w", "h", "margin"))
PAD_X, PAD_Y = 16, 8                 # Ghostty の余白（window-padding の 2 倍の画素）
JUMP, HOLD = 0.75, 0.12              # 秒

w = sys.stdout.write


def gfx(ctl, payload=""):
    w(f"\x1b_G{ctl},q=2;{payload}\x1b\\")


def load(i, path):
    gfx(f"a=t,t=f,f=100,i={i}", base64.b64encode(os.path.realpath(path).encode()).decode())


def ease(t):  # 少し行き過ぎてから戻る
    k = 1.1
    return 1 + (k + 1) * (t - 1) ** 3 + k * (t - 1) ** 2


def reload_ghostty():
    # -a: 自分を開いている Ghostty も含める（macOS の pgrep は、既定で自分の親を除く）
    for p in subprocess.run(["pgrep", "-a", "-x", "ghostty"], capture_output=True, text=True).stdout.split():
        os.kill(int(p), signal.SIGUSR2)


def main():
    time.sleep(0.05)                 # ウィンドウの大きさが決まるのを待つ
    rows, cols, xp, yp = struct.unpack("HHHH", fcntl.ioctl(1, termios.TIOCGWINSZ, b"\0" * 8))
    if not (xp and yp) or cols < 60 or rows < 15:
        reload_ghostty()
        return
    cw, ch = xp / cols, yp / rows
    padx, pady = PAD_X + 1, PAD_Y + 2   # 開いた直後の窓はマス目にほぼぴったりで、余りは 1〜2 画素（実測）
    ws, hs = xp + 2 * padx, yp + 2 * pady
    s = max(ws / W, hs / H)          # background-image-fit = cover
    ox, oy = ws - W * s - padx, -pady  # top-right。マス目の左上を原点にした画像の位置
    dark = subprocess.run(["defaults", "read", "-g", "AppleInterfaceStyle"], capture_output=True).returncode == 0
    n = "dark" if dark else "light"
    bg = "22;27;34" if dark else "246;248;250"
    try:
        w(f"\x1b[?25l\x1b[48;2;{bg}m\x1b[2J")
        load(1, f"{HERE}/parts/scene-{n}.png")
        load(2, f"{NOW}/person-{n}.png")
        c0 = max(0, math.ceil(ox / cw))
        nc, nr = cols - c0, min(rows, int((H * s + oy) / ch))
        w(f"\x1b[1;{c0 + 1}H")
        gfx(f"a=p,i=1,p=1,z=-2,C=1,c={nc},r={nr},x={round((c0 * cw - ox) / s)},y={round(-oy / s)},"
            f"w={round(nc * cw / s)},h={round(nr * ch / s)}")
        pc, pr = round(PW * s / cw), round(PH * s / ch)
        gx, gy = ox + PX * s, oy + PY * s
        if gx < 0:
            return
        src = f"x={M},y={M},w={round(pc * cw / s)},h={round(pr * ch / s)}"
        start, t0 = yp - 1, None
        while True:
            t = 0 if t0 is None else min(1, (time.monotonic() - t0) / JUMP)
            y = max(0, gy + (start - gy) * (1 - ease(t)))
            w(f"\x1b[?2026h\x1b[{int(y // ch) + 1};{int(gx // cw) + 1}H")
            gfx(f"a=p,i=2,p=1,z=-1,C=1,c={pc},r={pr},X={int(gx % cw)},Y={int(y % ch)},{src}")
            w("\x1b[?2026l")
            sys.stdout.flush()
            if t0 is None:
                time.sleep(0.15)     # 画像の読み込みを待ってから動かし始める
                reload_ghostty()     # 背景は覆われているので、替わる瞬間は見えない
                t0 = time.monotonic()
            elif t >= 1:
                break
            time.sleep(1 / 60)
        time.sleep(HOLD)
    finally:
        w("\x1b[?2026h")
        gfx("a=d,d=A")
        w("\x1b[0m\x1b[2J\x1b[H\x1b[?25h\x1b[?2026l")
        sys.stdout.flush()


if __name__ == "__main__" and sys.stdout.isatty():
    try:
        subprocess.run([sys.executable, os.path.expanduser("~/.local/bin/term-bg"), "advance"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=8)
        main()
    except (OSError, subprocess.SubprocessError, KeyboardInterrupt):
        pass
