package com.heroidle.battle.engine;

import com.heroidle.battle.model.BattleData;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Random;

/** Trạng thái chung của một trận và các bộ phận xử lý. Hiệu ứng dùng class này để tác động lên trận. */
public final class BattleContext {
    private final BattleData data;
    private final Random rng;
    private final Field field = new Field();
    private final EventLog log = new EventLog();
    private final Combat combat = new Combat(this);
    private final Statuses statuses = new Statuses(this);
    private final Movement movement = new Movement(this);
    private final Deque<Unit> deaths = new ArrayDeque<>();

    int round;
    /** Tăng sau mỗi lượt đánh, dùng cho giới hạn nội tại theo lượt. */
    int turn;
    /** Người đang tới lượt. */
    Unit current;
    boolean extraTurn;

    BattleContext(BattleData data, long seed) {
        this.data = data;
        this.rng = new Random(mix(seed));
    }

    /** java.util.Random cho kết quả đầu gần giống nhau khi seed liên tiếp, nên trộn seed trước (SplitMix64). */
    private static long mix(long z) {
        z += 0x9E3779B97F4A7C15L;
        z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9L;
        z = (z ^ (z >>> 27)) * 0x94D049BB133111EBL;
        return z ^ (z >>> 31);
    }

    public BattleData data() { return data; }
    public Field field() { return field; }
    public EventLog log() { return log; }
    public Combat combat() { return combat; }
    public Statuses statuses() { return statuses; }
    public Movement movement() { return movement; }
    public int round() { return round; }
    Random rng() { return rng; }
    /** Người vừa gục, chờ xử lý phản ứng. */
    Deque<Unit> deaths() { return deaths; }

    /** Không tốn số ngẫu nhiên khi tỷ lệ là 0 hoặc 1. */
    public boolean roll(double chance) { return chance >= 1 || chance > 0 && rng.nextDouble() < chance; }

    public void grantExtraTurn(Unit u, double chance) {
        if (u != current || u.extraTurnRound == round || !roll(chance)) return;
        u.extraTurnRound = round;
        extraTurn = true;
        log.count("extraTurn");
    }

    public void shiftCooldown(Unit t, int turns) {
        int from = round + 1;
        if (turns > 0) {
            t.nextSkill1 = Math.max(t.nextSkill1, round) + turns;
            t.nextSkill2 = Math.max(t.nextSkill2, round) + turns;
        } else {
            t.nextSkill1 = Math.max(Math.min(from, t.nextSkill1), t.nextSkill1 + turns);
            t.nextSkill2 = Math.max(Math.min(from, t.nextSkill2), t.nextSkill2 + turns);
        }
        log.add("COOLDOWN", "target", t.uid, "turns", turns);
    }
}
