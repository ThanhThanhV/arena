package com.academy.arena.domain.enums;

import java.util.Arrays;
import java.util.List;

/**
 * 6 Trận Pháp hình học chuẩn 5 tướng trên lưới chiến thuật 3×3 (9 ô: 0..8).
 * Quy ước ô lưới:
 * - Cột (col = gridCell / 3): 0 = Hàng Trước (Ô 0,1,2), 1 = Hàng Giữa (Ô 3,4,5), 2 = Hàng Sau (Ô 6,7,8).
 * - Làn (lane = gridCell % 3): 0 = Trên, 1 = Giữa, 2 = Dưới.
 */
public enum FormationPattern {
    BALANCED(
            "Kiên Cố",
            "2-1-2",
            "Trước +10% Thủ • Giữa +8% HP • Sau +8% Công",
            new int[]{0, 2, 4, 6, 8},
            0.0, 0.10, 0.0, 0.0,
            0.08, 0.0, 0.0,
            0.08, 0.0
    ),
    ARROW(
            "Mũi Tên",
            "1-2-2",
            "Trước +18% Thủ • Giữa +8% Công • Sau +10% Công",
            new int[]{1, 3, 5, 6, 8},
            0.0, 0.18, 0.0, 0.0,
            0.0, 0.08, 0.0,
            0.10, 0.0
    ),
    VANGUARD(
            "Tiên Phong",
            "2-2-1",
            "Trước +15% HP, +12% Thủ • Sau +15% Công, +8% Tốc",
            new int[]{0, 2, 3, 5, 7},
            0.15, 0.12, 0.0, 0.0,
            0.0, 0.0, 0.0,
            0.15, 0.08
    ),
    ASSAULT(
            "Xung Kích",
            "3-0-2",
            "Toàn đội +10% Công, +8% Tốc",
            new int[]{0, 1, 2, 6, 8},
            0.0, 0.0, 0.10, 0.08,
            0.0, 0.10, 0.08,
            0.10, 0.08
    ),
    PROTECT(
            "Bảo Kê",
            "1-1-3",
            "Trước +20% HP, +15% Thủ • Sau +12% Công",
            new int[]{1, 4, 6, 7, 8},
            0.20, 0.15, 0.0, 0.0,
            0.0, 0.0, 0.0,
            0.12, 0.0
    ),
    APK_RING_WIND(
            "Nhẫn Phong", "1-2-2", "Trận pháp gốc APK #1 • mở từ cấp 1",
            new int[]{1, 3, 5, 6, 8}, 0, 0, 0, 0, 0, 0, 0, 0, 0
    ),
    APK_LINH_DU(
            "Linh Du", "2-2-1", "Trận pháp gốc APK #2 • mở từ cấp 20",
            new int[]{0, 2, 3, 5, 7}, 0, 0, 0, 0, 0, 0, 0, 0, 0
    ),
    APK_LUU_TINH(
            "Lưu Tinh", "3-1-1", "Trận pháp gốc APK #3 • mở từ cấp 30",
            new int[]{0, 1, 2, 4, 7}, 0, 0, 0, 0, 0, 0, 0, 0, 0
    ),
    APK_GAI(
            "Gai", "1-1-3", "Trận pháp gốc APK #4 • mở từ cấp 40",
            new int[]{1, 4, 6, 7, 8}, 0, 0, 0, 0, 0, 0, 0, 0, 0
    ),
    APK_THAN_DAO(
            "Thần Đạo", "2-1-2", "Trận pháp gốc APK #5 • mở từ cấp 50",
            new int[]{0, 2, 4, 6, 8}, 0, 0, 0, 0, 0, 0, 0, 0, 0
    ),
    APK_THIEN_KHAI(
            "Thiên Khải", "1-3-1", "Trận pháp gốc APK #6 • mở từ cấp 60",
            new int[]{1, 3, 4, 5, 7}, 0, 0, 0, 0, 0, 0, 0, 0, 0
    ),
    FLEX(
            "Linh Hoạt",
            "1-3-1",
            "Toàn đội +10% Tốc, +6% HP, +6% Công",
            new int[]{1, 3, 4, 5, 7},
            0.06, 0.0, 0.06, 0.10,
            0.06, 0.06, 0.10,
            0.06, 0.10
    );

    public boolean isOriginalApkArrangement() {
        return this == APK_RING_WIND || this == APK_LINH_DU || this == APK_LUU_TINH
                || this == APK_GAI || this == APK_THAN_DAO || this == APK_THIEN_KHAI;
    }

    public int getOriginalArrangementId() {
        return switch (this) {
            case APK_RING_WIND -> 1;
            case APK_LINH_DU -> 2;
            case APK_LUU_TINH -> 3;
            case APK_GAI -> 4;
            case APK_THAN_DAO -> 5;
            case APK_THIEN_KHAI -> 6;
            default -> 0;
        };
    }

    public int getRequiredPlayerLevel() {
        return switch (getOriginalArrangementId()) {
            case 1 -> 0;
            case 2 -> 20;
            case 3 -> 30;
            case 4 -> 40;
            case 5 -> 50;
            case 6 -> 60;
            default -> Integer.MAX_VALUE;
        };
    }

    public static final int MAX_TEAM_SIZE = 5;

    private final String displayName;
    private final String shapeCode;
    private final String description;
    private final int[] activeCells;
    private final double frontHpPct;
    private final double frontDefPct;
    private final double frontAtkPct;
    private final double frontSpdPct;
    private final double midHpPct;
    private final double midAtkPct;
    private final double midSpdPct;
    private final double backAtkPct;
    private final double backSpdPct;

    FormationPattern(String displayName, String shapeCode, String description, int[] activeCells,
                     double frontHpPct, double frontDefPct, double frontAtkPct, double frontSpdPct,
                     double midHpPct, double midAtkPct, double midSpdPct,
                     double backAtkPct, double backSpdPct) {
        this.displayName = displayName;
        this.shapeCode = shapeCode;
        this.description = description;
        this.activeCells = activeCells;
        this.frontHpPct = frontHpPct;
        this.frontDefPct = frontDefPct;
        this.frontAtkPct = frontAtkPct;
        this.frontSpdPct = frontSpdPct;
        this.midHpPct = midHpPct;
        this.midAtkPct = midAtkPct;
        this.midSpdPct = midSpdPct;
        this.backAtkPct = backAtkPct;
        this.backSpdPct = backSpdPct;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getShapeCode() {
        return shapeCode;
    }

    public String getDescription() {
        return description;
    }

    public List<Integer> getActiveCells() {
        return Arrays.stream(activeCells).boxed().toList();
    }

    public int getGridCellForSlot(int slotIndex) {
        int clamped = Math.max(0, Math.min(MAX_TEAM_SIZE - 1, slotIndex));
        return activeCells[clamped];
    }

    public double getFrontHpPct() {
        return frontHpPct;
    }

    public double getFrontDefPct() {
        return frontDefPct;
    }

    public double getFrontAtkPct() {
        return frontAtkPct;
    }

    public double getFrontSpdPct() {
        return frontSpdPct;
    }

    public double getMidHpPct() {
        return midHpPct;
    }

    public double getMidAtkPct() {
        return midAtkPct;
    }

    public double getMidSpdPct() {
        return midSpdPct;
    }

    public double getBackAtkPct() {
        return backAtkPct;
    }

    public double getBackSpdPct() {
        return backSpdPct;
    }
}
