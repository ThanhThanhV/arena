#!/usr/bin/env python3
"""Xuất các sự kiện có đủ số liệu trong APK → original-events.json.gz:
Mạnh Hơn (TAB_ExtraGift), Huấn Luyện Cực Hạn (TAB_ExtremeTraining), Rút 1000 (TAB_Thousand).

Chạy: python3 art-src/tools/hvbv_event_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write


def main(datadir, outdir):
    t = Tables(datadir)
    gift, training, thousand = t('TAB_ExtraGift'), t('TAB_ExtremeTraining'), t('TAB_Thousand')
    level = {a: next(d['LvOpen'] for d in t('TAB_ActivityDescribe').values() if d['Activityid'] == a) for a in (502, 6001, 6008)}
    monsters, sk = t.monsters({m[0] for d in training.values() for boss in d['u_Monster'] for m in boss})
    groups = {}
    for _, d in sorted(gift.items()):
        g = groups.setdefault(d['Type'], {'type': d['Type'], 'name': d['s_TypeName'], 'level': d['TypeLevel'], 'icon': d['TypeIcon'], 'gifts': []})
        assert d['u_Cost'][0] == 8002
        g['gifts'].append({'level': d['Level'], 'items': d['u_Gift'], 'price': d['u_Cost'][1], 'original': d['u_Cost'][2], 'rare': d['IsValue'], 'hours': d['u_refresh'] or []})
    cap = max(t('TAB_RoleExp'))
    g = lambda k: int(t('TAB_GlobleValue')[k]['Value'])
    stars = {}
    for d in t('TAB_ElevateStar').values():
        stars.setdefault(d['StarID'], []).append(d)

    def units(hero, star):
        """UIActivityHeroChange:getHeroStarValue: bản thể 5★ tính 1, bản thể 6★ tính 2."""
        used = {}
        for d in stars[t('TAB_Hero')[hero]['StarID']]:
            if star > d['StarLevel']:
                for c in d['u_Consume1'] or []:
                    if len(c) > 2 and c[0] == 0:
                        used[c[1]] = used.get(c[1], 0) + c[2]
        return used.get(5, 0) * g(10436) + used.get(6, 0) * g(10437)

    rounds = [[d['Level'], d['u_Drop']] for _, d in sorted(thousand.items()) if d['Level'] <= cap]
    pool = {x for _, drops in rounds for pair in drops for x in pair}
    write(os.path.join(outdir, 'original-events.json.gz'), {
        'gift': {'level': level[502], 'groups': [groups[k] for k in sorted(groups)]},
        'training': {'level': level[6001], 'chapters': [{
            'name': d['s_Introduce'], 'bosses': d['u_Monster'], 'show': d['u_ShowMonster'], 'drops': d['u_ResDrop'],
            'end': d['Time'], 'start': d['StartTime'], 'ground': d['FightGround']} for _, d in sorted(training.items())]},
        # vòng: [cấp nhận, [[nhóm 5★, nhóm 3–4★] × 3 lượt]]; total: số lượt hiện trên bảng (34 vòng × 30)
        'thousand': {'level': level[6008], 'total': len(thousand) * 30, 'rounds': rounds},
        # Xem Bói: [loại ô (1 quà, 2 thêm lượt, 3 giải lớn), tỉ lệ, nhóm quà, ảnh]; times: [ô, số lượt thêm, tỉ lệ, điểm]
        'turntable': {'cells': [[d['Type'], d['Weight'], d['Drop'], d['Icon']] for _, d in sorted(t('TAB_ActivityLottery').items())],
                      'times': [[d['Sort'], d['Times'], d['Weight'], d['Score']] for d in t('TAB_ActivityLotteryTimes').values()],
                      'item': g(10425), 'box': g(10427), 'step': g(10428), 'boxScore': g(10429)},
        # Luân hồi: giá trị tướng và số bản thể quy đổi đã dùng ở từng sao 5–13
        'heroChange': {'item': g(10430), 'min': g(10438), 'heroes': {str(d['HeroID']): [d['Value'], [units(d['HeroID'], s) for s in range(5, 14)]] for d in t('TAB_ActivityHeroExchange').values()}},
        'cards': {'moulds': [[d['u_Mould'], d['IsLucky']] for d in t('TAB_ActivityHeartenCard').values()], 'prizes': [[sorted(d['u_Team']), d['PriceType']] for d in t('TAB_ActivityHeartenPrice').values()]},
        'pictures': {str(m): t('TAB_Monster')[m]['PictureID'] for m in {x for d in training.values() for x in d['u_ShowMonster']}},
        'monsters': monsters, 'skills': t.skills(sk),
    })
    merge_drops(t, outdir, {g(10427)} | {d['Drop'] for d in t('TAB_ActivityLottery').values() if d['Drop']} | pool | {x for d in training.values() for x in d['u_ResDrop']})


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
