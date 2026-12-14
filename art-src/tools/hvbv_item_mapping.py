#!/usr/bin/env python3
"""Build item_mapping.html + item_mapping.csv from HVBV original data.
Usage: python3 -I hvbv_item_mapping.py <hvbv_extract.py> <game/assets> <hvbv_original out dir>
Needs hvbv_extract.py to have been run first (uses index.csv + exported icons)."""
import sys, os, re, csv, json, collections, html

extract_src = open(sys.argv[1], encoding='utf-8').read().split("index = []")[0]
extract_src = extract_src.replace("SRC, OUT = sys.argv[1], sys.argv[2]", "SRC = sys.argv[2]; OUT = sys.argv[3]")
exec(extract_src)  # gives load_tab, col, DATA, ICON

icols, items = load_tab('TAB_Item')
dcols, drops = load_tab('TAB_Drop')

# icon key -> relative exported path (priority order of folders)
prio = ['items', 'items_small', 'treasure', 'hero_head', 'support', 'headframe', 'honor', 'magic', 'race', 'box', 'skill']
icon_map = {}
with open(os.path.join(OUT, 'index.csv'), encoding='utf-8-sig') as fh:
    rows = list(csv.DictReader(fh))
for cat in prio:
    for r in rows:
        if r['category'] != cat:
            continue
        key = r['exported_file'].split(' ', 1)[0].rsplit('.', 1)[0]
        icon_map.setdefault((cat, key), f"{cat}/{r['exported_file']}")


def find_icon(iid, ic, itype):
    keys = [str(ic)] if ic else []
    if itype == 5001 and ic:
        keys.append(str(ic) + '1')
    for k in keys:
        for cat in prio:
            if (cat, k) in icon_map:
                return icon_map[(cat, k)]
    return ''


def clean(s):
    s = str(s or '')
    s = re.sub(r'\{([^{}]*)\}', r'\1', s)
    s = re.sub(r'#[0-9A-Fa-f]{6}|\$\d+\?', '', s)
    return s.replace('\\n', '\n').strip()


def name_of(i):
    r = items.get(i)
    return col(icols, r, 's_Name') if r else f'#{i}'


drop_groups = collections.defaultdict(list)
for r in drops.values():
    drop_groups[col(dcols, r, 'DropID')].append(r)


def drop_text(did):
    out = []
    groups = collections.defaultdict(list)
    for r in drop_groups.get(did, []):
        groups[col(dcols, r, 'DropGroupID')].append(r)
    for g, rs in sorted(groups.items()):
        tot = sum((col(dcols, r, 'Weight') or 0) for r in rs) or 1
        parts = []
        for r in rs:
            lo, hi = col(dcols, r, 'MinDropNum'), col(dcols, r, 'MaxDropNum')
            n = f"{lo}" if lo == hi else f"{lo}–{hi}"
            w = (col(dcols, r, 'Weight') or 0) / tot * 100
            pct = '' if len(rs) == 1 else f" ({w:.3g}%)"
            parts.append(f"{name_of(col(dcols, r, 'DropItemID'))} ×{n}{pct}")
        out.append(('Nhóm ' + str(g) + ': ' if len(groups) > 1 else '') + '; '.join(parts))
    return '\n'.join(out)


def group_of(itype, td, name):
    if itype == 9001:
        return 'Thiên Phú (Chip)'
    if itype == 7001 or 'Ấn Ký' in (td or '') or 'Ấn Ký' in (name or '') or itype == 8028:
        return 'Ấn Ký'
    if itype in (3001, 3002) or re.search(r'\b(Túi|Hộp|Rương|Bao)\b', name or ''):
        return 'Túi / Hộp / Quà'
    return 'Khác'


