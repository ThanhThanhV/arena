package com.academy.arena.domain.enums;

public enum SigilType {
    LIFE("Ấn Sinh Mệnh", "❤️", "#22c55e", "Tăng mạnh HP% và HP cố định"),
    ATTACK("Ấn Công Kích", "⚔️", "#ef4444", "Tăng mạnh Công% và Công cố định"),
    SPEED("Ấn Tốc Độ", "⚡", "#38bdf8", "Tăng Tốc Độ và HP%"),
    CRIT("Ấn Bạo Kích", "💥", "#f59e0b", "Tăng Tỷ lệ Bạo kích và ST Bạo kích"),
    GUARD("Ấn Thủ Hộ", "🛡️", "#60a5fa", "Tăng Thủ% và Miễn Thương"),
    CONTROL("Ấn Khống Chế", "🔮", "#a855f7", "Tăng Chính xác Hiệu ứng và Kháng Hiệu ứng");

    private final String displayName;
    private final String icon;
    private final String colorHex;
    private final String description;

    SigilType(String displayName, String icon, String colorHex, String description) {
        this.displayName = displayName;
        this.icon = icon;
        this.colorHex = colorHex;
        this.description = description;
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

    public String getDescription() {
        return description;
    }
}
