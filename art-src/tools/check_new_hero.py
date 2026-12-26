#!/usr/bin/env python3
"""Kiểm tra một tướng thêm mới đã đủ dữ liệu, hình, rig, hiệu ứng chưa. Chỉ đọc, không sửa gì.

Usage: python art-src/tools/check_new_hero.py <heroId> [<assets>]
  <assets> mặc định: biến ACADEMY_CLASSIC_GAME_DIR, không có thì C:/Users/ADMIN/Downloads/game/assets
Thoát mã 1 nếu còn LỖI. Xem docs/tuong-moi/HUONG_DAN.md.
"""
import hashlib, json, os, re, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lua2py import load_tab

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
STATIC = os.path.join(ROOT, 'src', 'main', 'resources', 'static')
JAVA = os.path.join(ROOT, 'src', 'main', 'java', 'com', 'academy', 'arena')
MIRROR = os.path.join(JAVA, 'game', 'assets')
TABLES = ['Hero', 'Skill', 'Effect', 'EffectPerfor', 'Trigger', 'Buffer', 'Item', 'Biography', 'HeroFavorGift',
          'BreakThrough', 'ElevateStar', 'StarModel', 'RoleHead', 'RoleModel']
IMAGES = {'HeroDraw/herodraw': (1080, 1920), 'HeroSee/herosee': (1080, 1920), 'HeroMvp/heromvp': (810, 760),
          'BigMove/bigmove': (1080, 250), 'HeroRewardHead/herorewardhead': (188, 272), 'HeroHead/herohead': (100, 100)}
ANIMS = ['holdon', 'move', 'go', 'linkg', 'back', 'linkb', 'att', 'skill', 'ultimateskill', 'behit', 'death', 'win',
         'stop', 'shihua', 'black']
errors = warns = 0


def out(kind, text):
    global errors, warns
    errors += kind == 'LỖI'
    warns += kind == 'CHÚ Ý'
    print(f'  [{kind}] {text}')


def ok(cond, good, bad, kind='LỖI'):
    out('ĐẠT', good) if cond else out(kind, bad)
    return cond


