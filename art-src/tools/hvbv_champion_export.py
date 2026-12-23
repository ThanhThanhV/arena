#!/usr/bin/env python3
"""Xuất Giải Vô Địch Chiến Đấu (UIArenaHigh) từ bảng gốc sang original-champion.json.

TAB_ChampionRule (vòng, điểm thắng, thời gian 3 giai đoạn, chip mỗi vòng), TAB_ChampionReward, TAB_ChampionGambling,
TAB_Thumbsup[10003], TAB_GlobleValue 10049/10050/10051/10139/10140/10187.
Usage: hvbv_champion_export.py <apk>/assets/src/data <out-dir>
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_original_tables import rows


def main(datadir, outdir):
    t = lambda name: rows(datadir, name)[1]
    glob, drops = t('TAB_GlobleValue'), t('TAB_Drop')
    g = lambda i: glob[i]['Value']
    thumb = t('TAB_Thumbsup')[10003]
    praise = [[d['DropItemID'], d['MinDropNum']] for _, d in sorted(drops.items()) if d['DropID'] == thumb['Drop']]
    out = {
        'schemaVersion': 1,
        'sourceFiles': ['TAB_ChampionRule', 'TAB_ChampionReward', 'TAB_ChampionGambling', 'TAB_Thumbsup', 'TAB_GlobleValue', 'TAB_Drop'],
        'openAt': g(10050), 'durationSeconds': g(10051), 'arenaScoreRatio': g(10049),
        'bulletGold': g(10139), 'bulletCooldownSeconds': g(10140), 'maxBet': g(10187),
        'rounds': [{'stage': d['Stage'], 'round': d['Round'], 'winScore': d['WinScore'], 'sections': d['u_SectionTime'],
                    'number': d['Number'], 'chips': d['Gambling'], 'fightGround': d['FightGroundId']}
                   for _, d in sorted(t('TAB_ChampionRule').items())],
        'rewards': [{'rankMin': d['u_Rank'][0], 'rankMax': d['u_Rank'][1], 'items': d['u_Show']}
                    for _, d in sorted(t('TAB_ChampionReward').items())],
        'odds': [{'min': d['u_LeftRatio'][0], 'max': d['u_LeftRatio'][1], 'left': d['LeftOdds'], 'right': d['RightOdds']}
                 for _, d in sorted(t('TAB_ChampionGambling').items())],
        'praise': {'topNum': thumb['TopNum'], 'limit': thumb['Limit'], 'items': praise},
    }
    with open(os.path.join(outdir, 'original-champion.json'), 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
