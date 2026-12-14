#!/usr/bin/env python3
"""STEP 6–7 — dựng 20 khung idle mag_lyra từ 4 keyframe đã duyệt (Cổng 4 lần 2, Phương án A / P5).

Khung trung gian = biến dạng theo luồng quang học (DIS optical flow) giữa 2 keyframe kề nhau,
KHÔNG vẽ mới. Sau đó áp phần do công cụ đảm nhiệm: quả cầu K1, vùng khóa ủng, độ sáng cầu, thở.
Dùng: lyra_idle_build.py <thư_mục_keyframes> <K1_ref_1024_green.png> <thư_mục_ra>
"""
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import lyra_idle_assemble as T

N = 20
KEYS = {1: None, 6: 'mag_lyra_idle_K2_f06_1024_R1.png', 11: 'mag_lyra_idle_K3_f11_1024.png',
        16: 'mag_lyra_idle_K4_f16_1024_R1.png'}


def premul(a):
    p = a.copy(); p[..., :3] *= p[..., 3:4]; return p


def unpremul(p):
    a = p[..., 3:4]
    out = p.copy(); out[..., :3] = np.where(a > 1e-4, p[..., :3] / np.maximum(a, 1e-4), 0)
    return out


def gray(a):
    bg = np.array([0.35, 0.35, 0.43], np.float32)
    rgb = a[..., :3] * a[..., 3:4] + bg * (1 - a[..., 3:4])
    return cv2.cvtColor((rgb * 255).astype(np.uint8), cv2.COLOR_RGB2GRAY)


DIS = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)


def flow(a, b):
    """luồng f sao cho a(x) ≈ b(x + f(x))"""
    return DIS.calc(gray(a), gray(b), None)


def warp(img_p, fl, s):
    """lấy mẫu img tại x + s*fl(x) (backward warp)"""
    h, w = fl.shape[:2]
    gx, gy = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))
    return cv2.remap(img_p, gx + s * fl[..., 0], gy + s * fl[..., 1], cv2.INTER_LINEAR,
                     borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def morph(a, b, t):
    """khung ở vị trí t∈(0,1) giữa a và b."""
    fab, fba = flow(a, b), flow(b, a)
    # khung trung gian M: M(x) ≈ a(x - t*fab) ≈ b(x + (1-t)*fab) → xấp xỉ bằng luồng tại x
    pa = warp(premul(a), fba, t)        # a lấy theo hướng ngược từ b
    pb = warp(premul(b), fab, 1 - t)
    return unpremul(pa * (1 - t) + pb * t)


def despeckle(s, max_area=4, max_alpha=0.16):
    """Xóa điểm lạc mờ (cụm ≤ max_area px, alpha ≤ max_alpha) tách rời thân — tàn dư của tách nền."""
    m = (s[..., 3] > 0.02).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    for k in range(1, n):
        if st[k, 4] <= max_area and s[..., 3][lab == k].max() <= max_alpha:
            s[lab == k] = 0
    return s


def main(kdir, k1path, outdir, breath='1'):
    breath_on = str(breath) != '0'   # 0 = không nướng nhịp thở vào ảnh (lyra-live.js thở bằng code ở 60 fps)
    out = Path(outdir); out.mkdir(parents=True, exist_ok=True)
    k1 = T.load_rgba(k1path); h, w = k1.shape[:2]
    orb_paste = T.circle_mask(h, w, T.ORB_C, T.ORB_R)
    orb_light = T.circle_mask(h, w, T.ORB_C, T.ORB_R - 4)
    lock = T.rect_mask(h, w, T.LOCK_PASTE)
    # Khóa mặt (mắt, má, miệng) theo K1 để mặt không 'sôi' giữa các khung và mắt nhắm khớp vị trí khi chớp (lyra-live.js)
    face = T.rect_mask(h, w, (404, 456, 556, 592), feather=14)

    def clean(im):
        im = T.paste(im, k1, orb_paste)
        im = T.paste(im, k1, face)
        return T.paste(im, k1, lock)

    keys = {f: (k1 if n is None else clean(T.load_rgba(str(Path(kdir) / n)))) for f, n in KEYS.items()}
    keys[N + 1] = keys[1]
    order = sorted(keys)
    frames = []
    for f in range(1, N + 1):
        if f in keys:
            base = keys[f]
        else:
            a = max(k for k in order if k < f); b = min(k for k in order if k > f)
            t = (f - a) / (b - a)
            t = 0.5 - 0.5 * math.cos(math.pi * t)          # vào/ra mềm giữa 2 keyframe
            base = clean(morph(keys[a], keys[b], t))
        th = 2 * math.pi * (f - 1) / N
        im = T.orb_brightness(base, 1 + 0.15 * math.sin(th), orb_light)
        # thở theo bước nguyên pixel ở ô 256 (×4 ở 1024) để không làm mềm nét pixel-art (QA: dịch nửa pixel làm mờ ~45%)
        if breath_on:
            im = T.breathe(im, -4 * round(1.5 * math.sin(th)))
        s = despeckle(T.downscale(im))
        frames.append(s)
        T.save(s, str(out / f'mag_lyra_idle_f{f:02d}_256.png'))
    strip = np.concatenate(frames, axis=1)
    T.save(strip, str(out / f'mag_lyra_idle_{N}f.png'))
    gif = []
    for s in frames:
        im = Image.fromarray((np.clip(s, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
        bg = Image.new('RGBA', im.size, (90, 90, 110, 255)); bg.alpha_composite(im)
        gif.append(bg.convert('RGB').resize((512, 512), Image.NEAREST).convert('P', palette=Image.ADAPTIVE, colors=255))
    gif[0].save(out / 'mag_lyra_idle_20f_preview.gif', save_all=True, append_images=gif[1:], duration=80, loop=0, disposal=2)
    return frames


if __name__ == '__main__':
    main(*sys.argv[1:5])
