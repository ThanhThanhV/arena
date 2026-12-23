#!/usr/bin/env python3
"""
Export authentic APK tables for:
  - E7a: Vũ Khí Độc Quyền (TAB_Exclusive, TAB_ExclusiveLevel, TAB_ExclusiveGrade)
  - E7b: Bổ Hoàn Nhân Loại (TAB_AidProject + TAB_Hero.AidProject mapping)
  - E7c: Tùy Tùng / Quan Vị Tòng Giả (TAB_Follower, TAB_FollowerQuality, TAB_FollowerRandom, TAB_FollowerLock)
  - E6 : Stand / Thế Thân (TAB_Stand, TAB_StandLevel, TAB_StandGrade, TAB_StandAttQuality, TAB_StandSkillQuality)

Outputs:
  src/main/resources/static/classic/data/original-hero-expansions.json
"""
import json
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, '..', '..'))
APK_ROOT = r'C:\Users\ADMIN\Downloads\game\assets'
DATA_DIR = os.path.join(APK_ROOT, 'src', 'data')
OUT_PATH = os.path.join(REPO_ROOT, 'src', 'main', 'resources', 'static', 'classic', 'data', 'original-hero-expansions.json')

sys.path.insert(0, SCRIPT_DIR)
import lua2py


def clean_pairs(raw):
    out = []
    if not isinstance(raw, list):
        return out
    if len(raw) == 2 and all(isinstance(x, (int, float)) for x in raw):
        return [[int(raw[0]), int(raw[1])]]
    for entry in raw:
        if isinstance(entry, list) and len(entry) >= 2 and all(isinstance(x, (int, float)) for x in entry[:2]):
            out.append([int(entry[0]), int(entry[1])])
    return out


def clean_int_list(raw):
    out = []
    if not isinstance(raw, list):
        return out
    for x in raw:
        if isinstance(x, (int, float)):
            out.append(int(x))
    return out


def clean_text(s):
    if not isinstance(s, str):
        return ''
    return s.replace('\\n', '\n').strip()


def load_dicts(name):
    cols, rows = lua2py.load_tab(DATA_DIR, name)
    res = []
    for k in sorted(rows.keys()):
        row = rows[k]
        if not isinstance(row, list):
            continue
        d = {'id': int(k)}
        for i, col in enumerate(cols):
            if i < len(row):
                d[col] = row[i]
        res.append(d)
    return res


