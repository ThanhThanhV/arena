#!/usr/bin/env python3
"""Sinh TalentCode.java (48 thiên phú, đồng bộ chip gốc HVBV; Vật Liên + Pháp Liên gộp = Liên Phát)."""
import json, sys

orig = {t['chip'] % 100: t for t in json.load(open(sys.argv[1], encoding='utf-8'))}

# (chip, CODE, tên, emoji, nhóm, tóm tắt, P, S, T, phân giải, giá tiệm (0 = gốc không bán))
SPEC = [
 (1, 'SWIFT_WIND', 'Nhanh Nhẹn', '💨', 'UTILITY', 'Tăng Tốc độ (theo % và cộng thẳng)', [.03,.09,.15,.21], [10,20,30,40], None, 2400, 3000),
 (2, 'ULT_RECAST', 'Liên Phát', '🔁', 'OFFENSE', 'Tỉ lệ thi triển Tuyệt Kỹ thêm 1 lần, hiệu quả lần liên phát giảm 50% (gộp Vật Liên / Pháp Liên của bản gốc)', [.20,.30,.40,.50], [.5]*4, None, 2400, 3000),
 (4, 'START_GUARD', 'Miễn S.Thương', '🛡️', 'DEFENSE', 'Đầu trận tăng Miễn sát thương trong 4 lượt, không thể thanh tẩy', [.10,.15,.20,.25], [4]*4, None, 2200, 2750),
 (5, 'LIFE_STEAL', 'Hấp Thu', '🩸', 'OFFENSE', 'Tướng Vật Công hút máu theo sát thương gây ra', [.20,.25,.30,.35], None, None, 2200, 2750),
 (6, 'DIVINE_BODY', 'Thần Thể', '💪', 'DEFENSE', 'Giảm sát thương nhận từ đơn vị mang Cuồng Bạo / Liên Phát', [.06,.11,.16,.21], None, None, 2200, 2500),
 (7, 'PHANTOM_STEP', 'Né', '🌫️', 'DEFENSE', 'Tăng Né tránh, giảm sát thương nhận từ đơn vị mang Thần Lực / Ma Lực', [.06,.10,.14,.18], [.05,.10,.15,.20], None, 2200, 2750),
 (8, 'CONTROL_HIT', 'Khống Chế', '🌀', 'UTILITY', 'Tăng Khống chế (tỉ lệ gây hiệu ứng)', [.03,.09,.15,.21], None, None, 2200, 2750),
 (9, 'ARMOR_PIERCE', 'Đâm Xuyên', '🗡️', 'OFFENSE', 'Bỏ qua một phần Phòng thủ của mục tiêu', [.10,.20,.30,.40], None, None, 2200, 2750),
 (10, 'PURIFY_MIND', 'Tịnh Hóa', '💧', 'UTILITY', 'Đầu lượt có tỉ lệ tịnh hóa mọi trạng thái xấu của bản thân', [.30,.45,.60,.75], None, None, 2200, 2750),
 (11, 'RESURRECTION', 'Thần Hộ', '🔥', 'DEFENSE', 'Khi tử vong có tỉ lệ hồi sinh với nhiều HP', [.08,.12,.16,.20], [.30,.40,.50,.60], None, 2200, 2750),
 (12, 'AEGIS_WARD', 'Khiên', '🔷', 'DEFENSE', 'Đầu trận dùng HP bản thân tạo Khiên cho toàn đội (Độc quyền: không xuất hiện trên Ấn Ký)', [.04,.08,.12,.16], [2]*4, None, 2200, 2750),
 (13, 'GUARDIAN_LIFE', 'Hộ Mệnh', '🕯️', 'DEFENSE', 'Khi tử vong có tỉ lệ cao hồi sinh với ít HP', [.12,.36,.60,.84], [.10]*4, None, 2200, 2750),
 (14, 'GREED', 'Tham Lam', '🧛', 'OFFENSE', 'Tướng Pháp Công hút máu theo sát thương gây ra (Độc quyền: không xuất hiện trên Ấn Ký)', [.10,.15,.20,.25], None, None, 2200, 2750),
 (15, 'MAGIC_WARD', 'Ma Miễn', '🌌', 'DEFENSE', 'Giảm sát thương ma pháp phải chịu', [.05,.10,.15,.20], None, None, 2200, 2500),
 (16, 'IRON_WALL', 'Thiết Giáp', '🧱', 'DEFENSE', 'Giảm sát thương vật lý phải chịu', [.05,.10,.15,.20], None, None, 2200, 2750),
 (17, 'VALOR', 'Anh Dũng', '🦁', 'OFFENSE', 'Đầu trận tăng sát thương vật lý trong 2 lượt, không thể thanh tẩy', [.10,.15,.20,.25], [2]*4, None, 2200, 2750),
 (18, 'ARCANE_POWER', 'Ma Lực', '✨', 'OFFENSE', 'Tăng sát thương ma pháp và Tấn công cơ bản (Độc quyền: không xuất hiện trên Ấn Ký)', [.05,.10,.15,.20], [60,180,300,420], None, 2200, 2750),
 (19, 'BRUTAL_CRIT', 'Bạo Nộ', '⚡', 'OFFENSE', 'Tăng Bạo thương (sát thương bạo kích)', [.10,.20,.30,.40], None, None, 2200, 2750),
 (20, 'DIVINE_PARDON', 'Thần Xá', '🙏', 'DEFENSE', 'Tăng Tấn công; đòn đánh quá 40% HP tối đa có tỉ lệ bị giảm sát thương', [.01,.02,.03,.04], [.20,.25,.30,.35], [.30,.40,.50,.50], 2200, 2750),
 (21, 'FURY_CRIT', 'Cuồng Bạo', '💥', 'OFFENSE', 'Tăng Tỉ lệ bạo kích', [.05,.11,.17,.23], None, None, 2200, 2750),
 (22, 'SOUL_FOCUS', 'Chuyên Chú', '🎯', 'OFFENSE', 'Đầu trận tăng sát thương ma pháp trong 2 lượt, không thể thanh tẩy', [.10,.15,.20,.25], [2]*4, None, 2000, 2750),
 (23, 'SHOCKWAVE', 'Chấn Động', '🌩️', 'OFFENSE', 'Sát thương ma pháp cuối dao động ngẫu nhiên đến 110% (gốc không bán ở tiệm)', [.90,.95,1.00,1.10], [1.10]*4, None, 2000, 0),
 (24, 'DAMAGE_AMP', 'Thần Lực', '🔱', 'OFFENSE', 'Tăng sát thương vật lý và Tấn công cơ bản (Độc quyền: không xuất hiện trên Ấn Ký)', [.05,.10,.15,.20], [60,180,300,420], None, 2000, 2750),
 (25, 'SACRED_MEND', 'Sức Sống', '🌿', 'UTILITY', 'Tăng lượng trị liệu gây ra và nhận được', [.05,.10,.15,.20], None, None, 2000, 2500),
 (26, 'HOLY_SPIRIT', 'Thánh Linh', '👼', 'DEFENSE', 'Sau khi tử vong hóa linh hồn, mỗi lượt có tỉ lệ hồi sinh, 5 lượt chắc chắn hồi sinh (gốc không bán ở tiệm)', [.05,.10,.15,.18], [.15,.20,.25,.30], None, 2000, 0),
 (27, 'SOUL_BANISH', 'Xua Hồn', '☠️', 'OFFENSE', 'Tăng sát thương lên đơn vị mang Thánh Linh, hạ gục sẽ cấm Thánh Linh (gốc không bán ở tiệm)', [.10,.20,.30,.36], [0,0,0,.06], None, 2000, 0),
 (28, 'THORNS_REFLECT', 'Phản Thương', '✴️', 'DEFENSE', 'Khi chịu sát thương có tỉ lệ phản lại một phần', [.20,.30,.40,.50], [.30,.35,.40,.50], None, 2000, 2500),
 (29, 'CLEAR_HEART', 'Thanh Tâm', '🕊️', 'UTILITY', 'Kỹ năng trị liệu có tỉ lệ xóa toàn bộ trạng thái xấu của 1 đồng đội', [.20,.30,.40,.50], None, None, 2000, 2500),
 (30, 'IRON_WILL', 'Kháng Khống Chế', '🧘', 'DEFENSE', 'Tăng Kháng khống chế, giảm xác suất bị khống chế', [.04,.12,.20,.28], None, None, 2000, 2500),
 (31, 'REGENERATION', 'Tái Sinh', '💚', 'DEFENSE', 'Đầu lượt hồi HP cho bản thân', [.02,.04,.06,.08], None, None, 2000, 2500),
 (32, 'BATTLE_WILL', 'Chiến Ý', '😤', 'OFFENSE', 'HP càng thấp sát thương càng cao (gốc không bán ở tiệm)', [.001,.002,.003,.0035], None, None, 2000, 0),
 (33, 'COMBO_STRIKE', 'Truy Kích', '⚔️', 'OFFENSE', 'Vật công hạ gục mục tiêu có tỉ lệ đánh thêm kẻ địch HP thấp nhất (tối đa 2 lần/lượt)', [.60,.80,1.0,1.0], [1.0,1.0,1.0,1.2], None, 2000, 2500),
 (34, 'CRIT_PURSUIT', 'Bạo Truy', '🌪️', 'OFFENSE', 'Vật công bạo kích có tỉ lệ đánh thêm kẻ địch HP thấp nhất (tối đa 2 lần/lượt)', [.40,.60,.80,1.0], [1.0]*4, None, 2000, 2500),
 (35, 'CRIT_WARD', 'Kháng Bạo', '🛡', 'DEFENSE', 'Tăng Kháng bạo, giảm xác suất bị bạo kích', [.06,.12,.18,.24], None, None, 2000, 2500),
 (36, 'SUPPRESS', 'Trấn Áp', '⛓️', 'OFFENSE', 'Tăng sát thương lên mục tiêu mang Sức Sống / Tái Sinh', [.15,.20,.25,.30], None, None, 2000, 2500),
 (37, 'EAGLE_EYE', 'Tinh Chuẩn', '🦅', 'OFFENSE', 'Tăng Chính xác, tăng sát thương lên mục tiêu mang Né / Nhanh Nhẹn', [.06,.10,.14,.18], [.05,.10,.15,.20], None, 2000, 2500),
 (38, 'PROVOKE', 'Khiêu Khích', '📢', 'UTILITY', 'Khi tấn công có tỉ lệ khiêu khích mục tiêu (buộc đánh vào bản thân)', [.04,.08,.12,.16], [1]*4, None, 2000, 2500),
 (39, 'TENACITY', 'Kiên Cường', '🪨', 'DEFENSE', 'Tăng HP, giảm sát thương xấu duy trì (Thiêu Đốt/Chảy Máu/Trúng Độc) (gốc không bán ở tiệm)', [.02,.04,.06,.08], [.09,.13,.17,.20], None, 1800, 0),
 (40, 'SLUGGISH', 'Chậm Chạp', '🐢', 'DEFENSE', 'Tăng nhiều HP nhưng giảm 10% Tốc độ', [.03,.07,.11,.15], [.10]*4, None, 1800, 2000),
 (41, 'ECHO_DODGE', 'Hồi Âm', '🔔', 'DEFENSE', 'Sau khi hồi sinh tăng Né tránh trong 2 lượt', [.05,.15,.25,.35], [2]*4, None, 1800, 2000),
 (42, 'DESCEND', 'Giáng Lâm', '🌟', 'OFFENSE', 'Sau khi hồi sinh tăng Tấn công trong 2 lượt', [.10,.20,.30,.40], [2]*4, None, 1800, 2000),
 (43, 'HEAL_CURSE', 'Giáng Trị', '🥀', 'UTILITY', 'Khi tấn công có tỉ lệ giảm trị liệu của mục tiêu trong 3 lượt', [.10,.20,.30,.40], [.04,.12,.20,.28], None, 1800, 2000),
 (44, 'DISPEL_STRIKE', 'Thanh Tẩy', '🧹', 'UTILITY', 'Khi tấn công có tỉ lệ xóa hiệu ứng tốt của mục tiêu (tối đa 5)', [.10,.20,.30,.40], [5]*4, None, 1800, 2000),
 (45, 'GLORY', 'Vinh Quang', '👑', 'UTILITY', 'Khi tử vong có tỉ lệ tăng Tấn công cho toàn bộ đồng đội trong 3 lượt', [.30,.40,.50,.60], [.15,.20,.30,.30], None, 1800, 2000),
 (46, 'SOUL_SEVER', 'Diệt Hồn', '💀', 'UTILITY', 'Khi tấn công có tỉ lệ cấm hồi sinh mục tiêu 2 lượt; tăng sát thương lên đơn vị mang Thần Hộ / Hộ Mệnh', [.10,.20,.30,.40], [.05,.10,.15,.21], None, 1800, 2000),
 (47, 'SHOCK_STUN', 'Xung Kích', '💫', 'UTILITY', 'Đòn đánh vượt ngưỡng % HP của mục tiêu có tỉ lệ gây Choáng 2 lượt', [.30,.28,.26,.24], [.20,.30,.40,.50], None, 1800, 2000),
 (48, 'SLOW_STRIKE', 'Giảm Tốc', '🐌', 'UTILITY', 'Khi tấn công có tỉ lệ giảm 10% Tốc độ của mục tiêu trong 2 lượt', [.20,.30,.40,.50], [.10]*4, None, 1800, 2000),
 (49, 'ODD_GUARD', 'Dị Phòng', '🧿', 'DEFENSE', 'Tăng phòng sát thương khác thường (giảm theo tỉ lệ Lời Nguyền và sát thương duy trì)', [200,400,600,800], None, None, 1800, 2000),
]

