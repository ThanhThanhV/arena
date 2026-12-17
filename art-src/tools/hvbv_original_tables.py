#!/usr/bin/env python3
"""Extract original HVBV data tables (TAB_*.lua from the APK) into JSON catalogs for the BE.

Output (static/classic/data):
  original-campaign.json  TAB_Level/TAB_Chapter/TAB_StageClear/TAB_LevelPrice/TAB_RoleExp/TAB_Vip(hang-up+fast)/
                          TAB_PurchaseTimes + referenced TAB_Monster rows and their TAB_Skill rows
  original-drops.json     TAB_Drop rows referenced by campaign/missions/sign-in/items (closure)
  original-items.json     TAB_Item (compact columns)
  original-missions.json  TAB_DailyMission/TAB_DailyActive/TAB_Achievement/TAB_MainTask/TAB_MainQuest/TAB_SigninReward

Only numbers/names that ship in the client tables are copied; nothing is invented here.
Usage: hvbv_original_tables.py <apk>/assets/src/data <out-dir>
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lua2py import load_tab


def rows(datadir, name):
    h, r = load_tab(datadir, name)
    if h is None:
        raise SystemExit('missing table ' + name)
    return h, {k: dict(zip(h, v)) for k, v in r.items()}


def pairs(v):
    """Normalise {{a,b},{c,d}} / {a,b} / {{}} into [[a,b],...]."""
    if not v:
        return []
    if isinstance(v, list) and v and not isinstance(v[0], list):
        return [v] if len(v) >= 2 else []
    return [list(p) for p in v if isinstance(p, list) and len(p) >= 2]


def main(datadir, outdir):
    src = lambda *names: [n + '_*.lua' for n in names]

    # ---------------- items
    _, items = rows(datadir, 'TAB_Item')
    item_rows = []
    for k in sorted(items):
        d = items[k]
        item_rows.append({
            'id': k, 'name': d['s_Name'], 'quality': d['Quality'], 'star': d['Star'],
            'race': d['HeroRace'], 'itemType': d['ItemType'], 'icon': d['Icon'],
            'useLevel': d['UseLevel'], 'stack': d['Stack'], 'sellPrice': d['SellPrice'],
            'dropId': d['DropID'], 'giftItem': pairs(d['u_GiftItem']),
            'composeId': d['u_ComposeID'] if isinstance(d['u_ComposeID'], list) else [],
            'heroId': d['HeroID'], 'useId': d['UseID'],
            'typeDesc': d['s_TypeDesc'], 'useDesc': d['s_UseDesc'], 'describe': d['s_Describe'],
        })

    # ---------------- campaign
    _, levels = rows(datadir, 'TAB_Level')
    _, chapters = rows(datadir, 'TAB_Chapter')
    _, stage_clear = rows(datadir, 'TAB_StageClear')
    _, level_price = rows(datadir, 'TAB_LevelPrice')
    _, role_exp = rows(datadir, 'TAB_RoleExp')
    _, vip = rows(datadir, 'TAB_Vip')
    _, purchase = rows(datadir, 'TAB_PurchaseTimes')
    _, monsters = rows(datadir, 'TAB_Monster')
    _, skills = rows(datadir, 'TAB_Skill')
    skill_header, skill_raw = load_tab(datadir, 'TAB_Skill')
    _, arrangement = rows(datadir, 'TAB_Arrangment')

    level_rows, monster_ids = [], set()
    for k in sorted(levels):
        d = levels[k]
        mons = [[m[0], m[1]] for m in d['u_Monster'] if isinstance(m, list) and len(m) >= 2]
        monster_ids.update(m[0] for m in mons)
        level_rows.append({
            'id': k, 'name': d['s_Name'], 'stageName': d['s_StageName'], 'chapterId': d['ChapterId'],
            'stageId': d['StageId'], 'formationId': d['Formationid'], 'openLevel': d['OpenLevel'],
            'firstClearDrop': d['FirstClearReward'], 'hangUpDrop': d['HangUpReward'],
            'hangUpDrop2': d['HangUpReward2'], 'fightGround': d['FightGround'], 'bossShow': d['BossShow'],
            'showClearReward': d['u_ShowClearReward'] or [], 'showDrop': d['u_ShowDrop'] or [],
            'extraDrop': d['ExtraDropid'], 'reinforcementId': d['ReinforcementId'],
            'challengeCd': d['ChallengeCD'], 'monsters': mons,
        })

    def export_monsters(ids):
        rows_, sk_ids = {}, set()
        for mid in sorted(ids):
            d = monsters[mid]
            attrs = {str(a[0]): a[1] for a in pairs(d['u_InitialAttribute'])}
            sk = [x for x in (d['u_SkillID'] or []) if isinstance(x, int) and x > 0]
            sk_ids.update(sk)
            if d['NormalAttID']:
                sk_ids.add(d['NormalAttID'])
            rows_[str(mid)] = {
                'name': d['s_Name'], 'level': d['Level'], 'heroType': d['HeroType'], 'quality': d['Quality'],
                'star': d['InitialStar'], 'race': d['HeroRace'], 'normalAttackId': d['NormalAttID'],
                'skillIds': sk, 'shapeId': d['RoleShapesID'], 'monsterType': d['MonsterType'], 'size': d['Size'],
                'fightValue': d['MonsterFightValue'], 'attributes': attrs, 'skinId': d['SkinId'],
            }
        return rows_, {str(x): skill_raw[x] for x in sorted(sk_ids) if x in skill_raw}

    monster_rows, skill_ids = {}, set()
    for mid in sorted(monster_ids):
        d = monsters[mid]
        attrs = {str(a[0]): a[1] for a in pairs(d['u_InitialAttribute'])}
        sk = [s for s in (d['u_SkillID'] or []) if isinstance(s, int) and s > 0]
        skill_ids.update(sk)
        if d['NormalAttID']:
            skill_ids.add(d['NormalAttID'])
        monster_rows[str(mid)] = {
            'name': d['s_Name'], 'level': d['Level'], 'heroType': d['HeroType'], 'quality': d['Quality'],
            'star': d['InitialStar'], 'race': d['HeroRace'], 'normalAttackId': d['NormalAttID'],
            'skillIds': sk, 'shapeId': d['RoleShapesID'], 'monsterType': d['MonsterType'], 'size': d['Size'],
            'fightValue': d['MonsterFightValue'], 'attributes': attrs, 'skinId': d['SkinId'],
        }
    skill_rows = {str(s): skill_raw[s] for s in sorted(skill_ids) if s in skill_raw}

    def vip_cfg(vip_type, typ=None):
        out = {}
        for d in vip.values():
            if d['VIPType'] == vip_type and (typ is None or d['Type'] == typ):
                out[d['param']] = d['u_Configure'][0] if d['u_Configure'] else 0
        return [out[i] for i in sorted(out)]

    campaign = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_Level', 'TAB_Chapter', 'TAB_StageClear', 'TAB_LevelPrice', 'TAB_RoleExp',
                           'TAB_Vip', 'TAB_PurchaseTimes', 'TAB_Monster', 'TAB_Skill', 'TAB_Arrangment'),
        'skillColumns': skill_header,
        'levels': level_rows,
        'chapters': [{'id': k, 'name': d['s_Name'], 'mapId': d['MapID'], 'monsterShow': d['u_MonsterShow'],
                      'description': d['s_Des']} for k, d in sorted(chapters.items())],
        'stageClear': [{'id': k, 'type': d['Type'], 'rewardIndex': d['RewardIndex'], 'param': d['Param'],
                        'reward': pairs(d['u_Reward']), 'description': d['s_Description']}
                       for k, d in sorted(stage_clear.items())],
        'levelPrice': [{'id': k, 'storyGroup': d['StoryGroup'], 'picture': d['Picture1']}
                       for k, d in sorted(level_price.items())],
        'roleExp': [{'level': d['Level'], 'exp': d['Exp'], 'heroLevelMax': d['HeroLvMax'],
                     'heroLevelDrop': d['HeroLvDrop']} for k, d in sorted(role_exp.items())],
        # TAB_Vip VIPType 30000 = offline hang-up cap (hours) per VIP level; 10011/10012 = fast-fight free/buy counts
        'vip': {
            'hangUpHours': vip_cfg(30000),
            'hangUpPlayerBonusPct': [0] + vip_cfg(30011),
            'hangUpHeroExpBonusPct': vip_cfg(30012),
            'fastFreeBase': vip_cfg(10011, 0),
            'fastBuyByVip': vip_cfg(10012, 1),
            'fastPrivilegeFree': vip_cfg(10011, 2),
            'fastPrivilegeBuy': vip_cfg(10012, 2),
        },
        'fastFightPrice': purchase[2]['u_Price'][0] if isinstance(purchase[2]['u_Price'][0], list) else purchase[2]['u_Price'],
        'fastFightMinutes': 120,  # TAB_Describe[142]/[811]: "Tốc chiến ... 120 phút lợi ích treo máy"
        'arrangements': [{'id': k, 'name': d['s_Name'] if 's_Name' in d else '', 'positions': d.get('u_Point') or [], 'needLevel': d.get('NeedLv', 0)}
                         for k, d in sorted(arrangement.items())],
        'monsters': monster_rows,
        'skills': skill_rows,
    }

    def price_list(pid):
        v = purchase[pid]['u_Price']
        return v[0] if v and isinstance(v[0], list) else v

    # ---------------- PvE: Tháp Vô Tận (TAB_ClimbTower Type 1) + Phó bản ngày (TAB_Instance)
    _, climb = rows(datadir, 'TAB_ClimbTower')
    _, instance = rows(datadir, 'TAB_Instance')
    pve_mon = set()
    tower_rows = []
    for k in sorted(climb):
        d = climb[k]
        if d['Type'] != 1:
            continue
        mons = [[m[0], m[1]] for m in d['u_Monster'] if isinstance(m, list) and len(m) >= 2]
        pve_mon.update(m[0] for m in mons)
        tower_rows.append({'id': k, 'name': d['s_Name'], 'floor': d['Level'], 'formationId': d['Formationid'],
                           'fightGround': d['FightGround'], 'firstDrop': d['FirstDrop'], 'resDrop': d['ResDrop'],
                           'fightValueRecommend': d['FightValueRecommend'], 'monsters': mons})
    inst_rows = []
    for k in sorted(instance):
        d = instance[k]
        mons = [[m[0], m[1]] for m in d['u_Monster'] if isinstance(m, list) and len(m) >= 2]
        pve_mon.update(m[0] for m in mons)
        inst_rows.append({'id': k, 'name': d['s_Name'], 'type': d['Type'], 'typeName': d['s_TypeName'],
                          'difficulty': d['Difficulty'], 'difficultyIcon': d['DifficultyIcon'],
                          'formationId': d['Formationid'], 'fightValueRecommend': d['FightValueRecommend'],
                          'resDrop': d['ResDrop'], 'fightGround': d['FightGround'], 'monsters': mons})
    # Cung Hades (TAB_PurgatoryTower / TAB_PurgatoryTask / TAB_PurgatoryPrice)
    _, pur = rows(datadir, 'TAB_PurgatoryTower')
    _, pur_task = rows(datadir, 'TAB_PurgatoryTask')
    _, pur_price = rows(datadir, 'TAB_PurgatoryPrice')
    _, globle = rows(datadir, 'TAB_GlobleValue')
    pur_rows = []
    for k in sorted(pur):
        d = pur[k]
        mons = [[m[0], m[1]] for m in d['u_Monster'] if isinstance(m, list) and len(m) >= 2]
        pve_mon.update(m[0] for m in mons)
        pur_rows.append({'id': k, 'name': d['s_Name'], 'master': d['IsMaster'], 'layer': d['Level'],
                         'fightGround': d['FightGround'], 'formationId': d['Formationid'], 'firstDrop': d['FirstDrop'],
                         'resDrop': d['ResDrop'], 'starTasks': d['u_StarType'] or [], 'recommend': d['recommendation'],
                         'monsters': mons})
    purgatory = {
        'layers': pur_rows,
        'tasks': [{'id': k, 'type': d['Type'], 'progress': d['Progress'], 'description': d['s_Describe'],
                   'heroNumber': d['u_HeroNumber'] if d['u_HeroNumber'] and d['u_HeroNumber'][0] else []}
                  for k, d in sorted(pur_task.items())],
        'starRewards': [{'id': k, 'type': d['Type'], 'dropId': d['DropId'], 'star': d['Star'], 'index': d['Index']}
                        for k, d in sorted(pur_price.items())],
        'openTowerFloor': globle[10147]['Value'], 'masterStars': globle[10145]['Value'],
        'freeSweep': vip_cfg(90011, 0)[0], 'buySweep': vip_cfg(90012, 0)[0],
    }
    pve_monsters, pve_skills = export_monsters(pve_mon)
    pve = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_ClimbTower', 'TAB_Instance', 'TAB_Monster', 'TAB_Skill', 'TAB_Vip', 'TAB_PurchaseTimes'),
        'tower': tower_rows,
        'purgatory': purgatory,
        'instances': inst_rows,
        # TAB_Vip VIP0: 10021 càn quét tháp miễn phí/ngày, 10022 lượt mua càn quét; 10031 PB ngày miễn phí, 10032 lượt mua
        'vip0': {'towerFreeSweep': vip_cfg(10021, 0)[0], 'towerBuySweep': vip_cfg(10022, 1)[0],
                 'instanceFree': vip_cfg(10031, 0)[0], 'instanceBuy': (vip_cfg(10032, 1) or [0])[0]},
        'towerSweepPrice': price_list(1),
        'instancePrice': {str(t): price_list(20 if t == 6 else t + 2) for t in range(1, 7)},
        'monsters': pve_monsters,
        'skills': pve_skills,
    }

    # ---------------- missions / sign-in
    _, daily = rows(datadir, 'TAB_DailyMission')
    _, active = rows(datadir, 'TAB_DailyActive')
    _, ach = rows(datadir, 'TAB_Achievement')
    _, main_task = rows(datadir, 'TAB_MainTask')
    _, main_quest = rows(datadir, 'TAB_MainQuest')
    _, signin = rows(datadir, 'TAB_SigninReward')
    missions = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_DailyMission', 'TAB_DailyActive', 'TAB_Achievement', 'TAB_MainTask',
                           'TAB_MainQuest', 'TAB_SigninReward'),
        'daily': [{'id': k, 'open': d['Open'], 'type': d['Type'], 'name': d['s_Name'], 'param': d['u_Param'],
                   'progress': d['Progress'], 'jumpId': d['Jumpid'], 'enliven': d['Enliven'],
                   'dropId': d['Dropid'], 'order': d['Order']} for k, d in sorted(daily.items())],
        'dailyActive': [{'id': k, 'enliven': d['Enliven'], 'dropId': d['Dropid']} for k, d in sorted(active.items())],
        'achievements': [{'id': k, 'open': d['Open'], 'type': d['Type'], 'group': d['Group'], 'index': d['Index'],
                          'name': d['s_Name'], 'param': d['u_Param'], 'progress': d['Progress'],
                          'dropId': d['Dropid'], 'jumpId': d['Jumpid'], 'compareType': d['CompareType'],
                          'order': d['Order']} for k, d in sorted(ach.items())],
        'mainTasks': [{'id': k, 'type': d['Type'], 'param': d['u_Param'], 'progress': d['Progress'],
                       'dropId': d['Dropid'], 'description': d['s_Des'], 'jump': d['Jump']}
                      for k, d in sorted(main_task.items())],
        'mainQuests': [{'id': k, 'title': d['s_Title'], 'description': d['s_Des'],
                        'achievementIds': d['u_AchievemenId'], 'levelUpReward': d['u_LvupReward'],
                        'jump': d['Jump']} for k, d in sorted(main_quest.items())],
        'signin': [{'day': k, 'reward': d['u_SigninReward'], 'sumReward': pairs(d['u_SumSigninReward'])}
                   for k, d in sorted(signin.items())],
    }

    # ---------------- drops (closure of referenced drop ids)
    _, drops = rows(datadir, 'TAB_Drop')
    by_id = {}
    for k in sorted(drops):
        d = drops[k]
        by_id.setdefault(d['DropID'], []).append([d['DropGroupID'], d['DropType'], d['DropItemID'],
                                                  d['MinDropNum'], d['MaxDropNum'], d['Weight']])
    want = set()
    for lv in level_rows:
        want.update([lv['firstClearDrop'], lv['hangUpDrop'], lv['hangUpDrop2'], lv['extraDrop']])
    for t in tower_rows:
        want.update([t['firstDrop'], t['resDrop']])
    for t in inst_rows:
        want.add(t['resDrop'])
    for t in pur_rows:
        want.update([t['firstDrop'], t['resDrop']])
    for t in purgatory['starRewards']:
        want.add(t['dropId'])
    for m in missions['daily'] + missions['dailyActive'] + missions['achievements'] + missions['mainTasks']:
        want.add(m['dropId'])
    item_ids = {it['id'] for it in item_rows}
    for it in item_rows:
        want.add(it['dropId'])
        # u_ComposeID = {đích, số mảnh}; đích không phải TAB_Item (vd mảnh ngẫu nhiên 6009 → 2601) là DropID
        if it['composeId'] and it['composeId'][0] not in item_ids:
            want.add(it['composeId'][0])
    want.discard(0)
    drop_out = {str(i): by_id[i] for i in sorted(want) if i in by_id}
    drops_json = {
        'schemaVersion': 1, 'sourceFiles': src('TAB_Drop'),
        'columns': ['groupId', 'dropType', 'itemId', 'min', 'max', 'weight'],
        'missing': sorted(i for i in want if i not in by_id),
        'drops': drop_out,
    }
    items_json = {'schemaVersion': 1, 'sourceFiles': src('TAB_Item'), 'items': item_rows}

    # ---------------- mail (TAB_Mail + TAB_GlobleValue 60/61)
    _, mail_tab = rows(datadir, 'TAB_Mail')
    mail_rows = [{
        'id': k,
        'title': d['s_Title'],
        'content': d['s_Content'],
        'from': d['s_From'],
        'excel': [x for x in (d['u_Excel'] or []) if isinstance(x, str)],
        'field': [x for x in (d['u_Field'] or []) if isinstance(x, str)],
    } for k, d in sorted(mail_tab.items())]
    mail_json = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_Mail', 'TAB_GlobleValue'),
        'maxMailCount': int(globle[60]['Value']),
        'expireDays': int(globle[61]['Value']),
        'mails': mail_rows,
    }

    # ---------------- vip (TAB_VipPrivilege + TAB_Vip + TAB_VipShow + TAB_GlobleValue[10393])
    import re as _re
    def clean_vip_text(s):
        if not s:
            return ''
        s = _re.sub(r'#C\([^)]*\)', '', s)
        s = _re.sub(r'<color=[^>]*>|</color>', '', s)
        s = s.replace(' n n', ' ').replace('\n', ' ')
        return _re.sub(r'\s+', ' ', s).strip()

    _, vip_priv = rows(datadir, 'TAB_VipPrivilege')
    _, vip_show = rows(datadir, 'TAB_VipShow')
    vip_numeric = {}
    vip_rules = {}
    for k in sorted(vip):
        d = vip[k]
        if d['Type'] == 1:
            lv = int(d['param'])
            vt = int(d['VIPType'])
            val = int(d['u_Configure'][0]) if d['u_Configure'] else 0
            vip_numeric.setdefault(lv, {})[vt] = val
            desc = clean_vip_text(d['s_Description'])
            if desc:
                vip_rules.setdefault(lv, []).append({
                    'text': desc,
                    'isNew': int(d['New']) == 1,
                    'isUp': int(d['ValueUp']) == 1,
                    'top': int(d['Top']),
                    'order': k,
                })
    vip_tiers = []
    for k in sorted(vip_priv):
        d = vip_priv[k]
        lv = int(d['Vip'])
        cost = d['u_WeekGiftsCost'] or []
        nums = vip_numeric.get(lv, {})
        rules = sorted(vip_rules.get(lv, []), key=lambda x: (-x['top'], x['order']))
        vip_tiers.append({
            'vip': lv,
            'vipExp': int(d['VipExp']),
            'giftsId': int(d['Gifts']),
            'weekGiftsId': int(d['WeekGifts']),
            'costItemId': int(cost[0]) if len(cost) >= 1 else 8002,
            'costAmount': int(cost[1]) if len(cost) >= 2 else 0,
            'originalCost': int(cost[2]) if len(cost) >= 3 else 0,
            'title': d['s_title'] or '',
            'maxShowVip': int(d['MaxShowVip']),
            'hangUpHours': nums.get(30000, 12),
            'hangUpPlayerExpBonusPct': nums.get(30011, 0),
            'hangUpHeroExpBonusPct': nums.get(30012, 0),
            'fastFightBuy': nums.get(10012, 3),
            'towerSweepBuy': nums.get(10022, 3),
            'instanceBuy': nums.get(10032, 0),
            'privileges': [{'text': r['text'], 'isNew': r['isNew'], 'isUp': r['isUp']} for r in rules],
        })
    vip_shows = [{
        'id': k,
        'roleLv': int(d['RoleLv']),
        'minVip': int(d['u_RoleVip'][0]) if d['u_RoleVip'] and len(d['u_RoleVip']) >= 1 else 0,
        'maxVip': int(d['u_RoleVip'][1]) if d['u_RoleVip'] and len(d['u_RoleVip']) >= 2 else 0,
        'show': int(d['Show']),
        'description': clean_vip_text(d['s_Des']),
    } for k, d in sorted(vip_show.items())]
    vip_json = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_VipPrivilege', 'TAB_Vip', 'TAB_VipShow', 'TAB_GlobleValue'),
        'svipThreshold': int(globle[10393]['Value']) if 10393 in globle else 18,
        'tiers': vip_tiers,
        'shows': vip_shows,
    }

    os.makedirs(outdir, exist_ok=True)
    for name, obj in (('original-pve.json', pve), ('original-campaign.json', campaign), ('original-missions.json', missions),
                      ('original-drops.json', drops_json), ('original-items.json', items_json),
                      ('original-mail.json', mail_json), ('original-vip.json', vip_json)):
        with open(os.path.join(outdir, name), 'w', encoding='utf-8') as f:
            json.dump(obj, f, ensure_ascii=False, separators=(',', ':'))
        print(name, os.path.getsize(os.path.join(outdir, name)))
    print('levels', len(level_rows), 'monsters', len(monster_rows), 'skills', len(skill_rows),
          'drops', len(drop_out), 'missing drops', len(drops_json['missing']))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
