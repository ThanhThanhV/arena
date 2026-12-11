package com.academy.arena.domain.enums;

public enum Faction {
    SCIENCE("Khoa Học", "#00d2ff", "Khắc Ma Pháp (+25% ST, +10% Bạo)"),
    MAGIC("Ma Pháp", "#a855f7", "Khắc Chiến Đấu (+25% ST, +10% Bạo)"),
    COMBAT("Chiến Đấu", "#f97316", "Khắc Khoa Học (+25% ST, +10% Bạo)"),
    DEMON("Ác Ma", "#ef4444", "Khắc chéo Thần Minh (+25% ST, +10% Bạo)"),
    DIVINE("Thần Minh", "#facc15", "Khắc chéo Ác Ma (+25% ST, +10% Bạo)");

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
        };
    }
}
