package com.academy.arena.domain.enums;

/**
 * Ba loại Triệu Hồi theo bản gốc Học Viện Bá Vương.
 * Tỷ lệ bản gốc tính theo sao 1★–5★; dự án chỉ có R (3★) / SR (4★) / SSR (5★) nên 1★–3★ gộp vào R.
 */
public enum SummonBanner {
    /** Thường: 1 lượt miễn phí/ngày, sau đó dùng Vé Triệu Hồi Thường. +1 điểm/lượt. Bản gốc: 5★ 0,4% · 4★ 1,5%. */
    NORMAL("Triệu hồi thường", 1, 0.004, 0.015),
    /** Cao cấp: 1 lượt miễn phí/ngày, sau đó Vé Triệu Hồi Cao Cấp hoặc Kim Cương. +20 điểm/lượt. Bản gốc: 5★ 10% · 4★ 13% · 3★ 77%. */
    PREMIUM("Triệu hồi cao cấp", 20, 0.10, 0.13),
    /** Tình bạn: dùng Điểm Tình Bạn (Quà bạn bè). +2 điểm/lượt. Bản gốc: 5★ 1% · 4★ 13,5%. */
    FRIENDSHIP("Triệu hồi tình bạn", 2, 0.01, 0.135);

    private final String displayName;
    private final int pointsPerPull;
    private final double ssrRate;
    private final double srRate;

    SummonBanner(String displayName, int pointsPerPull, double ssrRate, double srRate) {
        this.displayName = displayName;
        this.pointsPerPull = pointsPerPull;
        this.ssrRate = ssrRate;
        this.srRate = srRate;
    }

    public String getDisplayName() {
        return displayName;
    }

    public int getPointsPerPull() {
        return pointsPerPull;
    }

    public double getSsrRate() {
        return ssrRate;
    }

    public double getSrRate() {
        return srRate;
    }
}
