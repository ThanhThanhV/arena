#!/usr/bin/env python3
"""Xuất Xâm Lược Xeno (TAB_Conquer*) → original-conquer.json, bổ sung DropID vào original-drops.json.

Chạy: python3 art-src/tools/hvbv_conquer_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, goods, merge_drops, relic, write
from hvbv_original_tables import pairs


def main(datadir, outdir):
    t = Tables(datadir)
    chips = {}
    for _, d in sorted(t('TAB_ConquerSkill').items()):
        chips[str(d['SkillId'])] = dict(relic(t, d['SkillId'], d['u_TargetType']), quality=d['Quality'], weight=d['Weight'], pic=d['ShowPic'],
                                        nature=d['u_TargetType'])
    floors = [{'floor': d['Layer'], 'show': d['s_Show'].strip('【】'), 'drop': d['Dropid'],
               'cells': d['u_Content']} for _, d in sorted(t('TAB_ConquerMap').items())]
    cells = {}
    for cid, d in sorted(t('TAB_ConquerRegister').items()):
        if d['Type'] != 1:
            cells[str(cid)] = {'type': d['Type'], 'icon': d['Icon']}
    pools = []
    for cid, d in sorted(t('TAB_ConquerChallenger').items()):
        if d['u_DropSkill'] not in pools:
            pools.append(d['u_DropSkill'])
        cells[str(cid)] = {'type': 1, 'icon': d['Appearance'], 'power': d['Coefficient'], 'drop': d['Dropid'],
                           'chipKind': d['SkillIcon'], 'pool': pools.index(d['u_DropSkill'])}
    for cid, d in t('TAB_ConquerEmploy').items():
        cells[str(cid)]['hire'] = d['u_Employ']
    for cid, d in t('TAB_ConquerCave').items():
        cells[str(cid)].update(level=d['ReviseLv'], drop=d['Dropid'])
    bosses = {str(lv): pairs(d['u_Monster'])[0] for lv, d in sorted(t('TAB_ConquerCaveMonster').items())}
    boss_name = next(iter(t('TAB_ConquerCaveMonster').values()))['s_Name']
    monsters, skills = t.monsters({b[0] for b in bosses.values()})
    rewards = [{'drop': d['Dropid'], 'cost': d['u_Cost'][0][1]} for _, d in sorted(t('TAB_ConquerReward').items())]
    g = t('TAB_GlobleValue')
    write(os.path.join(outdir, 'original-conquer.json'), {
        'chips': chips, 'pools': pools, 'floors': floors, 'cells': cells,
        'points': [{'row': d['Turn'], 'next': d['u_FollowUp']} for _, d in sorted(t('TAB_ConquerPoint').items())],
        'bosses': bosses, 'bossName': boss_name, 'monsters': monsters, 'skills': t.skills(skills), 'sweep': rewards,
        'goods': goods(t, t('TAB_Shop')[13]['GoodsGroupID']),
        'fountain': g[10046]['Value'] / 100, 'revive': g[10047]['Value'] / 100, 'sweepVip': g[10358]['Value'], 'openLevel': g[10045]['Value'],
    })
    merge_drops(t, outdir, {c['drop'] for c in cells.values() if 'drop' in c} | {f['drop'] for f in floors} | {r['drop'] for r in rewards})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
