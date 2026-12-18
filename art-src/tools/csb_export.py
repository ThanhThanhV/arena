#!/usr/bin/env python3
"""Export HVBV Cocos Studio layouts (.csb) to JSON + PNG textures for the local UI pack.
Usage: python3 -I csb_export.py <game assets dir> <pack dir> Name.csb [...]
Output (all gitignored, local only):
  <pack>/ui/layouts/<Name>.json   node tree (top-left DOM-friendly values kept in cocos units)
  <pack>/ui/tex/<key>.png         every texture referenced (sprite-frame cut out of its atlas)
  <pack>/ui/extra/quality_bg_N.png quality frames used by item cells
"""
import os, re, sys, json, shutil

ASSETS, PACK = sys.argv[1], sys.argv[2]
NAMES = [a for a in sys.argv[3:] if a.endswith('.csb')]
sys.argv = [sys.argv[0], ASSETS, '/tmp/csb_unused']
_here = os.path.dirname(os.path.abspath(__file__))
if _here not in sys.path:
    sys.path.insert(0, _here)
_src = open(os.path.join(_here, 'csb_render.py'), encoding='utf-8').read().split("\nif __name__ == '__main__':")[0]
exec(compile(_src, 'csb_render.py', 'exec'))  # FB, load_csb, load_res_image, ...

# Tải bảng dịch gốc TAB_Describe (khớp UIBase.lua:394-400: ref:getTag() -> g_getStrById(tag))
_DESCRIBE = {}
try:
    from lua2py import load_tab as _load_tab
    _data_dir = os.path.join(ASSETS, 'src', 'data')
    if os.path.isdir(_data_dir):
        _dh, _dr = _load_tab(_data_dir, 'TAB_Describe')
        if _dh and _dr:
            _col = _dh.index('s_Describe_cn') if 's_Describe_cn' in _dh else 0
            _DESCRIBE = {k: v[_col] for k, v in _dr.items() if isinstance(v[_col], str)}
except Exception:
    _DESCRIBE = {}

_STATIC_ZH_FALLBACK = {
    '攻击': 'Công', '生命': 'HP', '防御': 'Thủ', '速度': 'Tốc độ',
    '属性:': 'Thuộc tính:', '属性': 'Thuộc tính', '在线': 'Online',
    '可解锁': 'Có thể mở', '联盟战': 'Chiến Bang', '确认': 'Xác nhận',
    '取消': 'Hủy', '暂无排名': 'Chưa có hạng', '技能描述': 'Mô tả kỹ năng',
    '技能名称': 'Tên kỹ năng', '英雄名称': 'Tên anh hùng', '英雄名字': 'Tên anh hùng',
    '玩家名字': 'Người chơi', '道具名称': 'Vật phẩm', '地图名字': 'Bản đồ',
}

UI = os.path.join(PACK, 'ui')
TEX = os.path.join(UI, 'tex')
LAY = os.path.join(UI, 'layouts')
FNT = os.path.join(UI, 'fnt')
os.makedirs(TEX, exist_ok=True)
os.makedirs(LAY, exist_ok=True)
os.makedirs(FNT, exist_ok=True)
_tex_done = {}
_fnt_seen = set()


def tex_key(res):
    p = (res.get('path') or '').replace('\\', '/')
    k = re.sub(r'[^A-Za-z0-9_.-]+', '_', p.rsplit('.', 1)[0]).strip('_').lower()
    return k or 'unnamed'


def export_tex(res):
    if not res or not res.get('path'):
        return None
    key = tex_key(res)
    if key in _tex_done:
        return _tex_done[key]
    img = load_res_image(res)
    if img is None:
        _tex_done[key] = None
        return None
    img.save(os.path.join(TEX, key + '.png'))
    _tex_done[key] = {'f': key + '.png', 'iw': img.width, 'ih': img.height}
    return _tex_done[key]


# extra option fields not parsed by csb_render (re-read here)
def enrich(fb_cache, node):
    return node


