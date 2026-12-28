#!/usr/bin/env python3
"""Thêm khớp gối và cổ chân cho rig chibi Zoro (sanim_115151), làm lại dáng chân của mọi động tác.

Dáng khai báo bằng vị trí bàn chân và hông trong POSES; góc đùi / cẳng / giày tự tính để bàn chân đứng đúng chỗ.
Đọc rig CŨ (chân một mảnh) trong <nguồn>, ghi rig mới. Không đụng tay, đầu, thân và mốc sự kiện.

Usage: uv run --with pillow python art-src/tools/zoro_rig_legs.py <thư mục rig cũ> <assets> [<assets thứ hai>]
"""
import copy, json, math, os, re, sys
from PIL import Image, ImageChops, ImageDraw

ID = 'sanim_115151'
# điểm khớp theo pixel của mảnh chân gốc: gối, cổ giày; r = bán kính phần chồng ở gối
LEGS = {'front': dict(knee=(104, 108), ankle=(107, 158), r=37, cut=151), 'back': dict(knee=(66, 118), ankle=(50, 174), r=37, cut=166)}
PELVIS_Y = 122
REST = ((0, 0), (44, 48.5, 0), (-42, 45, 0))
# thời điểm: (hông x, y), (chân trước x, y, góc giày), (chân sau x, y, góc giày). Góc âm = nhón gót, dương = hếch mũi
POSES = {
    'holdon': [(0, *REST), (.6, (0, -8), *REST[1:]), (1.2, *REST)],
    'move': [(0, (0, -8), (58, 52, 14), (-52, 64, -42)), (.1, (0, 4), (2, 48.5, 0), (8, 86, -34)), (.2, (0, -8), (-50, 66, -42), (40, 50, 12)),
             (.3, (0, 4), (12, 92, -30), (-4, 45, 0)), (.4, (0, -8), (58, 52, 14), (-52, 64, -42))],
    'go': [(0, (0, 0), (52, 74, 8), (-50, 62, -42)), (.15, (14, 14), (74, 88, 10), (-40, 76, -48)), (.3, (0, 0), (52, 74, 8), (-50, 62, -42))],
    'linkg': [(0, *REST), (.12, (0, -12), *REST[1:])],
    'back': [(0, (0, -6), *REST[1:]), (.14, (-12, 34), (16, 94, 12), (-46, 84, -24)), (.28, *REST)],
    'linkb': [(0, (0, -12), *REST[1:]), (.14, *REST)],
    'att': [(0, *REST), (.1, (-26, -14), (32, 48.5, 0), (-58, 45, 0)), (.18, (62, -16), (118, 48.5, 0), (-6, 58, -36)),
            (.45, (50, -14), (112, 48.5, 0), (-6, 56, -32)), (.56, (22, -4), (70, 58, 6), (-26, 48, -8)), (.66, *REST)],
    # Quỷ Trảm: lấy đà, xoay hai vòng 0,35-0,95s phóng 3 cơn lốc, đáp xuống
    'skill': [(0, *REST), (.25, (-26, -30), (16, 48.5, 0), (-72, 45, 0)), (.36, (8, 10), (40, 84, 6), (0, 50, -12)), (.95, (16, 12), (48, 86, 6), (6, 51, -12)),
              (1.04, (56, -24), (112, 48.5, 0), (-10, 57, -40)), (1.3, (54, -22), (112, 48.5, 0), (-10, 57, -40)), (1.45, (22, -2), (70, 60, 6), (-24, 48, -8)), (1.6, *REST)],
    # Tam Thiên Thế Giới: bật lên không, gồng 0,6-1,1s, quét hai kiếm trái sang phải ở 1,17s, rơi xuống khụy gối
    'ultimateskill': [(0, *REST), (.28, (-8, -36), (38, 48.5, 0), (-52, 45, 0)), (.52, (0, 236), (40, 290, -16), (-24, 276, -46)), (.75, (-6, 290), (34, 350, 8), (-40, 344, -36)),
                      (1.1, (-12, 298), (28, 360, 10), (-46, 352, -38)), (1.2, (18, 286), (62, 338, -6), (-44, 346, -54)), (1.45, (24, 268), (66, 322, -8), (-36, 326, -50)),
                      (1.75, (20, -36), (68, 48.5, 0), (-44, 56, -38)), (2.1, (20, -32), (68, 48.5, 0), (-44, 56, -38)), (2.35, (8, -4), (52, 54, 4), (-40, 46, -4)), (2.6, *REST)],
    'behit': [(0, *REST), (.1, (-38, -4), (12, 60, 20), (-76, 45, 0)), (.34, *REST)],
    'win': [(0, *REST), (.25, (0, 28), (34, 96, 12), (-38, 86, -28)), (.5, (0, -8), *REST[1:]), (.65, *REST), (1, *REST)],
    'stop': [(0, *REST)], 'shihua': [(0, *REST)], 'black': [(0, *REST)],
}
# tay, thân, đầu, tà áo của hai chiêu: xương -> [(thời điểm, góc)]
TURN = (.35, .95, 2)  # xoay người: từ, đến, số vòng
BODY = {
    'skill': {'torso': [(0, 0), (.25, 16), (.36, -6), (.95, -6), (1.04, -24), (1.3, -20), (1.6, 0)],
              'head': [(0, 0), (.25, -10), (.36, 4), (.95, 4), (1.04, 16), (1.3, 14), (1.6, 0)],
              'arm_front': [(0, 0), (.25, 84), (.36, -26), (.95, -26), (1.04, -78), (1.3, -66), (1.6, 0)],
              'arm_back': [(0, 0), (.25, -50), (.36, 44), (.95, 44), (1.04, 74), (1.3, 64), (1.6, 0)],
              'coat_back': [(0, 0), (.25, 14), (.36, -46), (.95, -50), (1.04, -36), (1.3, -28), (1.6, 0)]},
    'ultimateskill': {'torso': [(0, 0), (.28, 14), (.52, -8), (.75, 16), (1.1, 24), (1.18, -26), (1.45, -22), (1.75, -20), (2.1, -18), (2.6, 0)],
                      'head': [(0, 0), (.28, -10), (.52, 10), (.75, -8), (1.1, -14), (1.18, 16), (1.45, 12), (1.75, 14), (2.1, 12), (2.6, 0)],
                      'arm_front': [(0, 0), (.28, -40), (.52, 60), (.75, 122), (1.1, 138), (1.18, -58), (1.45, -70), (1.75, -62), (2.1, -56), (2.6, 0)],
                      'arm_back': [(0, 0), (.28, 40), (.52, 10), (.75, 14), (1.1, 26), (1.18, -146), (1.45, -156), (1.75, -128), (2.1, -100), (2.6, 0)],
                      'coat_back': [(0, 0), (.28, 12), (.52, 30), (.75, -10), (1.1, -18), (1.18, -44), (1.45, 24), (1.75, 34), (2.1, 8), (2.6, 0)]},
}
EVENTS = {'skill': [(0, 'faqi_11'), (1.55, 'back')], 'ultimateskill': [(0, 'faqi_21'), (2.55, 'back')]}
# gục: hông xoay ngang, chân co (góc cộng thêm: đùi, cẳng, giày)
FALL = {'front': (14, -30, 8), 'back': (4, -22, 6)}


