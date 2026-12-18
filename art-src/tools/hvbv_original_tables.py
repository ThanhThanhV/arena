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
import gzip, json, os, sys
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

    # ---------------- boss (TAB_BossLevel + TAB_BossLevelReward + TAB_Vip[10051/10052] + TAB_PurchaseTimes[12])
    _, boss_lv = rows(datadir, 'TAB_BossLevel')
    _, boss_rw = rows(datadir, 'TAB_BossLevelReward')
    boss_mon = set()
    boss_levels = []
    for k in sorted(boss_lv):
        d = boss_lv[k]
        mons = [[m[0], m[1]] for m in d['u_Monster'] if isinstance(m, list) and len(m) >= 2]
        boss_mon.update(m[0] for m in mons)
        end_rw = [[e[0], e[1], e[2]] for e in (d['u_EndReward'] or []) if isinstance(e, list) and len(e) >= 3]
        lv_range = d['u_Lv'] or [0, 999]
        mode_id = d['u_Modeid'] or [425091, 60]
        boss_levels.append({
            'id': k,
            'minLevel': int(lv_range[0]) if len(lv_range) >= 1 else 0,
            'maxLevel': int(lv_range[1]) if len(lv_range) >= 2 else 999,
            'formationId': int(d['Formationid']),
            'fightGround': int(d['FightGround']),
            'modeId': int(mode_id[0]) if len(mode_id) >= 1 else 425091,
            'modeScale': int(mode_id[1]) if len(mode_id) >= 2 else 60,
            'showSkills': [int(x) for x in (d['u_ShowSkill'] or []) if isinstance(x, int) and x > 0],
            'description': d['s_Des'] or '',
            'koiReward': int(d['KoiReward']),
            'everyReward': int(d['EveryReward']),
            'endRewards': end_rw,
            'monsters': mons,
        })
        want.add(int(d['KoiReward']))
        want.add(int(d['EveryReward']))
        for e in end_rw:
            want.add(int(e[2]))
    boss_milestones = []
    for k in sorted(boss_rw):
        d = boss_rw[k]
        boss_milestones.append({'damageThreshold': int(k), 'rewardDropId': int(d['Reward'])})
        want.add(int(d['Reward']))

    # ---------------- race towers (C5: TAB_RaceTowerOpen + TAB_ClimbTower Type 2..6 + TAB_MonsterEX)
    _, race_open = rows(datadir, 'TAB_RaceTowerOpen')
    _, monsters_ex = rows(datadir, 'TAB_MonsterEX')
    rt_towers = []
    for k in sorted(race_open):
        d = race_open[k]
        rt_towers.append({
            'id': int(k),
            'race': int(d['Race']),              # TAB_ClimbTower.Type (2..6)
            'heroRace': int(d['Race']) - 1,      # TAB_Hero.HeroRace (1..5; Hỗn Loạn 7 cũng được vào theo UILine.lua:6002)
            'stageClearType': 10 + int(d['Race']),  # TAB_StageClear Type 12..16 (UITowerRace.lua:8)
            'name': d['s_Name'] or '',
            'openLevel': int(d['OpenLv']),
            'banner': int(d['Banner']),
            'openDays': [int(x) for x in (d['u_Open'] or []) if isinstance(x, int)],
            'openDesc': d['s_DescOpen'] or '',
            'dailyLimit': int(d['LevelLimit']),
        })
    rt_floors = []
    rt_mon_ids = set()
    for k in sorted(climb):
        d = climb[k]
        if d['Type'] not in (2, 3, 4, 5, 6):
            continue
        mons = [[m[0], m[1]] for m in d['u_Monster'] if isinstance(m, list) and len(m) >= 2]
        rt_mon_ids.update(m[0] for m in mons)
        want.add(int(d['FirstDrop']))
        # Compact array: [type, floor, formationId, fightGround, firstDrop, fightValueRecommend, monsters]
        rt_floors.append([int(d['Type']), int(d['Level']), int(d['Formationid']), int(d['FightGround']),
                          int(d['FirstDrop']), int(d['FightValueRecommend']), mons])
    rt_monsters = {}
    rt_skill_ids = set()
    for mid in sorted(rt_mon_ids):
        d = monsters_ex[mid]
        attrs = [[int(a[0]), int(a[1])] for a in pairs(d['u_InitialAttribute'])]
        sk = [int(x) for x in (d['u_SkillID'] or []) if isinstance(x, int) and x > 0]
        rt_skill_ids.update(sk)
        if d['NormalAttID']:
            rt_skill_ids.add(int(d['NormalAttID']))
        # Compact array: [name, level, heroType, quality, star, race, normalAtt, skillIds, shapeId, monsterType, size, fightValue, attrs]
        rt_monsters[str(mid)] = [
            d['s_Name'], int(d['Level']), int(d['HeroType']), int(d['Quality']), int(d['InitialStar']),
            int(d['HeroRace']), int(d['NormalAttID']), sk, int(d['RoleShapesID']), int(d['MonsterType']),
            int(d['Size']), int(d['MonsterFightValue']), attrs,
        ]
    rt_skills = {str(s): skill_raw[s] for s in sorted(rt_skill_ids) if s in skill_raw}
    race_tower_json = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_RaceTowerOpen', 'TAB_ClimbTower', 'TAB_MonsterEX', 'TAB_Skill', 'TAB_StageClear'),
        'towers': rt_towers,
        'floors': rt_floors,
        'monsters': rt_monsters,
        'skills': rt_skills,
    }
    boss_monsters, boss_skills = export_monsters(boss_mon)
    boss_json = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_BossLevel', 'TAB_BossLevelReward', 'TAB_Monster', 'TAB_Skill',
                           'TAB_Vip', 'TAB_PurchaseTimes', 'TAB_GlobleValue'),
        'freeAttempts': (vip_cfg(10051, 0) or [2])[0],
        'buyAttempts': (vip_cfg(10052, 0) or [2])[0],
        'buyPrices': price_list(12),
        'openDaysAfterStart': int(globle[10078]['Value']) if 10078 in globle else 7,
        'openHour': int(globle[10079]['Value']) if 10079 in globle else 8,
        'closeHour': int(globle[10080]['Value']) if 10080 in globle else 22,
        'levels': boss_levels,
        'milestones': boss_milestones,
        'monsters': boss_monsters,
        'skills': boss_skills,
    }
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

    # ---------------- duel disk + cards (E4: TAB_DueldiskGrade/Level/Hole/Open + TAB_DuelCard + TAB_Skill + TAB_Item)
    _, dd_grade = rows(datadir, 'TAB_DueldiskGrade')
    _, dd_level = rows(datadir, 'TAB_DueldiskLevel')
    _, dd_hole = rows(datadir, 'TAB_DueldiskHole')
    _, dd_open = rows(datadir, 'TAB_DueldiskOpen')
    _, dd_card = rows(datadir, 'TAB_DuelCard')
    _, item_raw_map = rows(datadir, 'TAB_Item')
    _, skill_full = rows(datadir, 'TAB_Skill')

    dd_grades = []
    for k in sorted(dd_grade):
        d = dd_grade[k]
        dd_grades.append({
            'grade': int(d['Grade']),
            'maxLevel': int(d['MaxLevel']),
            'attributes': [[int(a[0]), int(a[1])] for a in pairs(d['u_Attitude'])],
            'cost': [[int(c[0]), int(c[1])] for c in pairs(d['u_Cost'])],
            'attRatio': int(d['AttRatio']),
        })
    dd_levels = []
    for k in sorted(dd_level):
        d = dd_level[k]
        dd_levels.append({
            'level': int(d['Level']),
            'attributes': [[int(a[0]), int(a[1])] for a in pairs(d['u_Attitude'])],
            'cost': [[int(c[0]), int(c[1])] for c in pairs(d['u_Cost'])],
        })
    dd_holes = []
    for k in sorted(dd_hole):
        d = dd_hole[k]
        dd_holes.append({
            'hole': int(k),
            'clearGrade': int(d['ClearGrade']),
            'skillRounds': [int(x) for x in (d['u_SkillRound'] or []) if isinstance(x, int)],
        })
    dd_opens = []
    for k in sorted(dd_open):
        d = dd_open[k]
        dd_opens.append({
            'id': int(k),
            'type': int(d['Type']),
            'progress': int(d['Progress']),
            'description': d['s_Des'] or '',
        })
    dd_cards = []
    for k in sorted(dd_card):
        d = dd_card[k]
        iid = int(d['Item'])
        it = item_raw_map.get(iid) or {}
        skills_list = []
        for sk in pairs(d['u_Skill']):
            sid = int(sk[1])
            srow = skill_full.get(sid) or {}
            skills_list.append({
                'kind': int(sk[0]),
                'skillId': sid,
                'name': srow.get('s_Name') or '',
                'level': int(srow.get('Level') or 1),
                'icon': int(srow.get('SkillIcon') or 0),
                'description': clean_vip_text(srow.get('s_Describe') or ''),
            })
        dd_cards.append({
            'id': int(k),
            'type': int(d['Type']),
            'quality': int(d['Quality']),
            'star': int(d['Star']),
            'evoLevel': int(d['EvoLevel']),
            'evoNeedLevel': int(d['EvoNeedLevel']),
            'itemId': iid,
            'name': it.get('s_Name') or f'Thẻ #{k}',
            'icon': int(it.get('Icon') or iid),
            'features': d['s_Features'] or '',
            'lore': clean_vip_text(d['s_Describe'] if isinstance(d['s_Describe'], str) else ''),
            'itemDescribe': clean_vip_text(it.get('s_Describe') or ''),
            'sequence': int(d['Sequence'] or 0),
            'starCost': [[int(c[0]), int(c[1])] for c in pairs(d['u_StarCost'])],
            'evoCost': [[int(c[0]), int(c[1])] for c in pairs(d['u_EvoCost'])],
            'resolveReward': [[int(c[0]), int(c[1])] for c in pairs(d['u_Resolve'])],
            'skills': skills_list,
        })
    dd_packs = []
    for pid in (3501, 3502, 3503):
        it = item_raw_map.get(pid) or {}
        dd_packs.append({
            'itemId': pid,
            'name': it.get('s_Name') or f'Gói Thẻ #{pid}',
            'quality': int(it.get('Quality') or 2),
            'icon': int(it.get('Icon') or pid),
            'description': clean_vip_text(it.get('s_Describe') or ''),
        })
    dueldisk_json = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_DueldiskGrade', 'TAB_DueldiskLevel', 'TAB_DueldiskHole',
                           'TAB_DueldiskOpen', 'TAB_DuelCard', 'TAB_Skill', 'TAB_Item'),
        'grades': dd_grades,
        'levels': dd_levels,
        'holes': dd_holes,
        'openTasks': dd_opens,
        'packs': dd_packs,
        'cards': dd_cards,
    }

    # --- G5: Hệ thống Tiếp Ứng gốc (hearten_pb — TAB_Hearten*, TAB_Skill, TAB_Item, TAB_Attribute) ---
    _, sup_hearten = rows(datadir, 'TAB_Hearten')
    _, sup_level = rows(datadir, 'TAB_HeartenLevel')
    _, sup_skill_tab = rows(datadir, 'TAB_HeartenSkill')
    _, sup_refine = rows(datadir, 'TAB_HeartenRefine')
    _, sup_sprite = rows(datadir, 'TAB_HeartenSprite')
    _, sup_voice = rows(datadir, 'TAB_HeartenVoice')
    _, sup_equip_comp = rows(datadir, 'TAB_HeartenEquipComp')
    _, sup_equip_suite = rows(datadir, 'TAB_HeartenEquipSuite')
    _, sup_equip_book = rows(datadir, 'TAB_HeartenEquipHandbook')
    _, attr_tab = rows(datadir, 'TAB_Attribute')

    # Map (GroupID, Level) -> TAB_Skill row
    skill_by_group = {}
    for sid, srow in skill_full.items():
        gid = int(srow.get('GroupID') or 0)
        slv = int(srow.get('Level') or 1)
        if gid > 0:
            skill_by_group[(gid, slv)] = (int(sid), srow)

    sup_attrs = {}
    for aid, arow in attr_tab.items():
        sup_attrs[str(int(aid))] = {
            'id': int(aid),
            'name': arow.get('s_Describe') or f'Attr#{aid}',
            'icon': int(arow.get('Icon') or 2),
            'percent': int(arow.get('Percent') or 1),
        }

    sup_voices_by_id = {}
    for k in sorted(sup_voice):
        v = sup_voice[k]
        hid = int(v['HeartenID'])
        if int(v['SceneType']) == 1 and v.get('s_Voice'):
            sup_voices_by_id.setdefault(hid, []).append(v['s_Voice'])

    sup_sprites_by_id = {}
    for k in sorted(sup_sprite):
        v = sup_sprite[k]
        hid = int(v['HeartenID'])
        sid = int(v['Skill'])
        srow = skill_full.get(sid) or {}
        sup_sprites_by_id.setdefault(hid, []).append({
            'id': int(k),
            'name': v['s_Name'] or '',
            'star': int(v['Star']),
            'icon': int(v['Icon']),
            'draw': int(v['Draw']),
            'skillId': sid,
            'skillName': srow.get('s_Name') or '',
            'skillDesc': clean_vip_text(srow.get('s_Describe') or ''),
        })

    sup_heartens = []
    for k in sorted(sup_hearten):
        d = sup_hearten[k]
        if int(d.get('ActIcon') or 0) == 1:
            continue
        seal_id = int(d['HolySeal'])
        seal_it = item_raw_map.get(seal_id) or {}
        seal_attrs = [[int(a[0]), int(a[1])] for a in pairs(seal_it.get('u_AttributeID'))]
        sup_heartens.append({
            'id': int(k),
            'name': d['s_Name'] or '',
            'quality': int(d['Quality'] or 4),
            'icon': int(d['Icon'] or 1),
            'skillGroupId': int(d['Skill'] or 0),
            'holySealItemId': seal_id,
            'holySealName': seal_it.get('s_Name') or 'Quà Tiếp Ứng',
            'holySealAttrs': seal_attrs,
            'description': clean_vip_text(d['s_Des'] or ''),
            'openDesc': d['s_Open'] or '',
            'voices': sup_voices_by_id.get(int(k), []),
            'sprites': sorted(sup_sprites_by_id.get(int(k), []), key=lambda x: x['star']),
        })

    sup_levels = []
    for k in sorted(sup_level):
        d = sup_level[k]
        mat = d.get('u_Material') or []
        mat_pair = [int(mat[0]), int(mat[1])] if len(mat) >= 2 else []
        cons = [[int(c[0]), int(c[1])] for c in pairs(d.get('u_Consume'))]
        grow = d.get('u_GrowUp') or [8, 12]
        sup_levels.append({
            'heartenId': int(d['HeartenID']),
            'lv': int(d['Lv']),
            'exp': int(d['Exp'] or 0),
            'material': mat_pair,
            'consume': cons,
            'maxSkillLv': int(d['MaxSkillLv'] or 1),
            'maxSealNumber': int(d['MaxSealNumber'] or 1),
            'maxRefineLv': int(d['MaxRefineLv'] or 0),
            'growMin': int(grow[0]) if len(grow) >= 1 else 8,
            'growMax': int(grow[1]) if len(grow) >= 2 else 12,
            'attributes': [[int(a[0]), int(a[1])] for a in pairs(d.get('u_Attribute'))],
            'growAttributes': [[int(a[0]), int(a[1])] for a in pairs(d.get('u_GrowUpAttribute'))],
        })

    sup_skills = []
    for k in sorted(sup_skill_tab):
        d = sup_skill_tab[k]
        gid = int(d['GroupID'])
        slv = int(d['Level'])
        sid, srow = skill_by_group.get((gid, slv), (0, {}))
        mat = d.get('u_Material') or []
        mat_pair = [int(mat[0]), int(mat[1])] if len(mat) >= 2 else []
        cons = [[int(c[0]), int(c[1])] for c in pairs(d.get('u_Consume'))]
        sup_skills.append({
            'groupId': gid,
            'level': slv,
            'skillId': sid,
            'name': srow.get('s_Name') or '',
            'icon': int(srow.get('Icon') or srow.get('SkillIcon') or 0),
            'description': clean_vip_text(srow.get('s_Describe') or ''),
            'material': mat_pair,
            'consume': cons,
        })

    sup_refines = []
    for k in sorted(sup_refine):
        d = sup_refine[k]
        mat = d.get('u_Material') or []
        mat_pair = [int(mat[0]), int(mat[1])] if len(mat) >= 2 else []
        cons = [[int(c[0]), int(c[1])] for c in pairs(d.get('u_Consume'))]
        ua = d.get('u_Attribute') or []
        attr_pair = [int(ua[0]), int(ua[1])] if len(ua) >= 2 and isinstance(ua[0], int) else []
        sup_refines.append({
            'heartenId': int(d['HeartenID']),
            'lv': int(d['Lv']),
            'material': mat_pair,
            'consume': cons,
            'attribute': attr_pair,
        })

    sup_equips = []
    for k in sorted(sup_equip_comp):
        d = sup_equip_comp[k]
        iid = int(d['ItemID'])
        it = item_raw_map.get(iid) or {}
        sup_equips.append({
            'pos': int(d['Position']),
            'star': int(d['Amount']),
            'itemId': iid,
            'name': it.get('s_Name') or f'Linh Thú #{iid}',
            'typeDesc': it.get('s_TypeDesc') or 'Linh Thú',
            'consume': [[int(c[0]), int(c[1])] for c in pairs(d.get('u_Consume'))],
            'attributes': [[int(a[0]), int(a[1])] for a in pairs(d.get('u_Attributes'))],
        })

    sup_suites = []
    for k in sorted(sup_equip_suite):
        d = sup_equip_suite[k]
        appt = d.get('u_Appointment') or [0]
        gift = d.get('u_Gift') or [0]
        sup_suites.append({
            'stage': int(d['Amount']),
            'spriteStar': int(d['SpritStar'] or 0),
            'appointmentPct': int(appt[0]) if appt else 0,
            'giftPct': int(gift[0]) if gift else 0,
            'attributes': [[int(a[0]), int(a[1])] for a in pairs(d.get('u_Attributes'))],
            'description': clean_vip_text(d['s_Desc'] or ''),
        })

    sup_handbook = []
    for k in sorted(sup_equip_book):
        d = sup_equip_book[k]
        iid = int(d['Item'])
        it = item_raw_map.get(iid) or {}
        sup_handbook.append({
            'pos': int(k),
            'itemId': iid,
            'name': it.get('s_Name') or f'Linh Thú #{iid}',
            'star': int(d['Star'] or 5),
            'description': clean_vip_text(d['s_Desc'] or ''),
            'source': clean_vip_text(d['s_Get'] or ''),
        })

    support_json = {
        'schemaVersion': 1,
        'sourceFiles': src('TAB_Hearten', 'TAB_HeartenLevel', 'TAB_HeartenSkill', 'TAB_HeartenRefine',
                           'TAB_HeartenSprite', 'TAB_HeartenVoice', 'TAB_HeartenEquipComp',
                           'TAB_HeartenEquipSuite', 'TAB_HeartenEquipHandbook', 'TAB_Skill', 'TAB_Item', 'TAB_Attribute'),
        'freeRegenSeconds': int(globle.get(10103, {}).get('Value', 10800)),
        'resetSkillGemCost': int(globle.get(10394, {}).get('Value', 300)),
        'freeCapVip0': 5,
        'attributes': sup_attrs,
        'heartens': sup_heartens,
        'levels': sup_levels,
        'skills': sup_skills,
        'refines': sup_refines,
        'equipStages': sup_equips,
        'equipSuites': sup_suites,
        'equipHandbook': sup_handbook,
    }

    os.makedirs(outdir, exist_ok=True)
    for name, obj in (('original-pve.json', pve), ('original-campaign.json', campaign), ('original-missions.json', missions),
                      ('original-drops.json', drops_json), ('original-items.json', items_json),
                      ('original-mail.json', mail_json), ('original-vip.json', vip_json),
                      ('original-boss.json', boss_json), ('original-dueldisk.json', dueldisk_json),
                      ('original-support.json', support_json)):
        with open(os.path.join(outdir, name), 'w', encoding='utf-8') as f:
            json.dump(obj, f, ensure_ascii=False, separators=(',', ':'))
        print(name, os.path.getsize(os.path.join(outdir, name)))
    rt_path = os.path.join(outdir, 'original-race-tower.json.gz')
    with gzip.open(rt_path, 'wt', encoding='utf-8', compresslevel=9) as f:
        json.dump(race_tower_json, f, ensure_ascii=False, separators=(',', ':'))
    print('original-race-tower.json.gz', os.path.getsize(rt_path), 'rt_floors', len(rt_floors), 'rt_mons', len(rt_monsters))
    print('levels', len(level_rows), 'monsters', len(monster_rows), 'skills', len(skill_rows),
          'drops', len(drop_out), 'missing drops', len(drops_json['missing']))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
