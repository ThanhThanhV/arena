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
    for table_key, values in rows.items():
        group, level = field(values, columns, 'GroupID'), field(values, columns, 'Level')
        row = row_dict(header, values)
        if group is not None and (group not in result or level == 1):
            result[group] = row
        # TAB_Hero may reference a TAB_Skill row key instead of its GroupID.
        result.setdefault(table_key, row)
    return result

def read_skill(skill_id, source_skills, local_skills, skill_icon_dir):
    source, local = source_skills.get(skill_id, {}), local_skills.get(skill_id, {})
    # datai/TAB_Skill có một số dòng cũ chép nhầm (vd 43513 Thần Sấm Thor dính tên Saber + mô tả chữ Hán) -> ưu tiên data/TAB_Skill chuẩn APK!
    local_desc = str(lua_value(local['s_Describe']) or '') if local.get('s_Describe') else ''
    skip_local = bool(re.search(r'[\u4e00-\u9fff]', local_desc)) or str(skill_id).startswith('43513')
    def get(key):
        if not skip_local and local.get(key):
            val = lua_value(local[key])
            if not (isinstance(val, str) and re.search(r'[\u4e00-\u9fff]', val)):
                return val
        return lua_value(source[key]) if source.get(key) else None
    icon = get('Icon')
    return {'id': int(skill_id), 'groupId': get('GroupID'), 'name': get('s_Name'), 'description': get('s_Describe'),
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

# Thư Viện (UIMyHeroBag trang 2): mỗi tướng một dòng TAB_StarModel có HandbookDisplay khác 0
star_header, star_rows = load_tab('StarModel')
star_columns = {name: i for i, name in enumerate(star_header or [])}
handbook = {}
for values in star_rows.values():
    if field(values, star_columns, 'HandbookDisplay'):
        handbook[field(values, star_columns, 'HeroId')] = {
            key: field(values, star_columns, column)
            for key, column in (('star', 'Star'), ('level', 'Level'), ('quality', 'Quality'), ('order', 'HandbookOrder'))}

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
        'typeInfo': g('s_HeroTypeInfo') or gi('s_HeroTypeInfo'), 'typeShow': gi('s_HeroTypeShow') or g('s_HeroTypeShow'),
        'heroGroup': g('HeroGroup'), 'initialStar': g('InitialStar'), 'quality': g('Quality'), 'sequence': g('Sequence'),
        'isCoreHero': g('IsCoreHero'), 'showQuality': g('s_ShowQuality'), 'handbook': handbook.get(hero_id),
        'playable': hero_id not in {12408, 52512},
        'playableKind': 'placeholder' if hero_id == 12408 else 'npc' if hero_id == 52512 else None,
        'skinId': g('SkinId'), 'normalAttackId': g('NormalAttID'), 'skillIds': skill_ids, 'skills': skills,
        'extraSkillIds': extra_skill_ids, 'extraSkills': extra_skills,
        'modelId': model_id, 'model': 'sanim_' + model_id, 'modelAvailable': spine_ok,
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
        'playableHeroCount': sum(1 for h in out if h['playable']),
        'nonPlayableHeroIds': [h['id'] for h in out if not h['playable']],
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


# Export the complete source combat rows separately from the visual catalog.
# TAB_Hero stores references that are usually GroupIDs, but a small number of
# NPC/Boss entries point directly at TAB_Skill row keys. Resolve both forms.
def parse_lua_value(token):
    token = token.strip()
    if token.startswith('{') and token.endswith('}'):
        return [parse_lua_value(value) for value in split_top(token[1:-1])]
    if token.startswith('"') and token.endswith('"'):
        return token[1:-1]
    if token == 'nil': return None
    if token == 'true': return True
    if token == 'false': return False
    try: return int(token)
    except ValueError:
        try: return float(token)
        except ValueError: return token

skill_columns = {name: i for i, name in enumerate(skill_header or [])}
skill_groups = {}
for table_key, values in skill_rows.items():
    group_id = field(values, skill_columns, 'GroupID')
    if group_id is not None:
        skill_groups.setdefault(int(group_id), []).append({
            'tableKey': int(table_key),
            'values': [parse_lua_value(value) for value in values]
        })
for levels in skill_groups.values():
    levels.sort(key=lambda row: (row['values'][4], row['tableKey']))

def resolve_skill_group(reference_id):
    if reference_id in skill_groups:
        return reference_id
    referenced_row = skill_rows.get(reference_id)
    if referenced_row:
        group_id = field(referenced_row, skill_columns, 'GroupID')
        if group_id is not None:
            return int(group_id)
    return None

def source_skill(reference_id):
    group_id = resolve_skill_group(reference_id)
    return {
        'groupId': group_id or 0,
        'referenceId': int(reference_id),
        'levels': skill_groups.get(group_id, []) if group_id is not None else []
    }

source_heroes = []
missing_skill_groups = []
missing_normal_attacks = []
for hero_id, values in sorted(hero_rows.items()):
    source = {key: parse_lua_value(value) for key, value in row_dict(hero_header, values).items()}
    normal_reference = int(source.get('NormalAttID') or 0)
    normal_attack = source_skill(normal_reference)
    if not normal_attack['levels']:
        missing_normal_attacks.append({'heroId': hero_id, 'groupId': normal_reference})
    skills = [source_skill(int(reference)) for reference in (source.get('u_SkillID') or [])]
    extra_skills = [source_skill(int(reference)) for reference in (source.get('u_ExtraSkillID') or [])]
    for skill in skills:
        if not skill['levels']:
            missing_skill_groups.append({'heroId': hero_id, 'skillGroupId': skill['referenceId']})
    source_heroes.append({
        'id': hero_id,
        'source': source,
        'normalAttack': normal_attack,
        'skills': skills,
        'extraSkills': extra_skills
    })

source_catalog = {
    'schemaVersion': 1,
    'sourceFiles': ['TAB_Hero', 'TAB_Skill'],
    'heroCount': len(source_heroes),
    'skillRecordCount': len(skill_rows),
    'missingSkillGroups': missing_skill_groups,
    'missingNormalAttacks': missing_normal_attacks,
    'heroes': source_heroes
}
for target in [
    os.path.join(PACK, 'classic', 'original-hero-source.json'),
    os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..',
        'src', 'main', 'resources', 'static', 'classic', 'data', 'original-hero-source.json'))
]:
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, 'w', encoding='utf-8') as stream:
        json.dump(source_catalog, stream, ensure_ascii=False, indent=1)