def to_json(node, inline_depth=0):
    if node['cls'] == 'ProjectNode' and node.get('project') and inline_depth < 4:
        try:
            sub = load_csb(os.path.basename(node['project']).replace('.csd', '.csb'))
            out = to_json(sub, inline_depth + 1)
            out.update({'c': 'Node', 'n': node.get('name', ''), 'x': node['pos'][0], 'y': node['pos'][1],
                        'sx': node['scale'][0], 'sy': node['scale'][1], 'v': node.get('visible', True)})
            return out
        except Exception:
            pass
    o = {'c': node['cls'], 'n': node.get('name', '')}
    px, py = node.get('pos', (0, 0))
    w, h = node.get('size', (0, 0))
    ax, ay = node.get('anchor', (0, 0))
    o.update({'x': round(px, 1), 'y': round(py, 1), 'w': round(w, 1), 'h': round(h, 1), 'ax': round(ax, 3), 'ay': round(ay, 3)})
    sx, sy = node.get('scale', (1, 1))
    if (sx, sy) != (1, 1):
        o['sx'], o['sy'] = round(sx, 3), round(sy, 3)
    rot = node.get('rot', (0, 0))
    if rot and abs(rot[0]) > 0.01:
        o['r'] = round(rot[0], 2)
    if not node.get('visible', True):
        o['v'] = False
    if node.get('alpha', 255) != 255:
        o['a'] = node['alpha']
    col = node.get('color', (255, 255, 255, 255))
    if tuple(col[1:]) != (255, 255, 255):
        o['col'] = '#%02x%02x%02x' % tuple(col[1:])
    fx, fy = node.get('flip', (False, False))
    if fx: o['fx'] = 1
    if fy: o['fy'] = 1
    t = export_tex(node.get('res'))
    if t:
        o['img'] = t['f']
        o['iw'], o['ih'] = t['iw'], t['ih']
        if node['cls'] == 'Sprite' and (w == 0 or h == 0):
            o['w'], o['h'] = t['iw'], t['ih']
        if node.get('s9') and node.get('capins'):
            if node.get('s9size') and node['s9size'][0] > 0:
                o['w'], o['h'] = round(node['s9size'][0], 1), round(node['s9size'][1], 1)
            cx, cy, cw, ch = node['capins']
            if cw <= 0 and ch <= 0:
                cx, cy, cw, ch = t['iw'] / 3.0, t['ih'] / 3.0, t['iw'] / 3.0, t['ih'] / 3.0
            s_top = int(max(0, round(cy)))
            s_right = int(max(0, round(t['iw'] - cx - cw)))
            s_bottom = int(max(0, round(t['ih'] - cy - ch)))
            s_left = int(max(0, round(cx)))
            if node['cls'] == 'Button':
                need_s9 = (o['w'] > t['iw'] + 1.5) or (o['h'] > t['ih'] + 1.5)
            else:
                need_s9 = abs(o['w'] - t['iw']) > 1.5 or abs(o['h'] - t['ih']) > 1.5
            valid_s9 = (s_left + s_right) < min(t['iw'], o['w']) and (s_top + s_bottom) < min(t['ih'], o['h'])
            if need_s9 and valid_s9 and (s_top or s_right or s_bottom or s_left):
                o['s9'] = [s_top, s_right, s_bottom, s_left]  # top right bottom left
    if node.get('fnt'):
        fk = os.path.splitext(os.path.basename(node['fnt']))[0].lower()
        if fk:
            o['fnt'] = fk
            _fnt_seen.add(node['fnt'])
    if node.get('text') is not None:
        raw_t = node['text']
        if node['cls'] == 'Text':
            tag = node.get('tag') or 0
            nm = node.get('name') or ''
            is_numeric_placeholder = bool(re.fullmatch(r'[\d.,/:+\-\s]+', (raw_t or '').strip()))
            if raw_t == '%s级开启':
                raw_t = _DESCRIBE.get(7, 'Lv %s mở')
            elif tag and tag in _DESCRIBE and not nm.endswith('_star_lv') and not is_numeric_placeholder:
                raw_t = _DESCRIBE[tag]
            elif raw_t in _STATIC_ZH_FALLBACK:
                raw_t = _STATIC_ZH_FALLBACK[raw_t]
        o['t'] = raw_t
        o['fs'] = node.get('fontsize', 20)
        if 'kuhei' in (node.get('font') or ''): o['ff'] = 'k'
        if node.get('halign'): o['ha'] = node['halign']
        if node.get('valign'): o['va'] = node['valign']
        if node.get('custom'): o['wrap'] = 1
        if node.get('outline') and node['outline'][0]:
            oc, osz = node['outline']
            o['ol'] = ['#%02x%02x%02x' % tuple(oc[1:]), osz]
        if node.get('shadow'):
            o['sh'] = '#%02x%02x%02x' % tuple(node['shadow'][1:])
    if node.get('ignore'):
        o['ig'] = 1
    if node['cls'] == 'LoadingBar':
        o['pct'] = node.get('percent', 100)
    if node['cls'] == 'CheckBox':
        ct = export_tex(node.get('cross'))
        if ct: o['cross'] = ct['f']
        if node.get('checked'): o['on'] = 1
    if node['cls'] == 'Panel' and node.get('colortype', 0) == 1 and node.get('bgcolor'):
        a_, r_, g_, b_ = node['bgcolor']
        # Bỏ qua màu giữ chỗ mặc định (150,200,255) của trình soạn thảo Cocos Studio
        if (r_, g_, b_) != (150, 200, 255):
            o['bg'] = 'rgba(%d,%d,%d,%.3f)' % (r_, g_, b_, node.get('bgopacity', 255) / 255)
    kids = [to_json(c, inline_depth) for c in node['children']]
    if kids:
        o['ch'] = kids
    return o


