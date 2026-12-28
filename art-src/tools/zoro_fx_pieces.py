#!/usr/bin/env python3
"""Dựng các mảnh hiệu ứng của Zoro từ ba vệt chém do Gemini ren (A, B, C), để cả bộ cùng một chất vẽ.

Usage: uv run --with pillow --with numpy python art-src/tools/zoro_fx_pieces.py <thư mục có A.png B.png C.png> <thư mục mảnh>
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

SRC, OUT = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(11)


def cut(im):
    m = im.getchannel('G').point(lambda v: min(255, v * 3) if v > 8 else 0)
    im = im.convert('RGBA'); im.putalpha(m); return im


RAW = {k: Image.open(os.path.join(SRC, k + '.png')).convert('RGB') for k in 'ABC'}
ARC = {k: cut(v).crop((60, 20, 960, 320)) for k, v in RAW.items()}


def straight(k, w, depth):
    """Duỗi vệt chém quanh tâm cung tròn: hàng 0 = mép sắc phía ngoài, xuống dưới = mép rách; trái = đuôi, phải = mũi."""
    a = np.asarray(RAW[k], float)
    m = a[..., 1] > 120
    xs = np.arange(260, 800, 6); ys = np.array([np.argmax(m[:, x]) for x in xs], float)   # mép ngoài
    M = np.c_[xs, ys, np.ones(len(xs))]; c = np.linalg.lstsq(M, -(xs ** 2 + ys ** 2), rcond=None)[0]
    cx, cy = -c[0] / 2, -c[1] / 2; R = math.sqrt(cx * cx + cy * cy - c[2])
    ang = np.arctan2(np.nonzero(m)[1] - cx, cy - np.nonzero(m)[0]); t0, t1 = ang.min() - .01, ang.max() + .004
    th = np.linspace(t0, t1, w)[None, :]; r = (R + 14 - np.arange(depth))[:, None]
    X, Y = cx + r * np.sin(th), cy - r * np.cos(th)
    x0, y0 = np.floor(X).astype(int), np.floor(Y).astype(int); fx, fy = (X - x0)[..., None], (Y - y0)[..., None]
    g = lambda yy, xx: a[np.clip(yy, 0, a.shape[0] - 1), np.clip(xx, 0, a.shape[1] - 1)]
    o = (g(y0, x0) * (1 - fx) + g(y0, x0 + 1) * fx) * (1 - fy) + (g(y0 + 1, x0) * (1 - fx) + g(y0 + 1, x0 + 1) * fx) * fy
    # nắn từng cột cho mép sắc nằm thẳng một hàng, để hai nửa tia khép kín tới tận mũi
    b = o[..., 1] > 110; run = b.copy()
    for d in range(1, 7): run[:-d] &= b[d:]
    has = run.any(0); top = np.where(has, run.argmax(0), 0).astype(float); idx = np.arange(w)
    top = np.interp(idx, idx[has], top[has]); k_ = max(3, w // 40) | 1
    top = np.convolve(np.pad(top, k_ // 2, 'edge'), np.ones(k_) / k_, 'valid')
    rows = np.clip((np.arange(depth)[:, None] - 14 + top[None, :]).round().astype(int), 0, depth - 1)
    o = o[rows, idx[None, :]]
    return cut(Image.fromarray(np.clip(o, 0, 255).astype('uint8')))


def canvas(w, h, bg=(0, 0, 0)): return Image.new('RGBA', (w, h), (*bg, 255))
def put(o, im, x, y):
    x, y = int(x), int(y); sx, sy = max(0, -x), max(0, -y)
    if im.width > sx and im.height > sy: o.alpha_composite(im.crop((sx, sy, im.width, im.height)), (x + sx, y + sy))
def tint(im, c): d = Image.new('RGBA', im.size, (*c, 255)); d.putalpha(im.getchannel('A')); return d
def save(o, n, size): o.convert('RGB').resize(size, Image.LANCZOS).save(os.path.join(OUT, n + '.png'))


def beam(k1, k2, w, h):
    """Tia đâm: hai vệt duỗi thẳng úp mép sắc vào nhau, lõi trắng ở giữa, hai rìa rách."""
    o = Image.new('RGBA', (w, h)); half = h // 2
    lo = straight(k1, w - 40, 190).resize((w - 40, half), Image.LANCZOS); up = ImageOps.flip(straight(k2, w - 40, 190).resize((w - 40, half), Image.LANCZOS))
    s = half * 14 // 190
    put(o, up, 20, s); put(o, lo, 20, half - s)
    core = Image.new('RGBA', (w, h)); ImageDraw.Draw(core).polygon([(w * .10, half), (w * .55, half - h * .055), (w * .90, half - h * .05), (w - 22, half), (w * .90, half + h * .05), (w * .55, half + h * .055)], fill=(250, 255, 246, 255))
    o.alpha_composite(core); return o


def tornado():
    W, H = 1280, 1664; o = canvas(W, H); n = 11; ks = 'CAB'
    ws = [int(110 + 1040 * (k / (n - 1)) ** 1.2) for k in range(n)]; gaps = np.cumsum([0] + [60 + w * .17 for w in ws[:-1]]); gaps = gaps / gaps[-1] * (H - 330)
    for k in range(n - 1, -1, -1):
        w, v = ws[k], k / (n - 1); y, cx = H - 60 - gaps[k], W / 2 + 46 * math.sin(v * 4.6)
        back = ImageOps.mirror(ARC[ks[(k + 1) % 3]]).resize((int(w * .94), int(w * .20) + 14), Image.LANCZOS)
        put(o, tint(back, (4, 84, 44)), cx - w * .47, y - w * .17)
        f = ImageOps.flip(ARC[ks[k % 3]]); f = ImageOps.mirror(f) if k % 2 else f
        f = f.resize((w, int(w * .30) + 22), Image.LANCZOS).rotate(4 if k % 2 else 7, expand=True, resample=Image.BICUBIC)
        put(o, f, cx - f.width / 2, y - f.height * .32)
    save(o, 'loc_xoay', (640, 832))


def ring():
    W, H = 2048, 768; o = canvas(W, H)
    put(o, tint(ARC['B'].resize((1840, 300), Image.LANCZOS), (4, 84, 44)), 104, 30)
    put(o, ARC['A'].resize((1700, 210), Image.LANCZOS), 190, 50)
    put(o, ImageOps.mirror(ImageOps.flip(ARC['C'])).resize((1940, 400), Image.LANCZOS), 54, 330)
    save(o, 'vong_loc', (1024, 384))


def burst(name, ink):
    N = 1024; o = canvas(N, N, (255, 255, 255) if ink else (0, 0, 0)); b = beam('C', 'A', 900, 170)
    spike = b.crop((430, 0, 900, 170)); n = 17 if ink else 13; items = []
    for k in range(n):
        items.append((float(rng.uniform(.38, 1)) if k % 3 else 1.0, 360 * k / n + float(rng.uniform(-9, 9))))
    for L, g in sorted(items):
        l = int((430 if ink else 480) * L); s = spike.resize((l, int((190 if ink else 120) * (.55 + .45 * L))), Image.LANCZOS)
        if ink: s = tint(s, (0, 0, 0))
        t = Image.new('RGBA', (N, N)); t.alpha_composite(s, (N // 2 + (20 if ink else 0), N // 2 - s.height // 2)); o.alpha_composite(t.rotate(g, resample=Image.BICUBIC))
    d = ImageDraw.Draw(o); pts = []
    for k in range(26):
        r = (150 if ink else 128) * (1 if k % 2 else .62) * float(rng.uniform(.75, 1.2)); a = 2 * math.pi * k / 26; pts.append((N / 2 + r * math.cos(a), N / 2 + r * math.sin(a)))
    d.polygon(pts, fill=(0, 0, 0, 255) if ink else (250, 255, 246, 255))
    if ink:
        for k in range(26):
            a, r = float(rng.uniform(0, 6.283)), float(rng.uniform(250, 440)); q = float(rng.uniform(6, 20)); t = Image.new('RGBA', (120, 60)); ImageDraw.Draw(t).ellipse((60 - q * 2, 30 - q * .7, 60 + q * 2, 30 + q * .7), fill=(0, 0, 0, 255))
            t = t.rotate(-math.degrees(a), expand=True, resample=Image.BICUBIC); put(o, t, N / 2 + r * math.cos(a) - t.width / 2, N / 2 + r * math.sin(a) - t.height / 2)
    save(o, name, (512, 512))


tornado(); ring(); burst('no_tia', False); burst('muc_ban', True)
o = canvas(3072, 512); o.alpha_composite(beam('C', 'A', 3000, 470), (36, 21)); save(o, 'dam_thang', (1536, 256))
o = canvas(1024, 384); o.alpha_composite(beam('A', 'C', 980, 250), (22, 67)); save(o, 'manh_gio', (256, 96))
o = canvas(1536, 256)
for k, w, h, x, y in (('B', 1400, 120, 60, 20), ('A', 1050, 80, 380, 110), ('C', 900, 64, 120, 176)): o.alpha_composite(straight(k, w, 150).resize((w, h), Image.LANCZOS), (x, y))
save(o, 'vet_gio', (768, 128))
