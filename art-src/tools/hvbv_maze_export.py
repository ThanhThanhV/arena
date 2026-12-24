#!/usr/bin/env python3
"""Xuất Mê Cung Ảo Cảnh (TAB_Labyrinth*) → original-maze.json, bổ sung DropID vào original-drops.json.

Chạy: python3 art-src/tools/hvbv_maze_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, goods, merge_drops, write

SHOP, SUMMON = 9, 10090


def main(datadir, outdir):
    t = Tables(datadir)
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    layers = [{'moulds': d['u_Mould'], 'monsters': d['u_Monster'], 'drop': d['Dropid']} for _, d in sorted(t('TAB_LabyrinthMap').items())]
    moulds, shops = {}, {g(SUMMON)}
    for _, d in sorted(t('TAB_LabyrinthMould').items()):
        moulds.setdefault(str(d['Mould']), []).append([d['Place'], d['EventType'], d['EventParam'], d['Auto'], d['Effect']])
        if d['EventType'] == SHOP:
            shops.add(d['EventParam'])
    buffs = {}
    for k, d in t('TAB_LabyrinthBuff').items():
        attr = t('TAB_Attribute')[d['u_Attribute'][0]]
        buffs[str(k)] = {'attr': d['u_Attribute'][0], 'value': d['u_Attribute'][1] / 10000, 'name': attr['s_Describe'], 'icon': attr['Icon']}
    problems = {str(k): {'q': d['s_Problem'], 'a': [d['s_Answer1'], d['s_Answer2'], d['s_Answer3']], 'correct': d['correct'],
                         'right': d['Dropid1'], 'wrong': d['Dropid2']} for k, d in sorted(t('TAB_LabyrinthProblem').items())}
    boxes = {str(k): {'drop': d['Dropid'], 'show': d['u_ShowItem']} for k, d in sorted(t('TAB_LabyrinthTreasure').items())}
    goals = [{'need': d['Number'], 'drop': d['Dropid'], 'name': d['s_Name']} for _, d in sorted(t('TAB_LabyrinthGoal').items())]
    monsters, skills = t.monsters({m for x in layers for m in x['monsters']})
    write(os.path.join(outdir, 'original-maze.json'), {
        'layers': layers, 'moulds': moulds, 'guards': {str(d['Place']): d['u_Monster'] for d in t('TAB_LabyrinthMonster').values()},
        'buffs': buffs, 'problems': problems, 'boxes': boxes, 'goals': goals,
        'divine': [{'cost': d['u_Price'], 'reward': d['u_Reward']} for _, d in sorted(t('TAB_LabyrinthDivine').items())],
        'shops': {str(s): goods(t, t('TAB_Shop')[s]['GoodsGroupID']) for s in sorted(shops)}, 'summonShop': g(SUMMON),
        'openLevel': g(10083), 'sweepPower': g(10084), 'sweeps': g(10085), 'potionHeal': g(10086) / 100, 'potionUses': g(10087),
        'poisonCost': g(10088), 'poisonUses': g(10089), 'skipLayer': g(10100), 'stepBack': g(10144), 'autoPower': g(10342),
        'monsters': monsters, 'skills': t.skills(skills),
    })
    want = {x['drop'] for x in layers + goals + list(boxes.values())} | {p[k] for p in problems.values() for k in ('right', 'wrong')}
    merge_drops(t, outdir, want)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
