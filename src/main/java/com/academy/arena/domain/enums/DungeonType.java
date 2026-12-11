package com.academy.arena.domain.enums;

public enum DungeonType {
    GOLD("Phó Bản Vàng", "🪙", "Thu thập lượng lớn Vàng nâng cấp & cường hóa"),
    EXP("Phó Bản EXP", "📘", "Thu thập EXP Tướng để thăng cấp nhanh"),
    STONES("Phó Bản Đá Đột Phá", "🔮", "Thu thập Đá Tiến Bậc mở khóa Nội Tại"),
    SHARDS("Phó Bản Mảnh Tướng", "🧩", "Thu thập Mảnh Tướng ngẫu nhiên để Tăng Sao");

    private final String displayName;
    private final String icon;
    private final String description;

    DungeonType(String displayName, String icon, String description) {
        this.displayName = displayName;
        this.icon = icon;
        this.description = description;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getIcon() {
        return icon;
    }

    public String getDescription() {
        return description;
    }
}