print('original hero source:', len(source_heroes), '| skill rows:', len(skill_rows),
    '| missing skill groups:', len(missing_skill_groups), '| missing normal attacks:', len(missing_normal_attacks))


# Export the original summon definitions and all referenced weighted drop rows.
wild_header, wild_rows = load_tab('WildCatch')
drop_header, drop_rows = load_tab('Drop')
lucky_header, lucky_rows = load_tab('WildCatchLucky')
lucky_level_header, lucky_level_rows = load_tab('WildCatchLv')
show_header, show_rows = load_tab('WildCatchShow')

def parse_lua_value(value):
    value = value.strip()
    if value.startswith('{') and value.endswith('}'):
        return [parse_lua_value(part) for part in split_top(value[1:-1])]
    if value == 'nil': return None
    if value == 'true': return True
    if value == 'false': return False
    return lua_value(value)

def parsed_table_row(header, values):
    return {key: parse_lua_value(value) for key, value in row_dict(header, values).items()}

wild_entries = []
referenced_drop_ids = set()
for table_key, values in sorted(wild_rows.items()):
    row = parsed_table_row(wild_header, values)
    drop_ids = row.get('u_DropId') or []
    referenced_drop_ids.update(int(value) for value in drop_ids)
    for field_name in ('FirstFree', 'FreeDrop', 'FirstPay'):
        if row.get(field_name):
            referenced_drop_ids.add(int(row[field_name]))
    item_cost = row.get('u_ItemId') or []
    alternative_cost = row.get('u_Instead') or []
    wild_entries.append({
        'id': int(table_key),
        'icon': row.get('Icon'),
        'name': row.get('s_Name'),
        'firstFreeDropId': row.get('FirstFree'),
        'dailyFreeDropId': row.get('FreeDrop'),
        'freeIntervalSeconds': row.get('FreeGive'),
        'firstPaidDropId': row.get('FirstPay'),
        'dropIds': drop_ids,
        'pointsPerPull': row.get('AccruedNum'),
        'maxPulls': row.get('MaxCatchNum'),
        'itemCost': {'itemId': item_cost[0], 'count': item_cost[1]} if len(item_cost) >= 2 else None,
        'alternativeCost': {'itemId': alternative_cost[0], 'count': alternative_cost[1]}
            if len(alternative_cost) >= 2 else None,
        'description': row.get('s_BallDescribe'),
        'oddsDescription': row.get('s_OddsDescribe'),
        'sort': row.get('Sort')
    })

lucky_rewards = []
for table_key, values in sorted(lucky_rows.items()):
    row = parsed_table_row(lucky_header, values)
    if row.get('Dropid'):
        referenced_drop_ids.add(int(row['Dropid']))
    lucky_rewards.append({
        'id': int(table_key),
        'cumulative': row.get('Cumulative'),
        'dropId': row.get('Dropid'),
        'needCard': row.get('NeedCard'),
        'description': row.get('s_Descrip'),
        'tips': row.get('s_Tips'),
        'heroId': row.get('HeroId')
    })