def main():
    # --- E7a: Exclusive Weapon ---
    excl_weapons = []
    for r in load_dicts('TAB_Exclusive'):
        excl_weapons.append({
            'id': r['id'],
            'icon': int(r.get('Icon', r['id'])),
            'name': clean_text(r.get('s_Name', '')),
            'desc': clean_text(r.get('s_Describe', '')),
            'heroId': int(r.get('Hero', 0)),
            'activateCost': clean_pairs(r.get('u_ActivateCost', [])),
            'lvType': int(r.get('LvType', 1)),
        })

    excl_levels = []
    for r in load_dicts('TAB_ExclusiveLevel'):
        excl_levels.append({
            'lvType': int(r.get('LvType', 1)),
            'level': int(r.get('Level', 1)),
            'attributes': clean_pairs(r.get('u_Attitude', [])),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'score': int(r.get('LevelScore', 0)),
        })

    excl_grades = []
    for r in load_dicts('TAB_ExclusiveGrade'):
        excl_grades.append({
            'weaponId': int(r.get('Type', 0)),
            'grade': int(r.get('Grade', 0)),
            'maxLevel': int(r.get('MaxLevel', 20)),
            'attributes': clean_pairs(r.get('u_Attitude', [])),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'skills': clean_pairs(r.get('u_Skill', [])),
            'desc': clean_text(r.get('s_AttDes', '')),
            'score': int(r.get('GradeScore', 0)),
            'quality': int(r.get('Quality', 3)),
            'heroStar': int(r.get('HeroStar', 9)),
        })

    # Thuộc tính của kỹ năng mở ở từng bậc
    excl_skill_ids = {sid for g in excl_grades for sid, _ in g['skills']}
    excl_skills = sorted(
        ({'id': r['id'], 'attributes': clean_pairs(r.get('u_Attribute', []))}
         for r in load_dicts('TAB_Skill') if r['id'] in excl_skill_ids),
        key=lambda s: s['id'])

    # --- E7b: Aid Project ---
    hero_aid_groups = {}
    for r in load_dicts('TAB_Hero'):
        gid = r.get('AidProject', 0)
        if isinstance(gid, (int, float)) and int(gid) > 0:
            hero_aid_groups[str(r['id'])] = int(gid)

    aid_nodes = []
    for r in load_dicts('TAB_AidProject'):
        aid_nodes.append({
            'id': r['id'],
            'groupId': int(r.get('GroupId', 0)),
            'tree': int(r.get('Tree', 1)),
            'starId': int(r.get('StarId', 1)),
            'lineId': int(r.get('LineId', 1)),
            'round': int(r.get('Round', 0)),
            'rate': int(r.get('EvangelionRate', 0)),
            'itemCost': clean_pairs(r.get('u_Consume2', [])),
            'attributes': clean_pairs(r.get('u_Attribute', [])),
            'skills': clean_int_list(r.get('u_Skill', [])),
            'name': clean_text(r.get('s_Name', '')),
            'iconId': int(r.get('IconId', 1)),
            'desc': clean_text(r.get('s_Des', '')),
            # u_Consume1 {0 = bản thể, sao, số lượng, _} · SelfStar/SelfNum + u_ItemReturn = phần hoàn trả cộng dồn
            'heroCost': [int(x) for x in r['u_Consume1'][0][1:3]] if r.get('u_Consume1') else [],
            'selfReturn': [int(r.get('SelfStar', 0)), int(r.get('SelfNum', 0))] if r.get('SelfNum') else [],
            'itemReturn': clean_pairs(r.get('u_ItemReturn', [])),
        })

    # Kỹ năng hoàn thiện được các nút tham chiếu
    aid_skill_ids = {sid for n in aid_nodes for sid in n['skills']}
    aid_skills = []
    for r in load_dicts('TAB_Skill'):
        if r['id'] in aid_skill_ids:
            aid_skills.append({
                'id': r['id'],
                'groupId': int(r.get('GroupID', 0)),
                'level': int(r.get('Level', 1)),
                'icon': int(r.get('Icon', 0)),
                'name': clean_text(r.get('s_Name', '')),
                'desc': clean_text(r.get('s_Describe', '')),
                'attributes': clean_pairs(r.get('u_Attribute', [])),
            })

    # --- E7c: Follower (Grand Servant) ---
    follower_grades = []
    for r in load_dicts('TAB_Follower'):
        follower_grades.append({
            'grade': int(r.get('Lv', 0)),
            'name': clean_text(r.get('s_Name', '')),
            'baseAttrs': clean_pairs(r.get('u_Pvpbasic', [])),
            'randomTypes': clean_int_list(r.get('u_PvpRandom', [])),
            'upCost': clean_pairs(r.get('u_Cost', [])),
            'refreshCost': clean_pairs(r.get('u_RefreshCost', [])),
            'returnItems': clean_pairs(r.get('u_Return', [])),
            'returnCost': clean_pairs(r.get('u_ReturnCost', [])),
        })

    follower_qualities = []
    for r in load_dicts('TAB_FollowerQuality'):
        follower_qualities.append({
            'quality': int(r.get('Quality', 1)),
            'label': clean_text(r.get('s_Desc', '')),
            'color': clean_text(r.get('s_Color', 'FFFFFF')),
        })

    follower_randoms = []
    for r in load_dicts('TAB_FollowerRandom'):
        tiers = []
        raw_tiers = r.get('u_Pinzhi', [])
        if isinstance(raw_tiers, list):
            for t in raw_tiers:
                if isinstance(t, list) and len(t) >= 4:
                    tiers.append({
                        'quality': int(t[0]),
                        'weight': int(t[1]),
                        'min': int(t[2]),
                        'max': int(t[3]),
                    })
        follower_randoms.append({
            'id': r['id'],
            'randomType': int(r.get('RandomType', 1)),
            'attrId': int(r.get('Property', 0)),
            'ratio': int(r.get('Ratio', 100)),
            'step': int(r.get('Step', 10)),
            'tiers': tiers,
        })

    follower_locks = []
    for r in load_dicts('TAB_FollowerLock'):
        follower_locks.append({
            'lockNum': int(r.get('LockNum', 1)),
            'cost': clean_pairs(r.get('u_LockCost', [])),
        })

    # --- E6: Stand ---
    stands = []
    for r in load_dicts('TAB_Stand'):
        stands.append({
            'id': r['id'],
            'name': clean_text(r.get('s_Name', '')),
            'image': int(r.get('Image', r['id'])),
            'icon': int(r.get('Icon', 0)),
            'heroId': int(r.get('Hero', 0)),
            'lvType': int(r.get('LvType', 1)),
            'activateCost': clean_pairs(r.get('u_ActivateCost', [])),
            'initialRadar': clean_pairs(r.get('u_InitialGrade', [])),
            'maxRadar': clean_pairs(r.get('u_MaxGrade', [])),
            'maxAttrs': clean_pairs(r.get('u_Attr', [])),
        })

    stand_levels = []
    for r in load_dicts('TAB_StandLevel'):
        stand_levels.append({
            'lvType': int(r.get('LvType', 1)),
            'level': int(r.get('Level', 0)),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'returnCost': clean_pairs(r.get('u_ReturnCost', [])),
        })

    stand_grades = []
    for r in load_dicts('TAB_StandGrade'):
        stand_grades.append({
            'standId': int(r.get('Stand', 0)),
            'grade': int(r.get('Grade', 0)),
            'levelLimit': int(r.get('LevelLimit', 20)),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'skills': clean_int_list(r.get('u_Skill', [])),
            'radar': clean_pairs(r.get('u_SkillGrade', [])),
            'desc': clean_text(r.get('s_Desc', '')),
            'attributes': clean_pairs(r.get('u_Attr', [])),
        })

    stand_att_qualities = []
    for r in load_dicts('TAB_StandAttQuality'):
        stand_att_qualities.append({
            'id': r['id'],
            'level': int(r.get('Level', 1)),
            'label': clean_text(r.get('s_Des', '')),
            'attributes': clean_pairs(r.get('u_Attr', [])),
            'weight': int(r.get('Weight', 1000)),
        })

    stand_skill_qualities = []
    for r in load_dicts('TAB_StandSkillQuality'):
        stand_skill_qualities.append({
            'type': int(r.get('Type', 1)),
            'name': clean_text(r.get('s_Name', '')),
            'level': int(r.get('Level', 1)),
            'rank': clean_text(r.get('s_Desc', 'E')),
        })

    # --- E5: Orbment (Máy Dẫn Lực) ---
    orbments = []
    for r in load_dicts('TAB_Orbment'):
        orbments.append({
            'id': r['id'],
            'name': clean_text(r.get('s_Name', '')),
            'group': int(r.get('Group', 1)),
            'groupName': clean_text(r.get('s_GroupName', '')),
            'icon': int(r.get('Icon', 0)),
            'skillGroup': int(r.get('Skill', 0)),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'starId': int(r.get('StarID', 0)),
            'gemLimit': int(r.get('GemLimit', 3)),
        })

    orbment_holes = []
    for r in load_dicts('TAB_OrbmentHole'):
        orbment_holes.append({
            'position': int(r.get('Position', r['id'])),
            'gemTypes': clean_int_list(r.get('u_GemType', [])),
        })

    orbment_gems = []
    for r in load_dicts('TAB_OrbmentGem'):
        orbment_gems.append({
            'id': r['id'],
            'name': clean_text(r.get('s_Name', '')),
            'itemId': int(r.get('ItemID', 0)),
            'type': int(r.get('Type', 1)),
            'level': int(r.get('Level', 1)),
            'composeNeed': int(r.get('Cost', 3)),
            'composeResult': clean_pairs(r.get('u_Get', [])),
            'attributes': clean_pairs(r.get('u_Attributes', [])),
        })

    orbment_stars = []
    for r in load_dicts('TAB_OrbmentStar'):
        orbment_stars.append({
            'starId': int(r.get('StarID', 0)),
            'starLevel': int(r.get('StarLevel', 1)),
            'attributes': clean_pairs(r.get('u_Attributes', [])),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'holes': clean_int_list(r.get('u_Holes', [])),
        })

    # --- E3: Totem (Thẻ Bài / Tarot) ---
    totems = []
    for r in load_dicts('TAB_Totem'):
        totems.append({
            'id': r['id'],
            'name': clean_text(r.get('s_Name', '')),
            'desc': clean_text(r.get('s_Des', '')),
            'icon': int(r.get('Icon', 0)),
            'resolve': clean_pairs(r.get('u_Resolve', [])),
        })

    totem_levels = []
    for r in load_dicts('TAB_TotemLevel'):
        totem_levels.append({
            'totemId': int(r.get('Type', 0)),
            'level': int(r.get('Level', 1)),
            'attributes': clean_pairs(r.get('u_Attitude', [])),
            'cost': clean_pairs(r.get('u_Cost', [])),
        })

    totem_grades = []
    for r in load_dicts('TAB_TotemGrade'):
        totem_grades.append({
            'totemId': int(r.get('Type', 0)),
            'grade': int(r.get('Grade', 1)),
            'maxLevel': int(r.get('MaxLevel', 20)),
            'attributes': clean_pairs(r.get('u_Attitude', [])),
            'cost': clean_pairs(r.get('u_Cost', [])),
            'skills': clean_int_list(r.get('u_Skill', [])),
            'desc': clean_text(r.get('s_AttDes', '')),
            'quality': int(r.get('Quality', 3)),
            'qualityName': clean_text(r.get('s_QualityName', '')),
        })

    # Attribute names dictionary from TAB_Attribute
    attr_names = {}
    for r in load_dicts('TAB_Attribute'):
        attr_names[str(r['id'])] = {
            'name': clean_text(r.get('s_Describe', f"Thuộc tính #{r['id']}")),
            'percent': int(r.get('Percent', 1)) == 2,
            'icon': int(r.get('Icon', 2)),
        }

    out = {
        'exclusive': {
            'weapons': excl_weapons,
            'levels': excl_levels,
            'grades': excl_grades,
            'skills': excl_skills,
        },
        'aidProject': {
            'unlockStar': 13,
            'heroGroups': hero_aid_groups,
            'nodes': aid_nodes,
            'skills': aid_skills,
        },
        'follower': {
            'unlockPlayerLevel': 150,
            'unlockHeroStar': 18,
            'grades': follower_grades,
            'qualities': follower_qualities,
            'randoms': follower_randoms,
            'locks': follower_locks,
        },
        'stand': {
            'unlockPlayerLevel': 160,
            'unlockHeroStar': 13,
            'stands': stands,
            'levels': stand_levels,
            'grades': stand_grades,
            'attQualities': stand_att_qualities,
            'skillQualities': stand_skill_qualities,
        },
        'orbment': {
            'orbments': orbments,
            'holes': orbment_holes,
            'gems': orbment_gems,
            'stars': orbment_stars,
        },
        'totem': {
            'unlockHeroStar': 9,
            'totems': totems,
            'levels': totem_levels,
            'grades': totem_grades,
        },
        'attributes': attr_names,
    }

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))

    size_kb = os.path.getsize(OUT_PATH) / 1024.0
    print(f'Wrote {OUT_PATH} ({size_kb:.1f} KB)')
    print(f'  Exclusive: {len(excl_weapons)} weapons, {len(excl_levels)} levels, {len(excl_grades)} grades')
    print(f'  AidProject: {len(hero_aid_groups)} hero mappings, {len(aid_nodes)} nodes')
    print(f'  Follower: {len(follower_grades)} grades, {len(follower_randoms)} random rows')
    print(f'  Stand: {len(stands)} stands, {len(stand_levels)} levels, {len(stand_grades)} grades, {len(stand_att_qualities)} attQualities')
    print(f'  Orbment: {len(orbments)} orbments, {len(orbment_holes)} holes, {len(orbment_gems)} gems, {len(orbment_stars)} stars')
    print(f'  Totem: {len(totems)} totems, {len(totem_levels)} levels, {len(totem_grades)} grades')


if __name__ == '__main__':
    main()
