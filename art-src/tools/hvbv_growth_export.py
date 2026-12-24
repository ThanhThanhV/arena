#!/usr/bin/env python3
"""Xuất thưởng lên cấp (TAB_RoleExp.HeroLvDrop) và chức năng mở theo cấp (TAB_Source.LevelShow) → original-growth.json.

Chạy: python3 art-src/tools/hvbv_growth_export.py <thư mục TAB_*.lua> [src/main/resources/static/classic/data]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_mode_lib import Tables, merge_drops, write

# Lối chơi liên server và sự kiện chưa có trong game này
NOT_BUILT = {'Võ Đạo', 'Giải Guild Anh Hùng', 'Tranh Đoạt Bleach', 'Giải Bậc Chí Tôn', 'Giải Vương Giả Ma Thuật', 'Ma Thuật Chiến'}


def main(datadir, outdir):
    t = Tables(datadir)
    source = t('TAB_Source')
    opens = sorted((s['NeedPlayerLv'], s['s_Name'].strip(), s['s_Describe'], s['Icon']) for s in source.values()
                   if s['LevelShow'] == 1 and s['s_Name'].strip() not in NOT_BUILT)
    drops = {k: d['HeroLvDrop'] for k, d in sorted(t('TAB_RoleExp').items())}
    write(os.path.join(outdir, 'original-growth.json'), {
        # thưởng khi đạt tới cấp k
        'levelDrops': [drops.get(k, 0) for k in range(1, max(drops) + 1)],
        'opens': [list(o) for o in opens],
    })
    merge_drops(t, outdir, set(drops.values()))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'src/main/resources/static/classic/data')
