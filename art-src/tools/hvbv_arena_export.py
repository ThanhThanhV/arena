#!/usr/bin/env python3
"""
Export authentic Học Viện Bá Vương Arena tables (C1: arena_pb) from APK Lua data
into static/classic/data/original-arena.json and merge all 40 Arena DropIDs into
static/classic/data/original-drops.json.
"""
import json
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
from lua2py import load_tab


def rows_as_dicts(data_dir, tab_name):
    cols, rows = load_tab(data_dir, tab_name)
    return {k: dict(zip(cols, v)) for k, v in rows.items()}


def main():
    assets_dir = sys.argv[1] if len(sys.argv) > 1 else r'C:\Users\ADMIN\Downloads\game\assets'
    out_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.abspath(
        os.path.join(SCRIPT_DIR, '..', '..', 'src', 'main', 'resources', 'static', 'classic', 'data')
    )
    data_dir = os.path.join(assets_dir, 'src', 'data')

    qual = rows_as_dicts(data_dir, 'TAB_QualifyingReward')
    q1 = qual[1]

    thumbsup = rows_as_dicts(data_dir, 'TAB_Thumbsup')
    t10001 = thumbsup[int(q1.get('ThumbsupId') or 10001)]

    simple_shop = rows_as_dicts(data_dir, 'TAB_SimpleShop')
    s1007 = simple_shop[1007]

    vip_rows = rows_as_dicts(data_dir, 'TAB_Vip')
    free_by_vip = {}
    for _, row in vip_rows.items():
        if int(row.get('VIPType') or 0) == 10041:
            vip_lv = int(row.get('Type') or 0)
            cfg = row.get('u_Configure') or [3]
            free_by_vip[str(vip_lv)] = int(cfg[0]) if isinstance(cfg, list) and cfg else 3

    globle = rows_as_dicts(data_dir, 'TAB_GlobleValue')
    skip_unlock_lv = int((globle.get(10142) or {}).get('Value') or 7)

    arena_random = rows_as_dicts(data_dir, 'TAB_ArenaRandom')
    random_bands = []
    for k in sorted(arena_random.keys()):
        r = arena_random[k]
        random_bands.append({
            'id': int(k),
            'rankMin': int(r['RankMin']),
            'rankMax': int(r['RankMax']),
            'scopes': [
                [int(r['ScopeOneBegin']), int(r['ScopeOneEnd'])],
                [int(r['ScopeTwoBegin']), int(r['ScopeTwoEnd'])],
                [int(r['ScopeThreeBegin']), int(r['ScopeThreeEnd'])],
                [int(r['ScopeFourBegin']), int(r['ScopeFourEnd'])],
            ],
        })

    win_rewards = [{'dropId': int(x[0]), 'weight': int(x[1])} for x in (q1.get('u_WinReward') or [])]
    lose_rewards = [{'dropId': int(x[0]), 'weight': int(x[1])} for x in (q1.get('u_LoseReward') or [])]
    time_rewards = [
        {'index': idx, 'battles': int(x[0]), 'dropId': int(x[1])}
        for idx, x in enumerate(q1.get('u_TimeReward') or [])
    ]
    everyday_rewards = [
        {'index': idx, 'rankMin': int(x[0]), 'rankMax': int(x[1]), 'dropId': int(x[2])}
        for idx, x in enumerate(q1.get('u_EveryDayReward') or [])
    ]
    end_rewards = [
        {'index': idx, 'rankMin': int(x[0]), 'rankMax': int(x[1]), 'dropId': int(x[2])}
        for idx, x in enumerate(q1.get('u_EndReward') or [])
    ]

    # Collect all 40 referenced DropIDs
    wanted_drops = set()
    for x in win_rewards + lose_rewards + time_rewards + everyday_rewards + end_rewards:
        wanted_drops.add(int(x['dropId']))
    wanted_drops.add(int(t10001['Drop']))

    # Merge into original-drops.json
    drops_path = os.path.join(out_dir, 'original-drops.json')
    with open(drops_path, 'r', encoding='utf-8') as f:
        drops_json = json.load(f)

    drop_rows = rows_as_dicts(data_dir, 'TAB_Drop')
    grouped = {}
    for _, r in drop_rows.items():
        did = int(r.get('DropID') or 0)
        if did in wanted_drops:
            grouped.setdefault(did, []).append([
                int(r.get('DropGroupID') or 1),
                int(r.get('DropType') or 2),
                int(r.get('DropItemID') or 0),
                int(r.get('MinDropNum') or 0),
                int(r.get('MaxDropNum') or 0),
                int(r.get('Weight') or 10000),
            ])

    missing = sorted(wanted_drops - set(grouped.keys()))
    if missing:
        raise RuntimeError(f'Missing Arena DropIDs in TAB_Drop: {missing}')

    drops_map = drops_json.setdefault('drops', {})
    added = 0
    for did, entries in sorted(grouped.items()):
        key = str(did)
        if key not in drops_map:
            added += 1
        drops_map[key] = entries

    with open(drops_path, 'w', encoding='utf-8') as f:
        json.dump(drops_json, f, ensure_ascii=False, separators=(',', ':'))

    arena_json = {
        'schemaVersion': 1,
        'sourceFiles': [
            'TAB_QualifyingReward_1.lua',
            'TAB_Thumbsup_1.lua',
            'TAB_SimpleShop_1.lua',
            'TAB_Vip_1.lua',
            'TAB_GlobleValue_1.lua',
            'TAB_ArenaRandom_1.lua',
            'TAB_Drop_*.lua',
        ],
        'fightGround': int(q1.get('FightGround') or 5000),
        'ticketItemId': 1007,
        'reputationItemId': 8009,
        'arenaShopId': 5,
        'ticketBuyCostItemId': int((s1007.get('u_CostID') or [8002, 15])[0]),
        'ticketBuyCostAmount': int((s1007.get('u_CostID') or [8002, 15])[1]),
        'freeDailyByVip': free_by_vip,
        'freeDailyVip0': int(free_by_vip.get('0', 3)),
        'skipUnlockLevel': skip_unlock_lv,
        'skipUnlockBattles': 10,
        'thumbsup': {
            'id': int(q1.get('ThumbsupId') or 10001),
            'topNum': int(t10001['TopNum']),
            'limit': int(t10001['Limit']),
            'dropId': int(t10001['Drop']),
            'showNum': int(t10001['ShowNum']),
        },
        'winRewards': win_rewards,
        'loseRewards': lose_rewards,
        'timeRewards': time_rewards,
        'everydayRewards': everyday_rewards,
        'endRewards': end_rewards,
        'randomBands': random_bands,
    }

    arena_path = os.path.join(out_dir, 'original-arena.json')
    with open(arena_path, 'w', encoding='utf-8') as f:
        json.dump(arena_json, f, ensure_ascii=False, separators=(',', ':'))

    print(f'Exported original-arena.json ({os.path.getsize(arena_path)} bytes)')
    print(f'Merged {len(grouped)} Arena DropIDs ({added} newly added) -> total {len(drops_map)} drops in original-drops.json')


if __name__ == '__main__':
    main()