def jload(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def png_size(path):
    with open(path, 'rb') as f:
        head = f.read(24)
    return struct.unpack('>II', head[16:24]) if head[:8] == b'\x89PNG\r\n\x1a\n' else None


def tables(hid, game):
    print('\n1. Bảng TAB_*_%d.lua (nguồn thật; JSON chỉ là bản sinh ra)' % hid)
    data = os.path.join(game, 'src', 'data')
    miss = [t for t in TABLES if not os.path.isfile(os.path.join(data, f'TAB_{t}_{hid}.lua'))]
    ok(not miss, f'đủ {len(TABLES)} bảng', 'thiếu bảng: ' + ', '.join(miss) + ' → chạy lại script xuất là mất dữ liệu tướng')
    miss = [t for t in TABLES if not os.path.isfile(os.path.join(MIRROR, 'src', 'data', f'TAB_{t}_{hid}.lua'))]
    ok(not miss, 'bản sao trong repo cũng đủ', f'bản sao trong repo thiếu {len(miss)}/{len(TABLES)} bảng')


def effects(hid, game):
    print('\n2. Diễn hoạt và hiệu ứng (TAB_EffectPerfor)')
    header, perf = load_tab(os.path.join(game, 'src', 'data'), 'TAB_EffectPerfor')
    col = {h: i for i, h in enumerate(header)}
    for suffix, label, act in ((10, 'đánh thường', 1), (110, 'kỹ năng 1', 2), (310, 'chiêu cuối', 3)):
        pid = hid * 1000 + suffix
        row = perf.get(pid)
        if row is None:
            out('LỖI', f'{label}: không có dòng {pid} → run-local.ps1 sinh lại effects.json, chiêu này thành đánh thường')
            continue
        g = lambda k: row[col[k]]
        ok(g('ActionType') == act, f'{label}: ActionType {act}', f'{label}: ActionType phải là {act}, đang là {g("ActionType")}')
        used = [e for k in ('u_StartEffect', 'u_AuxiliaryEffect', 'u_SceneEffectId') for e in (g(k) or []) if len(e or []) >= 3]
        if len(g('u_HitEffect') or []) >= 3: used.append(g('u_HitEffect'))
        if g('OrbEffect'): used.append([g('OrbEffect'), 0, None])
        if not used: out('LỖI', f'{label}: không gắn hiệu ứng nào')
        for sid, _, idx in used:
            path = os.path.join(game, 'res', 'seffect', f'seffect_{sid}.json')
            if not os.path.isfile(path):
                out('LỖI', f'{label}: seffect_{sid} không có trong kho'); continue
            names = jload(path).get('animations') or {}
            # spine-stage.js: thiếu animation_0 thì dùng 'animation'
            plain = idx == 0 and 'animation' in names and 'animation_0' not in names
            ok(idx is None or plain or f'animation_{idx}' in names, f'{label}: {sid}#{"đạn" if idx is None else idx}',
               f'{label}: seffect_{sid} không có animation_{idx}, chỉ có {", ".join(names)}')
    fx = jload(os.path.join(STATIC, 'assets', 'hvbv-pack', 'classic', 'effects.json'))
    ok(str(hid) in fx, 'effects.json có tướng', 'effects.json chưa có tướng → chạy hvbv_classic_effects.py')
    ok(f'{hid}1' in fx.get('anchors', {}), 'có mốc đầu / thân / chân', f'thiếu animation_config_{hid}.lua → chữ sát thương và hiệu ứng lệch chỗ')
    ok(os.path.isfile(os.path.join(game, 'src', f'animation_config_{hid}.lua')), f'có animation_config_{hid}.lua',
       f'không có animation_config_{hid}.lua: mốc trong effects.json là gõ tay, sinh lại là mất')


def images(hid, game):
    print('\n3. Ảnh')
    for key, size in IMAGES.items():
        rel = os.path.join('res', 'icon', *key.split('/')) + f'_{hid}1.png'
        path = os.path.join(game, rel)
        if not os.path.isfile(path): out('LỖI', f'thiếu {rel}'); continue
        real = png_size(path)
        ok(real == size, f'{key.split("/")[0]} {size[0]}×{size[1]}', f'{rel}: cần {size}, đang là {real}')
        if not os.path.isfile(os.path.join(MIRROR, rel)): out('CHÚ Ý', f'bản sao trong repo thiếu {rel}')
    folder = os.path.join(game, 'res', 'icon', 'Skill')
    digest = lambda p: hashlib.md5(open(p, 'rb').read()).hexdigest()
    names = os.listdir(folder)
    sizes = {n: os.path.getsize(os.path.join(folder, n)) for n in names}
    for n in range(1, 5):
        name = f'skill_{hid}{n}1.png'
        if name not in sizes: out('LỖI', f'thiếu icon {name}'); continue
        path = os.path.join(folder, name)
        same = [o for o in names if o != name and sizes[o] == sizes[name] and not o.startswith(f'skill_{hid}')
                and digest(os.path.join(folder, o)) == digest(path)]
        ok(not same, name, f'{name} là bản chép y nguyên của {same[0] if same else ""}', 'CHÚ Ý')


def rig(hid, game):
    print('\n4. Rig Spine trong trận (sanim)')
    base = os.path.join(game, 'res', 'sanim', f'sanim_{hid}1')
    miss = [e for e in ('json', 'atlas', 'png') if not os.path.isfile(f'{base}.{e}')]
    if not ok(not miss, 'đủ 3 tệp', 'thiếu ' + ', '.join(miss)): return
    data = jload(base + '.json')
    ver = str(data.get('skeleton', {}).get('spine', ''))
    ok(ver.startswith('3.5'), f'Spine {ver}', f'Spine {ver}, game chỉ đọc 3.5.x')
    anims = data.get('animations', {})
    lack = [a for a in ANIMS if a not in anims]
    ok(not [a for a in lack if a != 'win'], f'đủ động tác', 'thiếu động tác: ' + ', '.join(lack))
    for a in ('att', 'skill', 'ultimateskill'):
        ev = [e['name'] for e in anims.get(a, {}).get('events', [])]
        ok(any(re.match('faqi|chufa', e) for e in ev) and 'back' in ev, f'{a}: {", ".join(ev)}',
           f'{a}: phải có mốc faqi_* hoặc chufa_* (lúc trúng đòn) và back, đang có: {ev}')
        left = [int(e.split('_')[3]) for e in ev if re.fullmatch(r'chufa_\d+_\d+_\d+', e)]
        total = {int(e.split('_')[2]) for e in ev if re.fullmatch(r'chufa_\d+_\d+_\d+', e)}
        if left: ok(total == {len(left)} and left == sorted(left, reverse=True), f'{a}: {len(left)} nhịp khớp',
                    f'{a}: chufa phải đếm lùi đủ {total} nhịp, đang là {left}')
    text = open(base + '.atlas', encoding='utf-8').read()
    page = re.search(r'size:\s*(\d+)\s*,\s*(\d+)', text)
    real = png_size(base + '.png')
    ok(page and real == tuple(map(int, page.groups())), f'atlas khớp ảnh {real}', f'atlas ghi {page and page.groups()}, ảnh là {real}')
    fake = [l.strip() for l in text.splitlines() if ':' not in l and re.search(r'slash|effect|vfx|(^|_)fx', l, re.I)
            and not l.strip().endswith('.png')]
    ok(not fake, 'không vẽ thêm hiệu ứng vào rig', 'rig chứa hiệu ứng tự vẽ: ' + ', '.join(fake) + ' → bỏ, dùng seffect có sẵn')


def skills(hid):
    print('\n5. Kỹ năng')
    d = os.path.join(STATIC, 'classic', 'data')
    hero = next((h for h in jload(os.path.join(d, 'original-hero-source.json'))['heroes'] if h['id'] == hid), None)
    if not ok(hero, 'có trong original-hero-source.json', 'chưa có trong original-hero-source.json'): return
    for s in hero['skills']:
        ok(len(s['levels']) >= 3, f'{s["groupId"]}: {len(s["levels"])} cấp', f'{s["groupId"]}: chỉ có {len(s["levels"])} cấp')
    java = ''
    for f in ('HeroPassiveKit.java', 'HeroPassiveEngine.java', 'CombatEngineService.java', 'SkillScriptRunner.java', 'ScriptBuffs.java'):
        java += open(os.path.join(JAVA, 'service', f), encoding='utf-8').read()
    script = jload(os.path.join(d, 'original-combat-script.json'))
    for s in hero['skills']:
        v = s['levels'][0]['values']
        m = re.search(r'\?(\d+)', str(v[12]))
        if v[5] == 3 and m:
            ok(str(s['groupId']) in java, f'nội tại {s["groupId"]} "{v[18]}" có code xử lý',
               f'nội tại {s["groupId"]} "{v[18]}" có script {v[12]} nhưng không nơi nào trong code trận nhắc tới', 'CHÚ Ý')

    # Chép nguyên tướng khác: thay ID rồi so từng dòng
    def own(h):
        res = {}
        for part in ('triggers', 'buffers', 'effects'):
            for k, val in script[part].items():
                if len(k) == 8 and k.startswith(str(h)):
                    res[part + k[5:]] = json.dumps(val, ensure_ascii=False).replace(str(h), 'X')
        return res
    mine = own(hid)
    others = {k[:5] for p in ('triggers', 'buffers', 'effects') for k in script[p] if len(k) == 8} - {str(hid)}
    best = max(((sum(o.get(k) == x for k, x in mine.items()) / max(1, len(mine), len(o)), h) for h in others for o in [own(h)]), default=(0, ''))
    names = {str(h['id']): h['originalName'] for h in jload(os.path.join(d, 'hero-catalog.json'))['heroes']}
    ok(best[0] < 0.8, f'kịch bản chiêu là của riêng (giống nhất {names.get(best[1], best[1])} {best[0]:.0%})',
       f'kịch bản chiêu trùng {best[0]:.0%} với {names.get(best[1], best[1])}: mới đổi tên, chưa làm kỹ năng')


def extras(hid):
    print('\n6. Âm thanh, test')
    audio = jload(os.path.join(STATIC, 'classic', 'data', 'original-audio-map.json'))
    sounds = json.dumps([audio.get('heroVoices', {}).get(str(hid)), audio.get('heroSkillSounds', {}).get(str(hid))])
    borrowed = sorted({m for m in re.findall(r'(?<!\d)(\d{5})\d{0,3}(?!\d)', sounds) if m != str(hid)})
    ok(not borrowed, 'không mượn giọng tướng khác', f'đang phát giọng của tướng {", ".join(borrowed)}: {sounds}', 'CHÚ Ý')
    tests = os.path.join(ROOT, 'src', 'test', 'java', 'com', 'academy', 'arena')
    found = [f for f in os.listdir(tests) if f.endswith('HeroTest.java')
             and str(hid) in open(os.path.join(tests, f), encoding='utf-8').read()]
    ok(found, 'có ' + ', '.join(found), 'chưa có test riêng (mẫu: NarutoHeroTest.java)')

    factory = open(os.path.join(JAVA, 'service', 'OriginalArenaOpponentFactory.java'), encoding='utf-8').read()
    added = re.search(r'ADDED_LATER = ([^;]*);', factory)
    ok(added and f'{hid}L' in added.group(1), 'đội máy không chọn tướng này',
       'chưa có trong ADDED_LATER (OriginalArenaOpponentFactory) → đội hình của mọi đội máy bị xê dịch')
    print('\n7. Dữ liệu chỉnh tay của tướng cũ')
    d = os.path.join(STATIC, 'classic', 'data')
    talk = jload(os.path.join(d, 'original-favor.json'))['heroDialogues']
    lost = [h for h in (51518, 11515, hid) if str(h) not in talk]
    ok(not lost, 'đủ thoại thân mật', f'original-favor.json mất thoại của {lost}')
    excl = jload(os.path.join(d, 'original-hero-expansions.json'))['exclusive']
    known = {s['id'] for s in excl['skills']}
    lost = [(g['weaponId'], g['grade'], s[0]) for g in excl['grades'] for s in g['skills'] if s[0] not in known]
    ok(not lost, 'mọi bậc vũ khí độc quyền có kỹ năng', f'vũ khí trỏ tới kỹ năng không tồn tại (vũ khí, bậc, kỹ năng): {lost}')


if __name__ == '__main__':
    if hasattr(sys.stdout, 'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
    if len(sys.argv) < 2 or not re.fullmatch(r'\d{5}', sys.argv[1]): raise SystemExit(__doc__)
    hero_id = int(sys.argv[1])
    assets = sys.argv[2] if len(sys.argv) > 2 else os.environ.get('ACADEMY_CLASSIC_GAME_DIR') or 'C:/Users/ADMIN/Downloads/game/assets'
    if not os.path.isdir(os.path.join(assets, 'res')): raise SystemExit(f'Không thấy thư mục assets: {assets}')
    print(f'Kiểm tra tướng {hero_id}')
    tables(hero_id, assets); effects(hero_id, assets); images(hero_id, assets); rig(hero_id, assets); skills(hero_id); extras(hero_id)
    print(f'\nKẾT QUẢ: {errors} lỗi, {warns} chú ý' + ('' if errors else ' — đủ điều kiện để chủ dự án xem trên trình duyệt'))
    sys.exit(1 if errors else 0)
