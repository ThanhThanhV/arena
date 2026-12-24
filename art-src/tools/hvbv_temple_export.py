#!/usr/bin/env python3
"""Xuất Thánh Điện Dũng Sĩ (TAB_Temple) và tôn hiệu gốc (TAB_RoleTitle 101..106) sang original-temple.json.
Usage: hvbv_temple_export.py <apk>/assets/src/data <out-dir>
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, pairs, write


def main(datadir, outdir):
    t = Tables(datadir)
    seats, ids, attrs = [], set(), t('TAB_Attribute')
    for k, d in sorted(t('TAB_Temple').items()):
        mons = [[m[0], m[1]] for m in d['u_Monster']]
        ids.update(m[0] for m in mons)
        show = d['u_Show']
        seats.append({'pos': k, 'guard': d['s_DefName'], 'modelId': show[0][0], 'active': [t.show_skill(s) for s in show[1]],
                      'passive': [t.show_skill(s) for s in show[2]], 'needArena': d['NeedArena'], 'monsters': mons,
                      'evolution': pairs(d['u_Evolution']), 'fightGround': d['FightGround'], 'titleId': d['GetTitle'], 'cooldown': d['CdTime']})
    mon, sk = t.monsters(ids)
    titles = [{'id': k, 'icon': d['TitlesIcon'], 'name': d['s_Name'], 'condition': d['s_Describe'].replace('Điều kiện nhận: ', ''),
               'attributes': [[a, v, attrs[a]['s_Describe'], attrs[a]['Icon']] for a, v in pairs(d['u_AddAttribute'])]}
              for k, d in sorted(t('TAB_RoleTitle').items()) if 101 <= k <= 106]
    write(os.path.join(outdir, 'original-temple.json'), {
        'schemaVersion': 1, 'seats': seats, 'titles': titles, 'bossBaseLevel': int(t('TAB_GlobleValue')[10186]['Value']),
        'monsters': mon, 'skills': t.skills(sk)})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
