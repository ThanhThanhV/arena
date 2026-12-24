package com.heroidle.battle.engine;

import com.heroidle.battle.model.Stat;
import com.heroidle.battle.model.StatusDef;
import com.heroidle.battle.model.StatusDef.Flag;
import com.heroidle.battle.model.StatusDef.Kind;
import com.heroidle.battle.model.StatusDef.Stacking;
import com.heroidle.battle.model.StatusDef.Tick;

import java.util.List;

/** Gắn, gỡ và trừ thời hạn buff, debuff. Không biết tên cụ thể nào, chỉ đọc khai báo của StatusDef. */
public final class Statuses {
    private final BattleContext battle;

    Statuses(BattleContext battle) { this.battle = battle; }

    public void add(Unit source, Unit t, StatusDef def, double value, double power, int rounds, double chance) {
        if (!t.alive()) return;
        if (def.debuff() && source.attacker != t.attacker) {
            if (t.has(Flag.BLOCK_DEBUFF) || def.has(Flag.SKIP_TURN) && battle.round() <= t.controlImmuneRound) {
                battle.log().add("RESIST", "target", t.uid, "status", def.id());
                return;
            }
            chance *= Math.max(0, 1 + source.stat(Stat.EFF_HIT) - t.stat(Stat.EFF_RES));
        }
        if (battle.roll(chance)) put(source, t, def, value, power, rounds);
    }

    private void put(Unit source, Unit t, StatusDef def, double value, double power, int rounds) {
        ActiveStatus s = t.statuses.get(def.id());
        if (s == null) t.statuses.put(def.id(), s = new ActiveStatus(def));
        else if (def.stacking() == Stacking.STACK) s.stacks = Math.min(def.maxStacks(), s.stacks + 1);
        s.source = source;
        s.value = Math.max(s.value, value);
        s.power = Math.max(s.power, power);
        s.rounds = Math.max(s.rounds, rounds);
        battle.log().add("STATUS_ADD", "target", t.uid, "status", def.id(), "rounds", s.rounds, "stacks", s.stacks, "source", source.uid);
    }

    private void remove(Unit t, StatusDef def) {
        t.statuses.remove(def.id());
        battle.log().add("STATUS_REMOVE", "target", t.uid, "status", def.id());
        // Chỉ miễn khống chế khi đã thật sự mất lượt; choáng trượt vì chậm hơn mục tiêu thì không
        if (def.has(Flag.SKIP_TURN) && !t.has(Flag.SKIP_TURN)) {
            if (t.lostTurn) t.controlImmuneRound = battle.round() + 1;
            t.lostTurn = false;
        }
    }

    public void strip(Unit t, Kind kind, int count) { for (ActiveStatus s : removable(t, kind, count)) remove(t, s.def); }

    public void steal(Unit thief, Unit t, int count) {
        for (ActiveStatus s : removable(t, Kind.BUFF, count)) {
            remove(t, s.def);
            put(thief, thief, s.def, s.value, s.power, s.rounds);
        }
    }

    private static List<ActiveStatus> removable(Unit t, Kind kind, int count) {
        return t.statuses.values().stream().filter(s -> s.def.kind() == kind && !s.def.has(Flag.PERMANENT)).limit(count).toList();
    }

    void breakOn(Unit t, String element) {
        for (ActiveStatus s : List.copyOf(t.statuses.values())) if (element.equals(s.def.breakOnElement())) remove(t, s.def);
    }

    void tickDamage(Unit t) {
        for (ActiveStatus s : List.copyOf(t.statuses.values())) {
            if (s.def.tick() == Tick.DAMAGE_EACH_ROUND) battle.combat().tick(t, s.def.id(), "STATUS", s.power * s.stacks);
        }
    }

    void tickHeal(Unit t) {
        for (ActiveStatus s : List.copyOf(t.statuses.values())) {
            if (s.def.tick() == Tick.HEAL_EACH_ROUND) battle.combat().heal(s.source, t, s.power * s.stacks);
        }
    }

    /** Trừ một hiệp; hết hạn thì gỡ, loại nổ khi hết hạn thì gây sát thương. */
    void expire(Unit t) {
        for (ActiveStatus s : List.copyOf(t.statuses.values())) {
            if (!t.alive() || --s.rounds > 0) continue;
            remove(t, s.def);
            if (s.def.tick() == Tick.DAMAGE_ON_EXPIRE) battle.combat().tick(t, s.def.id(), "EXPIRE", s.power * s.stacks);
        }
    }
}
