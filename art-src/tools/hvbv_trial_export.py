#!/usr/bin/env python3
"""Xuất Khiêu Chiến Giới Hạn sang original-trial.json.

TAB_EndlessLevel (1.500 ải), TAB_EndlessChose (buff cho chọn), TAB_EndlessReward[1] (thưởng hạng ngày), TAB_StageClear loại 3
(thưởng vượt lần đầu mỗi 5 ải).
Usage: hvbv_trial_export.py <apk>/assets/src/data <out-dir>
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, pairs, write

# TAB_Effect 1100x10 → (mã TAB_Attribute, giá trị). 11008 ghi 10% trong bảng nhưng chữ là 5%: theo chữ người chơi đọc được.
BUFFS = {11001: (2, .1), 11002: (3, .1), 11003: (4, .1), 11004: (5, .1), 11005: (102, .1), 11006: (106, .1), 11007: (105, .1),
         11008: (104, .05), 11009: (111, .1), 11010: (112, .1), 11011: (107, .1), 11012: (108, .1), 11013: (0, .1)}


def main(datadir, outdir):
    t = Tables(datadir)
    levels, ids = [], set()
    for _, d in sorted(t('TAB_EndlessLevel').items()):
        if d['Type'] != 1:
            continue
        mons = [[m[0], m[1]] for m in d['u_Monster']]
        ids.update(m[0] for m in mons)
        levels.append({'level': d['Level'], 'monsters': mons, 'drop': d['EveryDayReward']})
    mon, sk = t.monsters(ids)
    chose = t('TAB_EndlessChose')[1]
    out = {
        'schemaVersion': 1, 'levels': levels, 'buffEvery': chose['ChoseCd'], 'buffChoices': chose['ChoseNum'],
        'buffs': [{**t.show_skill(s), 'attr': BUFFS[s][0], 'value': BUFFS[s][1]} for s in chose['u_Skillid']],
        'rankRewards': [{'from': a, 'to': b, 'dropId': c} for a, b, c in t('TAB_EndlessReward')[1]['u_RewardDrop']],
        'firstClear': [{'index': d['RewardIndex'], 'level': d['Param'], 'reward': pairs(d['u_Reward'])}
                       for _, d in sorted(t('TAB_StageClear').items()) if d['Type'] == 3],
        'monsters': mon, 'skills': t.skills(sk),
    }
    write(os.path.join(outdir, 'original-trial.json'), out)
    merge_drops(t, outdir, {l['drop'] for l in levels} | {r['dropId'] for r in out['rankRewards']})
    print(len(levels), 'ải', len(mon), 'quái', out['firstClear'][:2], out['firstClear'][-1])


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
