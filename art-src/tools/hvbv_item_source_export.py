#!/usr/bin/env python3
"""Xuất nguồn nhận vật phẩm (TAB_Item.u_SourceID + TAB_Source) → static/classic/data/original-item-sources.json.

Chạy ở thư mục gốc dự án:  python3 art-src/tools/hvbv_item_source_export.py [thư mục chứa TAB_*.lua]
Kèm nguồn bổ sung: món đang bán ở các tiệm đã mở trong game nhưng TAB_Item không ghi (quy ước Q49).
"""
import glob
import json
import re
import sys

SRC = sys.argv[1] if len(sys.argv) > 1 else 'src/main/java/com/academy/arena/game/assets/src/data'
DATA = 'src/main/resources/static/classic/data/'

# Tiệm có giao diện → (tên thẻ, tab của UIShopCentre)
SHOPS = {1: ('Tiệm Tinh Linh', 'spirit'), 2: ('Tiệm Vật Phẩm', 'item'), 3: ('Tiệm Điều Trả', 'hero'),
         5: ('Tiệm Đấu Trường', 'arena'), 6: ('Tiệm Guild', 'contrib'), 7: ('Tiệm Tầm Bảo', 'lucky'), 8: ('Tiệm Bậc', 'rank'),
         14: ('Tiệm Võ Đạo', 'sever'), 19: ('Tiệm Triệu Hồi', 'summon'), 23: ('Tiệm Tấn Công', 'boss'),
         9001: ('Tiệm Vật Liệu Hiếm', 'rare')}
# Nguồn gốc đã trỏ tới đúng tiệm đó → không thêm lần nữa
SAME = {1: {20, 21}, 3: {19}, 5: {8}, 6: {58}, 7: {23}, 8: {60}, 14: {339}, 19: {7, 148}, 23: {32}}
EXTRA = {
    9101: ('Ain Grande', 'Vượt ải Ain Grande trong Thần Khí', 12, [1192, 1193, 1198]),
    9102: ('Shop Đặc Biệt', 'Gói vật phẩm tự chọn', 11, [1054]),
    9103: ('Tầm Bảo', 'Có tỉ lệ nhận khi Tầm Bảo', 11, [1010, 1024]),
    9104: ('Hảo Cảm', 'Mua ngay lúc tặng quà cho Anh Hùng', 11, list(range(1201, 1216))),
    9105: ('Lì Xì Guild', 'Phát lì xì trong Guild', 5, [8011]),
    9106: ('Giải Vô Địch', 'Like Top 3 mỗi ngày', 4, [8036]),
}


def fields(line):
    m = re.match(r'\w+\[(\d+)\] = \{(.*)\}\s*$', line)
    if not m:
        return None
    out, depth, quoted, cur, prev = [], 0, False, '', ''
    for ch in m[2]:
        if ch == '"' and prev != '\\':
            quoted = not quoted
        if not quoted:
            depth += (ch == '{') - (ch == '}')
            if ch == ',' and depth == 0:
                out.append(cur)
                cur, prev = '', ch
                continue
        cur += ch
        prev = ch
    return int(m[1]), out + [cur]


def table(name):
    rows = {}
    for path in sorted(glob.glob(f'{SRC}/{name}_[0-9]*.lua')):
        with open(path, encoding='utf-8') as fh:
            for line in fh:
                row = fields(line)
                if row:
                    rows[row[0]] = row[1]
    return rows


def main():
    text = lambda s: s.strip().strip('"').strip()
    items, src = table('TAB_Item'), table('TAB_Source')
    links = {}
    for i, v in items.items():
        if v[6] == '5001':  # tướng: original-hero-getaway.json
            continue
        ids = [int(x) for x in re.findall(r'\d+', v[11]) if int(x) in src]
        if ids:
            links[i] = list(dict.fromkeys(ids))
    used = {s for ids in links.values() for s in ids}
    sources = {}
    for i in sorted(used):
        v = src[i]
        ui = re.search(r"DlgWithName\('(\w*)'", v[5])
        arg = re.search(r'(?:_type|shopId|picture)\s*=\s*(\d+)', v[5])
        sources[i] = {'name': text(v[0]), 'desc': text(v[1]), 'icon': int(v[2]), 'hot': int(v[4]),
                      'ui': ui[1] if ui else '', 'arg': int(arg[1]) if arg else 0, 'lv': int(v[9])}

    goods = json.load(open(DATA + 'original-shop-extras.json', encoding='utf-8'))['goods']
    goods += json.load(open(DATA + 'rare-material-shop.json', encoding='utf-8'))['goods']
    for g in goods:
        shop, item = g['groupId'], g['itemId']
        if shop not in SHOPS or item not in items or items[item][6] == '5001':
            continue
        have = links.setdefault(item, [])
        sid = 10000 + shop
        if sid in have or SAME.get(shop, set()) & set(have):
            continue
        have.append(sid)
        name, tab = SHOPS[shop]
        sources[sid] = {'name': name, 'desc': 'Mua bằng tiền tệ của tiệm', 'icon': 11, 'hot': 0, 'ui': 'shop', 'tab': tab, 'lv': 1}
    for sid, (name, desc, icon, ids) in EXTRA.items():
        for item in ids:
            links.setdefault(item, []).append(sid)
        if ids:
            sources[sid] = {'name': name, 'desc': desc, 'icon': icon, 'hot': 1, 'ui': str(sid), 'lv': 1}

    names = {}
    for i in sorted(links):
        names.setdefault(text(items[i][0]).lower(), i)
    out = {'schemaVersion': 1, 'sourceFiles': ['TAB_Item_*.lua', 'TAB_Source_1.lua'],
           'sources': sources, 'items': links, 'names': names}
    with open(DATA + 'original-item-sources.json', 'w', encoding='utf-8') as fh:
        json.dump(out, fh, ensure_ascii=False, separators=(',', ':'))
    print(len(sources), 'nguồn,', len(links), 'vật phẩm,', len(names), 'tên')


if __name__ == '__main__':
    main()
