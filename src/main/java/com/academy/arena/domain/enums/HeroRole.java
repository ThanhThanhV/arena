package com.academy.arena.domain.enums;

public enum HeroRole {
    TANK("Đỡ Đòn", "🛡️"),
    DPS("Sát Thương", "⚔️"),
    CONTROL("Khống Chế", "🌀"),
    SUPPORT("Hỗ Trợ", "✨");

    private final String displayName;
    private final String icon;

    HeroRole(String displayName, String icon) {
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
