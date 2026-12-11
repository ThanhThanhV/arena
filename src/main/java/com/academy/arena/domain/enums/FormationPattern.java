package com.academy.arena.domain.enums;

public enum FormationPattern {
    BALANCED("Trận Thăng Bằng", "Hàng trước +10% Thủ • Hàng sau +8% Công", 0.0, 0.10, 0.0, 0.08, 0.0),
    VANGUARD("Trận Tiền Phong", "Hàng trước +15% HP, +12% Thủ • Hàng sau +5% Tốc", 0.15, 0.12, 0.0, 0.0, 0.05),
    ASSAULT("Trận Xung Kích", "Toàn đội +10% Công, +8% Tốc", 0.0, 0.0, 0.10, 0.10, 0.08);

    private final String displayName;
    private final String description;
    private final double frontHpPct;
    private final double frontDefPct;
    private final double frontAtkPct;
    private final double backAtkPct;
    private final double backSpdPct;

    FormationPattern(String displayName, String description, double frontHpPct, double frontDefPct,
                     double frontAtkPct, double backAtkPct, double backSpdPct) {
        this.displayName = displayName;
        this.description = description;
        this.frontHpPct = frontHpPct;
        this.frontDefPct = frontDefPct;
        this.frontAtkPct = frontAtkPct;
        this.backAtkPct = backAtkPct;
        this.backSpdPct = backSpdPct;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getDescription() {
        return description;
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

    public double getBackAtkPct() {
        return backAtkPct;
    }

    public double getBackSpdPct() {
        return backSpdPct;
    }

    public double getFrontSpdPct() {
        return this == ASSAULT ? 0.08 : 0.0;
    }
}
