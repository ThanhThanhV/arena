#!/usr/bin/env python3
"""Xuất Trận Chiến Chén Thánh + Kho Báu Đế Vương từ bảng gốc sang original-grail.json.

TAB_TreasureStage (chương, thưởng sao), TAB_TreasureLevel (ải, 2 đội quái ở ải Boss), TAB_TreasureLottery*,
TAB_Goods nhóm 26..37 (Cửa Hàng Bảo Khí),
TAB_Vip 90021/90022 (lượt miễn phí / lượt mua), TAB_PurchaseTimes[16], TAB_GlobleValue 10222/10223/10224/10225/10455,
kèm TAB_Monster và TAB_Skill được tham chiếu. Điều kiện sao dùng TAB_PurgatoryTask có sẵn trong original-pve.json.
Các TAB_Drop được tham chiếu gộp thêm vào original-drops.json (chỉ thêm, không sửa dòng có sẵn).
Usage: hvbv_grail_export.py <apk>/assets/src/data <out-dir>
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_original_tables import pairs, rows
from lua2py import load_tab


def main(datadir, outdir):
    t = lambda name: rows(datadir, name)[1]
    monsters, vip, purchase, glob = t('TAB_Monster'), t('TAB_Vip'), t('TAB_PurchaseTimes'), t('TAB_GlobleValue')
    skill_header, skill_raw = load_tab(datadir, 'TAB_Skill')
    vip0 = lambda typ: next(d['u_Configure'][0] for _, d in sorted(vip.items()) if d['VIPType'] == typ)

    ids, levels = set(), []
    for k, d in sorted(t('TAB_TreasureLevel').items()):
        waves = [[[m[0], m[1]] for m in w] for w in (d['u_Monster'], d['u_Monster2']) if w and w[0]]
        ids.update(m[0] for w in waves for m in w)
        levels.append({'id': k, 'name': d['s_Name'], 'stage': d['Stage'], 'level': d['Level'], 'boss': d['Boss'],
                       'waves': waves, 'fightGround': d['FightGround'], 'firstDrop': d['FirstDrop'], 'resDrop': d['ResDrop'],
                       'starTasks': d['u_StarType'] or [], 'recommend': d['recommend'], 'picture': d['LevelPicture']})
    mon, sk_ids = {}, set()
    for mid in sorted(ids):
        d = monsters[mid]
        sk = [x for x in (d['u_SkillID'] or []) if isinstance(x, int) and x > 0]
        sk_ids.update(sk)
        if d['NormalAttID']:
            sk_ids.add(d['NormalAttID'])
        mon[str(mid)] = {
            'name': d['s_Name'], 'level': d['Level'], 'heroType': d['HeroType'], 'quality': d['Quality'],
            'star': d['InitialStar'], 'race': d['HeroRace'], 'normalAttackId': d['NormalAttID'], 'skillIds': sk,
            'shapeId': d['RoleShapesID'], 'monsterType': d['MonsterType'], 'size': d['Size'],
            'fightValue': d['MonsterFightValue'], 'attributes': {str(a[0]): a[1] for a in pairs(d['u_InitialAttribute'])},
        }
    out = {
        'schemaVersion': 1,
        'stages': [{'id': k, 'name': d['s_Name'], 'progress': d['Progress'], 'starReward': pairs(d['u_StarPrice']),
                    'banner': d['Banner'], 'background': d['Background'], 'show': d['Show']}
                   for k, d in sorted(t('TAB_TreasureStage').items())],
        'levels': levels,
        'freeCount': vip0(90021), 'buyCount': vip0(90022), 'buyPrice': pairs(purchase[16]['u_Price'])[0],
        'lottery': {
            'types': {str(k): {'item': d['u_Item'], 'cost': d['u_Cost'], 'ret': d['u_Return'], 'free': d['Free']}
                      for k, d in sorted(t('TAB_TreasureLotteryType').items())},
            'weights': [{'id': k, 'itemId': d['u_Price'][0], 'num': d['u_Price'][1], 'group': d['Group'], 'type': d['Type'],
                         'weight': d['Weight'], 'value': d['IsValue'], 'show': d['Show']}
                        for k, d in sorted(t('TAB_TreasureLotteryWeight').items())],
            'boxes': [{'id': k, 'num': d['RewardNum'], 'reward': pairs(d['u_Reward'])}
                      for k, d in sorted(t('TAB_TreasureLotteryReward').items())],
            'showItems': t('TAB_TreasureRule')[1]['u_Show'],
            'purpleMust': glob[10222]['Value'], 'orangeMust': glob[10223]['Value'],
            'personalLog': glob[10224]['Value'], 'serverLog': glob[10225]['Value'], 'gemDailyLimit': glob[10455]['Value'],
        },
        # shopType 1..12 = bộ Bảo Khí 1..12; dòng LvMin 999 là hàng đã tắt
        'shopGoods': [{'id': k, 'suit': d['GroupID'] - 25, 'position': d['ShopPosition'], 'itemId': d['ItemID'], 'num': d['Num'],
                       'drop': d['Drop'], 'showId': d['Show'], 'priceItemId': d['u_Price'][0], 'price': d['u_Price'][1],
                       'limitType': d['LimitType'], 'buyLimit': d['BuyLimit']}
                      for k, d in sorted(t('TAB_Goods').items()) if 26 <= d['GroupID'] <= 37 and d['LvMin'] < 999],
        'monsters': mon,
        'skills': {str(x): skill_raw[x] for x in sorted(sk_ids) if x in skill_raw},
    }
    want = {l[k] for l in levels for k in ('firstDrop', 'resDrop')} | {p[1] for s in out['stages'] for p in s['starReward']}
    want |= {g['drop'] for g in out['shopGoods'] if g['drop']}
    drops_path = os.path.join(outdir, 'original-drops.json')
    with open(drops_path, encoding='utf-8') as f:
        drops = json.load(f)
    add = {}
    for _, d in sorted(t('TAB_Drop').items()):
        if d['DropID'] in want and str(d['DropID']) not in drops['drops']:
            add.setdefault(str(d['DropID']), []).append([d['DropGroupID'], d['DropType'], d['DropItemID'], d['MinDropNum'],
                                                         d['MaxDropNum'], d['Weight']])
    drops['drops'].update(add)
    with open(drops_path, 'w', encoding='utf-8') as f:
        json.dump(drops, f, ensure_ascii=False, separators=(',', ':'))
    print('drops thêm', len(add), 'thiếu', sorted(want - {int(x) for x in drops['drops']}))

    path = os.path.join(outdir, 'original-grail.json')
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))
    print(path, os.path.getsize(path), 'levels', len(levels), 'monsters', len(mon), 'missing skills', len([x for x in sk_ids if x not in skill_raw]))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
