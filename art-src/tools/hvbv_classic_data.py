#!/usr/bin/env python3
"""Sinh catalog tướng gốc cho client Classic từ dữ liệu APK đã giải nén."""
import json, os, re, sys

GAME, PACK = sys.argv[1], sys.argv[2]
DATA = os.path.join(GAME, 'src', 'data')
DATAI = os.path.join(GAME, 'src', 'datai')
SANIM = os.path.join(GAME, 'res', 'sanim')
ICON = os.path.join(GAME, 'res', 'icon')
STATIC_CATALOG = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..',
    'src', 'main', 'resources', 'static', 'classic', 'data', 'hero-catalog.json'))

def lua_value(tok):
    tok = tok.strip()
    if tok.startswith('"') and tok.endswith('"'): return tok[1:-1]
    try: return int(tok)
    except ValueError:
        try: return float(tok)
        except ValueError: return tok

def split_top(body):
    out, depth, cur, quoted = [], 0, '', False
    for ch in body:
        if ch == '"': quoted = not quoted
        if not quoted:
            if ch == '{': depth += 1
            elif ch == '}': depth -= 1
            elif ch == ',' and depth == 0:
                out.append(cur.strip()); cur = ''; continue
        cur += ch
    if cur.strip(): out.append(cur.strip())
    return out

def load_tab(name, directory=DATA):
    rows, header = {}, None
    if not os.path.isdir(directory): return header, rows
    for fn in sorted(os.listdir(directory)):
        if not re.match(rf'TAB_{name}_\d+\.lua$', fn): continue
        with open(os.path.join(directory, fn), encoding='utf-8') as stream:
            for line in stream:
                m = re.match(rf'TAB_{name}\[(-?\d+)\] = \{{(.*)\}}\s*$', line)
                if not m: continue
                vals = split_top(m.group(2))
                if m.group(1) == '-1': header = [lua_value(v) for v in vals]
                else: rows[int(m.group(1))] = vals
    return header, rows

def row_dict(header, values):
    return {key: values[i] for i, key in enumerate(header or []) if i < len(values)}

def field(row, columns, key):
    i = columns.get(key)
    return lua_value(row[i]) if i is not None and i < len(row) else None

def number_list(value):
    return [int(x) for x in re.findall(r'\d+', str(value or ''))]

def indexed_skills(rows, header):
    columns = {name: i for i, name in enumerate(header or [])}
    result = {}
    for values in rows.values():
        group, level = field(values, columns, 'GroupID'), field(values, columns, 'Level')
        if group is not None and (group not in result or level == 1):
            result[group] = row_dict(header, values)
    return result

def read_skill(skill_id, source_skills, local_skills, skill_icon_dir):
    source, local = source_skills.get(skill_id, {}), local_skills.get(skill_id, {})
    def get(key):
        return lua_value(local[key]) if local.get(key) else lua_value(source[key]) if source.get(key) else None
    icon = get('Icon')
    return {'id': int(skill_id), 'name': get('s_Name'), 'description': get('s_Describe'),
            'icon': icon, 'iconAvailable': bool(icon is not None and os.path.isfile(os.path.join(skill_icon_dir, f'skill_{icon}.png')))}

hero_header, hero_rows = load_tab('Hero')
hero_local_header, hero_local_rows = load_tab('Hero', DATAI)
skin_header, skin_rows = load_tab('Shero')
skill_header, skill_rows = load_tab('Skill')
skill_local_header, skill_local_rows = load_tab('Skill', DATAI)
hero_columns = {name: i for i, name in enumerate(hero_header or [])}
hero_local_columns = {name: i for i, name in enumerate(hero_local_header or [])}
source_skills = indexed_skills(skill_rows, skill_header)
local_skills = indexed_skills(skill_local_rows, skill_local_header)
sanims = {f[:-5][6:] for f in os.listdir(SANIM) if f.startswith('sanim_') and f.endswith('.json')} if os.path.isdir(SANIM) else set()

skin_catalog = []
for skin_id, values in sorted(skin_rows.items()):
    skin = row_dict(skin_header, values)
    model_id = str(lua_value(skin.get('s_Name', '')))
    skin_catalog.append({'id': skin_id, 'modelId': model_id, 'replace': lua_value(skin.get('s_Replace', '')),
        'type': lua_value(skin.get('type', '')), 'name': lua_value(skin.get('s_tips', '')),
        'hasSpine': model_id in sanims and os.path.isfile(os.path.join(SANIM, f'sanim_{model_id}.atlas')) and os.path.isfile(os.path.join(SANIM, f'sanim_{model_id}.png'))})

