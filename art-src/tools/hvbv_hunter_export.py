#!/usr/bin/env python3
"""Xuất Thợ Săn × Thí Luyện (TAB_HunterTrial, 1500 ải) và Thảo Phạt × Vua Kiến (TAB_HunterAnt, 90 ải) → original-hunter.json.gz.

Chạy: python3 art-src/tools/hvbv_hunter_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write

# Ba hộ vệ: 12005 thủ + kháng bạo, 12006 tốc + công, 12007 hồi HP đầu lượt; mức % nằm trong mô tả
STATS = {12005: [4, 103], 12006: [5, 3]}


def main(datadir, outdir):
    t = Tables(datadir)
    trial, ant, skill = t('TAB_HunterTrial'), t('TAB_HunterAnt'), t('TAB_Skill')
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    ids = {m[0] for d in trial.values() for m in d['u_Monster']} | {m[0] for d in ant.values() for team in d['u_Monster'] for m in team}
    monsters, sk = t.monsters(ids)

    def buff(sid):
        d = skill[sid]
        pct = int(re.search(r'(\d+)%', d['s_Describe']).group(1)) / 100
        s = STATS.get(d['GroupID'])
        return {'name': d['s_Name'], 'icon': d['Icon'], 'level': d['Level'], 'quality': d['Quality'], 'text': d['s_Describe'], 'stats': [[a, pct] for a in s or []], 'regen': 0 if s else pct}

    assert sorted(trial) == list(range(1, len(trial) + 1)) and sorted(ant) == list(range(1, len(ant) + 1))
    write(os.path.join(outdir, 'original-hunter.json.gz'), {
        'openStage': g(10344), 'tries': g(10334), 'freeAfter': g(10335), 'rankSize': g(10336), 'sweeps': g(10337), 'prices': t('TAB_PurchaseTimes')[21]['u_Price'],
        # [bản đồ, quái, thưởng đầu, thưởng càn quét, lực chiến đề xuất]
        'trial': [[d['MapID'], d['u_Monster'], d['FirstDrop'], d['ClearDrop'], d['FightValueRecommend']] for _, d in sorted(trial.items())],
        'ant': [{'need': d['NeedLv'], 'teams': d['u_Monster'], 'skills': [s[0] for s in d['u_Skill']], 'reward': d['Reward']} for _, d in sorted(ant.items())],
        'buffs': {str(s): buff(s) for s in sorted({s[0] for d in ant.values() for s in d['u_Skill']})},
        'heads': sorted([d['u_Rule'][1], int(d['s_HeadIcon']), d['Quality'], d['s_Name']] for d in t('TAB_RoleHead').values() if d['u_Rule'] and d['u_Rule'][0] == 10),
        'monsters': monsters, 'skills': t.skills(sk),
    })
    merge_drops(t, outdir, {d[k] for d in trial.values() for k in ('FirstDrop', 'ClearDrop')} | {d['Reward'] for d in ant.values()})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
