#!/usr/bin/env python3
"""Xuất Thế Giới Hỗn Loạn từ bảng gốc sang original-chaos.json.

TAB_ChaosType (5 thế giới, ngày mở, kỹ năng Boss), TAB_ChaosLevel (10 tầng mỗi thế giới), TAB_ChaosReward (thưởng hạng tuần),
TAB_Vip 10071/10072 (lượt miễn phí / lượt mua), TAB_PurchaseTimes[13], kèm TAB_Monster và TAB_Skill được tham chiếu.
Các TAB_Drop được tham chiếu gộp thêm vào original-drops.json (chỉ thêm, không sửa dòng có sẵn).
Usage: hvbv_chaos_export.py <apk>/assets/src/data <out-dir>
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_original_tables import pairs, rows
from lua2py import load_tab


def main(datadir, outdir):
    t = lambda name: rows(datadir, name)[1]
    monsters, vip, heroes, skills = t('TAB_Monster'), t('TAB_Vip'), t('TAB_Hero'), t('TAB_Skill')
    skill_raw = load_tab(datadir, 'TAB_Skill')[1]
    vip0 = lambda typ: next(d['u_Configure'][0] for _, d in sorted(vip.items()) if d['VIPType'] == typ and d['Type'] == 0)

    ids, levels = set(), []
    for k, d in sorted(t('TAB_ChaosLevel').items()):
        mons = [[m[0], m[1]] for m in d['u_Monster']]
        ids.update(m[0] for m in mons)
        levels.append({'id': k, 'race': d['Race'], 'level': d['Level'], 'name': d['s_Name'], 'monsters': mons,
                       'fightGround': d['FightGround'], 'firstDrop': d['DropId'], 'sweepDrop': d['DropId2'], 'power': d['ShowCombat']})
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

    def show_skill(sid):
        d = skills[sid]
        return {'id': sid, 'icon': d['Icon'], 'level': d['Level'], 'name': d['s_Name'], 'desc': d['s_Describe']}

    # Mỗi thế giới có một kỹ năng sân 5100x trên quái: "Tấn công của anh hùng <hệ> +50%"
    race_names = {'Khoa Học': 1, 'Ma Pháp': 2, 'Chiến Đấu': 3, 'Thần Minh': 4, 'Ác Ma': 5}
    worlds = []
    for k, d in sorted(t('TAB_ChaosType').items()):
        boost = next(r for n, r in race_names.items() if n in d['s_Describe'])
        worlds.append({'race': k, 'name': d['s_Name'], 'describe': d['s_Describe'], 'boostRace': boost, 'boostPct': 0.5,
                       'heroId': d['Heroid'], 'heroName': heroes[d['Heroid']]['s_Name'], 'days': d['u_Day'],
                       'skills': [show_skill(s) for s in d['u_ShowSkillid']]})
    out = {
        'schemaVersion': 1, 'worlds': worlds, 'levels': levels,
        'freeCount': vip0(10071), 'buyCount': vip0(10072), 'buyPrice': pairs(t('TAB_PurchaseTimes')[13]['u_Price'])[0],
        'rankRewards': [{'from': d['u_Rank'][0], 'to': d['u_Rank'][1], 'dropId': d['DropId']} for _, d in sorted(t('TAB_ChaosReward').items())],
        'monsters': mon, 'skills': {str(x): skill_raw[x] for x in sorted(sk_ids) if x in skill_raw},
    }
    want = {l[k] for l in levels for k in ('firstDrop', 'sweepDrop')} | {r['dropId'] for r in out['rankRewards']}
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

    path = os.path.join(outdir, 'original-chaos.json')
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))
    print(path, os.path.getsize(path), 'levels', len(levels), 'monsters', len(mon), 'thiếu kỹ năng', [x for x in sk_ids if x not in skill_raw])


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