out = []
for hero_id, values in sorted(hero_rows.items()):
    local_values = hero_local_rows.get(hero_id, [])
    def g(key): return field(values, hero_columns, key)
    def gi(key): return field(local_values, hero_local_columns, key) if local_values else None
    skill_ids = number_list(values[hero_columns['u_SkillID']]) if 'u_SkillID' in hero_columns else []
    model_id = str(skill_ids[0]) if skill_ids else str(hero_id * 10 + 1)
    variants = sorted(m for m in sanims if m == model_id or m.startswith(model_id + '_'))
    if model_id not in variants: variants.insert(0, model_id)
    skills = [read_skill(sid, source_skills, local_skills, os.path.join(ICON, 'Skill')) for sid in skill_ids]
    extra_skill_ids = number_list(values[hero_columns['u_ExtraSkillID']]) if 'u_ExtraSkillID' in hero_columns else []
    extra_skills = [read_skill(sid, source_skills, local_skills, os.path.join(ICON, 'Skill')) for sid in extra_skill_ids]
    hero_skins = [{'modelId': s['modelId'], 'name': s['name'], 'type': s['type'], 'hasSpine': s['hasSpine']}
        for s in skin_catalog if s['modelId'].startswith(model_id + '_') and s['hasSpine']]
    head = os.path.isfile(os.path.join(ICON, 'HeroHead', f'herohead_{model_id}.png'))
    draw = os.path.isfile(os.path.join(ICON, 'HeroDraw', f'herodraw_{model_id}.png'))
    spine_ok = model_id in sanims and os.path.isfile(os.path.join(SANIM, f'sanim_{model_id}.atlas')) and os.path.isfile(os.path.join(SANIM, f'sanim_{model_id}.png'))
    out.append({'id': hero_id, 'name': gi('s_Name') or g('s_Name'), 'originalName': g('s_Name'),
        'description': gi('s_Describe') or g('s_Describe'), 'originalDescription': g('s_Describe'),
        'race': g('HeroRace'), 'raceName': {1:'Phong',2:'Thủy',3:'Hỏa',4:'Quang',5:'Ám',6:'Khác',7:'Hỗn Loạn'}.get(g('HeroRace'),'Khác'),
        'type': g('HeroType'), 'typeName': {1:'Chiến Binh',2:'Pháp Sư',3:'Tank',4:'Hỗ Trợ'}.get(g('HeroType'),'Khác'),
        'typeInfo': gi('s_HeroTypeInfo') or g('s_HeroTypeInfo'), 'typeShow': gi('s_HeroTypeShow') or g('s_HeroTypeShow'),
        'heroGroup': g('HeroGroup'), 'initialStar': g('InitialStar'), 'quality': g('Quality'), 'sequence': g('Sequence'),
        'isCoreHero': g('IsCoreHero'), 'skinId': g('SkinId'), 'normalAttackId': g('NormalAttID'), 'skillIds': skill_ids, 'skills': skills,\n        'extraSkillIds': extra_skill_ids, 'extraSkills': extra_skills,\n        'modelId': model_id, 'model': 'sanim_' + model_id, 'modelAvailable': spine_ok,
        'headAvailable': head, 'drawAvailable': draw,
        'models': [{'id': m, 'available': m in sanims} for m in variants], 'skins': hero_skins})

catalog = {'version': 2, 'source': ['TAB_Hero','TAB_Hero(datai)','TAB_Shero','TAB_Skill','TAB_Skill(datai)'],
    'heroCount': len(out), 'skinCount': len(skin_catalog),
    'summary': {'withSpine': sum(1 for h in out if h['modelAvailable']),
        'missingSpine': [{'id':h['id'],'name':h['name'],'modelId':h['modelId']} for h in out if not h['modelAvailable']],
        'withHead': sum(1 for h in out if h['headAvailable']), 'withDraw': sum(1 for h in out if h['drawAvailable']),
        'skinWithSpine': sum(1 for s in skin_catalog if s['hasSpine']),
        'skillCount': sum(len(h['skills']) for h in out), 'extraSkillCount': sum(len(h['extraSkills']) for h in out),
        'skillIconsAvailable': sum(1 for h in out for s in h['skills'] if s['iconAvailable']),
        'missingSkillData': [{'heroId': h['id'], 'skillId': s['id']} for h in out for s in h['skills'] if not s['name']]},
    'heroes': out, 'skins': skin_catalog}

def write_catalog(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as stream: json.dump(catalog, stream, ensure_ascii=False, indent=1)

write_catalog(os.path.join(PACK, 'classic', 'heroes.json'))
write_catalog(STATIC_CATALOG)
print('original heroes:', len(out), '| Spine:', catalog['summary']['withSpine'],
    '| missing Spine:', len(catalog['summary']['missingSpine']), '| skins:', len(skin_catalog))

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
