package com.heroidle.battle;

/** Mọi con số chung của luật trận. Đổi số nào thì tăng VERSION. */
public final class Rules {
    private Rules() { }

    public static final int VERSION = 2;

    public static final int MAX_ROUNDS = 12;
    public static final int TEAM_SIZE = 5;

    /** Từ hiệp LATE_ROUND, mỗi hiệp cả hai bên gây thêm LATE_BONUS sát thương, cộng dồn. */
    public static final int LATE_ROUND = 8;
    public static final double LATE_BONUS = 0.15;

    /** Hằng số giảm sát thương theo Thủ: K = DEF_BASE + DEF_PER_LEVEL × cấp người đánh. */
    public static final double DEF_BASE = 300;
    public static final double DEF_PER_LEVEL = 20;
    public static final double GROWTH_PER_LEVEL = 0.08;

    public static final double COUNTER_BONUS = 0.20;
    public static final double CRIT_CAP = 0.75;
    public static final double REDUCTION_CAP = 0.70;
    public static final double VARIANCE = 0.05;

    public static final int MARK_ROUNDS = 2;
    /** Đẩy hoặc kéo mà không còn chỗ: nhận thêm phần này của sát thương vừa chịu. */
    public static final double BLOCKED_PUSH_BONUS = 0.20;
}
