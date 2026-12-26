#!/usr/bin/env python3
"""Tách dữ liệu và tài sản của một tướng mới từ bản APK mới hơn, thêm vào bộ assets cũ.

Không sửa bảng gốc: mỗi bảng ghi ra file riêng TAB_<Tên>_<heroId>.lua, các script xuất tự nạp cùng TAB_<Tên>_1.lua.
Bảng mới có thêm cột so với bản cũ thì cắt về đúng số cột cũ; bảng đánh số thứ tự (Trigger, ElevateStar...)
được đổi khóa để không đè dòng cũ.

Usage: hvbv_hero_patch.py <assets APK mới> <assets cũ> <heroId> [<assets cũ thứ hai>...]
"""
import os, re, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lua2py import load_tab

# Bảng có khóa chỉ là số thứ tự: đổi khóa thành heroId * 1000 + n
INDEXED = {'TAB_Trigger', 'TAB_BreakThrough', 'TAB_DuelAssistance', 'TAB_ElevateStar', 'TAB_StarModel',
           'TAB_NationalHero', 'TAB_ExclusiveGrade', 'TAB_WishTotal'}


def lua(v):
    if isinstance(v, list):
        return '{' + ','.join(lua(x) for x in v) + '}'
    if isinstance(v, str):
        return '"' + v.replace('\\', '\\\\').replace('"', '\\"') + '"'
    if v is None:
        return 'nil'
    if isinstance(v, bool):
        return str(v).lower()
    return str(v)


def pick(new, hid):
    """{bảng: {khóa: dòng}} của tướng."""
    h = str(hid)
    t = lambda n: load_tab(new, n)[1]
    own = lambda k: str(k).startswith(h) and len(str(k)) >= len(h)
    excl = lambda k: str(k).startswith('1' + h)
    out = {
        'TAB_Hero': {hid: t('TAB_Hero')[hid]},
        'TAB_Biography': {k: v for k, v in t('TAB_Biography').items() if k == hid},
        'TAB_HeroFavorGift': {k: v for k, v in t('TAB_HeroFavorGift').items() if k == hid},
        'TAB_Item': {k: v for k, v in t('TAB_Item').items() if k in (hid, 1600000 + hid)},
        'TAB_RoleHead': {k: v for k, v in t('TAB_RoleHead').items() if str(k)[:len(h)] == h},
        'TAB_RoleModel': {k: v for k, v in t('TAB_RoleModel').items() if str(k)[:len(h)] == h},
        'TAB_EffectShow': {k: v for k, v in t('TAB_EffectShow').items() if own(k)},
    }
    for name in ('TAB_Skill', 'TAB_Buffer', 'TAB_Effect', 'TAB_EffectPerfor'):
        size = {'TAB_Skill': 7}.get(name, 8)
        out[name] = {k: v for k, v in t(name).items()
                     if (own(k) and len(str(k)) == size) or (excl(k) and len(str(k)) == size + 1)}
    out['TAB_Trigger'] = {k: v for k, v in t('TAB_Trigger').items()
                          if (own(v[0]) and len(str(v[0])) == 8) or (excl(v[0]) and len(str(v[0])) == 9)}
    for name in ('TAB_BreakThrough', 'TAB_DuelAssistance', 'TAB_ElevateStar', 'TAB_StarModel', 'TAB_NationalHero'):
        out[name] = {k: v for k, v in t(name).items() if v[0] == hid}
    out['TAB_WishTotal'] = {k: v for k, v in t('TAB_WishTotal').items() if v[2] == hid}
    out['TAB_Exclusive'] = {k: v for k, v in t('TAB_Exclusive').items() if v[3] == hid}
    out['TAB_ExclusiveGrade'] = {k: v for k, v in t('TAB_ExclusiveGrade').items() if v[0] in out['TAB_Exclusive']}
    return {k: v for k, v in out.items() if v}


def block_end(s, i):
    depth = 0
    for j in range(i, len(s)):
        depth += {'{': 1, '}': -1}.get(s[j], 0)
        if depth == 0:
            return j + 1
    raise ValueError('ngoặc không khớp')


def main(new, hid, targets):
    data = pick(os.path.join(new, 'src', 'data'), hid)
    files = [os.path.relpath(os.path.join(d, f), new) for d, _, fs in os.walk(os.path.join(new, 'res')) for f in fs
             if re.search(rf'(?<!\d){hid}\d*(_\d+)?\.', f)
             or f in {f'herounique_{p}{w}.png' for w in data.get('TAB_Exclusive', {}) for p in ('', 'r_')}]
    cfg = open(os.path.join(new, 'src', 'animation_config.lua'), encoding='utf-8').read()
    at = cfg.find(f'[{hid}1]={{')
    anchor = cfg[at:block_end(cfg, cfg.index('{', at))] if at >= 0 else ''
    for target in targets:
        tab = os.path.join(target, 'src', 'data')
        for name, rows in data.items():
            header, old = load_tab(tab, name)
            if header is None:
                raise SystemExit(f'{target}: thiếu bảng {name}')
            path = os.path.join(tab, f'{name}_{hid}.lua')
            _, base = (header, old) if not os.path.exists(path) else (header, {k: v for k, v in old.items() if k // 1000 != hid})
            lines = []
            for n, (k, v) in enumerate(sorted(rows.items()), 1):
                key = hid * 1000 + n if name in INDEXED else k
                if key in base and not os.path.exists(path):
                    raise SystemExit(f'{name}[{key}] đã có trong bảng cũ')
                lines.append(f'{name}[{key}] = {lua(v[:len(header)])}')
            with open(path, 'w', encoding='utf-8', newline='\n') as f:
                f.write(f'{name} = {name} or {{}}\n' + '\n'.join(lines) + '\n')
        if anchor:
            with open(os.path.join(target, 'src', f'animation_config_{hid}.lua'), 'w', encoding='utf-8', newline='\n') as f:
                f.write('local animation_config = {' + anchor + '}\nreturn animation_config\n')
        copied = 0
        for rel in files:
            dst = os.path.join(target, rel)
            if not os.path.exists(dst):
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copyfile(os.path.join(new, rel), dst)
                copied += 1
        print(target, {k: len(v) for k, v in data.items()}, 'tài sản:', len(files), 'chép mới:', copied)


if __name__ == '__main__':
    main(sys.argv[1], int(sys.argv[3]), [sys.argv[2], *sys.argv[4:]])
