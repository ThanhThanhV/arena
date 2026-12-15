#!/usr/bin/env python3
"""Sinh <pack>/classic/effects.json: hiệu ứng chiêu thức gốc (TAB_EffectPerfor) cho từng tướng.

PerforID của tướng = heroId*1000 + 10 (đánh thường) / 110 (kỹ năng) / 310 (tuyệt kỹ), skin dùng 30/130/330.
Mỗi mục: st/so = StartEffectType/Offset, start = [[seffectId, z, animIdx]...], ht = HitEffectType,
hit = [seffectId, z, animIdx] | null, move/off = WhetherMove/SkillOffset, sc/sf = StartEffectCorrect/Start_Flip, dark, big (cắt cảnh tuyệt kỹ), scene = u_SceneEffectId, sm/sof = di chuyển/lệch cảnh.
Chỉ dùng cục bộ (pack đã gitignore).

python3 -I hvbv_classic_effects.py C:/Users/ADMIN/Downloads/game/assets src/main/resources/static/assets/hvbv-pack
"""
import json
import os
import re
import sys

GAME, PACK = sys.argv[1], sys.argv[2]
DATA = os.path.join(GAME, 'src', 'data')
SEFFECT = os.path.join(GAME, 'res', 'seffect')


def parse(s):
    """Bảng Lua literal → Python (chỉ số, chuỗi, bảng lồng)."""
    s = s.strip()
    js = re.sub(r'\{', '[', s)
    js = re.sub(r'\}', ']', js)
    return json.loads(js)


def load_tab(name):
    rows, header = {}, None
    for fn in sorted(os.listdir(DATA)):
        if not re.match(rf'TAB_{name}_\d+\.lua$', fn):
            continue
        for line in open(os.path.join(DATA, fn), encoding='utf-8'):
            m = re.match(rf'TAB_{name}\[(-?\d+)\] = (\{{.*\}})\s*$', line)
            if not m:
                continue
            try:
                v = parse(m.group(2))
            except ValueError:
                continue
            if m.group(1) == '-1':
                header = v
            else:
                rows[int(m.group(1))] = v
    return header, rows


header, perf = load_tab('EffectPerfor')
c = {h: i for i, h in enumerate(header)}
have = {f[len('seffect_'):-len('.json')] for f in os.listdir(SEFFECT) if f.startswith('seffect_') and f.endswith('.json')}


def ok(e):
    return isinstance(e, list) and len(e) >= 3 and str(e[0]) in have


def entry(pid):
    r = perf.get(pid)
    if not r:
        return None
    g = lambda k: r[c[k]]
    start = [e[:3] for e in g('u_StartEffect') if ok(e)]
    hit = g('u_HitEffect')
    scene = [e[:3] for e in g('u_SceneEffectId') if ok(e)]
    return {
        'st': g('StartEffectType'), 'so': g('StartEffectOffset'), 'start': start,
        'ht': g('HitEffectType'), 'hit': hit[:3] if ok(hit) else None,
        'move': g('WhetherMove'), 'off': g('SkillOffset'), 'sc': g('StartEffectCorrect'), 'sf': g('Start_Flip'), 'dark': g('Dark'), 'big': g('BigMove'),
        'orb': g('OrbType'), 'orbId': g('OrbEffect'),
        'scene': scene, 'sm': g('SceneEffectWhetherMove'), 'sof': g('SceneEffectIdOffset'), 'srev': g('SceneReversal'),
    }


heroes = json.load(open(os.path.join(PACK, 'classic', 'heroes.json'), encoding='utf-8'))['heroes']
out = {'basic': entry(1001)}
for h in heroes:
    hid = h['id']
    e = {k: entry(hid * 1000 + n) for k, n in (('att', 10), ('skill', 110), ('ult', 310))}
    e = {k: v for k, v in e.items() if v}
    if e:
        out[str(hid)] = e
path = os.path.join(PACK, 'classic', 'effects.json')
json.dump(out, open(path, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(path, len(out) - 1, 'tướng')
