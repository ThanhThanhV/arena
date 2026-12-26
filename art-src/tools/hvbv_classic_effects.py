#!/usr/bin/env python3
"""Sinh <pack>/classic/effects.json: hiệu ứng chiêu thức gốc (TAB_Skill -> TAB_Effect -> TAB_EffectPerfor + TAB_Skin).

Tra đúng PerforID từ TAB_Skill.s_Script (#effectId) -> TAB_Effect[effectId].PerforID (rơi về heroId*1000 + 10/110/310 nếu thiếu),
đồng thời xuất thêm bản ghi riêng theo skin (TAB_Skin.u_EffectPerforID) theo khóa modelId.

Mỗi mục chứa đủ trường diễn hoạt chuẩn Hero.lua:
  act  = ActionType (1=att, 2=skill, 3=ultimateskill, 4..9=superskill..superskill6)
  move = WhetherMove (0..8), off = SkillOffset
  st/so = StartEffectType/Offset, start = [[seffectId, z, animIdx]...], sc = StartEffectCorrect, sf = Start_Flip
  ht   = HitEffectType (1=thân, 2=chân, 3=đầu), hit = [seffectId, z, animIdx] | null
  at   = AuxiliaryEffectType (1=thân, 2=chân, 3=đầu), aux = [[seffectId, z, animIdx]...]
  sxa  = isScaleXAuto
  orb  = OrbType (1..4), orbId = OrbEffect
  scene = [[seffectId, z, animIdx]...], sm = SceneEffectWhetherMove, sof = SceneEffectIdOffset, srev = SceneReversal
  dark = Dark, big = BigMove, cam = Camera

python3 -I hvbv_classic_effects.py C:/Users/ADMIN/Downloads/game/assets src/main/resources/static/assets/hvbv-pack
"""
import json
import os
import re
import sys

GAME, PACK = sys.argv[1], sys.argv[2]
DATA = os.path.join(GAME, 'src', 'data')
SEFFECT = os.path.join(GAME, 'res', 'seffect')
STATIC_CLASSIC_DATA = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'src', 'main', 'resources', 'static', 'classic', 'data'))
HERO_SRC = os.path.join(STATIC_CLASSIC_DATA, 'original-hero-source.json')
HERO_CATALOG = os.path.join(STATIC_CLASSIC_DATA, 'hero-catalog.json')


def parse(s):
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


eh, eff_rows = load_tab('Effect')
ec = {h: i for i, h in enumerate(eh)}

ph, perf = load_tab('EffectPerfor')
pc = {h: i for i, h in enumerate(ph)}

sh, skin_rows = load_tab('Skin')
sc_map = {h: i for i, h in enumerate(sh)} if sh else {}

have = {}
for f in os.listdir(SEFFECT):
    if f.startswith('seffect_') and f.endswith('.json'):
        sid = f[len('seffect_'):-len('.json')]
        try:
            d = json.load(open(os.path.join(SEFFECT, f), encoding='utf-8'))
            have[sid] = set((d.get('animations') or {}).keys())
        except Exception:
            have[sid] = set()


def ok(e):
    return isinstance(e, list) and len(e) >= 3 and str(e[0]) in have


def fix_anim_entry(e):
    """Chuẩn hóa [seffectId, z, animIdx]: nếu animation_<idx> không có trong seffect JSON thì rơi về 0."""
    sid, z, idx = int(e[0]), int(e[1]), int(e[2])
    anims = have.get(str(sid), set())
    if anims and f'animation_{idx}' not in anims and 'animation_0' in anims:
        idx = 0
    return [sid, z, idx]


