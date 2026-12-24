#!/usr/bin/env python3
"""Xuất trận mở đầu (TAB_FirstFightPlay / Hero / Dialogue / Bubble) và cốt truyện Đi Ải (TAB_MainStory) → original-story.json.

Chạy: python3 art-src/tools/hvbv_story_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, write

ARTIFACT_LEFT = 0  # TAB_FirstFightHero.Position: 1..9 phe mình, 10..18 phe địch, 0 Thần Khí bên trái


def main(datadir, outdir):
    t = Tables(datadir)
    hero, skill, effect, perf, bubble = t('TAB_Hero'), t('TAB_Skill'), t('TAB_Effect'), t('TAB_EffectPerfor'), t('TAB_FirstFightBubble')

    def line(d, voice):
        v = d[voice]
        return {'name': d['s_RoleName'], 'text': d['s_Des'], 'drawing': d['RoleDrawing'], 'left': d['DrawingDir'] == 1, 'voice': '' if v in ('0', 0) else v}

    def groups(rows, key, voice):
        out = {}
        for _, d in sorted(rows.items()):
            out.setdefault(key(d), []).append(line(d, voice))
        return out

    fights = {}
    for _, d in sorted(t('TAB_FirstFightHero').items()):
        f = fights.setdefault(d['BattleId'], {'heroes': [], 'steps': []})
        if d['Position'] == ARTIFACT_LEFT:
            f['artifact'] = d['ConfigId']
            continue
        h = hero[d['ConfigId']]
        f['heroes'].append({'id': d['ConfigId'], 'name': h['s_Name'], 'race': h['HeroRace'], 'pos': d['Position'], 'hp': d['HeroHp'], 'level': d['HeroLv'], 'quality': h['Quality']})
    for _, d in sorted(t('TAB_FirstFightPlay').items()):
        step = {'round': d['Round'], 'pos': d['Position'], 'hp': d['u_Hp'], 'crit': d['u_Strike']}
        if d['StoryGroup_id']:
            step['story'] = d['StoryGroup_id']
        if d['Qipao_id']:
            step['bubble'] = bubble[d['Qipao_id']]['s_Content']
        if d['Skill_id']:
            step['skill'] = skill[d['Skill_id']]['s_Name']
            # TAB_EffectPerfor.ActionType: 1 đánh thường, 2 kỹ năng 1, 3 kỹ năng 2
            step['action'] = perf[effect[d['Effect_id']]['PerforID']]['ActionType']
        fights[d['Battle_id']]['steps'].append(step)
    write(os.path.join(outdir, 'original-story.json'), {
        'fights': [f for _, f in sorted(fights.items())],
        'first': groups(t('TAB_FirstFightDialogue'), lambda d: d['StoryGroup'], 's_Sound'),
        # ải → nhóm 1 trước trận, nhóm 2 sau khi thắng
        'main': groups(t('TAB_MainStory'), lambda d: f"{d['StoryLevel']}-{d['StoryGroup']}", 's_Voice'),
    })


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
