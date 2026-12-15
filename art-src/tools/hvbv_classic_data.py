#!/usr/bin/env python3
"""Sinh dữ liệu cho client "classic" (tái hiện bản gốc HVBV) từ APK đã giải nén.

Đầu vào : <game>/assets (chứa src/data/TAB_*.lua và res/sanim)
Đầu ra  : <pack>/classic/heroes.json  (chỉ dùng cục bộ — thư mục pack đã gitignore)

python3 -I hvbv_classic_data.py C:/Users/ADMIN/Downloads/game/assets src/main/resources/static/assets/hvbv-pack
"""
import json
import os
import re
import sys

GAME, PACK = sys.argv[1], sys.argv[2]
DATA = os.path.join(GAME, 'src', 'data')
SANIM = os.path.join(GAME, 'res', 'sanim')


def lua_value(tok):
    tok = tok.strip()
    if tok.startswith('"'):
        return tok[1:-1]
    try:
        return int(tok)
    except ValueError:
        try:
            return float(tok)
        except ValueError:
            return tok


def split_top(body):
    """Tách các phần tử cấp cao nhất của một bảng Lua {a,"b",{c,d}}."""
    out, depth, cur, q = [], 0, '', False
    for ch in body:
        if ch == '"':
            q = not q
        if not q:
            if ch == '{':
                depth += 1
            elif ch == '}':
                depth -= 1
            elif ch == ',' and depth == 0:
                out.append(cur)
                cur = ''
                continue
        cur += ch
    if cur.strip():
        out.append(cur)
    return out


def load_tab(name):
    rows = {}
    header = None
    for fn in sorted(os.listdir(DATA)):
        if not re.match(rf'TAB_{name}_\d+\.lua$', fn):
            continue
        for line in open(os.path.join(DATA, fn), encoding='utf-8'):
            m = re.match(rf'TAB_{name}\[(-?\d+)\] = \{{(.*)\}}\s*$', line)
            if not m:
                continue
            vals = split_top(m.group(2))
            if m.group(1) == '-1':
                header = [lua_value(v) for v in vals]
            else:
                rows[int(m.group(1))] = vals
    return header, rows


header, heroes = load_tab('Hero')
col = {h: i for i, h in enumerate(header)}
sanims = {f[len('sanim_'):-len('.json')] for f in os.listdir(SANIM) if f.startswith('sanim_') and f.endswith('.json')}

out = []
for hid, v in sorted(heroes.items()):
    def g(k):
        i = col.get(k)
        return lua_value(v[i]) if i is not None and i < len(v) else None
    base = str(hid * 10 + 1)
    models = sorted(s for s in sanims if s == base or s.startswith(base + '_'))
    if not models:
        continue
    out.append({
        'id': hid,
        'name': g('s_Name'),
        'desc': g('s_Describe'),
        'race': g('HeroRace'),
        'type': g('HeroType'),
        'typeInfo': g('s_HeroTypeInfo'),
        'typeShow': g('s_HeroTypeShow'),
        'star': g('InitialStar'),
        'quality': g('Quality'),
        'models': ['sanim_' + m for m in models],
    })

os.makedirs(os.path.join(PACK, 'classic'), exist_ok=True)
json.dump({'version': 1, 'heroes': out}, open(os.path.join(PACK, 'classic', 'heroes.json'), 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)
print('heroes with spine:', len(out), '/', len(heroes))

# Nút chức năng ở Sảnh / Thành Chính (UIMainHome, UICity): tên hiển thị, cấp mở, màn gốc
oh, orows = load_tab('OpenShow')
oc = {h: i for i, h in enumerate(oh)}
funcs = []
for fid, v in sorted(orows.items()):
    def go(k):
        i = oc.get(k)
        return lua_value(v[i]) if i is not None and i < len(v) else None
    parms = re.findall(r'-?\d+', v[oc['u_OpenParms']]) if 'u_OpenParms' in oc else []
    funcs.append({'id': fid, 'name': go('s_Name'), 'btn': go('s_BtnName'), 'type': go('Type'),
                  'openLv': int(parms[0]) if parms else 1, 'ui': go('s_UiName'), 'icon': go('s_Icon')})
json.dump({'version': 1, 'functions': funcs}, open(os.path.join(PACK, 'classic', 'openshow.json'), 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)
print('open-show functions:', len(funcs))
