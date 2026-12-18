#!/usr/bin/env python3
"""Render Cocos Studio 2.x binary layouts (.csb, FlatBuffers) to PNG — reference only.
Usage: python3 -I csb_render.py <assets dir> <out dir> <Name.csb> [more.csb ...]
         --dump   print node tree instead of/as well as rendering
"""
import os, re, sys, struct, plistlib
from PIL import Image, ImageDraw, ImageFont

ASSETS, OUT = sys.argv[1], sys.argv[2]
ARGS = [a for a in sys.argv[3:] if not a.startswith('--')]
DUMP = '--dump' in sys.argv


# ---------------- minimal flatbuffers reader ----------------
class FB:
    def __init__(self, buf):
        self.b = buf

    def u32(self, o): return struct.unpack_from('<I', self.b, o)[0]
    def i32(self, o): return struct.unpack_from('<i', self.b, o)[0]
    def u16(self, o): return struct.unpack_from('<H', self.b, o)[0]
    def f32(self, o): return struct.unpack_from('<f', self.b, o)[0]

    def root(self): return self.u32(0)

    def field(self, t, idx):
        """absolute offset of field idx in table at t, or None"""
        vt = t - self.i32(t)
        vlen = self.u16(vt)
        p = 4 + 2 * idx
        if p >= vlen:
            return None
        off = self.u16(vt + p)
        return t + off if off else None

    def table(self, t, idx):
        o = self.field(t, idx)
        return None if o is None else o + self.u32(o)

    def string(self, t, idx):
        o = self.table(t, idx)
        if o is None:
            return None
        n = self.u32(o)
        return self.b[o + 4:o + 4 + n].decode('utf-8', 'replace')

    def vector(self, t, idx):
        o = self.table(t, idx)
        if o is None:
            return []
        n = self.u32(o)
        return [o + 4 + 4 * i + self.u32(o + 4 + 4 * i) for i in range(n)]

    def scalar(self, t, idx, fmt, default):
        o = self.field(t, idx)
        return default if o is None else struct.unpack_from('<' + fmt, self.b, o)[0]

    def struct_at(self, t, idx, fmt):
        o = self.field(t, idx)
        return None if o is None else struct.unpack_from('<' + fmt, self.b, o)


# WidgetOptions field indices (CSParseBinary.fbs)
W_NAME, W_ROT, W_VISIBLE, W_ALPHA, W_TAG, W_POS, W_SCALE, W_ANCHOR, W_COLOR, W_SIZE, W_FLIPX, W_FLIPY = 0, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13


def read_res(fb, t):
    if t is None:
        return None
    return {'path': fb.string(t, 0), 'plist': fb.string(t, 1), 'type': fb.scalar(t, 2, 'i', 0)}


# per-class option layouts: (resource field indices to try, text field index, scale9 info)
CLASS_RES = {
    'Sprite': ([1], None), 'ImageView': ([1], None), 'Button': ([1], 5), 'Panel': ([1], None),
    'ScrollView': ([1], None), 'ListView': ([1], None), 'PageView': ([1], None),
    'Text': ([], 4), 'TextBMFont': ([1], 2), 'TextAtlas': ([1], 2), 'CheckBox': ([1], None),
    'LoadingBar': ([1], None), 'Slider': ([1], None), 'TextField': ([], None),
}


