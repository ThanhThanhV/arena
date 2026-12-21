package com.academy.arena.domain.enums;

public enum StatusEffectType {
    // 10 Buffs
    ATK_UP("Tăng Công", "⬆️", true, false, false),
    DEF_UP("Tăng Thủ", "🛡️", true, false, false),
    SPD_UP("Tăng Tốc", "💨", true, false, false),
    CRIT_UP("Tăng Bạo", "💥", true, false, false),
    SHIELD("Khiên", "🔰", true, false, false),
    TAUNT("Khiêu Khích", "🎯", true, false, false),
    IMMUNITY("Miễn Nhiễm", "✨", true, false, false),
    DAMAGE_SHARE("Kết Giới Linh Hồn", "🔗", true, false, false),
    DAMAGE_GUARD("Hiệp Trợ", "⚡", true, false, false),
    DAMAGE_REDUCTION("Miễn Sát Thương", "🛡️", true, false, false),

    // 12 Debuffs
    STUN("Choáng", "⚡", false, true, false),
    FREEZE("Đóng Băng", "❄️", false, true, false),
    SILENCE("Câm Lặng", "🔇", false, true, false),
    BURN("Thiêu Đốt", "🔥", false, false, true),
    BLEED("Chảy Máu", "🩸", false, false, true),
    POISON("Trúng Độc", "☠️", false, false, true),
    CURSE("Lời Nguyền", "🕯️", false, false, true),
    DEF_DOWN("Phá Giáp", "💔", false, false, false),
    ATK_DOWN("Giảm Công", "⬇️", false, false, false),
    SPD_DOWN("Giảm Tốc", "🐌", false, false, false),
    HEAL_BLOCK("Cấm Hồi", "🚫", false, false, false),
    // Thiên phú gốc: Khiêu Khích (buộc đánh vào người khiêu khích) / Giáng Trị (giảm % trị liệu nhận)
    PROVOKED("Bị Khiêu Khích", "📢", false, true, false),
    HEAL_REDUCE("Giảm Trị Liệu", "🥀", false, false, false);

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

    public boolean isDamageOverTime() {
        return damageOverTime;
    }
}
