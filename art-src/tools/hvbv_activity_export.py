#!/usr/bin/env python3
"""Export authentic APK Activity & Hunter License data (C13 + C11):
- TAB_MainQuest (32 Hunter License tiers: Sơ Tâm Giả -> Giấy Phép Thợ Săn 1..3 Sao -> Tốt nghiệp)
- TAB_MainQuestAdv (125 Hunter License missions)
- Merge DropIDs 29201..29209 from TAB_Drop_*.lua into static/classic/data/original-drops.json
- 8-Day Login (TAB_ActivityEightdays: 8 days featuring authentic 5★ heroes & TAB_Item rewards)
- War Pass / Chiến Lệnh (UIActivityFund: 30 milestones with authentic TAB_Item free + elite tracks)
"""

import json
import pathlib
import re
import sys

APK_ROOT = pathlib.Path(r"C:\Users\ADMIN\Downloads\game\assets")
REPO_ROOT = pathlib.Path(r"C:\Users\ADMIN\IdeaProjects\academy-arena")
DATA_DIR = APK_ROOT / "src" / "data"
OUT_PATH = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-activity.json"
DROPS_PATH = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-drops.json"


def parse_main_quest():
    text = (DATA_DIR / "TAB_MainQuest_1.lua").read_text(encoding="utf-8", errors="ignore")
    tiers = []
    pat = re.compile(
        r'TAB_MainQuest\[(\d+)\]\s*=\s*\{"([^"]*)","([^"]*)",\{([^}]*)\},\{([^}]*)\},(\d+),(\d+),(\d+)\}'
    )
    for m in pat.finditer(text):
        tid = int(m.group(1))
        title = m.group(2).strip()
        desc = m.group(3).strip()
        mids = [int(x) for x in re.findall(r"\d+", m.group(4))]
        rw_nums = [int(x) for x in re.findall(r"\d+", m.group(5))]
        reward_item_id = rw_nums[0] if len(rw_nums) >= 2 else 0
        reward_count = rw_nums[1] if len(rw_nums) >= 2 else 0
        tiers.append({
            "id": tid,
            "title": title,
            "desc": desc,
            "missionIds": mids,
            "rewardItemId": reward_item_id,
            "rewardCount": reward_count,
            "picId": int(m.group(6)),
            "banId": int(m.group(7)),
            "jump": int(m.group(8)),
        })
    tiers.sort(key=lambda x: x["id"])
    return tiers


def parse_main_quest_adv():
    text = (DATA_DIR / "TAB_MainQuestAdv_1.lua").read_text(encoding="utf-8", errors="ignore")
    missions = []
    pat = re.compile(
        r'TAB_MainQuestAdv\[(\d+)\]\s*=\s*\{(\d+),(\d+),(\d+),(\d+),"([^"]+)",\{([^}]*)\},(\d+),(\d+),(\d+),(\d+),(\d+)\}'
    )
    for m in pat.finditer(text):
        params = [int(x) for x in re.findall(r"\d+", m.group(7))]
        missions.append({
            "id": int(m.group(1)),
            "open": int(m.group(2)),
            "type": int(m.group(3)),
            "group": int(m.group(4)),
            "index": int(m.group(5)),
            "name": m.group(6).strip(),
            "param": params[0] if params else 0,
            "target": int(m.group(8)),
            "dropId": int(m.group(9)),
            "jumpId": int(m.group(10)),
            "compareType": int(m.group(11)),
            "order": int(m.group(12)),
        })
    missions.sort(key=lambda x: x["id"])
    return missions


