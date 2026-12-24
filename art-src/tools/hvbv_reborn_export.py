#!/usr/bin/env python3
"""Xuất Edo Tensei (TAB_RebornBoss / TAB_RebornBossRank) → original-reborn.json.

Chạy: python3 art-src/tools/hvbv_reborn_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write


def main(datadir, outdir):
    t = Tables(datadir)
    bosses = [{'id': k, 'world': d['u_WorldLv'], 'slot': d['Sort'], 'monster': d['u_Monster'][0], 'rank': d['RankAwardID'], 'kill': d['KillDrop'],
               'join': d['ChallengeDrop'], 'reborn': d['RebornCD'], 'cooldown': d['ChallengeCD'], 'des': d['s_Des']} for k, d in sorted(t('TAB_RebornBoss').items())]
    ranks = {}
    for _, d in sorted(t('TAB_RebornBossRank').items()):
        ranks.setdefault(str(d['RankID']), []).append({'from': d['u_Rank'][0], 'to': d['u_Rank'][1], 'dropId': d['Drop']})
    monsters, skills = t.monsters({b['monster'][0] for b in bosses})
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    write(os.path.join(outdir, 'original-reborn.json'), {'openLevel': t('TAB_Island')[2]['OpenLv'], 'times': g(10360), 'recover': g(10361), 'bosses': bosses, 'ranks': ranks,
                                                         'monsters': monsters, 'skills': t.skills(skills)})
    merge_drops(t, outdir, {b[k] for b in bosses for k in ('kill', 'join')} | {r['dropId'] for v in ranks.values() for r in v})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