drop_pools = {}
for table_key, values in sorted(drop_rows.items()):
    row = parsed_table_row(drop_header, values)
    drop_id = int(row['DropID'])
    if drop_id not in referenced_drop_ids:
        continue
    entry = {
        'tableKey': int(table_key),
        'groupId': row.get('DropGroupID'),
        'type': row.get('DropType'),
        'itemId': row.get('DropItemID'),
        'min': row.get('MinDropNum'),
        'max': row.get('MaxDropNum'),
        'weight': row.get('Weight')
    }
    if row.get('DropType') == 1 and int(row.get('DropItemID') or 0) in hero_rows:
        hero_values = hero_rows[int(row['DropItemID'])]
        hero_columns = {name: i for i, name in enumerate(hero_header or [])}
        entry['heroName'] = field(hero_values, hero_columns, 's_Name')
        entry['initialStar'] = field(hero_values, hero_columns, 'InitialStar')
    drop_pools.setdefault(str(drop_id), []).append(entry)

pool_coverage = {}
for drop_id, rows in drop_pools.items():
    hero_ids = sorted({int(row['itemId']) for row in rows if row['type'] == 1})
    pool_coverage[drop_id] = {
        'rows': len(rows),
        'heroCount': len(hero_ids),
        'unmappedHeroIds': [hero_id for hero_id in hero_ids if hero_id not in hero_rows],
        'totalWeight': sum(int(row['weight'] or 0) for row in rows)
    }

pity_levels = []
for table_key, values in sorted(lucky_level_rows.items()):
    row = parsed_table_row(lucky_level_header, values)
    pity_levels.append({
        'level': int(table_key),
        'findS1': row.get('FindS1'),
        'findSn': row.get('FindSn'),
        'findAn': row.get('FindAn'),
        'findSS': row.get('FindSS')
    })

hero_display_odds = []
for table_key, values in sorted(show_rows.items()):
    row = parsed_table_row(show_header, values)
    hero_display_odds.append({
        'originalHeroId': int(table_key),
        'show': row.get('u_Show'),
        'probabilities': row.get('u_Probability'),
        'name': row.get('s_Name')
    })

summon_catalog = {
    'schemaVersion': 1,
    'sourceFiles': ['TAB_WildCatch', 'TAB_Drop', 'TAB_WildCatchLucky',
                    'TAB_WildCatchLv', 'TAB_WildCatchShow'],
    'banners': wild_entries,
    'dropPools': drop_pools,
    'luckyRewards': lucky_rewards,
    'pityLevels': pity_levels,
    'heroDisplayOdds': hero_display_odds,
    'poolCoverage': pool_coverage
}
for target in [
    os.path.join(PACK, 'classic', 'original-hero-summon.json'),
    os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..',
        'src', 'main', 'resources', 'static', 'classic', 'data', 'original-hero-summon.json'))
]:
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, 'w', encoding='utf-8') as stream:
        json.dump(summon_catalog, stream, ensure_ascii=False, indent=1)
print('original summon banners:', len(wild_entries), '| drop pools:', len(drop_pools),
    '| pity levels:', len(pity_levels), '| show odds:', len(hero_display_odds))


# Export all source-backed acquisition routes for the original 97-entry roster.
activity_exchange_header, activity_exchange_rows = load_tab('ActivityHeroExchange')
prophet_exchange_header, prophet_exchange_rows = load_tab('ProphetExchange')
hero_soul_header, hero_soul_rows = load_tab('HeroSoul')
guide_task_header, guide_task_rows = load_tab('GuideTask')

activity_exchange = []
activity_hero_ids = set()
for table_key, values in sorted(activity_exchange_rows.items()):
    row = parsed_table_row(activity_exchange_header, values)
    hero_id = int(row['HeroID'])
    activity_hero_ids.add(hero_id)
    activity_exchange.append({
        'originalHeroId': hero_id,
        'exchangeValue': row.get('Value')
    })

prophet_exchange = []
prophet_hero_ids = set()
for table_key, values in sorted(prophet_exchange_rows.items()):
    row = parsed_table_row(prophet_exchange_header, values)
    candidates = []
    for candidate in row.get('u_Hero') or []:
        hero_id, weight = int(candidate[0]), int(candidate[1])
        prophet_hero_ids.add(hero_id)
        candidates.append({'originalHeroId': hero_id, 'weight': weight})
    demand = row.get('u_Demand') or []
    prophet_exchange.append({
        'id': int(table_key),
        'race': row.get('Race'),
        'star': row.get('Star'),
        'heroes': candidates,
        'cost': {'itemId': demand[0], 'count': demand[1]} if len(demand) >= 2 else None
    })