def parse_node(fb, t, depth=0):
    cls = fb.string(t, 0) or ''
    children = fb.vector(t, 1)
    opts = fb.table(t, 2)
    data = fb.table(opts, 0) if opts is not None else None
    node = {'cls': cls, 'children': [], 'res': None, 'text': None, 'name': '', 'project': None}
    if data is not None:
        # Node/SingleNode/Layer: data chính là WidgetOptions; lớp khác: field 0 = widgetOptions/nodeOptions
        w = data if cls in ('Node', 'SingleNode', 'Layer', 'GameNode', 'Scene', '') else fb.table(data, 0)
        if w is not None:
            node['name'] = fb.string(w, W_NAME) or ''
            node['visible'] = bool(fb.scalar(w, W_VISIBLE, 'B', 1))
            node['alpha'] = fb.scalar(w, W_ALPHA, 'B', 255)
            node['tag'] = fb.scalar(w, W_TAG, 'i', 0)
            node['pos'] = fb.struct_at(w, W_POS, 'ff') or (0.0, 0.0)
            node['scale'] = fb.struct_at(w, W_SCALE, 'ff') or (1.0, 1.0)
            node['anchor'] = fb.struct_at(w, W_ANCHOR, 'ff') or (0.0, 0.0)
            node['color'] = fb.struct_at(w, W_COLOR, 'BBBB') or (255, 255, 255, 255)
            node['size'] = fb.struct_at(w, W_SIZE, 'ff') or (0.0, 0.0)
            node['rot'] = fb.struct_at(w, W_ROT, 'ff') or (0.0, 0.0)
            node['flip'] = (bool(fb.scalar(w, W_FLIPX, 'B', 0)), bool(fb.scalar(w, W_FLIPY, 'B', 0)))
        if cls == 'ProjectNode':
            node['project'] = fb.string(data, 1)
        res_idx, text_idx = CLASS_RES.get(cls, ([1], None))
        for ri in res_idx:
            try:
                r = read_res(fb, fb.table(data, ri))
            except Exception:
                r = None
            if r and r.get('path'):
                node['res'] = r
                break
        if text_idx is not None:
            try:
                node['text'] = fb.string(data, text_idx)
            except Exception:
                pass
        if cls == 'Panel':
            try:
                node['bgcolor'] = fb.struct_at(data, 3, 'BBBB')
                node['colortype'] = fb.scalar(data, 6, 'i', 0)
                node['bgopacity'] = fb.scalar(data, 7, 'B', 255)
            except Exception:
                pass
        if cls in ('ImageView', 'Panel', 'Button'):
            try:
                s9 = {'ImageView': (2, 3, 4), 'Panel': (9, 10, 11), 'Button': (9, 10, 11)}[cls]
                if s9[0] is not None:
                    node['capins'] = fb.struct_at(data, s9[0], 'ffff')
                    node['s9size'] = fb.struct_at(data, s9[1], 'ff')
                    node['s9'] = bool(fb.scalar(data, s9[2], 'B', 0))
            except Exception:
                pass
        if cls == 'TextBMFont':
            try:
                fr = read_res(fb, fb.table(data, 1))
                node['fnt'] = (fr or {}).get('path') or ''
            except Exception:
                pass
        if cls == 'Text':
            try:
                node['fontsize'] = fb.scalar(data, 3, 'i', 20)
                fr = read_res(fb, fb.table(data, 1))
                node['font'] = (fr or {}).get('path') or ''
                node['halign'] = fb.scalar(data, 7, 'i', 0)
                node['valign'] = fb.scalar(data, 8, 'i', 0)
                node['custom'] = bool(fb.scalar(data, 10, 'B', 0))
                if fb.scalar(data, 11, 'B', 0):
                    node['outline'] = (fb.struct_at(data, 12, 'BBBB'), fb.scalar(data, 13, 'i', 1))
                if fb.scalar(data, 14, 'B', 0):
                    node['shadow'] = fb.struct_at(data, 15, 'BBBB')
            except Exception:
                pass
        if cls == 'LoadingBar':
            try:
                node['percent'] = fb.scalar(data, 2, 'i', 100)
            except Exception:
                pass
        if cls == 'CheckBox':
            try:
                node['cross'] = read_res(fb, fb.table(data, 3))
                node['checked'] = bool(fb.scalar(data, 6, 'B', 0))
            except Exception:
                pass
        if w is not None:
            node['ignore'] = bool(fb.scalar(w, 14, 'B', 0))
    node['children'] = [parse_node(fb, c, depth + 1) for c in children]
    return node


def load_csb(name):
    path = os.path.join(ASSETS, 'res', 'ccs', name)
    fb = FB(open(path, 'rb').read())
    r = fb.root()
    tree = fb.table(r, 3)
    return parse_node(fb, tree)


# ---------------- textures ----------------
_plist_cache, _img_cache = {}, {}


def parse_rect(s):
    nums = [float(x) for x in re.findall(r'-?\d+\.?\d*', s)]
    return nums


def find_file(rel):
    if not rel:
        return None
    for base in (ASSETS, os.path.join(ASSETS, 'res')):
        p = os.path.join(base, rel)
        if os.path.exists(p):
            return p
    return None


def plist_frames(plist_rel):
    if plist_rel in _plist_cache:
        return _plist_cache[plist_rel]
    p = find_file(plist_rel)
    frames = {}
    if p:
        try:
            d = plistlib.load(open(p, 'rb'))
            tex = d.get('metadata', {}).get('textureFileName') or os.path.basename(p)[:-6] + '.png'
            img_path = os.path.join(os.path.dirname(p), tex)
            frames = {'__img': img_path, **d.get('frames', {})}
        except Exception:
            frames = {}
    _plist_cache[plist_rel] = frames
    return frames


_global_frames = None