LIEN_PHAT = [f"Khi thi triển Tuyệt Kỹ có {p}% tỉ lệ liên phát thêm 1 lần, hiệu quả sát thương, khống chế, hồi phục... của lần liên phát giảm 50%" for p in (20, 30, 40, 50)]
OVERRIDE = {
    2: LIEN_PHAT,
    6: [f"Khi bị đơn vị mang Cuồng Bạo/Liên Phát tấn công, chịu S.Thương giảm {p}%" for p in (6, 11, 16, 21)],
    13: [f"Khi tử vong có {p}% tỉ lệ hồi sinh, giữ lại ít HP (10%)" for p in (12, 36, 60, 84)],
    23: [f"Khi gây ra ST ma pháp, ST cuối dao động ngẫu nhiên từ {p}% đến 110%" for p in (90, 95, 100)] + ["Khi gây ra ST ma pháp, ST cuối luôn ở 110%"],
    32: [f"HP cứ giảm 1%, sát thương tăng {p}%" for p in ('0.1', '0.2', '0.3', '0.35')],
    38: [f"Khi tấn công có {p}% tỉ lệ khiêu khích mục tiêu (lượt kế tiếp buộc đánh vào bản thân)" for p in (4, 8, 12, 16)],
    49: [f"Phòng ST khác thường tăng {p} (Lời Nguyền/Thiêu Đốt/Mất HP/Trúng Độc phải chịu giảm {v}%)" for p, v in ((200, '11,8'), (400, '21,1'), (600, '28,6'), (800, '34,8'))],
}

