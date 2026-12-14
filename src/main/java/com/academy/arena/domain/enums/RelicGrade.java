package com.academy.arena.domain.enums;

public enum RelicGrade {
    COMMON(1, "Thường", "#4ade80", 1.00, 3, 2_000L),
    RARE(2, "Hiếm", "#38bdf8", 1.45, 4, 5_000L),
    EPIC(3, "Sử Thi", "#c084fc", 2.00, 4, 12_000L),
    LEGENDARY(4, "Truyền Thuyết", "#ef4444", 2.80, 5, 25_000L),
    PERFECT(5, "Hoàn mỹ", "#facc15", 3.85, 5, 50_000L);

    private final int tier;
    private final String displayName;
    private final String colorHex;
    private final double statMultiplier;
    private final int maxStars;
    private final long starUpBaseGoldCost;

    RelicGrade(int tier, String displayName, String colorHex, double statMultiplier,
               int maxStars, long starUpBaseGoldCost) {
        this.tier = tier;
        this.displayName = displayName;
        this.colorHex = colorHex;
        this.statMultiplier = statMultiplier;
        this.maxStars = maxStars;
        this.starUpBaseGoldCost = starUpBaseGoldCost;
    }

    public int getTier() {
        return tier;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getColorHex() {
        return colorHex;
    }

    public double getStatMultiplier() {
        return statMultiplier;
    }

    public int getMaxStars() {
        return maxStars;
    }

    public long getStarUpBaseGoldCost() {
        return starUpBaseGoldCost;
    }
}