def split(im, g):
    """Cắt mảnh chân thành đùi, cẳng, giày; mỗi khớp chồng lên nhau một hình tròn để gập không hở."""
    w, h = im.size
    (kx, ky), (ax, ay), r = g['knee'], g['ankle'], g['r']

    def keep(draw_fn):
        m = Image.new('L', (w * 4, h * 4)); draw_fn(ImageDraw.Draw(m)); m = m.resize((w, h), Image.LANCZOS)
        out = im.copy(); out.putalpha(ImageChops.multiply(im.getchannel('A'), m)); return out
    b = lambda x0, y0, x1, y1: [v * 4 for v in (x0, y0, x1, y1)]
    disc = b(kx - r, ky - r, kx + r, ky + r)
    thigh = keep(lambda d: (d.rectangle(b(0, 0, w, ky), fill=255), d.ellipse(disc, fill=255)))
    shin = keep(lambda d: (d.rectangle(b(0, ky, w, g['cut'] + 3), fill=255), d.ellipse(disc, fill=255)))
    boot = keep(lambda d: d.rectangle(b(0, g['cut'], w, h), fill=255))
    ext = Image.new('RGBA', (w * 4, h * 4)); ImageDraw.Draw(ext).ellipse(b(ax - 21, ay - 25, ax + 21, ay + 13), fill=(46, 46, 48, 255))
    under = ext.resize((w, h), Image.LANCZOS); under.alpha_composite(boot)
    return thigh, shin, under


