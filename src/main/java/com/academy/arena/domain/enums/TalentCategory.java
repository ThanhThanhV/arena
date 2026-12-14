package com.academy.arena.domain.enums;

public enum TalentCategory {
    OFFENSE("Tấn Công", "⚔️", "#f97316"),
    DEFENSE("Phòng Thủ", "🛡️", "#38bdf8"),
    UTILITY("Bổ Trợ", "✨", "#a855f7");

    private final String displayName;
    private final String icon;
    private final String colorHex;

    TalentCategory(String displayName, String icon, String colorHex) {
        this.displayName = displayName;
        this.icon = icon;
        this.colorHex = colorHex;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getIcon() {
        return icon;
    }

    public String getColorHex() {
        return colorHex;
    }
}
