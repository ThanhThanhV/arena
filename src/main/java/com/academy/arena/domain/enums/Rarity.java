package com.academy.arena.domain.enums;

public enum Rarity {
    R(3, "R", "#38bdf8", 1.00),
    SR(4, "SR", "#c084fc", 1.18),
    SSR(5, "SSR", "#facc15", 1.40);

    private final int baseStars;
    private final String label;
    private final String colorHex;
    private final double statMultiplier;

    Rarity(int baseStars, String label, String colorHex, double statMultiplier) {
        this.baseStars = baseStars;
        this.label = label;
        this.colorHex = colorHex;
        this.statMultiplier = statMultiplier;
    }

    public int getBaseStars() {
        return baseStars;
    }

    public String getLabel() {
        return label;
    }

    public String getColorHex() {
        return colorHex;
    }

    public double getStatMultiplier() {
        return statMultiplier;
    }
}
