package com.academy.arena.domain.enums;

public enum SkillTargetType {
    SELF("Bản Thân"),
    FRONT_SINGLE("Đơn Mục Tiêu Hàng Trước"),
    /** $1: địch cùng hàng dọc trước, hết mới sang hàng bên (TAB_TargetQueue[1]). */
    LANE_SINGLE("Đơn Mục Tiêu Phía Trước"),
    FRONT_MID_SINGLE("1 Địch Hàng Trước/Giữa"),
    BACK_SINGLE("Đơn Mục Tiêu Hàng Sau"),
    FRONT_ROW("Toàn Bộ Hàng Trước"),
    BACK_ROW("Toàn Bộ Hàng Sau"),
    FRONT_AND_MID("Hàng Trước & Giữa"),
    MID_AND_BACK("Hàng Giữa & Sau"),
    MOST_CROWDED_ROW("Hàng Nhiều Địch Nhất"),
    LANE_PIERCE("Xuyên 1 Hàng Dọc"),
    HIGHEST_ATK_ENEMY("Chủ Lực Công Cao Nhất"),
    /** $67 / $60: ưu tiên nghề Hỗ Trợ / Chiến Binh. */
    HIGHEST_ATK_SUPPORT_FIRST("Hỗ Trợ, Công Cao Nhất"),
    ANY_FIGHTER_FIRST("1 Địch, Ưu Tiên Chiến Binh"),
    /** $73 / $74: chiêu tiêu diệt của boss Hades, Saitama. */
    ANY_FIGHTER_MAGE_FIRST("1 Địch, Ưu Tiên Chiến Binh Và Pháp Sư"),
    RANDOM_2_FIGHTER_MAGE_FIRST("2 Địch, Ưu Tiên Chiến Binh Và Pháp Sư"),
    HIGHEST_ATK_ENEMIES_2("2 Địch Công Cao Nhất"),
    HIGHEST_ATK_ENEMIES_3("3 Địch Công Cao Nhất"),
    LOWEST_HP_ENEMIES_3("3 Địch Ít Máu Nhất"),
    HIGHEST_SPD_ENEMIES_3("3 Địch Tốc Độ Cao Nhất"),
    MID_BACK_RANDOM_2("2 Địch Hàng Giữa/Sau"),
    RANDOM_2("2 Mục Tiêu Ngẫu Nhiên"),
    RANDOM_2_FIGHTER_FIRST("2 Mục Tiêu, Ưu Tiên Chiến Binh"),
    RANDOM_3_LOSING_HP_FIRST("3 Mục Tiêu, Ưu Tiên Mất HP"),
    RANDOM_3("3 Mục Tiêu Ngẫu Nhiên"),
    RANDOM_4("4 Mục Tiêu Ngẫu Nhiên"),
    ALL_ENEMIES("Toàn Bộ Đội Địch"),
    LOWEST_HP_ENEMY("Địch Ít Máu Nhất"),
    LOWEST_HP_ALLY("Đồng Minh Ít Máu Nhất"),
    LOWEST_HP_ALLIES_2("2 Đồng Minh Ít Máu"),
    LOWEST_HP_ALLIES_3("3 Đồng Minh Ít Máu"),
    HIGHEST_ATK_ALLY("Đồng Minh Công Cao Nhất"),
    HIGHEST_ATK_ALLIES_2("2 Đồng Minh Công Cao Nhất"),
    HIGHEST_ATK_ALLIES_3("3 Đồng Minh Công Cao Nhất"),
    HIGHEST_ATK_ALLIES_4("4 Đồng Minh Công Cao Nhất"),
    HIGHEST_CRIT_ALLY("Đồng Minh Bạo Kích Cao Nhất"),
    SELF_AND_FASTEST_ALLY("Bản Thân Và Đồng Minh Nhanh Nhất"),
    RANDOM_ALLIES_3("3 Đồng Minh Ngẫu Nhiên"),
    BACK_ROW_ALLIES("Hàng Sau Phe Ta"),
    ALL_ALLIES("Toàn Bộ Đồng Minh");

    private final String displayName;

    SkillTargetType(String displayName) {
        this.displayName = displayName;
    }

    /** Nhắm phe ta. */
    public boolean isAlly() {
        return switch (this) {
            case SELF, LOWEST_HP_ALLY, LOWEST_HP_ALLIES_2, LOWEST_HP_ALLIES_3, HIGHEST_ATK_ALLY, HIGHEST_ATK_ALLIES_2,
                 HIGHEST_ATK_ALLIES_3, HIGHEST_ATK_ALLIES_4, HIGHEST_CRIT_ALLY, SELF_AND_FASTEST_ALLY,
                 RANDOM_ALLIES_3, BACK_ROW_ALLIES, ALL_ALLIES -> true;
            default -> false;
        };
    }

    public String getDisplayName() {
        return displayName;
    }
}
