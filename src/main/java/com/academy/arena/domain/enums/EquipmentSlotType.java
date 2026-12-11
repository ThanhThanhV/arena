package com.academy.arena.domain.enums;

public enum EquipmentSlotType {
    WEAPON("Vũ Khí", "⚔️"),
    ARMOR("Giáp", "🛡️"),
    BOOTS("Giày", "👢"),
    ACCESSORY("Phụ Kiện", "💍");

    private final String displayName;
    private final String icon;

    EquipmentSlotType(String displayName, String icon) {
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
