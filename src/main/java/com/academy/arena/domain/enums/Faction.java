package com.academy.arena.domain.enums;

public enum Faction {
    // Màu & khắc chế chuẩn TAB_RaceRestraint.lua gốc Học Viện Bá Vương:
    //  - Vòng 3 hệ: Khoa Học(1) -> Ma Pháp(2) -> Chiến Đấu(3) -> Khoa Học(1) (+25% ST, +20% Chính xác)
    //  - Thần Minh(4) <-> Ác Ma(5): khắc chéo (+25% ST, +20% Chính xác) và khắc 3 hệ thường (+15% ST, +12% Chính xác)
    //  - Hỗn Loạn(7): khắc 3 hệ thường (+25% ST, +20% Chính xác), khắc Thần/Ma (+15% ST, +12% Chính xác), không bị hệ nào khắc
    SCIENCE("Khoa Học", "#38bdf8", "Khắc Ma Pháp (+25% ST, +20% Chính xác)"),
    MAGIC("Ma Pháp", "#22c55e", "Khắc Chiến Đấu (+25% ST, +20% Chính xác)"),
    COMBAT("Chiến Đấu", "#ef4444", "Khắc Khoa Học (+25% ST, +20% Chính xác)"),
    DEMON("Ác Ma", "#a855f7", "Khắc Thần Minh (+25% ST, +20% Chính xác) & 3 hệ thường (+15% ST, +12% Chính xác)"),
    DIVINE("Thần Minh", "#facc15", "Khắc Ác Ma (+25% ST, +20% Chính xác) & 3 hệ thường (+15% ST, +12% Chính xác)"),
    CHAOS("Hỗn Loạn", "#f97316", "Khắc 3 hệ thường (+25% ST, +20% CX), Thần/Ma (+15% ST, +12% CX); không bị khắc");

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

    /** Hệ số cộng thêm sát thương khắc chế chuẩn TAB_RaceRestraint.lua (0.25 / 0.15 / 0.0). */
    public double counterDamageBonus(Faction target) {
        if (target == null || target == CHAOS) {
            return 0.0;
        }
        return switch (this) {
            case SCIENCE -> target == MAGIC ? 0.25 : 0.0;
            case MAGIC -> target == COMBAT ? 0.25 : 0.0;
            case COMBAT -> target == SCIENCE ? 0.25 : 0.0;
            case DIVINE -> target == DEMON ? 0.25 : (target.isTriad() ? 0.15 : 0.0);
            case DEMON -> target == DIVINE ? 0.25 : (target.isTriad() ? 0.15 : 0.0);
            case CHAOS -> target.isTriad() ? 0.25 : 0.15;
        };
    }

    /** Hệ số cộng thêm chính xác khắc chế chuẩn TAB_RaceRestraint.lua (0.20 / 0.12 / 0.0). */
    public double counterAccuracyBonus(Faction target) {
        if (target == null || target == CHAOS) {
            return 0.0;
        }
        return switch (this) {
            case SCIENCE -> target == MAGIC ? 0.20 : 0.0;
            case MAGIC -> target == COMBAT ? 0.20 : 0.0;
            case COMBAT -> target == SCIENCE ? 0.20 : 0.0;
            case DIVINE -> target == DEMON ? 0.20 : (target.isTriad() ? 0.12 : 0.0);
            case DEMON -> target == DIVINE ? 0.20 : (target.isTriad() ? 0.12 : 0.0);
            case CHAOS -> target.isTriad() ? 0.20 : 0.12;
        };
    }

    public boolean counters(Faction target) {
        return counterDamageBonus(target) > 0.0;
    }

    public boolean isTriad() {
        return this == SCIENCE || this == MAGIC || this == COMBAT;
    }

    /** 5 hệ chính (tính vào Hòa Hợp, có Tháp hệ, Triệu hồi hệ). Hỗn Loạn nằm ngoài Hòa Hợp. */
    public boolean isCore() {
        return this != CHAOS;
    }
}