QUAL = {1: 'Trắng', 2: 'Lục', 3: 'Lam', 4: 'Tím', 5: 'Cam', 6: 'Đỏ', 7: 'Đỏ+'}
data = []
for iid, r in sorted(items.items()):
    name = col(icols, r, 's_Name') or ''
    itype = col(icols, r, 'ItemType')
    td = (col(icols, r, 's_TypeDesc') or '').replace('\xa0', ' ')
    q = col(icols, r, 'Quality')
    contents = []
    gift = col(icols, r, 'u_GiftItem') or []
    gift_list = [g for g in gift if isinstance(g, list) and g]
    if gift_list:
        pick = 'Chọn 1 trong: ' if itype == 3002 else 'Nhận: '
        contents.append(pick + '; '.join(f"{name_of(g[0])}" + (f" ×{g[1]}" if len(g) > 1 and g[1] != 1 else '') for g in gift_list))
    did = col(icols, r, 'DropID')
    if did:
        t = drop_text(did)
        if t:
            contents.append('Ngẫu nhiên:\n' + t)
    dec = col(icols, r, 'u_Decompose') or []
    dec_t = '; '.join(f"{name_of(d[0])} ×{d[1]}" for d in dec if isinstance(d, list) and len(d) >= 2)
    data.append({
        'id': iid, 'name': name, 'type': td, 'itype': itype, 'q': q, 'ql': QUAL.get(q, str(q)),
        'desc': clean(col(icols, r, 's_Describe')), 'use': clean(col(icols, r, 's_UseDesc')),
        'contents': '\n'.join(contents), 'dec': dec_t, 'sell': col(icols, r, 'SellPrice') or 0,
        'group': group_of(itype, td, name), 'icon': find_icon(iid, col(icols, r, 'Icon'), itype),
    })

with open(os.path.join(OUT, 'item_mapping.csv'), 'w', newline='', encoding='utf-8-sig') as fh:
    w = csv.writer(fh)
    w.writerow(['ID', 'Tên', 'Nhóm', 'Loại (gốc)', 'ItemType', 'Phẩm chất', 'Mô tả', 'Công dụng', 'Nội dung túi/hộp', 'Phân giải/Bán ra', 'Giá bán', 'File icon'])
    for d in data:
        w.writerow([d['id'], d['name'], d['group'], d['type'], d['itype'], d['ql'], d['desc'], d['use'], d['contents'], d['dec'], d['sell'], d['icon']])

