#!/usr/bin/env python3
"""Xuất Viễn Chinh Bụi Sao (TAB_Expedition* + bản đồ res/maps/*.tmx) → original-exped.json.gz: 15 bản đồ lục giác.

Chạy: python3 art-src/tools/hvbv_exped_export.py <thư mục TAB_*.lua> <thư mục res/maps> [src/main/resources/static/classic/data]
"""
import os, sys
import xml.etree.ElementTree as ET
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, write

OBSTACLE = 10
CHEST = 11
FIGHTS = (9, 13, 14, 15, 16)
# TAB_Attribute 10..13 là % HP, công, thủ, tốc của 2..5
ATTR = {10: 2, 11: 3, 12: 4, 13: 5, 111: 111, 112: 112}


def tileset(maps, node):
    src = node.get('source')
    ts = ET.parse(os.path.join(maps, src)).getroot() if src else node
    return [int(node.get('firstgid')), ts.find('image').get('source'), int(ts.get('columns')), int(ts.get('tilewidth')), int(ts.get('tileheight'))]


def board(maps, no, events):
    r = ET.parse(os.path.join(maps, f'{no}.tmx')).getroot()
    w, h = int(r.get('width')), int(r.get('height'))
    tiles = [int(x) for x in r.find("layer[@name='Round']").find('data').text.replace('\n', '').split(',') if x.strip()]
    # ô không có object hoặc không có gạch thì không đi được; loại 0 là đất trống
    blocks = [OBSTACLE_EVENT] * (w * h)
    for o in r.iter('object'):
        no = int(o.get('name') or 0)
        if 0 < no <= w * h and tiles[no - 1]:
            blocks[no - 1] = int(o.get('type') or 0)
    prop = {p.get('name'): p.get('value') or '' for p in r.find('properties').findall('property')}
    ob = r.find("objectgroup[@name='Obstruct']")
    land = {}
    for p in ob.findall('properties/property'):
        land.setdefault(p.get('name'), p.get('value') or '')
    used = {t for t in tiles if t}
    sets = [tileset(maps, n) for n in r.findall('tileset')]
    sets = [s for i, s in enumerate(sets) if any(s[0] <= u < (sets[i + 1][0] if i + 1 < len(sets) else 10 ** 9) for u in used)]
    return {'w': w, 'h': h, 'birth': int(prop['birth']), 'tilesets': sets, 'tiles': tiles, 'blocks': blocks,
            'landEffect': int(land.get('effect') or 0), 'land': [int(x) for x in (land.get('land') or '').split(',') if x]}


OBSTACLE_EVENT = 1


def main(datadir, maps, outdir):
    t = Tables(datadir)
    ev, mons = t('TAB_ExpeditionEvent'), t('TAB_ExpeditionMonster')
    levels, used_ev = {}, set()
    for lid, d in sorted(t('TAB_ExpeditionLevel').items()):
        b = board(maps, d['Map_c'], ev)
        used_ev |= set(b['blocks']) - {0}
        levels[lid] = {'name': d['s_Name'].strip(), 'desc': d['s_Des'], 'clear': d['ClearLevel'], 'type': d['MapType'], 'order': d['Order'], 'bg': d['BackGround'], 'banner': d['Banner'],
                       'story': d['LevelStory'], 'treasure': d['u_TreasureId'], **b}
    # bảng thưởng có rương không đặt trên bản đồ thì chỉ báo, tiến độ tính theo rương có trên bản đồ
    for lid, lv in levels.items():
        a = sorted(ev[b]['u_Param'][0] for b in lv['blocks'] if b and ev[b]['Type'] == CHEST)
        want = sorted(k for k, d in t('TAB_ExpeditionTreasure').items() if d['Level'] == lid)
        if a != want:
            print('  ải', lid, 'rương lệch: bản đồ', sorted(set(a) - set(want)), 'bảng', sorted(set(want) - set(a)), 'trùng', len(a) - len(set(a)))
    enemies = {ev[e]['u_Param'][0] for e in used_ev if ev[e]['Type'] in FIGHTS}
    ids = {m[0] for e in enemies for m in mons[e]['u_Monster']}
    monsters, sk = t.monsters(ids)

    def enemy(d):
        same = [m for m, _ in d['u_Monster'] if monsters[str(m)]['name'] == d['s_Name']]
        return {'name': d['s_Name'], 'title': '' if d['s_ModelName'] in ('0', '') else d['s_ModelName'], 'ground': d['FightGround'], 'monsters': d['u_Monster'], 'buffs': d['u_BuffId'],
                'shape': monsters[str((same or [d['u_Monster'][0][0]])[0])]['shapeId'],
                **({'foot': d['ModelAdd']} if d['ModelAdd'] else {})}

    g = lambda k: t('TAB_GlobleValue')[k]['Value']
    write(os.path.join(outdir, 'original-exped.json.gz'), {
        'openStage': g(10344), 'levels': levels,
        'events': {str(e): {'type': ev[e]['Type'], 'sub': ev[e]['SubType'], 'param': ev[e]['u_Param'], 'name': '' if ev[e]['s_Name'] == '0' else ev[e]['s_Name'],
                            'desc': '' if ev[e]['s_Describe'] == '0' else ev[e]['s_Describe'], 'story': ev[e]['EventStory']} for e in sorted(used_ev)},
        'enemies': {str(e): enemy(mons[e]) for e in sorted(enemies)},
        'treasures': {str(k): d['u_Raward'] for k, d in sorted(t('TAB_ExpeditionTreasure').items())},
        'buffs': {str(k): {'name': d['s_Name'], 'text': d['s_Describe'], 'quality': d['Quality'], 'icon': d['Icon'], 'typeIcon': d['TypeIcon'], 'order': d['Order'], 'weight': d['Weight'],
                           'types': d['u_HeroType'], 'races': d['u_HeroRace'], 'stats': [[ATTR[a], v / 10000] for a, v in d['u_Attribute']]} for k, d in sorted(t('TAB_ExpeditionBuff').items())},
        'supports': {str(k): list(dict.fromkeys(d['u_HeroGroup'])) for k, d in sorted(t('TAB_ExpeditionSupport').items())},
        'stories': [{'group': d['EventGroup'], 'name': d['s_RoleName'], 'drawing': d['RoleDrawing'], 'text': d['s_Story']} for _, d in sorted(t('TAB_ExpeditionStory').items())],
        'monsters': monsters, 'skills': t.skills(sk),
    })


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else 'src/main/resources/static/classic/data')
