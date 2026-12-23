#!/usr/bin/env python3
"""Export authentic APK C10 data (Thiên Phú, Ấn Ký, Bảo Khí):
- TAB_LearnSkill (176 rows: 49 chip IDs x Lv.1..4)
- TAB_RuneComp, TAB_RuneRecast, TAB_RuneRefine, TAB_RuneAttribute
- TAB_Treasure (576 rows across 12 sets x 4 positions), TAB_TreasureSuitAtt (48),
  TAB_TreasureRandomAtt (72), TAB_TreasureRule (1)
Outputs: src/main/resources/static/classic/data/original-c10.json
"""

import json
import pathlib
import re

APK_ROOT = pathlib.Path(r"C:\Users\ADMIN\Downloads\game\assets")
REPO_ROOT = pathlib.Path(r"C:\Users\ADMIN\IdeaProjects\academy-arena")
DATA_DIR = APK_ROOT / "src" / "data"
ITEMS_PATH = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-items.json"
OUT_PATH = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-c10.json"

TREASURE_SET_NAMES = {
    1: "Mộ Quang",
    2: "Hỏa Diệm",
    3: "Khởi Nguyên",
    4: "Ma Thuật",
    5: "Phản Bội",
    6: "Ma Nữ",
    7: "Ảo Số",
    8: "Thánh Đường",
    9: "Linh Cốt",
    10: "Song Nhẫn",
    11: "Bảo Thạch",
    12: "Cứu Thục",
}

TREASURE_POS_NAMES = {
    1: "Chủ Thủ",
    2: "Phụ Thủ",
    3: "Lễ Trang",
    4: "Trang Sức",
}


def parse_lua_value(s, idx=0):
    n = len(s)
    while idx < n and s[idx] in " \t\r\n":
        idx += 1
    if idx >= n:
        return None, idx
    ch = s[idx]
    if ch == "{":
        idx += 1
        arr = []
        while idx < n:
            while idx < n and s[idx] in " \t\r\n,":
                idx += 1
            if idx < n and s[idx] == "}":
                idx += 1
                break
            val, idx = parse_lua_value(s, idx)
            arr.append(val)
        return arr, idx
    if ch in ('"', "'"):
        quote = ch
        idx += 1
        out = []
        while idx < n and s[idx] != quote:
            if s[idx] == "\\" and idx + 1 < n:
                idx += 1
                out.append(s[idx])
            else:
                out.append(s[idx])
            idx += 1
        return "".join(out), idx + 1
    m = re.match(r"-?\d+(?:\.\d+)?", s[idx:])
    if m:
        raw = m.group(0)
        return (float(raw) if "." in raw else int(raw)), idx + len(raw)
    m = re.match(r"[A-Za-z_]\w*", s[idx:])
    if m:
        return m.group(0), idx + len(m.group(0))
    return None, idx + 1


def parse_lua_table(filename, table_name):
    text = (DATA_DIR / filename).read_text(encoding="utf-8", errors="ignore")
    rows = {}
    pat = re.compile(rf"{re.escape(table_name)}\[(\d+)\]\s*=\s*")
    for m in pat.finditer(text):
        key = int(m.group(1))
        val, _ = parse_lua_value(text, m.end())
        rows[key] = val
    return rows


def load_items_map():
    raw = json.loads(ITEMS_PATH.read_text(encoding="utf-8"))
    arr = raw.get("items", raw) if isinstance(raw, dict) else raw
    return {int(x.get("itemId") or x.get("id")): x for x in arr}