assert len(SPEC) == 48

def arr(v):
    if v is None:
        v = [0, 0, 0, 0]
    return 'new double[]{' + ', '.join(repr(float(x)) for x in v) + '}'

def js(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

out = []
for i, (chip, code, name, emo, cat, summ, p, s, t, dec, price) in enumerate(SPEC):
    o = orig[chip]
    if code != 'ULT_RECAST':
        assert o['name'] == name, (chip, o['name'], name)
    excl = o['excl']
    descs = OVERRIDE.get(chip, o['lv'])
    lines = [f"    // Chip gốc 10009{chip:02d}" + (" + 1000903 (Pháp Liên)" if chip == 2 else "") + (" — ĐỘC QUYỀN" if excl else ""),
             f"    {code}(",
             f"            {js(name)}, {js(emo)}, TalentCategory.{cat},",
             f"            {js(summ)},",
             f"            {arr(p)},",
             f"            {arr(s)},",
             f"            {arr(t)},",
             f"            {'true' if excl else 'false'}, {1000900 + chip}, {dec}L, {price}L,",
             "            List.of(",
             ',\n'.join(f"                    {js(d)}" for d in descs),
             "            )",
             "    )" + (';' if i == len(SPEC) - 1 else ',')]
    out.append('\n'.join(lines))

body = '\n'.join(out)
java = f'''package com.academy.arena.domain.enums;

import java.util.Arrays;
import java.util.List;

/**
 * 48 thiên phú đồng bộ theo 49 chip "Kỹ năng lĩnh hội" của Học Viện Bá Vương
 * (Vật Liên 1000902 + Pháp Liên 1000903 gộp thành Liên Phát). Tên / chỉ số 4 cấp / độc quyền /
 * Mảnh Ấn Ký phân giải / giá Tiệm Kỹ Năng lấy từ TAB_Item, TAB_Goods của bản gốc.
 * Thứ tự enum = thứ tự chip gốc (DB lưu theo tên nên đổi thứ tự không ảnh hưởng dữ liệu).
 */
public enum TalentCode {{
{body}

    public static final int MAX_GRADE = 4;

    private final String displayName;
    private final String icon;
    private final TalentCategory category;
    private final String summary;
    private final double[] primaryValues;
    private final double[] secondaryValues;
    private final double[] tertiaryValues;
    private final boolean exclusive;
    private final int originalChipId;
    private final long decomposeShards;
    private final long shopShardPrice;
    private final List<String> gradeDescriptions;

    TalentCode(String displayName, String icon, TalentCategory category, String summary,
               double[] primaryValues, double[] secondaryValues, double[] tertiaryValues,
               boolean exclusive, int originalChipId, long decomposeShards, long shopShardPrice,
               List<String> gradeDescriptions) {{
        this.displayName = displayName;
        this.icon = icon;
        this.category = category;
        this.summary = summary;
        this.primaryValues = primaryValues;
        this.secondaryValues = secondaryValues;
        this.tertiaryValues = tertiaryValues;
        this.exclusive = exclusive;
        this.originalChipId = originalChipId;
        this.decomposeShards = decomposeShards;
        this.shopShardPrice = shopShardPrice;
        this.gradeDescriptions = gradeDescriptions;
    }}

    private static final TalentCode[] SIGIL_POOL = Arrays.stream(values())
            .filter(c -> !c.exclusive)
            .toArray(TalentCode[]::new);

    /** Kỹ năng có thể xuất hiện trên Ấn Ký (bản gốc: 4 kỹ năng Độc quyền chỉ lĩnh hội bằng chip). */
    public static TalentCode[] sigilPool() {{
        return SIGIL_POOL.clone();
    }}

    /** Kỹ năng kế tiếp trong pool Ấn Ký (dùng khi cần một mã khác mã đang có). */
    public static TalentCode nextInSigilPool(TalentCode code) {{
        for (int i = 0; i < SIGIL_POOL.length; i++) {{
            if (SIGIL_POOL[i] == code) {{
                return SIGIL_POOL[(i + 1) % SIGIL_POOL.length];
            }}
        }}
        return SIGIL_POOL[0];
    }}

    public String getDisplayName() {{
        return displayName;
    }}

    public String getIcon() {{
        return icon;
    }}

    public TalentCategory getCategory() {{
        return category;
    }}

    public String getSummary() {{
        return summary;
    }}

    public boolean isExclusive() {{
        return exclusive;
    }}

    public int getOriginalChipId() {{
        return originalChipId;
    }}

    /** Mảnh Ấn Ký khi phân giải 1 chip cấp I (bản gốc u_Decompose). */
    public long getDecomposeShards() {{
        return decomposeShards;
    }}

    /** Giá Mảnh Ấn Ký ở Tiệm Kỹ Năng; 0 = bản gốc không bán ở tiệm. */
    public long getShopShardPrice() {{
        return shopShardPrice;
    }}

    public boolean isSoldInShop() {{
        return shopShardPrice > 0;
    }}

    private static int idx(int grade) {{
        return Math.max(0, Math.min(MAX_GRADE - 1, grade - 1));
    }}

    public double getPrimaryValue(int grade) {{
        return primaryValues[idx(grade)];
    }}

    public double getSecondaryValue(int grade) {{
        return secondaryValues[idx(grade)];
    }}

    public double getTertiaryValue(int grade) {{
        return tertiaryValues[idx(grade)];
    }}

    public String getDescription(int grade) {{
        return gradeDescriptions.get(idx(grade));
    }}

    public List<String> getGradeDescriptions() {{
        return gradeDescriptions;
    }}

    public static String gradeLabel(int grade) {{
        return switch (grade) {{
            case 1 -> "Sơ cấp";
            case 2 -> "Trung cấp";
            case 3 -> "Cao cấp";
            case 4 -> "Siêu cấp";
            default -> "Sơ cấp";
        }};
    }}

    public static String gradeColor(int grade) {{
        return switch (grade) {{
            case 1 -> "#4ade80";
            case 2 -> "#38bdf8";
            case 3 -> "#c084fc";
            case 4 -> "#facc15";
            default -> "#94a3b8";
        }};
    }}
}}
'''
open(sys.argv[2], 'w', encoding='utf-8', newline='\n').write(java)
# bảng cho frontend / pack
json.dump([{ 'code': s[1], 'chip': 1000900 + s[0], 'name': s[2], 'dec': s[9], 'price': s[10]} for s in SPEC],
          open(sys.argv[3], 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('ok', len(SPEC))
