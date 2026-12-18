#!/usr/bin/env python3
"""
Export authentic Học Viện Bá Vương Guild tables (C9: faction_pb) from APK Lua data
into static/classic/data/original-guild.json and merge Guild DropIDs into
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


def extract_monster(m_id, mon_map):
    r = mon_map.get(m_id)
    if not r:
        return None
    attrs = {}
    for pair in (r.get('u_InitialAttribute') or []):
        if isinstance(pair, list) and len(pair) >= 2:
            attrs[str(int(pair[0]))] = int(pair[1])
    skills = [int(x) for x in (r.get('u_SkillID') or []) if int(x) > 0]
    return {
        'id': int(m_id),
        'name': str(r.get('s_Name') or f'Boss #{m_id}'),
        'shapeId': int(r.get('RoleShapesID') or 120001),
        'race': int(r.get('HeroRace') or 1),
        'heroType': int(r.get('HeroType') or 1),
        'quality': int(r.get('Quality') or 5),
        'level': int(r.get('Lv') or 1),
        'star': int(r.get('Star') or 5),
        'monsterType': int(r.get('MonsterType') or 1),
        'fightValue': int(r.get('FightValue') or 10000),
        'normalAttackId': int(r.get('NormalAttID') or 0),
        'skillIds': skills,
        'attributes': attrs,
    }


def extract_skill(sk_id, sk_map):
    r = sk_map.get(sk_id)
    if not r:
        return None
    return {
        'id': int(sk_id),
        'name': str(r.get('s_Name') or 'Kỹ năng'),
        'type': int(r.get('Type') or 2),
        'hurtType': int(r.get('HurtType') or 1),
        'position': int(r.get('Position') or 1),
        'startRound': int(r.get('StartRound') or 1),
        'cd': int(r.get('CD') or 2),
        'targetType': int(r.get('TargetType') or 1),
        'targetNum': int(r.get('TargetNum') or 1),
        'damageRatio': int(r.get('DamageRatio') or 10000),
    }


def main():
    assets_dir = sys.argv[1] if len(sys.argv) > 1 else r'C:\Users\ADMIN\Downloads\game\assets'
    out_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.abspath(
        os.path.join(SCRIPT_DIR, '..', '..', 'src', 'main', 'resources', 'static', 'classic', 'data')
    )
    data_dir = os.path.join(assets_dir, 'src', 'data')

    t_guild = rows_as_dicts(data_dir, 'TAB_Guild')
    t_build = rows_as_dicts(data_dir, 'TAB_GuildBuild')
    t_active = rows_as_dicts(data_dir, 'TAB_GuildActive')
    t_mem_lv = rows_as_dicts(data_dir, 'TAB_GuildMembersLv')
    t_red = rows_as_dicts(data_dir, 'TAB_GuildRedEnvelope')
    t_copy = rows_as_dicts(data_dir, 'TAB_GuildLevel')
    t_boss_lv = rows_as_dicts(data_dir, 'TAB_GuildBossLevel')
    t_boss_rw = rows_as_dicts(data_dir, 'TAB_GuildBossReward')
    t_mon = rows_as_dicts(data_dir, 'TAB_Monster')
    _, t_skill_raw = load_tab(data_dir, 'TAB_Skill')

    guild_levels = []
    for k in sorted(t_guild):
        r = t_guild[k]
        guild_levels.append({
            'level': int(r['Level']),
            'exp': int(r['Exp']),
            'memberLimit': int(r['MemberLimit']),
            'viceChairman': int(r['ViceChairman']),
            'vitality': int(r['Vitality']),
        })

    builds = []
    for k in sorted(t_build):
        r = t_build[k]
        need = r.get('u_NeedItem') or [8001, 20000]
        rewards = [[int(x[0]), int(x[1])] for x in (r.get('u_Reward') or [])]
        builds.append({
            'id': int(k),
            'costItemId': int(need[0]),
            'costAmount': int(need[1]),
            'rewards': rewards,
            'description': str(r.get('s_Describe') or ''),
        })

    active_missions = []
    for k in sorted(t_active):
        r = t_active[k]
        u_type = r.get('u_Type') or [0, 0]
        active_missions.append({
            'id': int(k),
            'name': str(r.get('s_Name') or ''),
            'resetType': int(r.get('ResetType') or 1),
            'type': int(u_type[0]) if len(u_type) > 0 else 0,
            'param': int(u_type[1]) if len(u_type) > 1 else 0,
            'targetTimes': int(r.get('Time') or 1),
            'activeReward': int(r.get('ActiveReward') or 5),
        })

    member_levels = []
    for k in sorted(t_mem_lv):
        r = t_mem_lv[k]
        attrs = [[int(x[0]), int(x[1])] for x in (r.get('u_AddAttribute') or [])]
        rewards = [[int(x[0]), int(x[1])] for x in (r.get('u_Reward') or [])]
        member_levels.append({
            'level': int(k),
            'lvActive': int(r.get('LvActive') or 0),
            'attributes': attrs,
            'rewards': rewards,
        })

    red_envelopes = []
    for k in sorted(t_red):
        r = t_red[k]
        red_envelopes.append({
            'typeId': int(r.get('TypeId') or k),
            'name': str(r.get('s_Name') or ''),
            'countDown': int(r.get('CountDown') or 86400),
            'issued': int(r.get('Issued') or 10),
            'itemId': int(r.get('ItemId') or 8001),
            'itemCount': int(r.get('ItemCount') or 100000),
            'minAmount': int(r.get('Min') or 1000),
            'fixedItemId': int(r.get('ItemFixedId') or 8011),
            'fixedItemCount': int(r.get('ItemFixedCount') or 100),
            'sendCostGems': int(r.get('Value') or 50),
        })

    wanted_drops = set()
    wanted_monsters = set()
    wanted_skills = set()

    copies = []
    for k in sorted(t_copy):
        r = t_copy[k]
        spawns = [[int(x[0]), int(x[1])] for x in (r.get('u_Monster') or [])]
        for s in spawns:
            wanted_monsters.add(s[0])
        u_drop = [int(x) for x in (r.get('u_Drop') or []) if int(x) > 0]
        kill_drop = u_drop[0] if len(u_drop) > 0 else 0
        hit_drop = u_drop[1] if len(u_drop) > 1 else 0
        if kill_drop > 0:
            wanted_drops.add(kill_drop)
        if hit_drop > 0:
            wanted_drops.add(hit_drop)
        rank_drops = []
        for rd in (r.get('u_RewardDrop') or []):
            if isinstance(rd, list) and len(rd) >= 3:
                rank_drops.append({'rankMin': int(rd[0]), 'rankMax': int(rd[1]), 'dropId': int(rd[2])})
                wanted_drops.add(int(rd[2]))
        u_hero = r.get('u_HeroId') or [0, 1]
        copies.append({
            'chapter': int(k),
            'name': str(r.get('s_Name') or f'Chương {k}'),
            'heroId': int(u_hero[0]) if len(u_hero) > 0 else 0,
            'star': int(u_hero[1]) if len(u_hero) > 1 else 1,
            'fightGround': int(r.get('FightGround') or 4000),
            'spawns': spawns,
            'killDropId': kill_drop,
            'hitDropId': hit_drop,
            'rankDrops': rank_drops,
        })

    boss_levels = []
    for k in sorted(t_boss_lv):
        r = t_boss_lv[k]
        lv_rng = r.get('u_Level') or [0, 999]
        spawns = [[int(x[0]), int(x[1])] for x in (r.get('u_Monster') or [])]
        for s in spawns:
            wanted_monsters.add(s[0])
        mode_arr = r.get('u_Modeid') or [120001, 60]
        boss_levels.append({
            'id': int(k),
            'minLevel': int(lv_rng[0]),
            'maxLevel': int(lv_rng[1]),
            'spawns': spawns,
            'shapeId': int(mode_arr[0]) if len(mode_arr) > 0 else 120001,
            'fightGround': int(r.get('FightGround') or 4003),
            'damageCoefficient': int(r.get('DemageCoefficient') or 100000),
            'previewItemIds': [int(x) for x in (r.get('u_Rewards') or [])],
        })

    boss_rewards = []
    for k in sorted(t_boss_rw):
        r = t_boss_rw[k]
        did = int(r.get('DamageDrop') or 0)
        if did > 0:
            wanted_drops.add(did)
        boss_rewards.append({
            'index': int(k),
            'damage': int(r.get('u_Damage') or 0),
            'dropId': did,
            'boxType': int(r.get('Box') or 1),
        })

    monsters_out = {}
    for mid in sorted(wanted_monsters):
        m = extract_monster(mid, t_mon)
        if m:
            monsters_out[str(mid)] = m
            if m['normalAttackId'] > 0:
                wanted_skills.add(m['normalAttackId'])
            for sid in m['skillIds']:
                wanted_skills.add(sid)

    skills_out = {}
    for sid in sorted(wanted_skills):
        raw_row = t_skill_raw.get(sid)
        if raw_row and len(raw_row) == 23:
            skills_out[str(sid)] = raw_row

    # Merge wanted_drops into original-drops.json
    drops_path = os.path.join(out_dir, 'original-drops.json')
    with open(drops_path, 'r', encoding='utf-8') as f:
        drops_json = json.load(f)

    t_drop = rows_as_dicts(data_dir, 'TAB_Drop')
    grouped = {}
    for _, r in t_drop.items():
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

    drops_map = drops_json.setdefault('drops', {})
    added = 0
    for did, entries in sorted(grouped.items()):
        key = str(did)
        if key not in drops_map:
            added += 1
        drops_map[key] = entries

    with open(drops_path, 'w', encoding='utf-8') as f:
        json.dump(drops_json, f, ensure_ascii=False, separators=(',', ':'))

    guild_json = {
        'schemaVersion': 1,
        'sourceFiles': [
            'TAB_Guild_1.lua',
            'TAB_GuildBuild_1.lua',
            'TAB_GuildActive_1.lua',
            'TAB_GuildMembersLv_1.lua',
            'TAB_GuildRedEnvelope_1.lua',
            'TAB_GuildLevel_1.lua',
            'TAB_GuildBossLevel_1.lua',
            'TAB_GuildBossReward_1.lua',
            'TAB_Monster_*.lua',
            'TAB_Skill_*.lua',
            'TAB_Drop_*.lua',
        ],
        'contributionItemId': 8007,
        'expItemId': 8008,
        'guildLevels': guild_levels,
        'builds': builds,
        'activeMissions': active_missions,
        'memberLevels': member_levels,
        'redEnvelopes': red_envelopes,
        'copies': copies,
        'bossLevels': boss_levels,
        'bossRewards': boss_rewards,
        'monsters': monsters_out,
        'skills': skills_out,
    }

    out_path = os.path.join(out_dir, 'original-guild.json')
    with open(out_path, 'w', encoding='utf-8') as f:
        json.dump(guild_json, f, ensure_ascii=False, separators=(',', ':'))

    missing_drops = sorted(wanted_drops - set(grouped.keys()))
    missing_mons = sorted(wanted_monsters - {int(x) for x in monsters_out})
    print(f'Exported original-guild.json ({os.path.getsize(out_path)} bytes)')
    print(f'Levels={len(guild_levels)} Builds={len(builds)} ActiveMissions={len(active_missions)} MemberLvs={len(member_levels)} RedEnv={len(red_envelopes)}')
    print(f'Copies={len(copies)} BossLvs={len(boss_levels)} BossRewards={len(boss_rewards)} Monsters={len(monsters_out)} Skills={len(skills_out)}')
    print(f'Merged {len(grouped)} Guild DropIDs ({added} newly added) -> total {len(drops_map)} drops; missing drops={len(missing_drops)}, missing mons={len(missing_mons)}')


if __name__ == '__main__':
    main()
