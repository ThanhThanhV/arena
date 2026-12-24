#!/usr/bin/env python3
"""Xuất Mê Cung Bàn Cờ (TAB_ChessFloor / Event / Goback / Rank) → original-chess.json, bổ sung DropID vào original-drops.json.

Chạy: python3 art-src/tools/hvbv_chess_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write


def main(datadir, outdir):
    t = Tables(datadir)
    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    floors = [{'monsters': d['u_Monster'], 'cells': d['u_FloorPara'], 'drop': d['BossDropid']} for _, d in sorted(t('TAB_ChessFloor').items())]
    events = {}
    for k, d in sorted(t('TAB_ChessEvent').items()):
        e = {'type': d['EventType'], 'pic': d['Resourcesid']}
        if d['EventType'] == 2:
            e['items'] = d['u_EventPara']
        if d['EventType'] == 3:
            attr, v = d['u_EventPara'][0]
            e.update(attr=attr, value=v / 10000, name=t('TAB_Attribute')[attr]['s_Describe'], pic=k)
        events[str(k)] = e
    ranks = [{'from': d['u_Rank'][0], 'to': d['u_Rank'][1], 'dropId': d['PriceDropID']} for _, d in sorted(t('TAB_ChessRank').items())]
    monsters, skills = t.monsters({m[0] for f in floors for m in f['monsters']})
    vip = [[d['Type'], d['u_Configure'][0]] for _, d in sorted(t('TAB_Vip').items()) if d['VIPType'] == 60005]
    write(os.path.join(outdir, 'original-chess.json'), {
        'floors': floors, 'events': events, 'ranks': ranks,
        'back': [[d['u_GoFloor'][0], d['u_GoFloor'][1], d['BackFloor']] for _, d in sorted(t('TAB_ChessGoback').items())],
        'openLevel': g(10303), 'openAt': g(10313), 'closeAt': g(10314), 'diceMax': g(10316), 'diceStart': g(10317), 'autoFloor': g(10318),
        'redDice': g(10319), 'dicePrice': g(10320), 'vipBuys': vip, 'monsters': monsters, 'skills': t.skills(skills),
    })
    merge_drops(t, outdir, {f['drop'] for f in floors} | {r['dropId'] for r in ranks})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