def entry(pid):
    r = perf.get(pid)
    if not r:
        return None
    g = lambda k: r[pc[k]] if k in pc else 0
    start = [fix_anim_entry(e) for e in (g('u_StartEffect') or []) if ok(e)]
    aux = [fix_anim_entry(e) for e in (g('u_AuxiliaryEffect') or []) if ok(e)]
    hit = g('u_HitEffect')
    scene = [fix_anim_entry(e) for e in (g('u_SceneEffectId') or []) if ok(e)]
    orb_id = g('OrbEffect') or 0
    if orb_id and str(orb_id) not in have:
        orb_id = 0
    return {
        'pid': pid,
        'act': g('ActionType'),
        'st': g('StartEffectType'), 'so': g('StartEffectOffset'), 'start': start,
        'ht': g('HitEffectType'), 'hit': fix_anim_entry(hit) if ok(hit) else None,
        'at': g('AuxiliaryEffectType'), 'aux': aux,
        'sxa': g('isScaleXAuto'),
        'move': g('WhetherMove'), 'off': g('SkillOffset'),
        'sc': g('StartEffectCorrect'), 'sf': g('Start_Flip'),
        'dark': g('Dark'), 'big': g('BigMove'), 'cam': g('Camera'),
        'orb': g('OrbType'), 'orbId': orb_id,
        'scene': scene, 'sm': g('SceneEffectWhetherMove'), 'sof': g('SceneEffectIdOffset'), 'srev': g('SceneReversal'),
    }


def load_animation_anchors():
    """Gộp animation_config.lua với các file bổ sung animation_config_<heroId>.lua (hvbv_hero_patch.py)."""
    anchors = {}
    for fn in sorted(os.listdir(os.path.join(GAME, 'src'))):
        if re.fullmatch(r'animation_config(_\d+)?\.lua', fn):
            anchors.update(read_animation_anchors(os.path.join(GAME, 'src', fn)))
    return anchors


def read_animation_anchors(cfg_path):
    """Đọc src/animation_config.lua (head/body/foot trong holdon và điểm faqi của từng động tác) theo chuẩn Hero.lua."""
    text = open(cfg_path, encoding='utf-8', errors='replace').read()
    m = re.search(r'local\s+animation_config\s*=\s*(\{.*\})\s*return', text, re.S)
    if not m:
        return {}
    body = m.group(1)

    # Trích từng khối model: [525171]={...} hoặc ["435031_1"]={...} bằng đếm ngoặc nhọn chuẩn
    def split_top_entries(s):
        res = []
        i, n = 1, len(s) - 1
        while i < n:
            while i < n and s[i] in ' \t\r\n,':
                i += 1
            if i >= n:
                break
            km = re.match(r'\[\s*(?:"([^"]+)"|(\d+))\s*\]\s*=\s*\{', s[i:])
            if not km:
                i += 1
                continue
            key = km.group(1) or km.group(2)
            start = i + km.end() - 1
            depth = 0
            j = start
            in_str = False
            while j < n:
                ch = s[j]
                if ch == '"' and (j == 0 or s[j - 1] != '\\'):
                    in_str = not in_str
                elif not in_str:
                    if ch == '{':
                        depth += 1
                    elif ch == '}':
                        depth -= 1
                        if depth == 0:
                            j += 1
                            break
                j += 1
            res.append((key, s[start:j]))
            i = j
        return res

    anchors = {}
    for model_key, mblock in split_top_entries(body):
        info = {}
        faqi_map = {}
        for anim_name, ablock in split_top_entries(mblock):
            pts = []
            for _, pblock in split_top_entries(ablock):
                ev_m = re.search(r'\["eventName"\]\s*=\s*"([^"]*)"', pblock)
                xm = re.search(r'\["x"\]\s*=\s*(-?\d+(?:\.\d+)?)', pblock)
                ym = re.search(r'\["y"\]\s*=\s*(-?\d+(?:\.\d+)?)', pblock)
                if ev_m and xm and ym:
                    pts.append((ev_m.group(1), round(float(xm.group(1)), 1), round(float(ym.group(1)), 1)))
            if anim_name == 'holdon':
                for ev_name, px, py in pts:
                    if ev_name in ('head', 'body', 'foot'):
                        info[ev_name] = [px, py]
            else:
                for ev_name, px, py in pts:
                    if any(k in ev_name for k in ('faqi', 'chufa', 'qishou')):
                        # Giữ cả mốc [0, 0] để không rơi nhầm sang faqi của động tác khác (vd: Yhwach 61503 skill vs att)
                        faqi_map[anim_name] = [px, py]
                        break
        if faqi_map:
            info['faqi'] = faqi_map
        if info:
            anchors[str(model_key)] = info
    return anchors


def has_visual_vfx(pid):
    r = perf.get(pid)
    if not r:
        return False
    g = lambda k: r[pc[k]] if k in pc else 0
    if any(ok(e) for e in (g('u_StartEffect') or [])):
        return True
    if ok(g('u_HitEffect')):
        return True
    if any(ok(e) for e in (g('u_AuxiliaryEffect') or [])):
        return True
    if any(ok(e) for e in (g('u_SceneEffectId') or [])):
        return True
    orb_id = g('OrbEffect') or 0
    return bool(orb_id and str(orb_id) in have)


