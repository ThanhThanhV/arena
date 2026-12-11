package com.academy.arena.domain.enums;

public enum StatusEffectType {
    STUN("Choáng", "⚡"),
    BURN("Thiêu Đốt", "🔥"),
    ATK_UP("Tăng Công", "⬆️"),
    DEF_DOWN("Phá Giáp", "🛡️"),
    SHIELD("Khiên", "🔰");

    private final String displayName;
    private final String icon;

    StatusEffectType(String displayName, String icon) {
        this.displayName = displayName;
        this.icon = icon;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getIcon() {
        return icon;
    }
}
