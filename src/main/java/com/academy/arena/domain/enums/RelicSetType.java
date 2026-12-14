package com.academy.arena.domain.enums;

public enum RelicSetType {
    CRIMSON_FLAME(
            "Liệt Diễm Bá Vương",
            "#ef4444",
            "+10% Công, +6% Bạo Kích",
            "+18% ST Bạo Kích, +10% Tăng ST"
    ),
    VOID_AEGIS(
            "Bất Diệt Thánh Thuẫn",
            "#38bdf8",
            "+12% HP, +10% Thủ",
            "+12% Miễn Thương, +12% Kháng Bạo"
    ),
    STORM_TEMPEST(
            "Cuồng Phong Cực Tốc",
            "#22d3ee",
            "+18 Tốc Độ, +8% Công",
            "+12% Xuyên Giáp, +10% CX Hiệu Ứng"
    ),
    CELESTIAL_GRACE(
            "Thiên Giới Thánh Quang",
            "#facc15",
            "+10% HP, +10% Trị Liệu",
            "+12% Kháng Hiệu Ứng, +8% Né Tránh, +8% Miễn Thương"
    );

    private final String displayName;
    private final String colorHex;
    private final String twoPieceDesc;
    private final String fourPieceDesc;

    RelicSetType(String displayName, String colorHex, String twoPieceDesc, String fourPieceDesc) {
        this.displayName = displayName;
        this.colorHex = colorHex;
        this.twoPieceDesc = twoPieceDesc;
        this.fourPieceDesc = fourPieceDesc;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getColorHex() {
        return colorHex;
    }

    public String getTwoPieceDesc() {
        return twoPieceDesc;
    }

    public String getFourPieceDesc() {
        return fourPieceDesc;
    }
}
