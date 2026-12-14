package com.academy.arena.domain.enums;

public enum SigilGrade {
    GREEN(1, "Lục", "#4ade80", 1.00, 1, 1, 1, 5_000L, 2_000L, 15L),
    BLUE(2, "Lam", "#38bdf8", 1.45, 1, 1, 2, 12_000L, 4_000L, 25L),
    PURPLE(3, "Tím", "#c084fc", 2.05, 1, 2, 2, 30_000L, 8_000L, 40L),
    RED(4, "Đỏ", "#ef4444", 2.85, 2, 2, 3, 60_000L, 15_000L, 60L),
    GOLD(5, "Vàng", "#facc15", 3.90, 2, 3, 4, 0L, 25_000L, 90L);

    private final int tier;
    private final String displayName;
    private final String colorHex;
    private final double statMultiplier;
    private final int skillSlots;
    private final int minSkillGrade;
    private final int maxSkillGrade;
    private final long synthesizeGoldCost;
    private final long reforgeGoldCost;
    private final long reforgeEssenceCost;

    SigilGrade(int tier, String displayName, String colorHex, double statMultiplier,
               int skillSlots, int minSkillGrade, int maxSkillGrade,
               long synthesizeGoldCost, long reforgeGoldCost, long reforgeEssenceCost) {
        this.tier = tier;
        this.displayName = displayName;
        this.colorHex = colorHex;
        this.statMultiplier = statMultiplier;
        this.skillSlots = skillSlots;
        this.minSkillGrade = minSkillGrade;
        this.maxSkillGrade = maxSkillGrade;
        this.synthesizeGoldCost = synthesizeGoldCost;
        this.reforgeGoldCost = reforgeGoldCost;
        this.reforgeEssenceCost = reforgeEssenceCost;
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

    public int getSkillSlots() {
        return skillSlots;
    }

    public int getMinSkillGrade() {
        return minSkillGrade;
    }

    public int getMaxSkillGrade() {
        return maxSkillGrade;
    }

    public long getSynthesizeGoldCost() {
        return synthesizeGoldCost;
    }

    public long getReforgeGoldCost() {
        return reforgeGoldCost;
    }

    public long getReforgeEssenceCost() {
        return reforgeEssenceCost;
    }

    public SigilGrade nextGrade() {
        return switch (this) {
            case GREEN -> BLUE;
            case BLUE -> PURPLE;
            case PURPLE -> RED;
            case RED -> GOLD;
            case GOLD -> null;
        };
    }
}
