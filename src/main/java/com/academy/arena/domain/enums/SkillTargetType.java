package com.academy.arena.domain.enums;

public enum SkillTargetType {
    SELF("Bản Thân"),
    FRONT_SINGLE("Đơn Mục Tiêu Hàng Trước"),
    FRONT_MID_SINGLE("1 Địch Hàng Trước/Giữa"),
    BACK_SINGLE("Đơn Mục Tiêu Hàng Sau"),
    FRONT_ROW("Toàn Bộ Hàng Trước"),
    BACK_ROW("Toàn Bộ Hàng Sau"),
    FRONT_AND_MID("Hàng Trước & Giữa"),
    MID_AND_BACK("Hàng Giữa & Sau"),
    MOST_CROWDED_ROW("Hàng Nhiều Địch Nhất"),
    LANE_PIERCE("Xuyên 1 Hàng Dọc"),
    HIGHEST_ATK_ENEMY("Chủ Lực Công Cao Nhất"),
    HIGHEST_ATK_ENEMIES_2("2 Địch Công Cao Nhất"),
    HIGHEST_ATK_ENEMIES_3("3 Địch Công Cao Nhất"),
    LOWEST_HP_ENEMIES_3("3 Địch Ít Máu Nhất"),
    HIGHEST_SPD_ENEMIES_3("3 Địch Tốc Độ Cao Nhất"),
    MID_BACK_RANDOM_2("2 Địch Hàng Giữa/Sau"),
    RANDOM_2("2 Mục Tiêu Ngẫu Nhiên"),
    RANDOM_3("3 Mục Tiêu Ngẫu Nhiên"),
    RANDOM_4("4 Mục Tiêu Ngẫu Nhiên"),
    ALL_ENEMIES("Toàn Bộ Đội Địch"),
    LOWEST_HP_ENEMY("Địch Ít Máu Nhất"),
    LOWEST_HP_ALLY("Đồng Minh Ít Máu Nhất"),
    LOWEST_HP_ALLIES_2("2 Đồng Minh Ít Máu"),
    LOWEST_HP_ALLIES_3("3 Đồng Minh Ít Máu"),
    HIGHEST_ATK_ALLY("Đồng Minh Công Cao Nhất"),
    HIGHEST_ATK_ALLIES_2("2 Đồng Minh Công Cao Nhất"),
    RANDOM_ALLIES_3("3 Đồng Minh Ngẫu Nhiên"),
    BACK_ROW_ALLIES("Hàng Sau Phe Ta"),
    ALL_ALLIES("Toàn Bộ Đồng Minh");

    private final String displayName;

    SkillTargetType(String displayName) {
        this.displayName = displayName;
    }

    public String getDisplayName() {
        return displayName;
    }
}
