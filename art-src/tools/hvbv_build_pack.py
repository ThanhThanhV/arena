#!/usr/bin/env python3
"""Build the optional local HVBV icon pack used by item-icons.js.
Usage: python3 -I hvbv_build_pack.py <hvbv_original dir> <static/assets/hvbv-pack dir>
Output: copies chosen original icons as ASCII names + pack.json {key: file}.
The pack folder is gitignored; without it the game falls back to its own SVG icons."""
import sys, os, csv, json, shutil

REF, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
R = list(csv.DictReader(open(os.path.join(REF, 'item_mapping.csv'), encoding='utf-8-sig')))
by_id = {r['ID']: r for r in R}
pack, missing = {}, []


def put(key, src_rel):
    src = os.path.join(REF, src_rel)
    if not src_rel or not os.path.exists(src):
        missing.append((key, src_rel)); return
    fn = key.replace(':', '_').lower() + '.png'
    shutil.copyfile(src, os.path.join(OUT, fn))
    pack[key] = fn


def item_icon(iid):
    r = by_id.get(str(iid))
    return r['File icon'] if r else ''


# --- bag / shop items (keys mirror renderItemIcon keyword order) ---
ITEMS = {
    'SIGIL_SHARD': 8028,          # Mảnh Ấn Ký (tách Thiên Phú / Ấn Ký)
    'RED_EQUIP_SET_BOX': 3134,    # Rương Đế Vương
    'RED_SIGIL_BOX': 1401106,     # Ấn Ký VI
    'RED_RELIC_SET_BOX': 3124,    # Túi Bảo Khí Hoàn Mỹ Siêu Cấp
    'HERO_5STAR_SHARD_BOX': 3018, # Búp Bê Tự Chọn 5 sao
    'GEAR_CHEST': 3133,           # Rương Dũng Sĩ
    'SHARD': 3621,                # Mảnh Anh Hùng tự chọn
    'GOLD_POUCH': 8001,           # Vàng
    'EXP': 8005,                  # EXP Anh Hùng
    'TICKET': 1003,               # Vé Triệu Hồi Cao cấp
    'TALENT_ESSENCE': 1057,       # Linh Hồn Ấn Ký (vật liệu tăng Thiên Phú)
    'ESSENCE': 1057,
    'STONE': 1001,                # Đá Tiến Bậc
}
for k, iid in ITEMS.items():
    put(f'item:{k}', item_icon(iid))

# --- talents -> original talent chips ---
# 48 thiên phú = 49 chip gốc (Vật Liên + Pháp Liên gộp Liên Phát); bảng do hvbv_gen_talent_code.py sinh ra
TALENTS = {t['code']: t['chip'] for t in json.load(open(os.path.join(REF, 'talents_mapping.json'), encoding='utf-8'))}
for k, iid in TALENTS.items():
    put(f'talent:{k}', item_icon(iid))

# --- talents as equipped skills (hero talent slot / sigil skills) -> original talent skill icons ---
skill_dir = os.path.join(REF, 'skill')
skill_files = {f.split(' ', 1)[0].rsplit('.', 1)[0]: f for f in os.listdir(skill_dir)}
for k, iid in TALENTS.items():
    for g in range(1, 5):  # icon kỹ năng gốc đổi màu theo bậc: I lục, II tím, III cam, IV đỏ
        sk = f"9{str(iid)[-2:]}{g}"
        put(f'talentskill:{k}:{g}', f"skill/{skill_files[sk]}" if sk in skill_files else '')

# --- sigils (Ấn Ký) by grade -> Ấn Ký II..VI ---
for g, iid in {'GREEN': 1401102, 'BLUE': 1401103, 'PURPLE': 1401104, 'RED': 1401105, 'GOLD': 1401106}.items():
    put(f'sigil:{g}', item_icon(iid))

