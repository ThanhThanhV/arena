package com.academy.arena.domain.enums;

public enum InventoryItemCode {
    GEAR_CHEST_BLUE("Rương Trang Bị Lam/Tím", "🎁", "Mở nhận ngẫu nhiên 1 trang bị phẩm chất Lam (75%) hoặc Tím (25%).", false, "NONE"),
    SHARD_SELECTOR_25("Rương Chọn 25 Mảnh Tướng", "📦", "Chọn 1 anh hùng đang sở hữu để nhận ngay +25 Mảnh.", true, "OWNED_HERO"),
    GOLD_POUCH("Túi Vàng Học Viện", "💰", "Mở nhận ngay +5.000 Vàng.", false, "NONE"),
    EXP_POUCH("Sách EXP Cao Cấp", "📚", "Mở nhận ngay +4.000 EXP Tướng.", false, "NONE"),
    RED_EQUIP_SET_BOX("Túi Bộ Trang Bị Đỏ Tự Chọn", "🎁", "Tự chọn 1 bộ Trang Bị phẩm Đỏ và nhận trọn bộ 4 món (Vũ Khí, Giáp, Giày, Phụ Kiện).", false, "EQUIP_SET"),
    RED_SIGIL_BOX("Túi Ấn Ký Đỏ Tự Chọn", "🔮", "Tự chọn 1 Ấn Ký phẩm Đỏ theo loại thuộc tính (kèm 2 kỹ năng ngẫu nhiên bậc II–III).", false, "SIGIL_TYPE"),
    RED_RELIC_SET_BOX("Túi Bộ Bảo Khí Đỏ Tự Chọn", "👑", "Tự chọn 1 bộ Bảo Khí phẩm Đỏ (Truyền Thuyết) và nhận trọn bộ 4 món (Vương Miện, Chén Thánh, Ma Điển, Bảo Liễn).", false, "RELIC_SET"),
    HERO_5STAR_SHARD_BOX("Túi Hero 5★ Tự Chọn", "⭐", "Tự chọn 1 tướng 5★ (SSR) bất kỳ để nhận ngay 50 Mảnh tướng đó.", false, "HERO_5STAR_TEMPLATE"),
    ORIGINAL_HERO_SELECTOR_BOX("Hòm Anh Hùng Tự Chọn", "🎁", "Tự chọn 1 trong 95 Anh Hùng gốc bất kỳ (gồm cả Thần Minh, Ác Ma, Hỗn Loạn) để nhận ngay vào Kho Anh Hùng.", false, "ORIGINAL_HERO");

    private final String displayName;
    private final String icon;
    private final String description;
    private final boolean requiresHeroSelection;
    private final String selectionKind;

    InventoryItemCode(String displayName, String icon, String description, boolean requiresHeroSelection, String selectionKind) {
        this.displayName = displayName;
        this.icon = icon;
        this.description = description;
        this.requiresHeroSelection = requiresHeroSelection;
        this.selectionKind = selectionKind;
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

    public String getSelectionKind() {
        return selectionKind;
    }
}
