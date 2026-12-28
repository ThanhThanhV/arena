#!/usr/bin/env python3
"""Đóng bộ hiệu ứng riêng của Zoro: ảnh mảnh trong art-src/zoro-fx/ -> res/seffect/seffect_11515110111.{json,atlas,png}.

Thay ảnh mảnh (giữ tên, tỉ lệ khung, hướng vẽ) rồi chạy lại là xong; chuyển động và nhịp nằm trong file này.
Mảnh phát sáng vẽ trên nền ĐEN tuyền, mảnh mực vẽ trên nền TRẮNG tuyền: script tự đổi nền thành trong suốt.

Usage: uv run --with pillow python art-src/tools/zoro_fx_build.py <thư mục mảnh> <assets> [<assets thứ hai>]
"""
import json, math, os, sys
from PIL import Image, ImageChops

ID = '11515110111'
# tên: (cỡ trong atlas, mực?)
PIECES = {'chem_cong': ((1024, 512), 0), 'muc_cong': ((768, 384), 1), 'dam_thang': ((1280, 213), 0), 'muc_thang': ((1024, 170), 1),
          'loc_xoay': ((448, 582), 0), 'vong_loc': ((896, 336), 0), 'no_tia': ((512, 512), 0), 'muc_ban': ((512, 512), 1), 'vet_gio': ((768, 128), 0),
          'manh_gio': ((256, 96), 0), 'quang_sang': ((256, 256), 0)}
# tranh mảng màu rõ: phủ bình thường, không cộng sáng (cộng sáng làm nhạt màu trên sân sáng)
FLAT = {'chem_cong', 'dam_thang', 'vong_loc', 'loc_xoay', 'manh_gio', 'vet_gio', 'no_tia'}
# mảnh mực lấy hình từ vệt chém: cùng độ cong, không cần ren riêng
INK_FROM = {'muc_cong': 'chem_cong_muc', 'muc_thang': 'dam_thang'}
FAST, SOFT = [0.05, 0.75, 0.25, 1], [0.3, 0, 0.7, 1]