def resolve_perfor_ids(hero_id, skill_obj, fallback_suffix):
    """Trả về danh sách PerforID theo thứ tự thi triển của kỹ năng (hỗ trợ chiêu đa giai đoạn như Kirito/Asta/Orihime/Sesshomaru/Dạ Ma Nữ
    và ưu tiên PerforID có VFX thật thay vì bản ghi rỗng như 33508115 -> 33508110)."""
    fallback = hero_id * 1000 + fallback_suffix
    pids = []
    if skill_obj and skill_obj.get('levels'):
        lv1 = skill_obj['levels'][0].get('values', [])
        script = str(lv1[12] if len(lv1) > 12 else '')
        for eid_str in re.findall(r'[#?&](\d{5,})', script):
            er = eff_rows.get(int(eid_str))
            if not er:
                continue
            pid = int(er[ec['PerforID']])
            if pid in (1001, 1002):
                # Hero.lua L1051: PerforID 1001/1002 ưu tiên heroId*1000+10 nếu có
                resolved = fallback if fallback in perf else pid
            elif pid > 0 and pid in perf:
                resolved = pid
            else:
                continue
            if resolved not in pids:
                pids.append(resolved)
    if len(pids) > 1:
        vis_pids = [p for p in pids if has_visual_vfx(p)]
        if vis_pids:
            return vis_pids
    if pids:
        return pids
    return [fallback] if fallback in perf else []


def resolve_perfor_id(hero_id, skill_obj, fallback_suffix):
    ids = resolve_perfor_ids(hero_id, skill_obj, fallback_suffix)
    return ids[0] if ids else None


def entry_chain(pids):
    if not pids:
        return None
    primary = entry(pids[0])
    if not primary:
        return None
    if len(pids) > 1:
        extra_stages = []
        for spid in pids[1:]:
            se = entry(spid)
            if se:
                extra_stages.append(se)
        if extra_stages:
            primary['stages'] = extra_stages
    return primary


source_by_id = {}
if os.path.exists(HERO_SRC):
    for h in json.load(open(HERO_SRC, encoding='utf-8')).get('heroes', []):
        source_by_id[int(h['id'])] = h

pack_heroes = os.path.join(PACK, 'classic', 'heroes.json')
# Prefer the committed 97-entry canonical catalog; the ignored local pack can be stale.
heroes_path = HERO_CATALOG if os.path.exists(HERO_CATALOG) else pack_heroes
if not os.path.exists(heroes_path):
    raise SystemExit(f'Missing hero catalog: {heroes_path}; build the Classic catalog first.')
heroes = json.load(open(heroes_path, encoding='utf-8'))['heroes']
out = {'basic': entry(1001)}
hero_exported = 0
skin_keys = set()
aux_exported = 0