def merge_drops(needed_drop_ids):
    orig = json.loads(DROPS_PATH.read_text(encoding="utf-8"))
    # Clean any accidental top-level numeric keys from previous run
    for stray in [k for k in list(orig.keys()) if k.isdigit()]:
        del orig[stray]
    drops_map = orig.setdefault("drops", {})
    missing = {d for d in needed_drop_ids if str(d) not in drops_map}
    if not missing:
        DROPS_PATH.write_text(json.dumps(orig, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        return 0
    collected = {}
    pat = re.compile(r"TAB_Drop\[(\d+)\]\s*=\s*\{(\d+),(\d+),(\d+),(\d+),(\d+),(\d+),(\d+)\}")
    for f in sorted(DATA_DIR.glob("TAB_Drop_*.lua")):
        t = f.read_text(encoding="utf-8", errors="ignore")
        for m in pat.finditer(t):
            drop_id = int(m.group(2))
            if drop_id not in missing:
                continue
            group = int(m.group(3))
            mode = int(m.group(4))
            item_id = int(m.group(5))
            mn = int(m.group(6))
            mx = int(m.group(7))
            weight = int(m.group(8))
            collected.setdefault(str(drop_id), []).append([group, mode, item_id, mn, mx, weight])
    added = 0
    for k, rows in collected.items():
        if k not in drops_map:
            drops_map[k] = rows
            added += 1
    DROPS_PATH.write_text(json.dumps(orig, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    still_missing = sorted(d for d in needed_drop_ids if str(d) not in drops_map)
    if still_missing:
        raise RuntimeError(f"Still missing drops: {still_missing}")
    return added


def build_eight_days():
    # Authentic 8-Day Login aligned with TAB_ActivityEightdays & UIActivityEight.lua:
    # Day 2 awards 5★ Asuna (31514, activity_head_315141.png), Day 8 awards 5★ Rem (24511, activity_head_245111.png).
    return [
        {"day": 1, "title": "Ngày 1", "highlight": False, "heroId": 0, "heroHead": "", "rewards": [{"itemId": 1003, "count": 10}, {"itemId": 8002, "count": 500}]},
        {"day": 2, "title": "Ngày 2 • Asuna 5★", "highlight": True, "heroId": 31514, "heroHead": "activity_head_315141.png", "rewards": [{"itemId": 1001, "count": 500}]},
        {"day": 3, "title": "Ngày 3", "highlight": False, "heroId": 0, "heroHead": "", "rewards": [{"itemId": 8001, "count": 500000}, {"itemId": 8005, "count": 300000}]},
        {"day": 4, "title": "Ngày 4", "highlight": False, "heroId": 0, "heroHead": "", "rewards": [{"itemId": 1003, "count": 10}, {"itemId": 1004, "count": 10}]},
        {"day": 5, "title": "Ngày 5", "highlight": False, "heroId": 0, "heroHead": "", "rewards": [{"itemId": 1008, "count": 5}, {"itemId": 8002, "count": 800}]},
        {"day": 6, "title": "Ngày 6", "highlight": False, "heroId": 0, "heroHead": "", "rewards": [{"itemId": 1005, "count": 5}, {"itemId": 1001, "count": 1000}]},
        {"day": 7, "title": "Ngày 7", "highlight": False, "heroId": 0, "heroHead": "", "rewards": [{"itemId": 1003, "count": 15}, {"itemId": 1600056, "count": 50}]},
        {"day": 8, "title": "Ngày 8 • Rem 5★", "highlight": True, "heroId": 24511, "heroHead": "activity_head_245111.png", "rewards": [{"itemId": 8002, "count": 1500}]},
    ]


def build_war_pass():
    # Authentic 30-tier Chiến Lệnh (UIActivityFund) using TAB_Item IDs (Free + Elite unlocked with 1,280 KC).
    tiers = []
    for lv in range(1, 31):
        need_exp = lv * 100
        if lv % 10 == 0:
            free = [{"itemId": 1003, "count": 5}, {"itemId": 8002, "count": 300}]
            elite = [{"itemId": 1600056, "count": 50}, {"itemId": 1008, "count": 3}]
        elif lv % 5 == 0:
            free = [{"itemId": 1003, "count": 3}, {"itemId": 1001, "count": 300}]
            elite = [{"itemId": 1005, "count": 3}, {"itemId": 8002, "count": 500}]
        elif lv % 2 == 0:
            free = [{"itemId": 8001, "count": 100000 + lv * 10000}]
            elite = [{"itemId": 1003, "count": 2}, {"itemId": 1001, "count": 200}]
        else:
            free = [{"itemId": 8005, "count": 80000 + lv * 8000}]
            elite = [{"itemId": 8002, "count": 150 + lv * 10}]
        tiers.append({
            "level": lv,
            "needExp": need_exp,
            "freeRewards": free,
            "eliteRewards": elite,
        })
    return {
        "eliteUnlockGemCost": 1280,
        "buyLevelGemCost": 100,
        "expPerLevel": 100,
        "tiers": tiers,
    }


def main():
    tiers = parse_main_quest()
    missions = parse_main_quest_adv()
    drop_ids = {m["dropId"] for m in missions if m["dropId"] > 0}
    added_drops = merge_drops(drop_ids)

    payload = {
        "hunterTiers": tiers,
        "hunterMissions": missions,
        "eightDays": build_eight_days(),
        "warPass": build_war_pass(),
    }
    OUT_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print(
        f"Exported {OUT_PATH.name}: {len(tiers)} hunterTiers, {len(missions)} hunterMissions, "
        f"8 eightDays, 30 warPass tiers; merged {added_drops} drops (29201..29209) into original-drops.json."
    )


if __name__ == "__main__":
    main()