# ảnh code gốc nạp lúc chạy (loadTexture) nên không nằm trong .csb
RUNTIME_FRAMES = ['common_135.png', 'common_184.png', 'common_5.png', 'common_38.png', 'common_194.png',
                  'common_320.png', 'common_131.png', 'common_229.png', 'common_42.png', 'common_43.png',
                  'common_9.png', 'common_10.png', 'common_11.png', 'common_99.png', 'common_367.png', 'common_368.png']


def export_quality_frames():
    for i in range(0, 9):
        export_tex({'path': f'quality_bg_{i}.png', 'plist': None, 'type': 1})
    for f in RUNTIME_FRAMES:
        export_tex({'path': f, 'plist': None, 'type': 1})
    for q in range(1, 7):
        export_tex({'path': f'icon/TipsQuality/tipsquality_bg_{q}.png', 'plist': None, 'type': 0})
        export_tex({'path': f'icon/TipsQuality/tipsquality_{q}.png', 'plist': None, 'type': 0})
    for f in ('common_28.png', 'common_29.png', 'common_30.png', 'common_31.png',
              'common_39.png', 'common_41.png', 'common_103.png', 'common_124.png', 'common_125.png',
              'ui_shopcentre_3.png', 'ui_shopcentre_4.png', 'ui_shopcentre_5.png',
              'ui_towerrace_1.png', 'ui_towerrace_2.png', 'ui_towerrace_3.png', 'ui_towerrace_4.png', 'ui_towerrace_5.png'):
        export_tex({'path': f, 'plist': None, 'type': 1})
    for a in (2, 3, 4, 5, 102, 103, 104, 105, 106, 108, 109, 110, 111, 112, 120):
        export_tex({'path': f'icon/UIAttribute/attribute_{a}.png', 'plist': None, 'type': 0})


def export_bmfonts():
    bm_path = os.path.join(FNT, 'bmfonts.json')
    bm = json.load(open(bm_path, encoding='utf-8')) if os.path.exists(bm_path) else {}
    for rel in sorted(_fnt_seen):
        fp = os.path.join(ASSETS, 'res', rel.replace('/', os.sep))
        if not os.path.exists(fp):
            continue
        fk = os.path.splitext(os.path.basename(fp))[0].lower()
        page_file = ''
        lh = 32
        chars = {}
        for line in open(fp, encoding='utf-8', errors='ignore'):
            if line.startswith('common '):
                m = re.search(r'lineHeight=(\d+)', line)
                if m: lh = int(m.group(1))
            elif line.startswith('page '):
                m = re.search(r'file="([^"]+)"', line)
                if m: page_file = m.group(1)
            elif line.startswith('char '):
                kv = dict(re.findall(r'(\w+)=(-?\d+)', line))
                if 'id' in kv:
                    ch = chr(int(kv['id']))
                    chars[ch] = [int(kv.get('x', 0)), int(kv.get('y', 0)), int(kv.get('width', 0)),
                                 int(kv.get('height', 0)), int(kv.get('xoffset', 0)),
                                 int(kv.get('yoffset', 0)), int(kv.get('xadvance', kv.get('width', 0)))]
        if page_file and chars:
            src_png = os.path.join(os.path.dirname(fp), page_file)
            if os.path.exists(src_png):
                shutil.copy2(src_png, os.path.join(FNT, page_file))
                max_h = max((c[3] for c in chars.values()), default=lh)
                bm[fk] = {'img': page_file, 'lh': max(lh, max_h), 'chars': chars}
    if bm:
        with open(bm_path, 'w', encoding='utf-8') as fh:
            json.dump(bm, fh, ensure_ascii=False, separators=(',', ':'))
        print('bmfonts', sorted(bm.keys()))


def main():
    for name in NAMES:
        root = load_csb(name)
        js = to_json(root)
        with open(os.path.join(LAY, name.replace('.csb', '.json')), 'w', encoding='utf-8') as fh:
            json.dump(js, fh, ensure_ascii=False, separators=(',', ':'))
        print('layout', name)
    export_quality_frames()
    export_bmfonts()
    print('textures', sum(1 for v in _tex_done.values() if v), 'missing', [k for k, v in _tex_done.items() if not v][:20])


main()
