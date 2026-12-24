#!/usr/bin/env python3
"""Xuất Đấu Trường Toàn Dân (TAB_National*) → original-national.json.

Chạy: python3 art-src/tools/hvbv_national_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import collections, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write


def main(datadir, outdir):
    t = Tables(datadir)
    arena = t('TAB_NationalArena')
    # vài tướng lệch cấp sao với cả bậc (bảng gốc ghi vậy) nên lưu riêng từng tướng; số hiện của bậc lấy theo đa số
    specs, heroes = {}, {}
    for h in t('TAB_NationalHero').values():
        spec = (h['HeroLv'], h['HeroStar'], h['HeroBreak'])
        specs.setdefault(h['Rank'], collections.Counter())[spec] += 1
        heroes.setdefault(h['Heroid'], {})[h['Rank']] = [*spec, h['u_HeroSkill']]
    specs = {r: c.most_common(1)[0][0] for r, c in specs.items()}
    sk = t('TAB_Skill')
    used = sorted({i for h in heroes.values() for s in h.values() for i in s[3]})
    # s_Name bản tiếng Việt lặp "Đồng Bậc I" cho cả ba bậc Đồng, tên đúng nằm ở luật 78 (TAB_Describe 2851)
    names = re.findall(r'(?:^|(?<=\d)n)([^:;]+): Anh Hùng', re.sub(r'#C\([^)]*\)', '', t('TAB_Describe')[2851]['s_Describe_cn']))
    assert len(names) == len(arena), names
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    vip = {d['VIPType']: d['u_Configure'][0] for d in t('TAB_Vip').values() if d['VIPType'] in (30020, 30021)}
    write(os.path.join(outdir, 'original-national.json'), {
        'openLevel': g(10226), 'startScore': g(10227), 'defUp': g(10228), 'defDown': g(10229), 'sameTierWeight': g(10230), 'rematch': g(10235),
        'waitSeconds': g(10237), 'loseStreak': g(10239), 'pool': g(10243), 'freeTries': vip[30020], 'buyTries': vip[30021],
        'prices': t('TAB_PurchaseTimes')[17]['u_Price'],
        'tiers': [{'id': i, 'name': names[i - 1].strip(), 'from': d['u_RankLv'][0], 'to': d['u_RankLv'][1], 'dropId': d['RankDropid'], 'win': d['WinDropid'], 'lose': d['LoseDropid'], 'teams': d['TeamNum'],
                   'artifactLv': d['ArtifactLv'], 'artifactSkill': d['ArtifactSkill'], 'artifactRefine': d['ArtifactRefine'], 'pic': d['ShowPic'], 'box': d['ShowBox'],
                   'level': specs[i][0], 'stars': specs[i][1], 'break': specs[i][2]} for i, d in sorted(arena.items())],
        'artifacts': arena[1]['u_TeamArtifact'], 'robots': arena[1]['u_RobotHero'],
        'heroes': {str(h): [s[i] for i in sorted(s)] for h, s in sorted(heroes.items())},
        'talents': {str(i): {'name': sk[i]['s_Name'], 'icon': sk[i]['Icon'], 'quality': sk[i]['Quality'], 'level': sk[i]['Level'], 'text': sk[i]['s_Describe']} for i in used},
        'fights': [[*d['u_RankAtk'], *d['u_RankDef'], d['AtkWinup'], d['DefLosedown'], d['AtkLosedown'], d['Defwinup']] for _, d in sorted(t('TAB_NationalFight').items())],
        'search': [[d['ScoreMin'], d['ScoreMax'], d['Weight1']] for _, d in sorted(t('TAB_NationalSearch').items())],
        'rewards': [[*d['u_Exceed'], d['ExceedDropid']] for _, d in sorted(t('TAB_NationalReward').items())],
    })
    merge_drops(t, outdir, ({x for d in arena.values() for x in (d['RankDropid'], d['WinDropid'], d['LoseDropid'])} | {d['ExceedDropid'] for d in t('TAB_NationalReward').values()}) - {0})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
