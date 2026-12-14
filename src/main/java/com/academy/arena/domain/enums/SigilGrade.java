package com.academy.arena.domain.enums;

public enum SigilGrade {
    GREEN(1, "Lục", "#4ade80", 1.00, 1, 1, 1, 5_000L, 2_000L, 150L),
    BLUE(2, "Lam", "#38bdf8", 1.45, 1, 1, 2, 12_000L, 4_000L, 500L),
    PURPLE(3, "Tím", "#c084fc", 2.05, 1, 2, 2, 30_000L, 8_000L, 1_500L),
    RED(4, "Đỏ", "#ef4444", 2.85, 2, 2, 3, 60_000L, 15_000L, 3_750L),
    GOLD(5, "Vàng", "#facc15", 3.90, 2, 3, 4, 0L, 25_000L, 3_750L);

    private final int tier;
    private final String displayName;
    private final String colorHex;
    private final double statMultiplier;
    private final int skillSlots;
    private final int minSkillGrade;
    private final int maxSkillGrade;
    private final long synthesizeGoldCost;
    private final long reforgeGoldCost;
    // Mảnh Ấn Ký cho 1 lần Đúc Lại (game gốc: Ấn Ký II..VI = 150 / 500 / 1.500 / 3.750 / 3.750)
    private final long reforgeShardCost;

    SigilGrade(int tier, String displayName, String colorHex, double statMultiplier,
               int skillSlots, int minSkillGrade, int maxSkillGrade,
               long synthesizeGoldCost, long reforgeGoldCost, long reforgeShardCost) {
        this.tier = tier;
        this.displayName = displayName;
        this.colorHex = colorHex;
        this.statMultiplier = statMultiplier;
        this.skillSlots = skillSlots;
        this.minSkillGrade = minSkillGrade;
        this.maxSkillGrade = maxSkillGrade;
        this.synthesizeGoldCost = synthesizeGoldCost;
        this.reforgeGoldCost = reforgeGoldCost;
        this.reforgeShardCost = reforgeShardCost;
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

    public long getReforgeShardCost() {
        return reforgeShardCost;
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