def cutout(path, size, ink, flat=False, from_glow=False):
    im = Image.open(path).convert('RGB').resize(size, Image.LANCZOS)
    if ink:
        a = im.getchannel('G').point(lambda v: min(255, max(0, v - 40) * 3)) if from_glow else ImageChops.invert(im.convert('L')).point(lambda v: 0 if v < 10 else min(255, int(v * 1.05)))
        return Image.merge('RGBA', (*[a.point(lambda v, c=c: c) for c in (6, 16, 11)], a))
    r, g, b = im.split()
    a = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: 0 if v < 7 else v)
    px, al = im.load(), a.load()
    out = Image.new('RGBA', size); o = out.load()
    for y in range(size[1]):
        for x in range(size[0]):
            k = al[x, y]
            if not k: continue
            if flat: k = min(255, k * 3)  # rìa lục đậm vẫn đặc, chỉ mép mới trong
            o[x, y] = tuple(min(255, c * 255 // k) for c in px[x, y]) + (k,)
    return out


class Fx:
    def __init__(self):
        self.bones, self.slots, self.skin, self.anims, self.events, self.n = [{'name': 'root'}], [], {}, {}, set(), 0

    def add(self, anim, piece, t, dur, x=0, y=0, rot=0, w=600, h=None, s=(1, 1), turn=0, to=None, peak=1.0, fin=0.03, hold=0.35,
            pivot='mid', flip=1, z=5, ease=FAST, spin=0):
        """Một lần xuất hiện của mảnh. spin = số giây mỗi lần lật ngang (lốc xoay). s = (cỡ đầu, cỡ cuối), số hoặc (x, y). turn = góc còn phải quét. to = điểm đến."""
        (pw, ph), ink = PIECES[piece]
        h = h or w * ph / pw
        self.n += 1
        name = f'{piece}_{self.n}'
        ox, oy = {'mid': (0, 0), 'left': (w / 2, 0), 'arc': (0, w * 364 / 1024), 'foot': (0, h / 2)}[pivot]
        self.bones.append({'name': name, 'parent': 'root', 'x': x, 'y': y, 'rotation': rot})
        self.slots.append((z, self.n, {'name': name, 'bone': name, 'color': 'ffffff00', **({} if ink or piece in FLAT else {'blend': 'additive'})}))
        self.skin[name] = {piece: {'x': ox, 'y': oy, 'width': w, 'height': h}}
        a = self.anims.setdefault(anim, {'bones': {}, 'slots': {}})
        e, r = t + dur, lambda v: round(v, 4)
        two = lambda v: v if isinstance(v, tuple) else (v, v)
        (ax, ay), (bx, by) = two(s[0]), two(s[1])
        b = {'scale': [{'time': r(t), 'x': ax, 'y': ay * flip, 'curve': ease}, {'time': r(e), 'x': bx, 'y': by * flip}]}
        if spin:
            n = max(2, round(dur / spin)); q = lambda k: 1 - (1 - k / n) ** 2
            b['scale'] = [{'time': r(t + dur * k / n), 'x': r((ax + (bx - ax) * q(k)) * (-1) ** k), 'y': r(ay + (by - ay) * q(k)), 'curve': 'stepped'} for k in range(n + 1)]
        if turn: b['rotate'] = [{'time': r(t), 'angle': turn, 'curve': ease}, {'time': r(e), 'angle': 0}]
        if to: b['translate'] = [{'time': r(t), 'x': 0, 'y': 0, 'curve': ease}, {'time': r(e), 'x': to[0] - x, 'y': to[1] - y}]
        a['bones'][name] = b
        c = 'ffffff%02x' % round(255 * peak)
        keys = [{'time': r(t), 'color': 'ffffff00'}, {'time': r(t + fin), 'color': c}]
        if hold > 0: keys.append({'time': r(t + fin + (dur - fin) * hold), 'color': c, 'curve': SOFT})
        keys.append({'time': r(e), 'color': 'ffffff00'})
        a['slots'][name] = {'attachment': [{'time': 0, 'name': None}, {'time': r(max(t, .0001)), 'name': piece}, {'time': r(e), 'name': None}], 'color': keys}

    def event(self, anim, *evs):
        self.anims[anim]['events'] = [{'time': t, 'name': n} for t, n in evs]
        self.events |= {n for _, n in evs}

    def shards(self, anim, t, x, y, n, dist, w=120, seed=0, z=8, dur=.38):
        for k in range(n):
            g = 360 * k / n + 23 * math.sin(k * 2.4 + seed)
            d = dist * (.65 + .35 * math.sin(k * 4.1 + seed) ** 2)
            c, q = math.cos(math.radians(g)), math.sin(math.radians(g))
            self.add(anim, 'manh_gio', t, dur, x + c * d * .2, y + q * d * .2, g, w * (.7 + .5 * math.sin(k * 3.3) ** 2), s=(1.1, .25),
                     to=(x + c * d, y + q * d), z=z, hold=.3)

    def json(self):
        slots = [s for _, _, s in sorted(self.slots, key=lambda v: v[:2])]
        return {'skeleton': {'hash': 'zorofx', 'spine': '3.5.35', 'width': 0, 'height': 0}, 'bones': self.bones, 'slots': slots,
                'skins': {'default': self.skin}, 'events': {n: {} for n in sorted(self.events)}, 'animations': self.anims}


def design():
    f = Fx()
    # 0: trúng đòn đánh thường
    A = 'animation_0'
    f.add(A, 'muc_cong', 0, .34, -40, 0, -62, 520, s=((.7, .5), (1.05, .55)), turn=34, pivot='mid', z=3, peak=.85)
    f.add(A, 'chem_cong', 0, .32, -40, 0, -62, 560, s=((.7, .55), (1.05, .5)), turn=34, z=6)
    f.add(A, 'no_tia', .05, .3, 0, 0, 20, 420, s=(.4, 1.05), z=7, hold=.2)
    f.shards(A, .05, 0, 0, 6, 260, 100, 1)
    f.event(A, (.05, 'hit_1_1_1'))

    # 1: Quỷ Trảm, thi triển. Gốc tọa độ = chân Zoro, mặt quay phải.
    # Xoay hai vòng 0,35-0,95s, mỗi cơn lốc đi dọc một hàng địch (hàng trên +432, giữa 0, dưới -489; cột 1 cách 358, cột 2 cách 700)
    A = 'animation_1'
    f.add(A, 'vong_loc', .02, .40, 0, 25, 0, 720, s=((1.5, .9), (.5, .4)), z=1, fin=.12, hold=.5, ease=SOFT)
    f.add(A, 'quang_sang', .1, .3, 0, 190, 0, 520, s=(1.2, .5), z=2, fin=.12, hold=.6, peak=.7, ease=SOFT)
    for k in range(5):                                          # vệt kiếm cuốn quanh người
        t, fl = .35 + .12 * k, 1 if k % 2 == 0 else -1
        f.add(A, 'muc_cong', t + .02, .22, 15, 205 + 6 * k, 5 * fl, 760 + 40 * k, s=((.7, .30), (1.08, .36)), turn=-34 * fl, flip=-fl, z=2, peak=.75)
        f.add(A, 'chem_cong', t, .22, 15, 205 + 6 * k, 5 * fl, 800 + 40 * k, s=((.7, .34), (1.1, .40)), turn=-34 * fl, flip=-fl, z=6)
    for t, y, z in ((.46, 432, 3), (.60, -489, 11), (.74, 0, 7)):   # hàng dưới nằm lớp trước
        d = 1.52 - t
        f.add(A, 'loc_xoay', t, d, 90, 40, 0, 400, s=(.3, 1.12), to=(930, y - 10), pivot='foot', z=z + 1, fin=.06, hold=.72, ease=[.25, .35, .6, .9], spin=.07)
        f.add(A, 'vong_loc', t + .05, d - .08, 120, 40, 0, 430, s=((.4, .35), (1.15, .6)), to=(930, y), z=z, fin=.06, hold=.7, ease=[.25, .35, .6, .9], spin=.1)
        for k in range(3):
            f.add(A, 'vet_gio', t + .12 + .14 * k, .3, 140 + 230 * k, 60 + (y * .35 * k), math.degrees(math.atan2(y, 840)), 420, s=(1, (.4, .6)), to=(330 + 250 * k, 60 + y * (.3 + .3 * k)), z=z, fin=.05)
    f.event(A, (.4667, 'shakestart_4'), (1.05, 'qishou_11_1_1'), (1.05, 'shakestart_8'))

    # 2: Quỷ Trảm, trúng đòn: ba vết kiếm chồng nhau, ba nhịp sát thương
    A = 'animation_2'
    for k, (t, g) in enumerate(((0, 38), (.09, -38), (.18, 90))):
        f.add(A, 'muc_thang', t + .01, .5 - t, 0, 0, g, 700, 90, s=((.3, 1), (1, .5)), z=3, peak=.9, hold=.5)
        f.add(A, 'dam_thang', t, .42 - t * .6, 0, 0, g, 780, 110, s=((.2, 1.3), (1.05, .25)), z=7, hold=.4)
    f.add(A, 'muc_ban', .18, .34, 0, 0, 15, 430, s=(.5, 1.05), z=2, peak=.8, hold=.15)
    f.add(A, 'no_tia', .18, .34, 0, 0, 0, 500, s=(.35, 1.1), turn=-18, z=8, hold=.25)
    f.shards(A, .18, 0, 0, 9, 380, 140, 2)
    f.event(A, (0, 'hit_11_3_3'), (.09, 'hit_11_3_2'), (.18, 'hit_11_3_1'))

    # 3: Tam Thiên Thế Giới, thi triển: Zoro ở trên không (cao khoảng 290), gồng 0,55-1,1s, quét kiếm 1,14s, sóng phủ cả đội địch
    A = 'animation_3'
    f.add(A, 'vong_loc', .26, .4, 0, 20, 0, 820, s=((.4, .3), (1.5, .7)), z=1, hold=.3)
    for k in range(4): f.add(A, 'vet_gio', .28 + .03 * k, .3, -90 + 60 * k, 60, 90, 420, s=(1, (.6, .5)), to=(-90 + 60 * k, 380), z=2)
    for k in range(5):
        f.add(A, 'vong_loc', .52 + .11 * k, .34, 0, 380 + 45 * (k % 3), 8 * (-1) ** k, 900 - 40 * k, s=((1.25, .9), (.35, .3)), z=2 + 7 * (k % 2), fin=.1, hold=.5, ease=SOFT)
    for k in range(16):
        g = 137.5 * k; c, q = math.cos(math.radians(g)), math.sin(math.radians(g))
        f.add(A, 'manh_gio', .52 + .034 * k, .26, 520 * c, 470 + 430 * q, g + 180, 170, s=(1, .3), to=(-60 + 50 * c, 480 + 40 * q), z=9, fin=.06, ease=SOFT)
    f.add(A, 'quang_sang', .6, .56, -110, 500, 0, 760, s=(.3, 1.15), z=9, fin=.3, hold=.8, peak=.9, ease=SOFT)
    f.add(A, 'no_tia', 1.02, .16, -190, 560, 0, 420, s=(.3, 1), turn=40, z=10, hold=.2)
    for k, (dt, w) in enumerate(((0, 1150), (.03, 930))):          # hai kiếm quét trái sang phải
        f.add(A, 'muc_cong', 1.135 + dt, .3, 10, 440 - 40 * k, -16, w, s=((.8, .62), (1.12, .7)), turn=95, z=3, peak=.85)
        f.add(A, 'chem_cong', 1.12 + dt, .3, 10, 440 - 40 * k, -16, w * 1.05, s=((.8, .66), (1.12, .72)), turn=95, z=8)
    for k, (dt, w, pk) in enumerate(((0, 1500, 1), (.07, 1320, .9), (.14, 1120, .75))):  # sóng kiếm
        t = 1.17 + dt
        f.add(A, 'muc_cong', t + .015, .58 - dt * .5, 120, 400, -97, w * .98, s=((.35, .55), (1.12, 1.0)), to=(1010 - 150 * k, 90), z=4 - k, peak=.9 * pk, hold=.6, ease=[.15, .55, .45, .95])
        f.add(A, 'chem_cong', t, .58 - dt * .5, 150, 400, -97, w, s=((.35, .6), (1.15, .95)), to=(1090 - 150 * k, 90), z=8 - k, peak=pk, hold=.6, ease=[.15, .55, .45, .95])
    for k in range(9):
        y = (432, 0, -489)[k % 3] + 90
        f.add(A, 'vet_gio', 1.27 + .03 * k, .34, 180 + 90 * (k // 3), y + 30 * (k // 3), -3, 640, s=((.6, 1.1), (1.2, .7)), to=(820 + 130 * (k // 3), y), z=3, fin=.05)
    for k in range(10):
        f.add(A, 'manh_gio', 1.24 + .02 * k, .42, 240, 330, -8, 190, s=(1.3, .5), to=(900 + 40 * (k % 4), 560 - 118 * k), z=9)
    f.event(A, (.28, 'shakestart_4'), (1.1667, 'shakestart_10'), (1.4, 'qishou_21_1_1'), (1.4, 'shakestart_12'))

    # 4: Tam Thiên Thế Giới, trúng đòn (tới 9 địch cùng lúc nên giữ gọn): bị sóng cắt ngang rồi nổ
    A = 'animation_4'
    f.add(A, 'dam_thang', 0, .34, 0, 0, -8, 560, 80, s=((.3, 1.2), (1.1, .3)), z=7, hold=.45)
    f.add(A, 'chem_cong', .02, .3, -60, 0, -92, 420, s=((.6, .7), (1.1, .6)), to=(60, 0), z=6)
    f.add(A, 'muc_ban', .26, .34, 0, 0, 0, 400, s=(.45, 1.1), z=1, peak=.85, hold=.2)
    for g in (42, -42): f.add(A, 'dam_thang', .24, .32, 0, 0, g, 600, 90, s=((.2, 1.3), (1.1, .2)), z=8, hold=.3)
    f.add(A, 'no_tia', .26, .32, 0, 0, 10, 480, s=(.3, 1.15), turn=-20, z=9, hold=.2)
    f.shards(A, .28, 0, 0, 6, 320, 130, 3)
    f.event(A, (0, 'hit_21_2_2'), (.26, 'hit_21_2_1'))
    return f.json()


def main(src, targets):
    ims = {}
    for n, (size, ink) in PIECES.items():
        base = os.path.join(src, INK_FROM.get(n, n) + '.png')
        borrow = n in INK_FROM and os.path.isfile(base)
        ims[n] = cutout(base if borrow else os.path.join(src, n + '.png'), size, ink, n in FLAT, borrow)
    W, x, y, row, pos = 2048, 4, 4, 0, {}
    for n, im in sorted(ims.items(), key=lambda v: (-v[1].height, -v[1].width)):
        if x + im.width + 4 > W: x, y, row = 4, y + row + 4, 0
        pos[n] = (x, y); x += im.width + 4; row = max(row, im.height)
    H = y + row + 4
    page = Image.new('RGBA', (W, H))
    for n, im in ims.items(): page.paste(im, pos[n])
    text = f'\nseffect_{ID}.png\nsize: {W},{H}\nformat: RGBA8888\nfilter: Linear,Linear\nrepeat: none\n' + ''.join(
        f'{n}\n  rotate: false\n  xy: {x}, {y}\n  size: {ims[n].width}, {ims[n].height}\n  orig: {ims[n].width}, {ims[n].height}\n  offset: 0, 0\n  index: -1\n'
        for n, (x, y) in pos.items())
    data = json.dumps(design(), ensure_ascii=False, separators=(',', ':'))
    for t in targets:
        base = os.path.join(t, 'res', 'seffect', f'seffect_{ID}')
        os.makedirs(os.path.dirname(base), exist_ok=True)
        page.save(base + '.png')
        for ext, body in (('atlas', text), ('json', data)):
            with open(f'{base}.{ext}', 'w', encoding='utf-8', newline='\n') as f: f.write(body)
        print('đã ghi', base, (W, H))


if __name__ == '__main__':
    if len(sys.argv) < 3: raise SystemExit(__doc__)
    main(sys.argv[1], sys.argv[2:])
