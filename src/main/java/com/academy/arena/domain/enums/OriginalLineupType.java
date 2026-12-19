package com.academy.arena.domain.enums;

import java.util.Arrays;

/**
 * Loại đội hình chuẩn theo {@code lineup_pb.LINEUPTYPE} trong APK gốc
 * ({@code src/lineup_pb.lua:88-127}).
 *
 * <p>Loại {@link #LEVEL} (1) là đội Ra Trận chính (lưu ở {@code formation_slots});
 * các loại khác lưu riêng ở {@code original_mode_lineups} để không ghi đè đội Ra Trận (tích hợp I4).
 */
public enum OriginalLineupType {
    LEVEL(1, "Đội Ra Trận"),
    TOWER(2, "Tháp Vô Tận"),
    INSTANCE(3, "Phó Bản Ngày"),
    FACTIONLEVEL(4, "Phó Bản Guild"),
    INFINITE(5, "Khiêu Chiến Giới Hạn"),
    RANKDEF(6, "Phòng Thủ Đấu Trường"),
    CHAMPION(7, "Giải Đấu"),
    PLANEWAR(8, "Chiến Tranh Thứ Nguyên"),
    ZONEARENA(9, "Đấu Trường Khu Vực"),
    DIMAENSIONAL(10, "Tấn Công Thứ Nguyên"),
    ZONECHAMPION(11, "Vô Địch Khu Vực"),
    LIMITTEST(12, "Thí Luyện Giới Hạn"),
    CHAOS(13, "Thế Giới Hỗn Loạn"),
    TREASURE(14, "Trận Chiến Chén Thánh"),
    TEAM(15, "Tổ Đội"),
    ARTIFACTGRID(16, "Lưới Thần Khí"),
    COMPET(17, "Thi Đấu"),
    COMPETITION(18, "Toàn Anh Hùng"),
    TOPCOMPETITION(19, "Đỉnh Cao"),
    TOPCOMPETITIONDEF(20, "Phòng Thủ Đỉnh Cao"),
    TOPCOMPETITIONFINAL(21, "Chung Kết Đỉnh Cao"),
    EXPEDITION(22, "Viễn Chinh"),
    JIUZHOU(23, "Cửu Châu"),
    RACETOWER_SCIENCE(24, "Tháp Khoa Học"),
    RACETOWER_MAGIC(25, "Tháp Ma Pháp"),
    RACETOWER_COMBAT(26, "Tháp Chiến Đấu"),
    RACETOWER_GODS(27, "Tháp Thần Minh"),
    RACETOWER_DEVIL(28, "Tháp Ác Ma"),
    CONQUER(29, "Xâm Lược Xeno"),
    REBORNBOSS(30, "Thánh Điện Dũng Sĩ"),
    CROSS_PVP_DEF(31, "Phòng Thủ Liên Server"),
    CROSS_PVP_ACK(32, "Tấn Công Liên Server"),
    MULTIPLE(33, "Ant-Man"),
    CROSS_PVP_FINAL(34, "Chung Kết Liên Server"),
    ARRANGE(35, "Đội Hình Sắp Xếp"),
    STONE_OCEAN(36, "Stone Ocean"),
    STONE_OCEAN_BOSS(37, "Boss Stone Ocean"),
    WINS(38, "Đấu Liên Thắng"),
    AINGRANDE(39, "Aingrade");

    private final int code;
    private final String displayName;

    OriginalLineupType(int code, String displayName) {
        this.code = code;
        this.displayName = displayName;
    }

    public int getCode() {
        return code;
    }

    public String getDisplayName() {
        return displayName;
    }

    public boolean isMainCampaign() {
        return this == LEVEL;
    }

    public static OriginalLineupType fromCode(int code) {
        return Arrays.stream(values())
                .filter(type -> type.code == code)
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Loại đội hình không hợp lệ: " + code));
    }
}
