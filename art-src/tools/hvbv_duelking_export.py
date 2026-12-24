#!/usr/bin/env python3
"""Xuất Vương Quốc Quyết Đấu (TAB_DuelgradeFloor / DuelGrade / DuelLevel / DuelAssistance / DuelPrice) → original-duelking.json.

Chạy: python3 art-src/tools/hvbv_duelking_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write

# Kỹ năng 150xy: x = 1 Thủ, 2 Công, 3 miễn giảm sát thương, 4 HP; y = cấp, mỗi cấp 1%
ATTR = {1: 4, 2: 3, 3: 110, 4: 2}


def main(datadir, outdir):
    t = Tables(datadir)
    levels, grades = t('TAB_DuelLevel'), t('TAB_DuelGrade')
    floors, buffs, used = [], {}, set()
    for fid, f in sorted(t('TAB_DuelgradeFloor').items()):
        gs = []
        for g in f['u_Grade']:
            ls = []
            for lid in grades[g]['u_Level']:
                l = levels[lid]
                used |= {m[0] for team in l['u_Monster'] for m in team}
                ls.append({'name': l['s_Name'], 'race': l['HeroRace'], 'stars': l['u_Star'], 'teams': l['u_Monster'],
                           'base': l['u_BasePoints'], 'round': l['u_RoundDeduct'], 'death': l['u_DeathDeduct']})
            gs.append({'levels': ls, 'fixed': grades[g]['DefaultSkill'], 'random': grades[g]['u_Randskillid']})
            for s in [grades[g]['DefaultSkill']] + [x[0] for x in grades[g]['u_Randskillid']]:
                buffs[str(s)] = {'attr': ATTR[s // 10 % 10], 'value': s % 10 / 100, 'text': t('TAB_Skill')[s]['s_Describe']}
        helpers = [[d['Heroid'], d['HeroLv'], d['HeroStar'], d['HeroBreak']] for _, d in sorted(t('TAB_DuelAssistance').items()) if d['Floorid'] == fid]
        floors.append({'grades': gs, 'drop': f['FirstDrop'], 'cards': f['u_Card'], 'helpers': helpers})
    ranks = [{'from': d['u_Rank'][0], 'to': d['u_Rank'][1], 'dropId': d['PriceDropID']} for _, d in sorted(t('TAB_DuelPrice').items())]
    monsters, skills = t.monsters(used)
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    write(os.path.join(outdir, 'original-duelking.json'), {
        'floors': floors, 'buffs': buffs, 'ranks': ranks, 'openLevel': g(10302), 'autoBack': g(10414), 'autoFrom': g(10415),
        'monsters': monsters, 'skills': t.skills(skills),
    })
    merge_drops(t, outdir, {f['drop'] for f in floors} | {r['dropId'] for r in ranks})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