def smooth(u): return u * u * (3 - 2 * u)


def sample(keys, t):
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            u = smooth((t - a[0]) / (b[0] - a[0]))
            return [tuple(p + (q - p) * u for p, q in zip(x, y)) for x, y in zip(a[1:], b[1:])]
    return list(keys[-1][1:])


def main(src, targets):
    rig = json.load(open(os.path.join(src, ID + '.json'), encoding='utf-8'))
    if any(b['name'] == 'shin_front' for b in rig['bones']): raise SystemExit('Rig nguồn đã có khớp gối; cần rig cũ (chân một mảnh)')
    text = open(os.path.join(src, ID + '.atlas'), encoding='utf-8').read()
    page = Image.open(os.path.join(src, ID + '.png')).convert('RGBA')
    regions = {m[1]: page.crop((int(m[2]), int(m[3]), int(m[2]) + int(m[4]), int(m[3]) + int(m[5])))
               for m in re.finditer(r'(\w+)\n\s*rotate: false\n\s*xy: (\d+), (\d+)\n\s*size: (\d+), (\d+)', text)}
    skin = rig['skins']['default']
    bones = {b['name']: b for b in rig['bones']}
    geo = {}
    for side, g in LEGS.items():
        leg, at = 'leg_' + side, skin['leg_' + side]['leg_' + side]
        s, (w, h) = at['scaleX'], (at['width'], at['height'])
        loc = lambda p: (at['x'] + (p[0] - w / 2) * s, at['y'] - (p[1] - h / 2) * s)
        k, a = loc(g['knee']), loc(g['ankle'])
        d2 = (a[0] - k[0], a[1] - k[1])
        geo[side] = dict(hip=(bones[leg]['x'], bones[leg]['y']), l1=math.hypot(*k), a1=math.atan2(k[1], k[0]), l2=math.hypot(*d2), a2=math.atan2(d2[1], d2[0]))
        parts = split(regions.pop(leg), g)
        for name, im in zip((leg, 'shin_' + side, 'boot_' + side), parts): regions[name] = im
        i = rig['bones'].index(bones[leg])
        rig['bones'][i + 1:i + 1] = [{'name': 'shin_' + side, 'parent': leg, 'x': round(k[0], 2), 'y': round(k[1], 2)},
                                     {'name': 'boot_' + side, 'parent': 'shin_' + side, 'x': round(d2[0], 2), 'y': round(d2[1], 2)}]
        for name, o in (('shin_' + side, k), ('boot_' + side, a)):
            skin[name] = {name: {**at, 'x': round(at['x'] - o[0], 2), 'y': round(at['y'] - o[1], 2)}}
        j = next(n for n, v in enumerate(rig['slots']) if v['name'] == leg)
        rig['slots'][j:j] = [{'name': n, 'bone': n, 'attachment': n} for n in ('boot_' + side, 'shin_' + side)]
    bones = {b['name']: b for b in rig['bones']}
    bones['pelvis']['y'] = PELVIS_Y

    worst = [0]
    def solve(side, pelvis, foot):
        q = geo[side]
        dx, dy = foot[0] - pelvis[0] - q['hip'][0], foot[1] - (PELVIS_Y + pelvis[1]) - q['hip'][1]
        d = math.hypot(dx, dy); r_ = d / (q['l1'] + q['l2']); worst[0] = max(worst[0], r_)
        d = min(max(d, abs(q['l1'] - q['l2']) + .5), q['l1'] + q['l2'] - .05)
        base, off = math.atan2(dy, dx), math.acos((q['l1'] ** 2 + d * d - q['l2'] ** 2) / (2 * q['l1'] * d))
        t = base + off                                         # gối luôn gập về phía trước mặt
        kx, ky = q['l1'] * math.cos(t), q['l1'] * math.sin(t)
        u = math.atan2(d * math.sin(base) - ky, d * math.cos(base) - kx)
        deg = lambda r: (math.degrees(r) + 180) % 360 - 180
        th, sh = deg(t - q['a1']), deg(u - q['a2'])
        return th, deg(math.radians(sh - th)), deg(math.radians(foot[2] - sh))

    rest = {s: solve(s, REST[0], REST[1 + i]) for i, s in enumerate(LEGS)}
    names = lambda s: ('leg_' + s, 'shin_' + s, 'boot_' + s)
    for s in LEGS:
        for n, v in zip(names(s), rest[s]): bones[n]['rotation'] = round(v, 2)
    for anim, body in rig['animations'].items():
        bs = body.setdefault('bones', {})
        for s in LEGS: bs.pop('leg_' + s, None)
        if anim in POSES:
            keys = POSES[anim]; end = keys[-1][0]
            times = sorted({round(k[0], 4) for k in keys} | {round(i / 30, 4) for i in range(int(end * 30) + 1)})
            tracks = {n: [] for s in LEGS for n in names(s)}; hip = []
            for t in times:
                p, *feet = sample(keys, t)
                hip.append({'time': t, 'x': round(p[0], 2), 'y': round(p[1], 2)})
                for s, f in zip(LEGS, feet):
                    for n, v, r in zip(names(s), solve(s, p, f), rest[s]): tracks[n].append({'time': t, 'angle': round((v - r + 180) % 360 - 180, 2)})
            if len(keys) > 1: bs['pelvis'] = {**bs.get('pelvis', {}), 'translate': hip}
            if len(keys) > 1 and any(h['x'] for h in hip): bs['shadow_bone'] = {'translate': [{'time': h['time'], 'x': h['x'], 'y': 0} for h in hip]}
            if len(keys) > 1: bs.update({n: {'rotate': v} for n, v in tracks.items()})
        if anim in BODY:
            for n, ks in BODY[anim].items(): bs[n] = {'rotate': [{'time': t, 'angle': v, 'curve': [.3, 0, .5, 1]} for t, v in ks]}
            body['events'] = [{'time': t, 'name': n} for t, n in EVENTS[anim]]
            body.pop('slots', None)
        if anim == 'skill':
            t0, t1, n = TURN; m = 36
            bs['pelvis']['scale'] = [{'time': 0, 'x': 1, 'y': 1}] + [{'time': round(t0 + (t1 - t0) * k / m, 4), 'x': round(math.copysign(min(1, .5 + abs(math.cos(2 * math.pi * n * k / m))), math.cos(2 * math.pi * n * k / m)), 3), 'y': 1} for k in range(m + 1)]
        if anim == 'ultimateskill':
            bs['shadow_bone'] = {**bs.get('shadow_bone', {}), 'scale': [{'time': h['time'], 'x': round(1 - max(0, h['y']) / 620, 3), 'y': round(1 - max(0, h['y']) / 620, 3)} for h in bs['pelvis']['translate']]}
        if anim == 'death':
            for s in LEGS:
                for n, v in zip(names(s), FALL[s]): bs[n] = {'rotate': [{'time': 0, 'angle': 0}, {'time': .45, 'angle': v}]}
        sl = body.get('slots', {})
        for s in LEGS:
            if 'leg_' + s in sl:
                for n in names(s)[1:]: sl[n] = copy.deepcopy(sl['leg_' + s])
    print('chân duỗi nhiều nhất: %.0f%% chiều dài' % (worst[0] * 100))

    order = sorted(regions, key=lambda n: (-regions[n].height, n)); W, x, y, row, pos = 1024, 8, 8, 0, {}
    for n in order:
        im = regions[n]
        if x + im.width + 8 > W: x, y, row = 8, y + row + 8, 0
        pos[n] = (x, y); x += im.width + 8; row = max(row, im.height)
    H = y + row + 8
    out = Image.new('RGBA', (W, H))
    for n in order: out.paste(regions[n], pos[n])
    atlas = f'\n{ID}.png\nsize: {W},{H}\nformat: RGBA8888\nfilter: Linear,Linear\nrepeat: none\n' + ''.join(
        f'{n}\n  rotate: false\n  xy: {pos[n][0]}, {pos[n][1]}\n  size: {regions[n].width}, {regions[n].height}\n  orig: {regions[n].width}, {regions[n].height}\n  offset: 0, 0\n  index: -1\n' for n in order)
    data = json.dumps(rig, ensure_ascii=False, separators=(',', ':'))
    for t in targets:
        base = os.path.join(t, 'res', 'sanim', ID); os.makedirs(os.path.dirname(base), exist_ok=True)
        out.save(base + '.png')
        for ext, body in (('atlas', atlas), ('json', data)):
            with open(f'{base}.{ext}', 'w', encoding='utf-8', newline='\n') as f: f.write(body)
        print('đã ghi', base, (W, H))


if __name__ == '__main__':
    if hasattr(sys.stdout, 'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
    if len(sys.argv) < 3: raise SystemExit(__doc__)
    main(sys.argv[1], sys.argv[2:])
