#!/usr/bin/env python3
"""Export HVBV Cocos Studio layouts (.csb) to JSON + PNG textures for the local UI pack.
Usage: python3 -I csb_export.py <game assets dir> <pack dir> Name.csb [...]
Output (all gitignored, local only):
  <pack>/ui/layouts/<Name>.json   node tree (top-left DOM-friendly values kept in cocos units)
  <pack>/ui/tex/<key>.png         every texture referenced (sprite-frame cut out of its atlas)
  <pack>/ui/extra/quality_bg_N.png quality frames used by item cells
"""
import os, re, sys, json

ASSETS, PACK = sys.argv[1], sys.argv[2]
NAMES = [a for a in sys.argv[3:] if a.endswith('.csb')]
sys.argv = [sys.argv[0], ASSETS, '/tmp/csb_unused']
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, 'csb_render.py'), encoding='utf-8').read().split("\nif __name__ == '__main__':")[0]
exec(compile(_src, 'csb_render.py', 'exec'))  # FB, load_csb, load_res_image, ...

UI = os.path.join(PACK, 'ui')
TEX = os.path.join(UI, 'tex')
LAY = os.path.join(UI, 'layouts')
os.makedirs(TEX, exist_ok=True)
os.makedirs(LAY, exist_ok=True)
_tex_done = {}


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
            cx, cy, cw, ch = node['capins']
            o['s9'] = [int(cy), int(max(0, t['iw'] - cx - cw)), int(max(0, t['ih'] - cy - ch)), int(cx)]  # top right bottom left
            if node.get('s9size') and node['s9size'][0] > 0:
                o['w'], o['h'] = round(node['s9size'][0], 1), round(node['s9size'][1], 1)
    if node.get('text') is not None:
        o['t'] = node['text']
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
    for f in ('common_39.png', 'common_41.png', 'common_103.png', 'common_124.png', 'common_125.png', 'ui_shopcentre_3.png', 'ui_shopcentre_4.png', 'ui_shopcentre_5.png'):
        export_tex({'path': f, 'plist': None, 'type': 1})
    for a in (2, 3, 4, 5, 102, 103, 104, 105, 106, 108, 109, 110, 111):
        export_tex({'path': f'icon/UIAttribute/attribute_{a}.png', 'plist': None, 'type': 0})


def main():
    for name in NAMES:
        root = load_csb(name)
        js = to_json(root)
        with open(os.path.join(LAY, name.replace('.csb', '.json')), 'w', encoding='utf-8') as fh:
            json.dump(js, fh, ensure_ascii=False, separators=(',', ':'))
        print('layout', name)
    export_quality_frames()
    print('textures', sum(1 for v in _tex_done.values() if v), 'missing', [k for k, v in _tex_done.items() if not v][:20])


main()
