package com.academy.arena.domain.enums;

public enum RelicSlotType {
    CROWN("Vương Miện", "HP"),
    CHALICE("Chén Thánh", "Công"),
    TOME("Ma Điển", "Thủ & Bạo"),
    PENDANT("Bảo Liễn", "Tốc & Kháng");

    private final String displayName;
    private final String primaryHint;

    RelicSlotType(String displayName, String primaryHint) {
        this.displayName = displayName;
        this.primaryHint = primaryHint;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getPrimaryHint() {
        return primaryHint;
    }
}
