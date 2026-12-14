#!/usr/bin/env python3
"""Lắp ráp keyframe/khung idle mag_lyra (STEP 7) — Phương án 1 (Cổng 4, 2026-12-14).

Việc Claude làm bằng công cụ (Gemini chỉ vẽ tóc/lụa/chóp mũ):
  1. Tách nền #00FF00 → alpha + khử ám xanh ở viền (ảnh Gemini đi qua JPEG).
  2. Thay quả cầu bằng quả cầu K1 gốc (giữ thiết kế), chỉnh độ sáng theo bảng khung.
  3. Dán lại vùng khóa chân-ủng từ K1 (P3), viền mềm.
  4. Thở: dịch khối trên eo theo trục dọc (dy@1024), dải chuyển tiếp mềm quanh eo.
  5. Thu về 256×256 (INTER_AREA trên ảnh nhân sẵn alpha).
Dùng: lyra_idle_assemble.py <gemini_1024.png> <out_256.png> --dy -6 --orb 1.15 [--out1024 x.png]
"""
import argparse
import numpy as np
import cv2
from PIL import Image

K1_1024 = None
LOCK = (312, 820, 608, 1008)      # x0, y0, x1, y1 (@1024) — vùng khóa theo spec
LOCK_PASTE = (300, 808, 620, 1020) # nới 12 px để viền ghép mềm nằm NGOÀI ủng (QA #02)
ORB_C, ORB_R = (747, 529), 33      # tâm + bán kính quả cầu (@1024), đo trên K1
WAIST_Y, BAND = 728, 64            # eo; dải chuyển tiếp dưới eo


def key_green(rgb):
    """rgb uint8 HxWx3 → rgba float32 [0..1], alpha theo độ 'xanh lá thuần' + khử ám xanh."""
    f = rgb.astype(np.float32) / 255.0
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    greenness = g - np.maximum(r, b)                      # nền ≈ 1, nhân vật ≤ ~0.2
    alpha = np.clip((0.55 - greenness) / (0.55 - 0.25), 0, 1)
    # khử ám: không để G vượt max(R,B) ở pixel nhân vật
    g2 = np.where(alpha > 0, np.minimum(g, np.maximum(r, b) + 0.02), g)
    out = np.dstack([r, g2, b, alpha])
    out[alpha <= 0] = 0
    return out


def load_rgba(path):
    im = Image.open(path)
    if im.mode == 'RGBA' and np.array(im)[..., 3].min() < 255:
        return np.array(im).astype(np.float32) / 255.0
    return key_green(np.array(im.convert('RGB')))


def paste(dst, src, mask):
    m = mask[..., None]
    return dst * (1 - m) + src * m


def circle_mask(h, w, c, r, feather=3):
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - c[0]) ** 2 + (yy - c[1]) ** 2)
    return np.clip((r + feather - d) / (2 * feather), 0, 1).astype(np.float32)


def rect_mask(h, w, box, feather=10):
    x0, y0, x1, y1 = box
    yy, xx = np.mgrid[0:h, 0:w]
    dx = np.minimum(xx - x0, x1 - xx)
    dy = np.minimum(yy - y0, y1 - yy)
    return np.clip(np.minimum(dx, dy) / feather, 0, 1).astype(np.float32)


def breathe(img, dy):
    """Dịch khối trên eo dy px (âm = lên), giảm dần về 0 trong dải [WAIST_Y, WAIST_Y+BAND]."""
    if dy == 0:
        return img
    h, w = img.shape[:2]
    ys = np.arange(h, dtype=np.float32)
    shift = np.where(ys < WAIST_Y, dy, np.where(ys < WAIST_Y + BAND, dy * (WAIST_Y + BAND - ys) / BAND, 0)).astype(np.float32)
    map_y = (ys - shift)[:, None].repeat(w, 1)
    map_x = np.arange(w, dtype=np.float32)[None, :].repeat(h, 0)
    pm = img.copy(); pm[..., :3] *= pm[..., 3:4]           # nhân sẵn alpha để nội suy không ám viền
    out = cv2.remap(pm, map_x, map_y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    a = out[..., 3:4]
    out[..., :3] = np.where(a > 1e-4, out[..., :3] / np.maximum(a, 1e-4), 0)
    return out


def orb_brightness(img, k, mask):
    if k == 1.0:
        return img
    hsv = cv2.cvtColor((img[..., :3] * 255).astype(np.uint8), cv2.COLOR_RGB2HSV).astype(np.float32)
    hsv[..., 2] = np.clip(hsv[..., 2] * k, 0, 255)
    rgb = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2RGB).astype(np.float32) / 255.0
    out = img.copy()
    out[..., :3] = img[..., :3] * (1 - mask[..., None]) + rgb * mask[..., None]
    return out


def downscale(img, size=256):
    pm = img.copy(); pm[..., :3] *= pm[..., 3:4]
    s = cv2.resize(pm, (size, size), interpolation=cv2.INTER_AREA)
    a = s[..., 3:4]
    s[..., :3] = np.where(a > 1e-4, s[..., :3] / np.maximum(a, 1e-4), 0)
    return s


def assemble(src_path, k1_path, dy, orb_k, keep_orb=True):
    k1 = load_rgba(k1_path)
    im = load_rgba(src_path)
    h, w = im.shape[:2]
    if keep_orb:
        im = paste(im, k1, circle_mask(h, w, ORB_C, ORB_R))
    im = paste(im, k1, rect_mask(h, w, LOCK_PASTE))
    im = orb_brightness(im, orb_k, circle_mask(h, w, ORB_C, ORB_R - 4))
    im = breathe(im, dy)
    return im


def save(img, path):
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(path)


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('src'); ap.add_argument('out')
    ap.add_argument('--k1', required=True)
    ap.add_argument('--dy', type=float, default=0)
    ap.add_argument('--orb', type=float, default=1.0)
    ap.add_argument('--out1024')
    a = ap.parse_args()
    big = assemble(a.src, a.k1, a.dy, a.orb)
    if a.out1024:
        save(big, a.out1024)
    save(downscale(big), a.out)
