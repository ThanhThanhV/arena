package com.heroidle.battle.engine;

import com.heroidle.battle.Rules;
import com.heroidle.battle.model.HeroDef;
import com.heroidle.battle.model.Stat;
import com.heroidle.battle.model.StatusDef;
import com.heroidle.battle.model.StatusDef.Flag;
import com.heroidle.battle.model.StatusDef.Modifier;

import java.util.LinkedHashMap;
import java.util.Map;

/** Trạng thái một tướng trong trận. Chỉ các class trong package engine được thay đổi. */
public final class Unit {
    final String uid;
    final HeroDef hero;
    final boolean attacker;
    final int level;
    final int home;
    final long maxHp;
    private final double growth;
    private final Field field;

    long hp;
    long shield;
    int shieldRounds;

    /** Ô đang đứng, -1 khi đã gục. */
    int cell;
    /** Ô đứng gần nhất, vẫn còn sau khi gục. */
    int lastCell;
    /** Số hiệp còn bị dời, tính cả hiệp hiện tại; 0 là đang ở ô gốc. */
    int displaced;
    int movedRound;

    int nextSkill1, nextSkill2;
    int extraTurnRound;
    /** Đã mất lượt vì khống chế đang mang. */
    boolean lostTurn;
    int controlImmuneRound;
    boolean revived, reviveBlocked;

    String mark;
    int markRounds;

    int passiveTurn, passiveRound;
    int passiveThisTurn, passiveThisRound, passiveThisBattle;

    /** Giữ thứ tự gắn để gỡ cái cũ nhất trước. */
    final Map<String, ActiveStatus> statuses = new LinkedHashMap<>();

    Unit(String uid, HeroDef hero, boolean attacker, int level, int home, Field field) {
        this.uid = uid;
        this.hero = hero;
        this.attacker = attacker;
        this.level = level;
        this.home = home;
        this.cell = home;
        this.lastCell = home;
        this.field = field;
        this.growth = 1 + Rules.GROWTH_PER_LEVEL * (level - 1);
        this.maxHp = Math.round(hero.hp() * growth);
        this.hp = maxHp;
        this.nextSkill1 = hero.skill1().startTurn();
        this.nextSkill2 = hero.skill2().startTurn();
    }

    public String uid() { return uid; }
    public boolean alive() { return hp > 0; }
    public double atk() { return stat(Stat.ATK); }

    boolean has(Flag flag) {
        for (ActiveStatus s : statuses.values()) if (s.def.has(flag)) return true;
        return false;
    }

    /** Người gây ra hiệu ứng mang cờ này, null nếu không có. */
    Unit sourceOf(Flag flag) {
        for (ActiveStatus s : statuses.values()) if (s.def.has(flag)) return s.source;
        return null;
    }

    double stat(Stat stat) {
        double change = 0;
        for (ActiveStatus s : statuses.values()) {
            for (Modifier m : s.def.modifiers()) if (m.stat() == stat) change += s.value * m.factor() * s.stacks * times(m.when());
        }
        double base = hero.base(stat);
        double v = stat.percentOfBase() ? base * (stat == Stat.SPD ? 1 : growth) * Math.max(stat == Stat.DEF ? 0 : 0.1, 1 + change) : base + change;
        return switch (stat) {
            case CRIT -> Math.max(0, Math.min(Rules.CRIT_CAP, v));
            case CRIT_DMG -> Math.max(1, v);
            case DMG_TAKEN -> Math.max(-Rules.REDUCTION_CAP, v);
            case DMG_DEALT, HEAL_DONE, HEAL_TAKEN -> Math.max(-1, v);
            default -> v;
        };
    }

    private int times(StatusDef.Condition when) {
        return switch (when) {
            case ALWAYS -> 1;
            case PER_ADJACENT_ALLY -> field.around(this, cell).size();
            case WHEN_ALONE -> field.around(this, cell).isEmpty() ? 1 : 0;
        };
    }
}
