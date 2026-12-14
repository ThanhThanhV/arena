package com.academy.arena.domain.enums;

public enum DuelMonsterCode {
    RA_PHOENIX(
            "Thần Mặt Trời Ra",
            "SSR",
            "#f59e0b",
            "Pháo Canon Thần Uy",
            "Giáng thần hỏa toàn đội địch gây 145% Công sát thương + thiêu đốt 2 lượt.",
            1200, 260, 45, 22
    ),
    DARK_MAGICIAN(
            "Phù Thủy Áo Đen",
            "SSR",
            "#a855f7",
            "Hắc Ma Đạo",
            "Phóng ma pháp hắc ám vào 3 địch gây 165% Công sát thương & giảm 20% Thủ.",
            1050, 240, 40, 25
    ),
    WINGED_KURIBOH(
            "Kuriboh Có Cánh",
            "SR",
            "#22c55e",
            "Wings Bless",
            "Hồi 18% HP tối đa & tạo Giáp Ảo bảo vệ toàn đội trong 2 lượt.",
            1450, 150, 65, 20
    ),
    BLUE_EYES_DRAGON(
            "Rồng Trắng Mắt Xanh",
            "SSR",
            "#38bdf8",
            "Burst Stream of Destruction",
            "Bắn chùm sáng hủy diệt toàn địch gây 150% Công + tăng 12% Bạo Kích toàn đội.",
            1180, 275, 48, 24
    ),
    OBELISK_TITAN(
            "Cự Thần Binh Obelisk",
            "SSR",
            "#3b82f6",
            "Thần Quyền Hủy Diệt",
            "Giáng đòn hàng trước gây 195% Công sát thương & tăng 15% Công toàn đội.",
            1380, 250, 60, 18
    ),
    SLIFER_SKY(
            "Thiên Không Long Slifer",
            "SSR",
            "#ef4444",
            "Lôi Đạn Triệu Hồi",
            "Sấm sét đánh 3 mục tiêu gây 160% Công & giảm 15% Công địch 2 lượt.",
            1150, 255, 42, 26
    ),
    RED_EYES_DRAGON(
            "Rồng Đen Mắt Đỏ",
            "SR",
            "#dc2626",
            "Hắc Viêm Đạn",
            "Thiêu rụi hàng sau gây 170% Công + tăng 18% ST Bạo Kích toàn đội.",
            1080, 225, 38, 23
    ),
    STARDUST_DRAGON(
            "Tinh Trần Long",
            "SSR",
            "#22d3ee",
            "Tinh Quang Hộ Thuẫn",
            "Thanh tẩy hiệu ứng bất lợi & tăng 14% Miễn Thương + 15 Tốc Độ toàn đội.",
            1320, 210, 58, 28
    );

    private final String displayName;
    private final String rarity;
    private final String colorHex;
    private final String skillName;
    private final String skillDesc;
    private final int baseHp;
    private final int baseAtk;
    private final int baseDef;
    private final int baseSpd;

    DuelMonsterCode(String displayName, String rarity, String colorHex,
                    String skillName, String skillDesc,
                    int baseHp, int baseAtk, int baseDef, int baseSpd) {
        this.displayName = displayName;
        this.rarity = rarity;
        this.colorHex = colorHex;
        this.skillName = skillName;
        this.skillDesc = skillDesc;
        this.baseHp = baseHp;
        this.baseAtk = baseAtk;
        this.baseDef = baseDef;
        this.baseSpd = baseSpd;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getRarity() {
        return rarity;
    }

    public String getColorHex() {
        return colorHex;
    }

    public String getSkillName() {
        return skillName;
    }

    public String getSkillDesc() {
        return skillDesc;
    }

    public int getBaseHp() {
        return baseHp;
    }

    public int getBaseAtk() {
        return baseAtk;
    }

    public int getBaseDef() {
        return baseDef;
    }

    public int getBaseSpd() {
        return baseSpd;
    }
}
