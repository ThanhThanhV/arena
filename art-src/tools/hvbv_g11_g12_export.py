#!/usr/bin/env python3
"""Export authentic APK data for G12 (TAB_EquipComp) & G11 (TAB_HeroFavorLv/Item/Gift + TAB_PlayerFavorLv)
and merge missing Favor DropIDs (6202..6212) into original-drops.json."""

import json
import pathlib
import re

APK_ROOT = pathlib.Path(r"C:\Users\ADMIN\Downloads\game\assets")
REPO_ROOT = pathlib.Path(r"C:\Users\ADMIN\IdeaProjects\academy-arena")
DATA_DIR = APK_ROOT / "src" / "data"
ITEMS_PATH = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-items.json"
DROPS_PATH = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-drops.json"
OUT_COMP = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-equip-comp.json"
OUT_FAVOR = REPO_ROOT / "src" / "main" / "resources" / "static" / "classic" / "data" / "original-favor.json"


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


def merge_drops(needed_drop_ids):
    orig = json.loads(DROPS_PATH.read_text(encoding="utf-8"))
    drops_map = orig.setdefault("drops", {})
    missing = {d for d in needed_drop_ids if d > 0 and str(d) not in drops_map}
    if not missing:
        return 0
    collected = {}
    pat = re.compile(r"TAB_Drop\[(\d+)\]\s*=\s*\{(\d+),(\d+),(\d+),(\d+),(\d+),(\d+),(\d+)\}")
    for f in sorted(DATA_DIR.glob("TAB_Drop_*.lua")):
        t = f.read_text(encoding="utf-8", errors="ignore")
        for m in pat.finditer(t):
            did = int(m.group(2))
            if did in missing:
                collected.setdefault(str(did), []).append([
                    int(m.group(3)), int(m.group(4)), int(m.group(5)),
                    int(m.group(6)), int(m.group(7)), int(m.group(8))
                ])
    added = 0
    for k, rows in collected.items():
        drops_map[k] = rows
        added += 1
    DROPS_PATH.write_text(json.dumps(orig, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return added


def main():
    items = load_items_map()

    # 1. G12: TAB_EquipComp (64 recipes)
    comp_raw = parse_lua_table("TAB_EquipComp_1.lua", "TAB_EquipComp")
    recipes = []
    for target_id, row in sorted(comp_raw.items()):
        need_num = int(row[0])
        consume = row[1] or []
        gold_cost = 0
        for c in consume:
            if isinstance(c, list) and len(c) >= 2 and int(c[0]) == 8001:
                gold_cost += int(c[1])
        need_item_id = int(row[2])
        rec_type = int(row[3]) if len(row) > 3 else 1
        t_it = items.get(target_id, {})
        n_it = items.get(need_item_id, {})
        recipes.append({
            "targetConfigId": target_id,
            "targetName": t_it.get("name", f"Trang bị #{target_id}"),
            "needConfigId": need_item_id,
            "needName": n_it.get("name", f"Trang bị #{need_item_id}"),
            "needNum": need_num,
            "goldCost": gold_cost,
            "type": rec_type,
        })
    OUT_COMP.write_text(
        json.dumps({"schemaVersion": 1, "source": "TAB_EquipComp_1.lua", "recipes": recipes}, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    # 2. G11: TAB_HeroFavorLv / Item / Gift / PlayerFavorLv
    lv_raw = parse_lua_table("TAB_HeroFavorLv_1.lua", "TAB_HeroFavorLv")
    levels = []
    needed_drops = set()
    for lv, row in sorted(lv_raw.items()):
        did = int(row[2]) if len(row) > 2 else 0
        if did > 0:
            needed_drops.add(did)
        levels.append({
            "level": lv,
            "needFavour": int(row[0]),
            "title": str(row[1]).strip(),
            "dropId": did,
        })

    item_raw = parse_lua_table("TAB_HeroFavorItem_1.lua", "TAB_HeroFavorItem")
    favor_items = []
    for iid, row in sorted(item_raw.items()):
        it = items.get(iid, {})
        attrs = []
        for a in (row[5] or []):
            if isinstance(a, list) and len(a) >= 2:
                attrs.append([int(a[0]), int(a[1])])
        favor_items.append({
            "itemId": iid,
            "name": it.get("name", f"Quà #{iid}"),
            "icon": int(it.get("icon") or iid),
            "quality": int(it.get("quality") or 2),
            "favour": int(row[0]),
            "charm": int(row[1]),
            "type": int(row[2]),
            "showType": int(row[3]),
            "tierLabel": str(row[4]).strip(),
            "attributes": attrs,
            "needFavorLevel": int(row[6]),
        })

    gift_raw = parse_lua_table("TAB_HeroFavorGift_1.lua", "TAB_HeroFavorGift")
    hero_dialogues = {}
    for hid, row in sorted(gift_raw.items()):
        did = int(row[1]) if len(row) > 1 else 0
        if did > 0:
            needed_drops.add(did)
        clicks = [str(x).strip() for x in (row[4] or []) if isinstance(x, str) and x.strip()]
        hero_dialogues[str(hid)] = {
            "dropId": did,
            "lines": clicks[:6],
        }

    plv_raw = parse_lua_table("TAB_PlayerFavorLv_1.lua", "TAB_PlayerFavorLv")
    player_levels = []
    for lv, row in sorted(plv_raw.items()):
        attrs = []
        for a in (row[1] or []):
            if isinstance(a, list) and len(a) >= 2:
                attrs.append([int(a[0]), int(a[1])])
        extra = []
        for a in (row[2] or []):
            if isinstance(a, list) and len(a) >= 2:
                extra.append([int(a[0]), int(a[1])])
        player_levels.append({
            "level": lv,
            "needCharm": int(row[0]),
            "attributes": attrs,
            "extraAttributes": extra,
        })

    added_drops = merge_drops(needed_drops)

    OUT_FAVOR.write_text(
        json.dumps({
            "schemaVersion": 1,
            "source": "TAB_HeroFavorLv/Item/Gift + TAB_PlayerFavorLv",
            "heroLevels": levels,
            "giftItems": favor_items,
            "heroDialogues": hero_dialogues,
            "playerLevels": player_levels,
        }, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    print(f"Exported {OUT_COMP.name}: {len(recipes)} recipes ({OUT_COMP.stat().st_size/1024:.1f} KB)")
    print(f"Exported {OUT_FAVOR.name}: levels={len(levels)}, giftItems={len(favor_items)}, heroDialogues={len(hero_dialogues)}, playerLevels={len(player_levels)} ({OUT_FAVOR.stat().st_size/1024:.1f} KB)")
    print(f"Merged {added_drops} new Favor DropIDs into original-drops.json")


if __name__ == "__main__":
    main()