def global_frame(name):
    """sprite frame names are global in cocos: search all plists once"""
    global _global_frames
    if _global_frames is None:
        _global_frames = {}
        for d in ('plist', 'plisti', 'ccs', 'common_bg', 'images'):
            full = os.path.join(ASSETS, 'res', d)
            if not os.path.isdir(full):
                continue
            for f in os.listdir(full):
                if f.endswith('.plist'):
                    fr = plist_frames(os.path.join('res', d, f))
                    for k in fr:
                        if k != '__img':
                            _global_frames.setdefault(k, os.path.join('res', d, f))
    return _global_frames.get(name)


def frame_image(plist_rel, name):
    fr = plist_frames(plist_rel) if plist_rel else {}
    if name not in fr:
        alt = global_frame(name)
        if not alt:
            return None
        fr = plist_frames(alt)
    info = fr.get(name)
    if info is None:
        return None
    atlas_path = fr['__img']
    if atlas_path not in _img_cache:
        try:
            _img_cache[atlas_path] = Image.open(atlas_path).convert('RGBA')
        except Exception:
            _img_cache[atlas_path] = None
    atlas = _img_cache[atlas_path]
    if atlas is None:
        return None
    rect = parse_rect(info.get('frame') or info.get('textureRect'))
    rotated = info.get('rotated', info.get('textureRotated', False))
    x, y, w, h = [int(round(v)) for v in rect[:4]]
    if rotated:
        crop = atlas.crop((x, y, x + h, y + w)).rotate(90, expand=True)
    else:
        crop = atlas.crop((x, y, x + w, y + h))
    src = parse_rect(info.get('sourceSize') or info.get('spriteSourceSize') or f'{{{w},{h}}}')
    off = parse_rect(info.get('offset') or info.get('spriteOffset') or '{0,0}')
    sw, sh = int(round(src[0])), int(round(src[1]))
    full = Image.new('RGBA', (max(sw, crop.width), max(sh, crop.height)), (0, 0, 0, 0))
    ox = int(round((sw - crop.width) / 2 + off[0]))
    oy = int(round((sh - crop.height) / 2 - off[1]))
    full.paste(crop, (ox, oy))
    return full


def load_res_image(res):
    if not res or not res.get('path'):
        return None
    key = (res.get('plist'), res['path'])
    if key in _img_cache:
        return _img_cache[key]
    img = None
    if res.get('type') == 1 or res.get('plist'):
        img = frame_image(res.get('plist'), res['path'])
    if img is None:
        p = find_file(res['path'])
        if p and p.endswith(('.png', '.jpg')):
            try:
                img = Image.open(p).convert('RGBA')
            except Exception:
                img = None
    if img is None:
        img = frame_image(None, os.path.basename(res['path']))
    _img_cache[key] = img
    return img


def nine_slice(img, w, h, ins):
    if not ins or w <= 0 or h <= 0:
        return img.resize((max(1, int(w)), max(1, int(h))))
    x, y, cw, ch = ins
    iw, ih = img.size
    l, t = int(x), int(y)
    r, b = int(max(0, iw - x - cw)), int(max(0, ih - y - ch))
    if l + r >= w or t + b >= h or cw <= 0 or ch <= 0:
        return img.resize((max(1, int(w)), max(1, int(h))))
    W, H = int(w), int(h)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    xs = [(0, l, 0, l), (l, iw - r, l, W - r), (iw - r, iw, W - r, W)]
    ys = [(0, t, 0, t), (t, ih - b, t, H - b), (ih - b, ih, H - b, H)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if sx1 > sx0 and sy1 > sy0 and dx1 > dx0 and dy1 > dy0:
                out.paste(img.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0)), (dx0, dy0))
    return out


# ---------------- render ----------------
try:
    FONT_PATH = next(os.path.join(ASSETS, 'res', 'font', f) for f in os.listdir(os.path.join(ASSETS, 'res', 'font')) if f.endswith('.ttf'))
except Exception:
    FONT_PATH = None


def font(sz):
    try:
        return ImageFont.truetype(FONT_PATH, max(8, int(sz))) if FONT_PATH else ImageFont.load_default()
    except Exception:
        return ImageFont.load_default()