hero_soul = []
for table_key, values in sorted(hero_soul_rows.items()):
    row = parsed_table_row(hero_soul_header, values)
    hero_soul.append({
        'id': int(table_key),
        'originalHeroId': row.get('HeroID'),
        'score': row.get('Score'),
        'sendBack': row.get('u_SendBack'),
        'rebornCost': row.get('u_RebornCost'),
        'dialogue': row.get('s_Dialogue')
    })

guide_values = guide_task_rows.get(5003)
if not guide_values:
    raise ValueError('Missing original tutorial first-summon guide task 5003')
guide_row = parsed_table_row(guide_task_header, guide_values)
guide_action = guide_row.get('u_ExecuteScript') or []
guide_reward = guide_row.get('u_TypeParameter') or []
if len(guide_action) < 2 or not guide_reward or not guide_reward[0]:
    raise ValueError('Tutorial task 5003 no longer contains the verified first-summon action/reward')
tutorial_first_summon = {
    'guideTaskId': 5003,
    'nextGuideTaskId': guide_row.get('JumpId'),
    'action': f'{guide_action[0]}.{guide_action[1]}',
    'originalHeroId': int(guide_reward[0][0]),
    'fixedHeroReward': True
}

standard_summon_hero_ids = set()
for rows in drop_pools.values():
    for row in rows:
        if row['type'] == 1:
            standard_summon_hero_ids.add(int(row['itemId']))

non_playable_heroes = [
    {'originalHeroId': 12408, 'kind': 'placeholder', 'name': 'Anh Hùng Vô Hiệu',
     'reason': 'TAB_Hero invalid hero placeholder; not present in summon or exchange acquisition tables.'},
    {'originalHeroId': 52512, 'kind': 'npc', 'name': 'Boss Guild',
     'reason': 'Boss/NPC source entry without player acquisition route or playable character assets.'}
]
# Bể Ước Nguyện (TAB_WishTotal): nguồn duy nhất của tướng chỉ ra trong sự kiện, vd Naruto 51518
wish_header, wish_rows = load_tab('WishTotal')
wish_hero_ids = {int(lua_value(v[2])) for v in wish_rows.values()} & set(hero_rows)
non_playable_ids = {row['originalHeroId'] for row in non_playable_heroes}
playable_hero_ids = set(int(hero_id) for hero_id in hero_rows) - non_playable_ids
covered_playable_ids = playable_hero_ids & (
    standard_summon_hero_ids | activity_hero_ids | prophet_hero_ids | wish_hero_ids
)
uncovered_playable_ids = sorted(playable_hero_ids - covered_playable_ids)
if len(playable_hero_ids) != 97 or uncovered_playable_ids:
    raise ValueError(f'Original playable hero acquisition coverage incomplete: {uncovered_playable_ids}')

acquisition_catalog = {
    'schemaVersion': 2,
    'sourceFile': 'src/main/java/com/academy/arena/game/assets/src/data/TAB_GuideTask_1.lua',
    'sourceFiles': ['TAB_WildCatch', 'TAB_Drop', 'TAB_ActivityHeroExchange',
                    'TAB_ProphetExchange', 'TAB_HeroSoul'],
    'tutorialFirstSummon': tutorial_first_summon,
    'activityHeroExchange': activity_exchange,
    'prophetExchange': prophet_exchange,
    'heroSoul': hero_soul,
    'nonPlayableHeroes': non_playable_heroes,
    'acquisitionCoverage': {
        'playableHeroCount': len(playable_hero_ids),
        'standardSummonHeroIds': sorted(standard_summon_hero_ids),
        'activityHeroExchangeHeroIds': sorted(activity_hero_ids),
        'prophetExchangeHeroIds': sorted(prophet_hero_ids),
        'wishHeroIds': sorted(wish_hero_ids),
        'playableHeroIds': sorted(playable_hero_ids),
        'coveredPlayableHeroIds': sorted(covered_playable_ids),
        'uncoveredPlayableHeroIds': uncovered_playable_ids
    }
}
for target in [
    os.path.join(PACK, 'classic', 'original-hero-acquisition.json'),
    os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..',
        'src', 'main', 'resources', 'static', 'classic', 'data', 'original-hero-acquisition.json'))
]:
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, 'w', encoding='utf-8') as stream:
        json.dump(acquisition_catalog, stream, ensure_ascii=False, indent=1)
print('original acquisition:', len(playable_hero_ids), 'playable heroes covered; '
    'activity exchanges:', len(activity_exchange), '| prophet groups:', len(prophet_exchange))