for h in heroes:
    hid = int(h['id'])
    src_h = source_by_id.get(hid)
    normal_sk = src_h.get('normalAttack') if src_h else None
    active_sks = []
    if src_h:
        for sk in src_h.get('skills', []):
            lv1 = sk['levels'][0]['values'] if sk.get('levels') else []
            if len(lv1) > 5 and lv1[5] == 2:
                active_sks.append((lv1[9], lv1[20] if len(lv1) > 20 else 0, sk['groupId'], sk))
        active_sks.sort(key=lambda x: (x[0], x[1], x[2]))

    kn1_sk = active_sks[0][3] if len(active_sks) >= 1 else None
    kn3_sk = active_sks[1][3] if len(active_sks) >= 2 else None

    # Ngoại lệ bản gốc:
    # - Gojo Satoru (52517): toàn bộ 4 chiêu đều Type=3 nhưng có đủ EffectPerfor 110, 310 (truy kích), 410 (Khoảng Trống Vô Tận BigMove=1).
    # - Một số tướng 1 chiêu chủ động có PerforID phụ (33508 -> 33508115, 43517 Asuka -> 43517050); nếu chỉ có 1 chiêu chủ động thì ult kế thừa skill để không bị rỗng VFX.
    ult_fallback = 410 if (not active_sks and (hid * 1000 + 410) in perf) else 310
    att_pids = resolve_perfor_ids(hid, normal_sk, 10) or [1001]
    skill_pids = resolve_perfor_ids(hid, kn1_sk, 110) or att_pids
    ult_pids = resolve_perfor_ids(hid, kn3_sk, ult_fallback)
    if not ult_pids:
        for alt_suffix in (210, 410, 50, 115):
            cand = hid * 1000 + alt_suffix
            if cand in perf and has_visual_vfx(cand):
                ult_pids = [cand]
                break
    if not ult_pids:
        ult_pids = skill_pids
    pid_map = {
        'att': att_pids,
        'skill': skill_pids,
        'ult': ult_pids,
    }
    if not active_sks and (hid * 1000 + 410) in perf and (hid * 1000 + 310) in perf:
        pid_map['chase'] = [hid * 1000 + 310]
    if hid == 62504:
        # DIO: phản kích Quỷ Hút HP (TAB_Effect 62504132) và trảm sát (62504435)
        pid_map['counter'] = [62504510]
        pid_map['execute'] = [62504415]
    # Diễn hoạt riêng nằm ngoài ba mã 010 / 110 / 310 (TAB_Effect.PerforID)
    extra_pids = {
        54506: {'ultHeal': [54506315]},     # Homura chiêu 3, nhánh hồi máu đồng đội (54506338)
        51515: {'banned': [51515410]},      # Iori đánh thêm {Banned} (51515431)
        42515: {'freyja': [42515410]},      # Lelouch Freyja (42515420..)
        64502: {'deathDelay': [64502410]},  # Kaguya trì hoãn tử vong (64502421..)
        61503: {'seal': [61503410]},        # Yhwach {Khắc Ấn Chữ Thánh} (61503410..)
    }
    pid_map.update(extra_pids.get(hid, {}))
    if hid == 63501:
        # Rimuru (TAB_Hero.SpecialCase = 1) tung chiêu ngay từ ô Viện Quân: Hero.lua:helperskill
        pid_map['aidRevive'] = [63501510]
        pid_map['aidBuff'] = [63501511]
    e = {k: entry_chain(pids) for k, pids in pid_map.items() if pids}
    e = {k: v for k, v in e.items() if v}
    if e:
        out[str(hid)] = e
        hero_exported += 1
        for v in e.values():
            if v.get('aux'):
                aux_exported += 1

    # Xuất bản ghi riêng cho skin theo TAB_Skin.u_EffectPerforID (khóa = modelId, vd: "425021_1"), ánh xạ cả các stage phụ
    if sc_map:
        for sid, srow in skin_rows.items():
            if int(srow[sc_map.get('HeroId', -1)]) != hid:
                continue
            model_suffix = str(srow[sc_map.get('s_ModelId', -1)])
            remaps = {}
            for pair in (srow[sc_map.get('u_EffectPerforID', -1)] or []):
                if isinstance(pair, list) and len(pair) >= 2:
                    remaps[int(pair[0])] = int(pair[1])
            if not remaps:
                continue
            se = {}
            for k, orig_pids in pid_map.items():
                if not orig_pids:
                    continue
                new_pids = [remaps.get(p, p) for p in orig_pids]
                ent = entry_chain(new_pids)
                if ent:
                    se[k] = ent
            if se:
                model_key = f"{hid}1{model_suffix}"
                if model_key not in skin_keys:
                    out[model_key] = se
                    skin_keys.add(model_key)
                    for v in se.values():
                        if v.get('aux'):
                            aux_exported += 1

if 52517 in {int(h['id']) for h in heroes}:
    # Gojo has no Type=2 skill rows: all four TAB_Skill groups are Type=3.
    # Resolve his three special action performances explicitly and fail fast if source VFX are missing.
    gojo = out.get('52517', {})
    required_gojo = {
        'att': (52517010, 52517111011),
        'skill': (52517110, 52517111012),
        'ult': (52517410, 52517111014),
        'chase': (52517310, 52517111013),
    }
    for action, (perfor_id, effect_id) in required_gojo.items():
        entry_data = gojo.get(action) or {}
        effect_ids = set()
        for key in ('start', 'aux', 'scene'):
            effect_ids.update(int(e[0]) for e in entry_data.get(key, []) if isinstance(e, list) and e)
        if entry_data.get('hit'):
            effect_ids.add(int(entry_data['hit'][0]))
        if entry_data.get('pid') != perfor_id or effect_id not in effect_ids:
            raise SystemExit(
                f'Gojo VFX mapping incomplete: {action}, expected TAB_EffectPerfor={perfor_id} '
                f'and seffect={effect_id}; got {entry_data}'
            )