def render(node, canvas, H, ox, oy, sx, sy, alpha, show_hidden, labels):
    """ox,oy = world position of parent's bottom-left (cocos coords, y up); sx,sy accumulated scale"""
    if not node.get('visible', True) and not show_hidden:
        return
    if node['cls'] == 'ProjectNode' and node.get('project'):
        try:
            sub = load_csb(os.path.basename(node['project']).replace('.csd', '.csb'))
            sub.update({k: node[k] for k in ('pos', 'scale', 'anchor', 'visible') if k in node})
            sub['cls'] = 'Node'
            node = {**sub}
        except Exception:
            pass
    px, py = node.get('pos', (0, 0))
    nsx, nsy = node.get('scale', (1, 1))
    ax, ay = node.get('anchor', (0, 0))
    w, h = node.get('size', (0, 0))
    img = load_res_image(node.get('res'))
    if node['cls'] in ('Sprite',) and img is not None and (w == 0 or h == 0):
        w, h = img.size
    if node.get('s9') and node.get('s9size'):
        w, h = node['s9size'] if node['s9size'][0] > 0 else (w, h)
    tsx, tsy = sx * nsx, sy * nsy
    wx, wy = ox + px * sx, oy + py * sy
    left, bottom = wx - ax * w * tsx, wy - ay * h * tsy
    a = alpha * (node.get('alpha', 255) / 255.0)
    dw, dh = abs(w * tsx), abs(h * tsy)
    if dw >= 1 and dh >= 1:
        top = H - (bottom + h * tsy)
        if node['cls'] == 'Panel' and node.get('colortype', 0) == 1 and node.get('bgcolor'):
            ca, cr, cg, cb = node['bgcolor']
            op = int(node.get('bgopacity', 255) * a)
            ov = Image.new('RGBA', (int(dw), int(dh)), (cr, cg, cb, op))
            canvas.alpha_composite(ov, (int(left), int(top)))
        if img is not None:
            if node.get('s9'):
                im = nine_slice(img, dw, dh, node.get('capins'))
            else:
                im = img.resize((max(1, int(dw)), max(1, int(dh))))
            fx, fy = node.get('flip', (False, False))
            if fx: im = im.transpose(Image.FLIP_LEFT_RIGHT)
            if fy: im = im.transpose(Image.FLIP_TOP_BOTTOM)
            col = node.get('color', (255, 255, 255, 255))
            if col[1:] != (255, 255, 255):
                r_, g_, b_, a_ = im.split()
                r_ = r_.point(lambda v, c=col[1]: v * c // 255)
                g_ = g_.point(lambda v, c=col[2]: v * c // 255)
                b_ = b_.point(lambda v, c=col[3]: v * c // 255)
                im = Image.merge('RGBA', (r_, g_, b_, a_))
            if a < 1:
                im.putalpha(im.getchannel('A').point(lambda v: int(v * a)))
            canvas.alpha_composite(im, (int(round(left)), int(round(top))))
        if node.get('text'):
            d = ImageDraw.Draw(canvas)
            fs = node.get('fontsize', 20) * tsy
            col = node.get('color', (255, 255, 255, 255))
            d.text((left + dw / 2, top + dh / 2), node['text'], fill=(col[1], col[2], col[3], int(255 * a)),
                   font=font(fs), anchor='mm', stroke_width=1, stroke_fill=(0, 0, 0, int(180 * a)))
    if labels and node.get('name'):
        labels.append((node['name'], node['cls'], left, H - bottom - h * tsy, dw, dh))
    # children positioned relative to this node's bottom-left (content origin)
    for c in node['children']:
        render(c, canvas, H, left, bottom, tsx, tsy, a, show_hidden, labels)


def dump(node, d=0):
    r = node.get('res') or {}
    print('  ' * d + f"{node['cls']} '{node.get('name','')}' pos={tuple(round(v) for v in node.get('pos',(0,0)))} "
          f"size={tuple(round(v) for v in node.get('size',(0,0)))} vis={node.get('visible',True)} "
          f"{'res=' + (r.get('path') or '') if r else ''} {'text=' + repr(node['text']) if node.get('text') else ''}"
          f"{' proj=' + node['project'] if node.get('project') else ''}")
    for c in node['children']:
        dump(c, d + 1)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in ARGS:
        root = load_csb(name)
        if DUMP:
            print('=====', name); dump(root)
        W, H = 720, 1280
        sz = root.get('size', (0, 0))
        if sz[0] > 100 and sz[1] > 100:
            W, H = int(sz[0]), int(sz[1])
        for show_hidden in (False, True):
            canvas = Image.new('RGBA', (W, H), (20, 20, 26, 255))
            labels = []
            render(root, canvas, H, 0, 0, 1, 1, 1.0, show_hidden, labels)
            suffix = '_all' if show_hidden else ''
            canvas.convert('RGB').save(os.path.join(OUT, name.replace('.csb', f'{suffix}.png')))
        print('rendered', name, W, H)


if __name__ == '__main__':
    main()
