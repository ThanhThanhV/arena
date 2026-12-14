package com.academy.arena.domain.enums;

public enum Faction {
    // Màu theo bản gốc Học Viện Bá Vương: Khoa Học xanh dương, Ma Pháp xanh lá, Chiến Đấu đỏ, Ác Ma tím, Thần Minh vàng.
    // Khắc chế: +25% sát thương, +20% chính xác (xem CombatEngineService.COUNTER_*).
    SCIENCE("Khoa Học", "#38bdf8", "Khắc Ma Pháp (+25% ST, +20% Chính xác)"),
    MAGIC("Ma Pháp", "#22c55e", "Khắc Chiến Đấu (+25% ST, +20% Chính xác)"),
    COMBAT("Chiến Đấu", "#ef4444", "Khắc Khoa Học (+25% ST, +20% Chính xác)"),
    DEMON("Ác Ma", "#a855f7", "Khắc chéo Thần Minh (+25% ST, +20% Chính xác)"),
    DIVINE("Thần Minh", "#facc15", "Khắc chéo Ác Ma (+25% ST, +20% Chính xác)"),
    // Hệ thứ 6 (bản gốc): ngoài vòng khắc chế, có buff riêng theo số tướng Hỗn Loạn. Bản demo: 1 tướng mẫu, chưa có ảnh.
    CHAOS("Hỗn Loạn", "#f97316", "Ngoài vòng khắc chế — không khắc và không bị khắc");

    private final String displayName;
    private final String colorHex;
    private final String counterDesc;

    Faction(String displayName, String colorHex, String counterDesc) {
        this.displayName = displayName;
        this.colorHex = colorHex;
        this.counterDesc = counterDesc;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getColorHex() {
        return colorHex;
    }

    public String getCounterDesc() {
        return counterDesc;
    }

    public boolean counters(Faction target) {
        if (target == null) {
            return false;
        }
        return switch (this) {
            case SCIENCE -> target == MAGIC;
            case MAGIC -> target == COMBAT;
            case COMBAT -> target == SCIENCE;
            case DEMON -> target == DIVINE;
            case DIVINE -> target == DEMON;
            case CHAOS -> false;
        };
    }

    /** 5 hệ chính (trong vòng khắc chế, có Tháp hệ, Triệu hồi hệ, Lịch Luyện). Hỗn Loạn nằm ngoài. */
    public boolean isCore() {
        return this != CHAOS;
    }
}
