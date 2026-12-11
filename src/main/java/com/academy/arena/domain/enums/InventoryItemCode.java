package com.academy.arena.domain.enums;

public enum InventoryItemCode {
    GEAR_CHEST_BLUE("Rương Trang Bị Lam/Tím", "🎁", "Mở nhận ngẫu nhiên 1 trang bị phẩm chất Lam (75%) hoặc Tím (25%).", false),
    SHARD_SELECTOR_25("Rương Chọn 25 Mảnh Tướng", "📦", "Chọn 1 anh hùng đang sở hữu để nhận ngay +25 Mảnh.", true),
    GOLD_POUCH("Túi Vàng Học Viện", "💰", "Mở nhận ngay +5.000 Vàng.", false),
    EXP_POUCH("Sách EXP Cao Cấp", "📚", "Mở nhận ngay +4.000 EXP Tướng.", false);

    private final String displayName;
    private final String icon;
    private final String description;
    private final boolean requiresHeroSelection;

    InventoryItemCode(String displayName, String icon, String description, boolean requiresHeroSelection) {
        this.displayName = displayName;
        this.icon = icon;
        this.description = description;
        this.requiresHeroSelection = requiresHeroSelection;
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

    public boolean isRequiresHeroSelection() {
        return requiresHeroSelection;
    }
}
