package com.academy.arena.domain.enums;

public enum StatusEffectType {
    // 10 Buffs
    ATK_UP("Tăng tấn công", "⬆️", true, false, false),
    DEF_UP("Tăng Thủ", "🛡️", true, false, false),
    SPD_UP("Tăng Tốc", "💨", true, false, false),
    CRIT_UP("Tăng Bạo Kích", "💥", true, false, false),
    SHIELD("Khiên", "🔰", true, false, false),
    TAUNT("Khiêu Khích", "🎯", true, false, false),
    IMMUNITY("Miễn Nhiễm", "✨", true, false, false),
    DAMAGE_SHARE("Kết Giới Linh Hồn", "🔗", true, false, false),
    DAMAGE_GUARD("Bảo vệ", "⚡", true, false, false),
    DAMAGE_REDUCTION("Tăng miễn S.Thương", "🛡️", true, false, false),

    // 13 Debuffs
    STUN("Choáng", "⚡", false, true, false),
    FREEZE("Giam Cầm", "⛓️", false, true, false),
    SILENCE("Câm Lặng", "🔇", false, true, false),
    BURN("Thiêu Đốt", "🔥", false, false, true),
    BLEED("Chảy Máu", "🩸", false, false, true),
    POISON("Trúng Độc", "☠️", false, false, true),
    CURSE("Lời Nguyền", "🕯️", false, false, true),
    DEF_DOWN("Phá Giáp", "💔", false, false, false),
    ATK_DOWN("Giảm tấn công", "⬇️", false, false, false),
    SPD_DOWN("Giảm Tốc", "🐌", false, false, false),
    HEAL_BLOCK("Cấm Trị Liệu", "🚫", false, false, false),
    // Thiên phú gốc: Khiêu Khích (buộc đánh vào người khiêu khích) / Giáng Trị (giảm % trị liệu nhận)
    PROVOKED("Khiêu khích", "📢", false, true, false),
    HEAL_REDUCE("Giảm được trị liệu", "🥀", false, false, false),
    // TAB_Buffer Type 41 / 69 / 63
    CRIT_DOWN("Giảm Bạo Kích", "📉", false, false, false),
    MAGIC_GUARD_DOWN("Tăng ST ma pháp", "🔮", false, false, false),
    BLIND("Mù", "🌫️", false, false, false),
    // Trạng thái do Vũ Khí Độc Quyền thêm vào — TAB_Buffer Type 112 / 113 / 128 / 47 / 81 / 21
    ACC_UP("Tăng Chính Xác", "🎯", true, false, false),
    PHYS_GUARD_UP("Tăng Miễn Vật Lý", "🛡️", true, false, false),
    PHYS_DMG_UP("ST vật lý tăng", "⚔️", true, false, false),
    GUARD_DOWN("Giảm Miễn S.Thương", "💢", false, false, false),
    PHYS_GUARD_DOWN("Chịu S.Thương Vật Lý tăng", "💢", false, false, false),
    INNER_BLEED("Nội Thương", "🩸", false, false, true),
    // TAB_Buffer Type 77 / 70 / 1024 / 82 / 122 / 140
    SHOCK("Cảm Điện", "⚡", false, false, false),
    SEAL("Phong Ấn", "🔒", false, false, false),
    ICE_FIELD("Kết Giới Hàn Băng", "❄️", false, false, false),
    CRIT_RES_DRAIN("Hấp Thụ Kháng Bạo", "🎯", false, false, false),
    /** Ấn Ký Sứ Đồ của Asuka (Type 132): số tầng nằm ở CombatUnit.apostleMarkStacks, không qua bảng trạng thái. */
    APOSTLE_MARK("Ấn Ký Sứ Đồ", "✝️", false, false, false),
    REISHI_MARK("Ấn Ký Reishi", "✴️", false, false, false),
    TIME_STOP("Dừng Thời Gian", "⏱️", false, true, false),
    // Nội tại riêng của tướng (HeroPassiveKit) — TAB_Buffer Type 86 / 25 / 141 / 135 / 83 / 143 / 144 / 124 / 125 / 126 / 127 / 62
    GUARD_ARMOR("Giáp Uy Trang", "🛡️", true, false, false),
    LIFE_STEAL_UP("Tăng Hút HP", "🩸", true, false, false),
    HIGH("HIGH", "🧛", true, false, false),
    ABN_GUARD_UP("Phòng ST khác thường tăng", "🛡️", true, false, false),
    CROWN("Vương Miện Lấp Lánh", "👑", true, false, false),
    DIVINE_RELEASE("Giải Phóng Thần Lực", "✨", true, false, false),
    HAKI("Haki Vũ Trang", "🖤", true, false, false),
    PIRATE_KING("Vua Hải Tặc", "🏴‍☠️", true, false, false),
    // TAB_Buffer Type 144 / 515184 (Naruto)
    TAILED_CLOAK("Áo Vĩ Thú", "🦊", true, false, false),
    SAGE_MODE("Trạng thái Tiên Nhân", "🐸", true, false, false),
    HOLY_SEAL("Khắc Ấn Chữ Thánh", "✴️", true, false, false),
    SOUL_TAKEN("Thu Hồi Linh Hồn", "👻", true, false, false),
    HOLY_SLAY("Thánh Biệt", "☀️", true, false, false),
    MAGIC_DMG_UP("ST ma pháp tăng", "🔮", true, false, false),
    DODGE_UP("Tăng né", "💨", true, false, false),
    // TAB_Buffer Type 133 / 116 / 65
    DEATH_DELAY("Tử Vong Duyên Trì", "⏳", true, false, false),
    GEASS("Geass", "👁️", false, false, false),
    YOKAI_MARK("Ấn Ký Yêu Lực", "🌙", false, false, false),
    // TAB_Buffer Type 75 / 74
    MIKASA_MARK("Ấn Ký Mikasa", "🧣", true, false, false),
    GOD_SLAYER_MARK("Ấn Ký Diệt Thần", "🔱", false, false, false),
    // TAB_Buffer 11512110..11512180 (Mikasa — Bình Tĩnh Chống Địch): tăng bạo kích + miễn S.Thương, miễn dịch khống chế
    CALM("Bình Tĩnh", "🧘", true, false, false),
    // Kịch bản gốc (CombatScript) — TAB_Buffer Type 64 / 58 / 43 / 36 / 34 / 45 / 47 / 53 / 54 / 52 / 76 / 82 / 84 / 115 / 118 / 130 / 137 / 142
    CHARM("Mê Hoặc", "💞", false, true, false),
    ACC_DOWN("Giảm Chính Xác", "🌫️", false, false, false),
    DMG_UP("Tăng Sát Thương", "⚔️", true, false, false),
    CRIT_DMG_UP("Tăng Bạo Thương", "💥", true, false, false),
    CTRL_RES_UP("Tăng Kháng Khống Chế", "🛡️", true, false, false),
    FLAME_SHIELD("Khiên Lửa", "🔥", true, false, false),
    /** Gilgamesh 425021 (TAB_Buffer 42502110): cùng Type 45 với Khiên Lửa nhưng tên và hình riêng (sbuff_34). */
    KING_GUARD("Dáng Dấp Vương Giả", "🛡️", true, false, false),
    DMG_TAKEN_UP("Chịu Sát Thương", "💢", false, false, false),
    HEAL_RECV_UP("Tăng Được Trị Liệu", "💚", true, false, false),
    HEAL_OUT_UP("Tăng Trị Liệu", "💚", true, false, false),
    HEAL_OUT_DOWN("Giảm trị liệu", "🥀", false, false, false),
    REVIVE_BAN("Cấm Hồi Sinh", "💀", false, false, false),
    SOUL_MARK("Ấn Ký Linh Hồn", "💠", true, false, false),
    THRONE_BLESS("Chúc Phúc Ngai Vàng", "👑", true, false, false),
    SLOW_HEAL("Phục Hồi Chậm", "💗", true, false, false),
    NULLIFY("Triệt Tiêu Debuff", "🌀", true, false, false),
    BUFF_BLOCK("Triệt Tiêu Buff", "🚫", false, false, false),
    TACTIC_ORDER("Mệnh Lệnh Chiến Thuật", "🎯", false, false, false),
    WITCH_BLESS("Witch Blessings", "🌹", true, false, false),
    CRIT_GUARD_UP("Tăng Miễn Giảm Bạo Thương", "🛡️", true, false, false),
    RUBBER("Đồng Hóa Cao Su", "🎈", false, false, false),
    CRIT_RES_UP("Tăng Kháng Bạo", "🛡️", true, false, false),
    CRIT_RES_DOWN("Giảm Kháng Bạo", "📉", false, false, false),
    HEAL_CRIT_UP("Bạo Kích Trị Liệu", "💚", true, false, false),
    PROTECT("Bảo Hộ", "🕊️", true, false, false),
    // DIO TAB_Buffer 62504432 (nằm trên địch); Songoku 515023; Orochi 525134; Gojo Vũ Khí Độc Quyền Bậc 2
    ATK_STOLEN("Trộm Tấn Công", "🫳", false, false, false),
    SUPER_ARMOR("Super Armor", "🛡️", true, false, false),
    FORM_BEFORE("Trước khi biến hình", "🐍", true, false, false),
    FORM_AFTER("Sau khi biến hình", "🐉", true, false, false),
    CTRL_ABSORB("Hấp thu khống chế", "🌀", false, false, false),
    HEAL_ABSORB("Hấp thu được trị liệu", "🌀", false, false, false);

    private final String displayName;
    private final String icon;
    private final boolean buff;
    private final boolean crowdControl;
    private final boolean damageOverTime;

    StatusEffectType(String displayName, String icon, boolean buff, boolean crowdControl, boolean damageOverTime) {
        this.displayName = displayName;
        this.icon = icon;
        this.buff = buff;
        this.crowdControl = crowdControl;
        this.damageOverTime = damageOverTime;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getIcon() {
        return icon;
    }

    public boolean isBuff() {
        return buff;
    }

    public boolean isCrowdControl() {
        return crowdControl;
    }

    /**
     * "Không thể thanh tẩy" (TAB_Buffer.BuffType = 3). Riêng Lời Nguyền là QUY ƯỚC Q85 của chủ dự án
     * (bảng gốc ghi Flag 2): chỉ mất khi bộc phát, bị kích nổ hoặc người mang tử vong.
     */
    public boolean isUncleansable() {
        return this == CURSE || this == ICE_FIELD || this == CRIT_RES_DRAIN || this == REISHI_MARK || this == TIME_STOP;
    }

    public boolean isDamageOverTime() {
        return damageOverTime;
    }
}
