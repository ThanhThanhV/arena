#!/usr/bin/env python3
"""Export HVBV original icons/avatars with Vietnamese names + contact sheets.
Usage: python3 hvbv_extract.py <game/assets dir> <out dir>
Reference only - do NOT copy into static/assets."""
import os, re, sys, shutil, csv, unicodedata
from PIL import Image, ImageDraw, ImageFont

SRC, OUT = sys.argv[1], sys.argv[2]
DATA = os.path.join(SRC, 'src', 'data')
ICON = os.path.join(SRC, 'res', 'icon')


def parse_lua_value(s, i):
    while s[i] in ' \t\r\n,':
        i += 1
    c = s[i]
    if c == '{':
        i += 1; arr = []
        while True:
            while s[i] in ' \t\r\n,':
                i += 1
            if s[i] == '}':
                return arr, i + 1
            v, i = parse_lua_value(s, i); arr.append(v)
    if c in '"\'':
        j = i + 1; buf = []
        while s[j] != c:
            if s[j] == '\\':
                buf.append({'n': '\n'}.get(s[j + 1], s[j + 1])); j += 2
            else:
                buf.append(s[j]); j += 1
        return ''.join(buf), j + 1
    m = re.compile(r'-?[0-9.eE+-]+|[A-Za-z_]+').match(s, i)
    t = m.group(0)
    try:
        v = float(t) if '.' in t else int(t)
    except ValueError:
        v = t
    return v, m.end()


def load_tab(name):
    rows, cols = {}, None
    files = sorted(f for f in os.listdir(DATA) if re.fullmatch(name + r'_\d+\.lua', f))
    for f in files:
        s = open(os.path.join(DATA, f), encoding='utf-8', errors='replace').read()
        for m in re.finditer(name + r'\[(-?\d+)\]\s*=\s*', s):
            try:
                v, _ = parse_lua_value(s, m.end())
            except Exception:
                continue
            k = int(m.group(1))
            if k == -1:
                cols = v
            else:
                rows[k] = v
    return cols, rows


def col(cols, row, name):
    try:
        return row[cols.index(name)]
    except (ValueError, IndexError):
        return None


def safe(name):
    name = unicodedata.normalize('NFC', str(name))
    name = re.sub(r'[^\w\s.\-]', '', name, flags=re.UNICODE).strip()
    return re.sub(r'\s+', ' ', name)[:60] or 'unnamed'


index = []


def export(cat, folder, prefix, names):
    """names: {icon_key(str): label}. Copies every file in folder; labelled ones get the name."""
    src = os.path.join(ICON, folder)
    if not os.path.isdir(src):
        return
    dst = os.path.join(OUT, cat); os.makedirs(dst, exist_ok=True)
    for f in sorted(os.listdir(src)):
        if not f.lower().endswith(('.png', '.jpg')):
            continue
        key = f[len(prefix):].rsplit('.', 1)[0] if f.startswith(prefix) else f.rsplit('.', 1)[0]
        label = names.get(key) or names.get(key.split('_')[0])
        suffix = '' if '_' not in key else ' skin' + key.split('_', 1)[1]
        out = f"{key} {safe(label)}{suffix}.png" if label else f"{key}.png"
        shutil.copyfile(os.path.join(src, f), os.path.join(dst, out))
        index.append((cat, f, out, label or ''))


icols, items = load_tab('TAB_Item')
item_names = {}
for iid, r in items.items():
    ic = col(icols, r, 'Icon')
    if ic:
        item_names.setdefault(str(ic), col(icols, r, 's_Name'))
hcols, heroes = load_tab('TAB_Hero')
hero_names = {str(hid * 10 + 1): f"{col(hcols, r, 's_Name')} ({col(hcols, r, 's_HeroTypeShow')})" for hid, r in heroes.items()}
hero_names.update({str(hid): col(hcols, r, 's_Name') for hid, r in heroes.items()})
scols, skills = load_tab('TAB_Skill')
skill_names = {}
for sid, r in skills.items():
    ic = col(scols, r, 'Icon')
    if ic:
        skill_names.setdefault(str(ic), re.sub(r'\s+[IVX]+$', '', str(col(scols, r, 's_Name') or '')))