# --- equipment: slot -> ItemType, grade -> quality bucket, set -> index in bucket ---
SLOT_TYPE = {'WEAPON': '4001', 'ACCESSORY': '4002', 'ARMOR': '4003', 'BOOTS': '4004'}
GRADE_Q = {'GREEN': 'Lục', 'BLUE': 'Lam', 'PURPLE': 'Tím', 'RED': 'Cam', 'GOLD': 'Đỏ'}
SETS = ['VALOR', 'GUARDIAN', 'TEMPEST', 'ARCANE']
for slot, it in SLOT_TYPE.items():
    rows = sorted((r for r in R if r['ItemType'] == it and r['File icon'] and 'GM' not in r['Tên']), key=lambda r: int(r['ID']))
    for grade, q in GRADE_Q.items():
        bucket = [r for r in rows if r['Phẩm chất'] == q] or rows[-1:]
        for si, s in enumerate(SETS):
            put(f'equip:{slot}:{s}:{grade}', bucket[si % len(bucket)]['File icon'])

# --- relics (Bảo Khí): slot -> part, set -> original set name ---
PART = {'CHALICE': 'Chủ Thủ', 'TOME': 'Phụ Thủ', 'CROWN': 'Lễ Trang', 'PENDANT': 'Trang Sức'}
RSET = {'CRIMSON_FLAME': 'Hỏa Diệm', 'VOID_AEGIS': 'Mộ Quang', 'STORM_TEMPEST': 'Khởi Nguyên', 'CELESTIAL_GRACE': 'Thánh Đường'}
for slot, part in PART.items():
    for s, sname in RSET.items():
        cand = [r for r in R if r['ItemType'] == '10001' and r['Tên'].startswith(f'{part} {sname}') and r['File icon']
                and 'Bảo Khí Mạnh' not in r['File icon']]
        if not cand:
            cand = [r for r in R if r['ItemType'] == '10001' and r['Tên'].startswith(f'{part} {sname}') and r['File icon']]
        put(f'relic:{slot}:{s}', cand[0]['File icon'] if cand else '')

# --- artifacts (Thần Khí) -> original magic icons ---
for k, fn in {'ART_SUN_BLADE': 'magic/60001.png', 'ART_CHRONO_ORB': 'magic/60004.png', 'ART_AEGIS_CORE': 'magic/60009 Khiên Thánh Võ 7 ngày.png'}.items():
    put(f'artifact:{k}', fn)

# --- duel monsters -> original duel cards ---
DUEL = {'RA_PHOENIX': 1730701, 'DARK_MAGICIAN': 1730301, 'WINGED_KURIBOH': 1730501, 'BLUE_EYES_DRAGON': 1730101,
        'OBELISK_TITAN': 1730201, 'SLIFER_SKY': 1730601, 'RED_EYES_DRAGON': 1710101,
        'STARDUST_DRAGON': 1720101}  # gốc không có Stardust → Cyber End Dragon
for k, iid in DUEL.items():
    put(f'duel:{k}', item_icon(iid))

# --- currencies / resources shown as emoji in the UI ---
CURRENCY = {'GOLD': 8001, 'GEMS': 8002, 'TICKET': 1003, 'SOUL': 8040, 'TALENT_ESSENCE': 1057, 'HERO_CARD': 8020,
            'SHARD': 3621, 'MAGIC_CRYSTAL': 1008, 'STONES': 1001, 'EXP': 8005, 'GUILD_COIN': 8007, 'PVP_COIN': 8009, 'WARP': 1009,
            # Vé Chiêu Mộ = Vé Triệu Hồi Cao cấp (1003); vé thường, Tầm Bảo, Tình Bạn, Điểm Triệu Hồi, Mảnh Ấn Ký, EXP VIP
            'NORMAL_TICKET': 1002, 'TREASURE_TICKET': 1004, 'TREASURE_TICKET_PREMIUM': 1005, 'FRIENDSHIP': 8027,
            'SUMMON_POINT': 8006, 'SIGIL_SHARD': 8028, 'VIP_EXP': 8038}
for k, iid in CURRENCY.items():
    put(f'cur:{k}', item_icon(iid))

json.dump({'version': 1, 'icons': pack}, open(os.path.join(OUT, 'pack.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('pack icons:', len(pack), 'missing:', missing)
