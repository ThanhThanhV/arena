package com.academy.arena.domain.enums;

import java.util.List;

public enum TalentCode {
    FURY_CRIT(
            "Cuồng Bạo", "💥", TalentCategory.OFFENSE,
            "Tăng Tỷ lệ Bạo kích của bản thân",
            new double[]{0.06, 0.10, 0.15, 0.22},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +6% Tỷ lệ Bạo kích.",
                    "Tăng +10% Tỷ lệ Bạo kích.",
                    "Tăng +15% Tỷ lệ Bạo kích.",
                    "Tăng +22% Tỷ lệ Bạo kích."
            )
    ),
    BRUTAL_CRIT(
            "Bạo Lực", "⚡", TalentCategory.OFFENSE,
            "Tăng Sát thương Bạo kích khi đánh chí mạng",
            new double[]{0.15, 0.24, 0.35, 0.50},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +15% Sát thương Bạo kích.",
                    "Tăng +24% Sát thương Bạo kích.",
                    "Tăng +35% Sát thương Bạo kích.",
                    "Tăng +50% Sát thương Bạo kích."
            )
    ),
    ARMOR_PIERCE(
            "Xuyên Giáp", "🗡️", TalentCategory.OFFENSE,
            "Bỏ qua một phần Thủ của mục tiêu khi tấn công",
            new double[]{0.10, 0.16, 0.24, 0.35},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Bỏ qua 10% Thủ của mục tiêu khi gây sát thương.",
                    "Bỏ qua 16% Thủ của mục tiêu khi gây sát thương.",
                    "Bỏ qua 24% Thủ của mục tiêu khi gây sát thương.",
                    "Bỏ qua 35% Thủ của mục tiêu khi gây sát thương."
            )
    ),
    COMBO_STRIKE(
            "Liên Kích", "⚔️", TalentCategory.OFFENSE,
            "Tỷ lệ tung thêm 1 đòn truy kích gây 65% Công",
            new double[]{0.15, 0.22, 0.30, 0.40},
            new double[]{0.65, 0.65, 0.65, 0.65},
            List.of(
                    "15% tỷ lệ đánh bồi thêm 1 đòn gây 65% Công sau đòn đánh.",
                    "22% tỷ lệ đánh bồi thêm 1 đòn gây 65% Công sau đòn đánh.",
                    "30% tỷ lệ đánh bồi thêm 1 đòn gây 65% Công sau đòn đánh.",
                    "40% tỷ lệ đánh bồi thêm 1 đòn gây 65% Công sau đòn đánh."
            )
    ),
    LIFE_STEAL(
            "Hút Máu", "🩸", TalentCategory.OFFENSE,
            "Chuyển hóa một phần sát thương trực tiếp thành HP",
            new double[]{0.08, 0.13, 0.19, 0.26},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Hồi HP bằng 8% sát thương trực tiếp gây ra.",
                    "Hồi HP bằng 13% sát thương trực tiếp gây ra.",
                    "Hồi HP bằng 19% sát thương trực tiếp gây ra.",
                    "Hồi HP bằng 26% sát thương trực tiếp gây ra."
            )
    ),
    DAMAGE_AMP(
            "Cuồng Nộ", "💢", TalentCategory.OFFENSE,
            "Tăng trực tiếp sát thương gây ra cho mọi đòn đánh và kỹ năng",
            new double[]{0.06, 0.10, 0.15, 0.22},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +6% Sát thương gây ra.",
                    "Tăng +10% Sát thương gây ra.",
                    "Tăng +15% Sát thương gây ra.",
                    "Tăng +22% Sát thương gây ra."
            )
    ),
    EAGLE_EYE(
            "Chuẩn Xác", "🎯", TalentCategory.OFFENSE,
            "Tăng Chính xác giúp khắc chế Né tránh của mục tiêu",
            new double[]{0.08, 0.13, 0.19, 0.26},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +8% Chính xác.",
                    "Tăng +13% Chính xác.",
                    "Tăng +19% Chính xác.",
                    "Tăng +26% Chính xác."
            )
    ),
    DIVINE_BODY(
            "Thần Thể", "❤️", TalentCategory.DEFENSE,
            "Cường hóa sinh lực, tăng mạnh HP tối đa",
            new double[]{0.08, 0.14, 0.22, 0.32},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +8% HP tối đa.",
                    "Tăng +14% HP tối đa.",
                    "Tăng +22% HP tối đa.",
                    "Tăng +32% HP tối đa."
            )
    ),
    IRON_WALL(
            "Thiết Bích", "🛡️", TalentCategory.DEFENSE,
            "Giảm sát thương trực tiếp nhận từ kẻ địch",
            new double[]{0.06, 0.10, 0.15, 0.22},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Giảm 6% sát thương trực tiếp nhận vào.",
                    "Giảm 10% sát thương trực tiếp nhận vào.",
                    "Giảm 15% sát thương trực tiếp nhận vào.",
                    "Giảm 22% sát thương trực tiếp nhận vào."
            )
    ),
    THORNS_REFLECT(
            "Phản Chấn", "✴️", TalentCategory.DEFENSE,
            "Phản ngược một phần sát thương trực tiếp cho kẻ tấn công",
            new double[]{0.10, 0.16, 0.22, 0.30},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Phản lại 10% sát thương trực tiếp chịu phải cho kẻ tấn công.",
                    "Phản lại 16% sát thương trực tiếp chịu phải cho kẻ tấn công.",
                    "Phản lại 22% sát thương trực tiếp chịu phải cho kẻ tấn công.",
                    "Phản lại 30% sát thương trực tiếp chịu phải cho kẻ tấn công."
            )
    ),
    RESURRECTION(
            "Hồi Sinh", "🔥", TalentCategory.DEFENSE,
            "Khi tử trận có tỷ lệ sống dậy ngay lập tức (1 lần/trận)",
            new double[]{0.35, 0.55, 0.75, 1.00},
            new double[]{0.25, 0.35, 0.48, 0.65},
            List.of(
                    "Khi bị hạ gục, 35% tỷ lệ hồi sinh với 25% HP tối đa (1 lần/trận).",
                    "Khi bị hạ gục, 55% tỷ lệ hồi sinh với 35% HP tối đa (1 lần/trận).",
                    "Khi bị hạ gục, 75% tỷ lệ hồi sinh với 48% HP tối đa (1 lần/trận).",
                    "Khi bị hạ gục, 100% hồi sinh với 65% HP tối đa (1 lần/trận)."
            )
    ),
    CRIT_WARD(
            "Kháng Bạo", "🔰", TalentCategory.DEFENSE,
            "Tăng Kháng Bạo giúp giảm tỷ lệ bị kẻ địch đánh chí mạng",
            new double[]{0.08, 0.13, 0.19, 0.26},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +8% Kháng Bạo kích.",
                    "Tăng +13% Kháng Bạo kích.",
                    "Tăng +19% Kháng Bạo kích.",
                    "Tăng +26% Kháng Bạo kích."
            )
    ),
    PHANTOM_STEP(
            "Ảo Ảnh", "🌀", TalentCategory.DEFENSE,
            "Tăng Né tránh giúp lách hoàn toàn đòn đánh thường của kẻ địch",
            new double[]{0.05, 0.08, 0.12, 0.17},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +5% Né tránh.",
                    "Tăng +8% Né tránh.",
                    "Tăng +12% Né tránh.",
                    "Tăng +17% Né tránh."
            )
    ),
    IRON_WILL(
            "Kiên Định", "💎", TalentCategory.DEFENSE,
            "Tăng Kháng Hiệu ứng giúp chống chịu khống chế và debuff",
            new double[]{0.08, 0.14, 0.21, 0.30},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +8% Kháng Hiệu ứng.",
                    "Tăng +14% Kháng Hiệu ứng.",
                    "Tăng +21% Kháng Hiệu ứng.",
                    "Tăng +30% Kháng Hiệu ứng."
            )
    ),
    SWIFT_WIND(
            "Tấn Tiệp", "💨", TalentCategory.UTILITY,
            "Tăng Tốc độ giúp ra chiêu và khống chế trước đối thủ",
            new double[]{14, 24, 38, 56},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +14 Tốc Độ.",
                    "Tăng +24 Tốc Độ.",
                    "Tăng +38 Tốc Độ.",
                    "Tăng +56 Tốc Độ."
            )
    ),
    PURIFY_MIND(
            "Thanh Tẩy", "✨", TalentCategory.UTILITY,
            "Đầu lượt có tỷ lệ tự giải trừ hiệu ứng bất lợi",
            new double[]{0.30, 0.45, 0.65, 0.90},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Đầu lượt có 30% tỷ lệ tự giải trừ 1 hiệu ứng bất lợi.",
                    "Đầu lượt có 45% tỷ lệ tự giải trừ 1 hiệu ứng bất lợi.",
                    "Đầu lượt có 65% tỷ lệ tự giải trừ 1 hiệu ứng bất lợi.",
                    "Đầu lượt có 90% tỷ lệ tự giải trừ 1 hiệu ứng bất lợi."
            )
    ),
    AEGIS_WARD(
            "Hộ Thuẫn", "🔷", TalentCategory.UTILITY,
            "Đầu trận nhận ngay lớp Giáp Ảo bảo vệ trong 2 lượt",
            new double[]{0.12, 0.18, 0.26, 0.36},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Đầu trận nhận Giáp Ảo bằng 12% HP tối đa trong 2 lượt.",
                    "Đầu trận nhận Giáp Ảo bằng 18% HP tối đa trong 2 lượt.",
                    "Đầu trận nhận Giáp Ảo bằng 26% HP tối đa trong 2 lượt.",
                    "Đầu trận nhận Giáp Ảo bằng 36% HP tối đa trong 2 lượt."
            )
    ),
    SOUL_FOCUS(
            "Tập Trung", "🔮", TalentCategory.UTILITY,
            "Tăng Chính xác Hiệu ứng giúp áp đặt khống chế và debuff ổn định hơn",
            new double[]{0.08, 0.14, 0.21, 0.30},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +8% Chính xác Hiệu ứng.",
                    "Tăng +14% Chính xác Hiệu ứng.",
                    "Tăng +21% Chính xác Hiệu ứng.",
                    "Tăng +30% Chính xác Hiệu ứng."
            )
    ),
    SACRED_MEND(
            "Thánh Dược", "💚", TalentCategory.UTILITY,
            "Tăng Hiệu suất Trị liệu cho kỹ năng hồi máu và Hút Máu",
            new double[]{0.10, 0.16, 0.24, 0.35},
            new double[]{0, 0, 0, 0},
            List.of(
                    "Tăng +10% Hiệu suất Trị liệu.",
                    "Tăng +16% Hiệu suất Trị liệu.",
                    "Tăng +24% Hiệu suất Trị liệu.",
                    "Tăng +35% Hiệu suất Trị liệu."
            )
    );

    public static final int MAX_GRADE = 4;

    private final String displayName;
    private final String icon;
    private final TalentCategory category;
    private final String summary;
    private final double[] primaryValues;
    private final double[] secondaryValues;
    private final List<String> gradeDescriptions;

    TalentCode(String displayName, String icon, TalentCategory category, String summary,
               double[] primaryValues, double[] secondaryValues, List<String> gradeDescriptions) {
        this.displayName = displayName;
        this.icon = icon;
        this.category = category;
        this.summary = summary;
        this.primaryValues = primaryValues;
        this.secondaryValues = secondaryValues;
        this.gradeDescriptions = gradeDescriptions;
    }

    public String getDisplayName() {
        return displayName;
    }

    public String getIcon() {
        return icon;
    }

    public TalentCategory getCategory() {
        return category;
    }

    public String getSummary() {
        return summary;
    }

    public double getPrimaryValue(int grade) {
        int idx = Math.max(0, Math.min(MAX_GRADE - 1, grade - 1));
        return primaryValues[idx];
    }

    public double getSecondaryValue(int grade) {
        int idx = Math.max(0, Math.min(MAX_GRADE - 1, grade - 1));
        return secondaryValues[idx];
    }

    public String getDescription(int grade) {
        int idx = Math.max(0, Math.min(MAX_GRADE - 1, grade - 1));
        return gradeDescriptions.get(idx);
    }

    public List<String> getGradeDescriptions() {
        return gradeDescriptions;
    }

    public static String gradeLabel(int grade) {
        return switch (grade) {
            case 1 -> "Sơ cấp";
            case 2 -> "Trung cấp";
            case 3 -> "Cao cấp";
            case 4 -> "Siêu cấp";
            default -> "Sơ cấp";
        };
    }

    public static String gradeColor(int grade) {
        return switch (grade) {
            case 1 -> "#4ade80";
            case 2 -> "#38bdf8";
            case 3 -> "#c084fc";
            case 4 -> "#facc15";
            default -> "#94a3b8";
        };
    }
}