def main():
    items = load_items_map()

    # 1. TAB_LearnSkill
    learn_raw = parse_lua_table("TAB_LearnSkill_1.lua", "TAB_LearnSkill")
    learn_skills = []
    for rid, row in sorted(learn_raw.items()):
        item_id = int(row[0])
        it = items.get(item_id, {})
        learn_skills.append({
            "id": rid,
            "itemId": item_id,
            "name": it.get("name", f"Chip #{item_id}"),
            "icon": int(it.get("icon") or item_id),
            "lv": int(row[1]),
            "skillId": int(row[2]),
            "needItems": row[3] or [],
            "forgetRefund": row[4] or [],
            "cost": row[5] or [],
            "job": int(row[6]),
            "talentType": row[7] or [],
            "heroType": int(row[8]),
        })

    # 2. TAB_RuneComp / Recast / Refine / Attribute
    rune_comp = []
    for rid, row in sorted(parse_lua_table("TAB_RuneComp_1.lua", "TAB_RuneComp").items()):
        rune_comp.append({
            "id": rid,
            "itemId": int(row[0]),
            "needNum": int(row[1]),
            "consume": row[2] or [],
            "probability": int(row[3]),
            "success": row[4] or [],
            "fail": row[5] or [],
            "needLv": int(row[6]),
        })

    rune_recast = []
    for rid, row in sorted(parse_lua_table("TAB_RuneRecast_1.lua", "TAB_RuneRecast").items()):
        rune_recast.append({
            "tier": rid,
            "itemId": 1401100 + rid,
            "name": items.get(1401100 + rid, {}).get("name", f"Ấn Ký #{rid}"),
            "normal": row[0] or [],
            "luck": row[1] or [],
            "super": row[2] or [],
            "superLuck": row[3] or [],
            "pityMax": int(row[4]),
        })

    rune_refine = []
    for rid, row in sorted(parse_lua_table("TAB_RuneRefine_1.lua", "TAB_RuneRefine").items()):
        rune_refine.append({
            "level": rid,
            "attributes": row[0] or [],
            "cost": row[1] or [],
        })

    # 3. TAB_Treasure / SuitAtt / RandomAtt / Rule
    treasures = []
    for tid, row in sorted(parse_lua_table("TAB_Treasure_1.lua", "TAB_Treasure").items()):
        it = items.get(tid, {})
        set_type = int(row[0])
        grade = int(row[1])
        star = int(row[2])
        pos = int(row[3])
        # Authentic APK icon: item_<100 + set_type>11<pos>.png exists for all 12 sets x 4 positions
        icon_id = int(it.get("icon") or (100000 + set_type * 1000 + 110 + pos))
        treasures.append({
            "configId": tid,
            "name": it.get("name", f"{TREASURE_POS_NAMES.get(pos, 'Bảo Khí')} {TREASURE_SET_NAMES.get(set_type, '')} {star} sao").strip(),
            "icon": icon_id,
            "quality": int(it.get("quality") or min(6, grade + 1)),
            "setType": set_type,
            "setName": TREASURE_SET_NAMES.get(set_type, f"Bộ #{set_type}"),
            "grade": grade,
            "star": star,
            "position": pos,
            "positionName": TREASURE_POS_NAMES.get(pos, f"Ô {pos}"),
            "baseAtt": row[4] or [],
            "sell": row[6] or [],
            "wash": row[7] or [],
            "synthesis": row[8] or [],
            "randomAtt": row[5] or [],
            "exchange": row[9] or [],
        })

    suit_atts = []
    for sid, row in sorted(parse_lua_table("TAB_TreasureSuitAtt_1.lua", "TAB_TreasureSuitAtt").items()):
        st = int(row[0])
        suit_atts.append({
            "id": sid,
            "setType": st,
            "setName": TREASURE_SET_NAMES.get(st, f"Bộ #{st}"),
            "star": int(row[1]),
            "bonuses": row[2] or [],
        })

    random_atts = []
    for aid, row in sorted(parse_lua_table("TAB_TreasureRandomAtt_1.lua", "TAB_TreasureRandomAtt").items()):
        random_atts.append({
            "id": aid,
            "attType": int(row[0]),
            "attMin": int(row[1]),
            "attMax": int(row[2]),
            "washAtt": int(row[3]),
            "randomMin": int(row[4]),
            "randomMax": int(row[5]),
            "color": row[6] or [],
            "nextStarAtt": int(row[7]) if len(row) > 7 else 0,
        })

    # Kỹ năng bộ 4 món (u_SuitAtt = {4, 2, skillId})
    skill_ids = {b[2] for sa in suit_atts for b in sa["bonuses"] if len(b) >= 3 and b[1] == 2}
    treasure_skills = []
    for path in sorted(DATA_DIR.glob("TAB_Skill_*.lua")):
        if not re.fullmatch(r"TAB_Skill_\d+\.lua", path.name):
            continue
        for sid, row in parse_lua_table(path.name, "TAB_Skill").items():
            if sid in skill_ids:
                treasure_skills.append({"id": sid, "group": int(row[0]), "level": int(row[4]), "icon": int(row[3]), "name": row[18], "desc": row[14]})
    treasure_skills.sort(key=lambda x: x["id"])

    rule_raw = parse_lua_table("TAB_TreasureRule_1.lua", "TAB_TreasureRule").get(1, [])
    treasure_rule = {
        "openLv": int(rule_raw[0]) if len(rule_raw) > 0 else 105,
        "openWorldLv": int(rule_raw[1]),
        "openLv2": int(rule_raw[2]),
        "heroStar": int(rule_raw[3]),
        "exchangeGrade": int(rule_raw[5]),
        "washGrade": int(rule_raw[6]),
        "randomGrade": rule_raw[8] or [],
        "exchangeItem": int(rule_raw[4]) if len(rule_raw) > 4 else 1058,
        "washCost": rule_raw[7] if len(rule_raw) > 7 else [[1, 8002, 50], [2, 8002, 200]],
    }

    payload = {
        "schemaVersion": 1,
        "source": "Học Viện Bá Vương APK (TAB_LearnSkill, TAB_Rune*, TAB_Treasure*)",
        "learnSkills": learn_skills,
        "runeComp": rune_comp,
        "runeRecast": rune_recast,
        "runeRefine": rune_refine,
        "treasureSets": [{"setType": k, "name": v} for k, v in sorted(TREASURE_SET_NAMES.items())],
        "treasurePositions": [{"position": k, "name": v} for k, v in sorted(TREASURE_POS_NAMES.items())],
        "treasures": treasures,
        "treasureSuitAtts": suit_atts,
        "treasureRandomAtts": random_atts,
        "treasureSkills": treasure_skills,
        "treasureRule": treasure_rule,
    }
    OUT_PATH.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Exported {OUT_PATH} ({OUT_PATH.stat().st_size / 1024:.1f} KB):")
    print(f"  learnSkills={len(learn_skills)}, runeComp={len(rune_comp)}, runeRecast={len(rune_recast)}, runeRefine={len(rune_refine)}")
    print(f"  treasures={len(treasures)}, suitAtts={len(suit_atts)}, randomAtts={len(random_atts)}")


if __name__ == "__main__":
    main()