page = """<!DOCTYPE html><html lang="vi"><head><meta charset="utf-8"><title>HVBV – Bảng tra vật phẩm gốc</title>
<style>
:root{--bg:#16161c;--card:#202029;--line:#2e2e3a;--tx:#e8e8ee;--mut:#9a9aab;--acc:#e0b54a}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--tx);font:14px/1.45 system-ui,Segoe UI,Arial,sans-serif}
header{position:sticky;top:0;z-index:2;background:#111116ee;backdrop-filter:blur(6px);padding:12px 16px;border-bottom:1px solid var(--line)}
h1{margin:0 0 8px;font-size:18px}h1 small{color:var(--mut);font-weight:400;font-size:12px;margin-left:8px}
.bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.tab{border:1px solid var(--line);background:var(--card);color:var(--tx);padding:6px 12px;border-radius:999px;cursor:pointer}
.tab.on{background:var(--acc);color:#111;border-color:var(--acc);font-weight:600}
input,select{background:var(--card);color:var(--tx);border:1px solid var(--line);border-radius:8px;padding:6px 10px}
input{min-width:240px}#count{color:var(--mut);margin-left:auto}
table{width:100%;border-collapse:collapse}th,td{padding:8px 10px;border-bottom:1px solid var(--line);vertical-align:top;text-align:left}
th{color:var(--mut);font-weight:500;font-size:12px;position:sticky;top:96px;background:var(--bg)}
td.ic{width:84px}td.ic img{width:72px;height:72px;object-fit:contain;border-radius:10px;border:2px solid var(--qc,#555);background:#0c0c10}
.noimg{width:72px;height:72px;border-radius:10px;border:2px dashed #444;display:grid;place-items:center;color:#666;font-size:11px}
.nm{font-weight:600;font-size:15px}.id{color:var(--mut);font-size:12px}.ty{display:inline-block;margin-top:4px;font-size:11px;padding:1px 8px;border-radius:999px;background:#2b2b38;color:#c9c9d6}
.ds,.ct{white-space:pre-line}.ct{color:#cfe3c4;font-size:13px}.us{color:var(--acc);font-size:12px;margin-top:4px}.dc{color:var(--mut);font-size:12px;margin-top:4px}
.q1{--qc:#9a9a9a}.q2{--qc:#4caf50}.q3{--qc:#3f8ee8}.q4{--qc:#a35ee8}.q5{--qc:#f0a030}.q6{--qc:#e84848}.q7{--qc:#ff4f8a}
.ql{font-size:11px;color:var(--qc)}
</style></head><body>
<header><h1>Học Viện Bá Vương – Bảng tra vật phẩm gốc<small>Chỉ dùng tham khảo nội bộ · __N__ vật phẩm</small></h1>
<div class="bar" id="tabs"></div>
<div class="bar" style="margin-top:8px"><input id="q" placeholder="Tìm theo tên, ID, mô tả…"><select id="type"><option value="">Mọi loại (gốc)</option></select><span id="count"></span></div></header>
<table><thead><tr><th>Icon</th><th style="width:220px">Tên / ID</th><th>Mô tả</th><th style="width:34%">Nội dung túi / hộp · Phân giải</th></tr></thead><tbody id="tb"></tbody></table>
<script>
const D=__DATA__;
const groups=['Tất cả','Thiên Phú (Chip)','Ấn Ký','Túi / Hộp / Quà','Khác'];let g='Tất cả';
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const tabs=document.getElementById('tabs');
groups.forEach(x=>{const b=document.createElement('button');b.className='tab'+(x===g?' on':'');b.textContent=x+' ('+(x==='Tất cả'?D.length:D.filter(d=>d.group===x).length)+')';b.onclick=()=>{g=x;[...tabs.children].forEach(c=>c.classList.toggle('on',c===b));render()};tabs.appendChild(b)});
const sel=document.getElementById('type');[...new Set(D.map(d=>d.type))].sort().forEach(t=>{const o=document.createElement('option');o.value=t;o.textContent=t||'(trống)';sel.appendChild(o)});
function row(d){const img=d.icon?`<img loading="lazy" src="${esc(encodeURI(d.icon))}" alt="">`:'<div class="noimg">không icon</div>';
return `<tr class="q${d.q}"><td class="ic">${img}</td><td><div class="nm">${esc(d.name)}</div><div class="id">ID ${d.id} · ItemType ${d.itype}</div><div class="ql">● ${esc(d.ql)}</div><span class="ty">${esc(d.type)}</span></td>
<td><div class="ds">${esc(d.desc)}</div>${d.use?`<div class="us">Công dụng: ${esc(d.use)}</div>`:''}</td>
<td><div class="ct">${esc(d.contents)}</div>${d.dec?`<div class="dc">Phân giải/bán: ${esc(d.dec)}</div>`:''}</td></tr>`}
function render(){const q=document.getElementById('q').value.trim().toLowerCase(),t=sel.value;
const L=D.filter(d=>(g==='Tất cả'||d.group===g)&&(!t||d.type===t)&&(!q||(d.name+' '+d.id+' '+d.desc+' '+d.contents).toLowerCase().includes(q)));
document.getElementById('tb').innerHTML=L.map(row).join('');document.getElementById('count').textContent=L.length+' kết quả'}
document.getElementById('q').oninput=render;sel.onchange=render;render();
</script></body></html>"""
page = page.replace('__N__', str(len(data))).replace('__DATA__', json.dumps(data, ensure_ascii=False).replace('</', '<\\/'))
open(os.path.join(OUT, 'item_mapping.html'), 'w', encoding='utf-8').write(page)
c = collections.Counter(d['group'] for d in data)
print('items', len(data), dict(c), 'no icon', sum(1 for d in data if not d['icon']))