export('items', 'Item', 'item_', item_names)
export('items_small', 'ItemSmall', 'itemsmall_', item_names)
export('hero_head', 'HeroHead', 'herohead_', hero_names)
export('hero_round_head', 'HeroRoundHead', 'heroroundhead_', hero_names)
export('hero_reward_head', 'HeroRewardHead', 'herorewardhead_', hero_names)
export('hero_see', 'HeroSee', 'herosee_', hero_names)
export('hero_draw', 'HeroDraw', 'herodraw_', hero_names)
export('skill', 'Skill', 'skill_', skill_names)
for folder in ['HeadFrame', 'Magic', 'Treasure', 'Race', 'Role', 'HeroQuality', 'Support', 'BigMove', 'Honor', 'Box']:
    export(folder.lower(), folder, folder.lower() + '_', item_names)

# talent chips (ItemType 9001) + matching skill icons in one folder
tdir = os.path.join(OUT, 'talent_chips'); os.makedirs(tdir, exist_ok=True)
for iid, r in sorted(items.items()):
    if col(icols, r, 'ItemType') == 9001:
        p = os.path.join(ICON, 'Item', f"item_{col(icols, r, 'Icon')}.png")
        if os.path.exists(p):
            shutil.copyfile(p, os.path.join(tdir, f"{iid} {safe(col(icols, r, 's_Name'))}.png"))
for sid, r in sorted(skills.items()):
    ic = col(scols, r, 'Icon')
    if isinstance(ic, int) and 9001 <= ic <= 9099 and col(scols, r, 'Level') == 1:
        p = os.path.join(ICON, 'Skill', f"skill_{ic}.png")
        if os.path.exists(p):
            shutil.copyfile(p, os.path.join(tdir, f"skill {ic} {safe(skill_names.get(str(ic), ''))}.png"))

with open(os.path.join(OUT, 'index.csv'), 'w', newline='', encoding='utf-8-sig') as fh:
    w = csv.writer(fh); w.writerow(['category', 'original_file', 'exported_file', 'name']); w.writerows(index)


def sheet(cat, cell=96, cols=12, maxn=240):
    d = os.path.join(OUT, cat)
    files = sorted(f for f in os.listdir(d) if f.endswith('.png'))
    pages = [files[i:i + maxn] for i in range(0, len(files), maxn)]
    try:
        font = ImageFont.truetype('arial.ttf', 11)
    except OSError:
        font = ImageFont.load_default()
    for pi, page in enumerate(pages):
        rows = (len(page) + cols - 1) // cols
        im = Image.new('RGB', (cols * cell, rows * (cell + 26)), (40, 40, 48))
        dr = ImageDraw.Draw(im)
        for k, f in enumerate(page):
            x, y = (k % cols) * cell, (k // cols) * (cell + 26)
            try:
                ic = Image.open(os.path.join(d, f)).convert('RGBA'); ic.thumbnail((cell - 8, cell - 8))
                im.paste(ic, (x + (cell - ic.width) // 2, y + 2 + (cell - 8 - ic.height) // 2), ic)
            except Exception:
                pass
            dr.text((x + 3, y + cell - 4), f[:-4][:16], fill=(230, 230, 230), font=font)
            dr.text((x + 3, y + cell + 9), f[:-4][16:32], fill=(180, 180, 180), font=font)
        os.makedirs(os.path.join(OUT, '_sheets'), exist_ok=True)
        im.save(os.path.join(OUT, '_sheets', f"{cat}_{pi + 1}.png"))


for cat in sorted(os.listdir(OUT)):
    if os.path.isdir(os.path.join(OUT, cat)) and not cat.startswith('_'):
        sheet(cat)
print('exported', len(index), 'files;', 'talent chips', len(os.listdir(tdir)))