# Xuất thêm VFX chuẩn APK cho các hình thái Biến Hình (GameConst.BUFFER.TYPE_108: Songoku, Asta, Orochi, Asuka)
transform_specs = {
    # Songoku Super Saiyan (5150211) & Skin Siêu Lam Super Saiyan (5150211_1)
    '5150211': {
        'att': [51502010],
        'skill': [51502510],
        'ult': [51502510],
        'transform': [51502310],
    },
    '5150211_1': {
        'att': [51502020],
        'skill': [51502520],
        'ult': [51502520],
        'transform': [51502320],
    },
    # Asta Hình thái Ác Ma (5151911) — Sao Băng Đen (2-stage) & Trảm Ma Vô Hạn-Bỉ Ngạn (5-stage)
    '5151911': {
        'att': [51519610],
        'skill': [51519510, 51519511],
        'ult': [51519710, 51519711, 51519712, 51519713, 51519714],
        'transform': [51519210],
    },
    # Orochi Sau khi biến hình (5251311) & Skin Sau khi biến hình (5251311_1)
    '5251311': {
        'att': [52513610],
        'skill': [52513510],
        'ult': [52513710],
        'transform': [52513410],
    },
    '5251311_1': {
        'att': [52513620],
        'skill': [52513520],
        'ult': [52513720],
        'transform': [52513420],
    },
}
for tkey, tmap in transform_specs.items():
    te = {k: entry_chain(pids) for k, pids in tmap.items() if pids}
    te = {k: v for k, v in te.items() if v}
    if te:
        out[tkey] = te

for base_key, t_pid in (('51502', 51502310), ('515021_1', 51502320), ('51519', 51519210), ('52513', 52513410), ('525131_1', 52513420)):
    if base_key in out:
        te = entry(t_pid)
        if te:
            out[base_key]['transform'] = te

# Bổ sung hiệu ứng Spine hồi máu chuẩn APK cho các kỹ năng trị liệu bị rỗng u_StartEffect/u_HitEffect trong TAB_EffectPerfor gốc
# (14404 Zenyatta skill/ult, 44403 Thiên Sứ Bốn Cánh skill/ult, 14511/145111_1 Ayanami Rei ult Giáo Vận Mệnh Chúc Phúc)
HEAL_EMPTY_VFX_DEFAULTS = {
    ('14404', 'skill'): [24510110111, 5, 1],
    ('14404', 'ult'): [44508120111, 5, 1],
    ('44403', 'skill'): [24510110111, 5, 1],
    ('44403', 'ult'): [44508120111, 5, 1],
    ('14511', 'ult'): [44508120111, 5, 1],
    ('145111_1', 'ult'): [44508120111, 5, 1],
}
for (mk, act), heal_hit in HEAL_EMPTY_VFX_DEFAULTS.items():
    ent = out.get(mk, {}).get(act)
    if isinstance(ent, dict) and not ent.get('start') and not ent.get('hit') and not ent.get('aux') and not ent.get('scene'):
        if str(heal_hit[0]) in have:
            ent['hit'] = heal_hit
            ent['ht'] = 2

for ent in out.values():
    for act in ('aidRevive', 'aidBuff'):
        if act in ent:
            ent[act]['anim'] = 'helper_skill'

anchors = load_animation_anchors()
out['anchors'] = anchors

os.makedirs(os.path.join(PACK, 'classic'), exist_ok=True)
path = os.path.join(PACK, 'classic', 'effects.json')
json.dump(out, open(path, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
import sys
if hasattr(sys.stdout, 'reconfigure'):
    sys.stdout.reconfigure(encoding='utf-8')
if hasattr(sys.stderr, 'reconfigure'):
    sys.stderr.reconfigure(encoding='utf-8')
print(f"{path}: {hero_exported} tướng + {len(skin_keys)} skin, {aux_exported} chiêu có AuxiliaryEffect, {len(anchors)} model anchors")
