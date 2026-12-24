#!/usr/bin/env python3
"""Xuất Suton Oshan (TAB_StoneOcean*) → original-ocean.json.gz: 26 độ khó × 10 tầng × (3 đường × 4 ải + Boss).

Chạy: python3 art-src/tools/hvbv_ocean_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write

# Nhóm kỹ năng 6108xx: (mã thuộc tính cộng, loại hiệu ứng trong RunRelicKit); số lấy từ câu mô tả của TAB_Skill
FX = {1: (None, 'RECAST_FULL'), 2: (106, None), 3: (109, None), 4: (None, 'PIERCE'), 5: (108, None), 6: (103, None), 7: (None, 'TALENT_GUARD'),
      8: (110, None), 9: (None, 'REGEN'), 10: (None, 'REVIVE'), 11: (None, 'HEAL_DOWN'), 12: (None, 'TAUNT_HIT')}


def buff(t, sid):
    d = t('TAB_Skill')[sid]
    kind, text = (sid - 6108000) // 10, d['s_Describe']
    nums = [int(x) / 100 for x in re.findall(r'(\d+)%', text)]
    main, grow = nums[1] if kind == 2 else nums[0], nums[-1]
    attr, fx = FX[kind]
    stats = [[2, grow], [3, grow]]
    if kind == 2:  # bạo kích tăng 200%, bạo thương 112% nghĩa là cộng 12% (TAB_Effect 1080211: 1200)
        stats += [[102, nums[0]], [106, t('TAB_Effect')[1080201 + 10 * (sid % 10)]['FixedValue'] / 10000]]
    elif attr:
        stats.append([attr, main])
    out = {'name': d['s_Name'], 'icon': d['Icon'], 'quality': d['Quality'], 'text': text.replace('nTấn công, HP', '. Tấn công, HP'), 'target': [0, 0], 'stats': stats}
    if fx:
        out['fx'] = [fx, 1.0, main] if fx == 'REGEN' else [fx, main, nums[1]] if fx == 'REVIVE' else [fx, main, 0]
    return out


def main(datadir, outdir):
    t = Tables(datadir)
    cells, bosses, used = {}, {}, set()
    for _, d in sorted(t('TAB_StoneOceanCommon').items()):
        used |= {m[0] for m in d['u_Monster']}
        cells.setdefault(d['Difficulty'], {}).setdefault(d['Module'], {})[f"{d['Road']}{d['Level']}"] = {'name': d['s_Name'], 'monsters': d['u_Monster'], 'drop': d['LevelReward'], 'limit': d['Limit']}
    for _, d in sorted(t('TAB_StoneOceanBoss').items()):
        used |= {m[0] for m in d['u_Monster']}
        bosses.setdefault(d['Difficulty'], {})[d['Module']] = {'name': d['s_Name'], 'monsters': d['u_Monster'], 'drop': d['LevelReward'], 'max': d['MaxCount'],
                                                               'types': d['u_AddBuff'], 'stars': d['u_StarReward'], 'support': d['SupportID']}
    skills = {s for d in t('TAB_StoneOceanBuff').values() for _, s in d['u_StarSkill']}
    monsters, sk = t.monsters(used, 'TAB_MonsterEX')
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    write(os.path.join(outdir, 'original-ocean.json.gz'), {
        'openLevel': g(10407), 'daily': g(10408), 'max': g(10409), 'freeDays': g(10411),
        'power': [d['u_MaxPower'][1] for _, d in sorted(t('TAB_StoneOceanDifficulty').items())],
        'cells': cells, 'bosses': bosses,
        'buffs': [{'type': d['AttType'], 'group': d['s_Name'], 'desc': d['s_Desc'].strip(), 'skills': [s for _, s in d['u_StarSkill']]} for _, d in sorted(t('TAB_StoneOceanBuff').items())],
        'skillsOfBuff': {str(s): buff(t, s) for s in sorted(skills)},
        'limits': {str(k): {'races': [r for r in d['u_HeroRace'] if r], 'rules': d['u_HeroNumber'], 'text': d['s_Des']} for k, d in t('TAB_StoneOceanLimit').items()},
        'supports': {str(k): [d['Hero'], d['HeroLevel'], d['HeroStar'], d['HeroBreak']] for k, d in t('TAB_StoneOceanSupport').items()},
        'story': [{'name': d['s_RoleName'], 'text': d['s_Des'].strip(), 'drawing': d['RoleDrawing']} for _, d in sorted(t('TAB_StoneOceanStory').items())],
        'monsters': monsters, 'skills': t.skills(sk),
    })
    merge_drops(t, outdir, {c['drop'] for a in cells.values() for b in a.values() for c in b.values()} | {b['drop'] for a in bosses.values() for b in a.values()}
                | {r[1] for a in bosses.values() for b in a.values() for r in b['stars']})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
