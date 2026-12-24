package com.academy.arena.service;

import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.enums.SigilType;

import java.util.Map;
import java.util.Random;

/**
 * Tinh Luyện Ấn Ký (TAB_RuneRefine, UITipsRunes.lua).
 * +1: trị số dòng phẳng của ấn đổi thành trị số trong bảng. +2: thêm đúng một dòng % theo trọng số 100 / 100 / 20 / 30.
 * +3: kỹ năng +1 bậc, đã ghi thẳng vào bậc kỹ năng lúc tinh luyện.
 */
public final class SigilRefine {

    /** TAB_RuneRefine[1]: 6 HP, 7 Công, 8 Thủ, 9 Tốc. */
    static final Map<Integer, Long> FLAT_VALUES = Map.of(6, 47_756L, 7, 4_746L, 8, 708L, 9, 102L);
    /** TAB_RuneRefine[2]: {thuộc tính, trọng số}. */
    private static final int[][] PERCENT_WEIGHTS = {{10, 100}, {11, 100}, {109, 20}, {12, 30}};

    private SigilRefine() { }

    /** Dòng phẳng của ấn. Ấn Bạo Kích và Khống Chế không có dòng phẳng nên nhận Công / HP (QUY ƯỚC Q63). */
    static int flatAttr(SigilType type) {
        return switch (type) {
            case ATTACK, CRIT -> 7;
            case GUARD -> 8;
            case SPEED -> 9;
            case LIFE, CONTROL -> 6;
        };
    }

    /** Trị số dòng phẳng trước khi tinh luyện, đã cộng ở StatCalculatorService.applyTalentsAndSigils. */
    static long oldFlat(SigilInstance s) {
        double m = s.getGrade().getStatMultiplier();
        return switch (s.getSigilType()) {
            case LIFE -> Math.round(450 * m);
            case ATTACK -> Math.round(95 * m);
            case SPEED -> Math.round(10 * m);
            default -> 0L;
        };
    }

    public static int rollPercentAttr(Random rng) {
        int roll = rng.nextInt(250);
        for (int[] w : PERCENT_WEIGHTS) {
            roll -= w[1];
            if (roll < 0) return w[0];
        }
        return 10;
    }

    /** Dòng % đã nhận; ấn tinh luyện trước khi có cột này thì suy cố định theo mã ấn. */
    static int percentAttr(SigilInstance s) {
        return s.getRefineAttr() != null ? s.getRefineAttr() : rollPercentAttr(new Random(s.getId() == null ? 0L : s.getId() * 7919L));
    }

    private static String flatText(SigilType type) {
        return switch (flatAttr(type)) {
            case 6 -> "HP 47.756";
            case 7 -> "Công 4.746";
            case 8 -> "Thủ 708";
            default -> "Tốc 102";
        };
    }

    private static String percentText(int attr) {
        return switch (attr) {
            case 10 -> "+5% HP";
            case 11 -> "+3% Công";
            case 12 -> "+5% Thủ";
            default -> "+5% Tăng S.Thương";
        };
    }

    /** Câu mô tả hiệu quả đang có của ấn đã tinh luyện. */
    public static String summary(SigilInstance s) {
        String flat = flatText(s.getSigilType());
        return switch (s.getRefineLevel()) {
            case 1 -> "Tinh luyện +1: " + flat;
            case 2 -> "Tinh luyện +2: " + flat + " • " + percentText(percentAttr(s));
            default -> "Tinh luyện +3 (Tối đa): " + flat + " • " + percentText(percentAttr(s)) + " • Kỹ năng Ấn Ký +1 bậc";
        };
    }

    /** Câu xem trước của cấp tiếp theo. */
    public static String preview(SigilInstance s, int nextLevel) {
        return switch (nextLevel) {
            case 1 -> "Tinh luyện +1: dòng " + flatText(s.getSigilType()).split(" ")[0] + " tăng thành " + flatText(s.getSigilType());
            case 2 -> "Tinh luyện +2: ngẫu nhiên thêm 1 dòng: +5% HP, +3% Công, +5% Thủ hoặc +5% Tăng S.Thương";
            case 3 -> "Tinh luyện +3 (Tối đa): Nâng cấp toàn bộ kỹ năng Ấn Ký +1 bậc (tối đa IV)";
            default -> "Ấn Ký không thể Tinh Luyện thêm.";
        };
    }
}
