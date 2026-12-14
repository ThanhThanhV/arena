package com.academy.arena.domain.enums;

public enum EquipmentGrade {
    GREEN(1, "Lục", "#22c55e", 10, 1.00),
    BLUE(2, "Lam", "#38bdf8", 15, 1.35),
    PURPLE(3, "Tím", "#c084fc", 20, 1.85),
    RED(4, "Đỏ", "#ef4444", 25, 2.50),
    GOLD(5, "Vàng", "#facc15", 30, 3.30);

    private final int tier;
    private final String displayName;
    private final String colorHex;
    private final int maxEnhanceLevel;
    private final double statMultiplier;

    EquipmentGrade(int tier, String displayName, String colorHex, int maxEnhanceLevel, double statMultiplier) {
        this.tier = tier;
        this.displayName = displayName;
        this.colorHex = colorHex;
        this.maxEnhanceLevel = maxEnhanceLevel;
        this.statMultiplier = statMultiplier;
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

    public int getMaxEnhanceLevel() {
        return maxEnhanceLevel;
    }

    public double getStatMultiplier() {
        return statMultiplier;
    }

    public EquipmentGrade nextGrade() {
        return switch (this) {
            case GREEN -> BLUE;
            case BLUE -> PURPLE;
            case PURPLE -> RED;
            case RED -> GOLD;
            case GOLD -> null;
        };
    }
}
