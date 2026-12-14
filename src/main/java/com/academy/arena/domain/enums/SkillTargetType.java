package com.academy.arena.domain.enums;

public enum SkillTargetType {
    FRONT_SINGLE("Đơn Mục Tiêu Hàng Trước"),
    BACK_SINGLE("Đơn Mục Tiêu Hàng Sau"),
    FRONT_ROW("Toàn Bộ Hàng Trước"),
    BACK_ROW("Toàn Bộ Hàng Sau"),
    FRONT_AND_MID("Hàng Trước & Giữa"),
    MID_AND_BACK("Hàng Giữa & Sau"),
    LANE_PIERCE("Xuyên 1 Hàng Dọc"),
    HIGHEST_ATK_ENEMY("Chủ Lực Công Cao Nhất"),
    HIGHEST_ATK_ENEMIES_2("2 Địch Công Cao Nhất"),
    RANDOM_2("2 Mục Tiêu Ngẫu Nhiên"),
    RANDOM_3("3 Mục Tiêu Ngẫu Nhiên"),
    ALL_ENEMIES("Toàn Bộ Đội Địch"),
    LOWEST_HP_ENEMY("Địch Ít Máu Nhất"),
    LOWEST_HP_ALLY("Đồng Minh Ít Máu Nhất"),
    LOWEST_HP_ALLIES_2("2 Đồng Minh Ít Máu"),
    HIGHEST_ATK_ALLY("Đồng Minh Công Cao Nhất"),
    ALL_ALLIES("Toàn Bộ Đồng Minh");

    private final String displayName;

    SkillTargetType(String displayName) {
        this.displayName = displayName;
    }

    public String getDisplayName() {
        return displayName;
    }
}
