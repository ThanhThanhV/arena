package com.academy.arena.domain.enums;

public enum EquipmentSetType {
    VALOR("Bộ Chiến Thần", "2 món: +10% Công", "4 món: +12% Bạo kích"),
    GUARDIAN("Bộ Thiết Vệ", "2 món: +12% HP", "4 món: +18% Thủ"),
    TEMPEST("Bộ Cuồng Phong", "2 món: +10 Tốc", "4 món: +10% Công, +10 Tốc"),
    ARCANE("Bộ Huyền Bí", "2 món: +8% Công, +8% HP", "4 món: +14% Công, +8% Bạo");

    private final String displayName;
    private final String twoPieceDesc;
    private final String fourPieceDesc;

    EquipmentSetType(String displayName, String twoPieceDesc, String fourPieceDesc) {
        this.displayName = displayName;
        this.twoPieceDesc = twoPieceDesc;
        this.fourPieceDesc = fourPieceDesc;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getTwoPieceDesc() {
        return twoPieceDesc;
    }

    public String getFourPieceDesc() {
        return fourPieceDesc;
    }
}
