package com.heroidle.battle.engine;

import com.heroidle.battle.Rules;
import com.heroidle.battle.effect.DamageEffect;
import com.heroidle.battle.model.Stat;
import com.heroidle.battle.model.StatusDef.Flag;

/** Máu, khiên, gục, hồi sinh. Mọi thay đổi máu trong trận đi qua đây. */
public final class Combat {
    private final BattleContext battle;

    Combat(BattleContext battle) { this.battle = battle; }

    /** Một đòn đánh tính theo Công và Thủ. */
    public void strike(Cast cast, Unit t, DamageEffect e) {
        Unit u = cast.actor();
        double k = Rules.DEF_BASE + Rules.DEF_PER_LEVEL * u.level;
        boolean crit = battle.roll(u.stat(Stat.CRIT));
        double bonus = u.stat(Stat.DMG_DEALT) + (t.hp < t.maxHp * e.executeBelow() ? e.executeBonus() : 0);
        double damage = u.atk() * e.ratio()
                * k / (k + t.stat(Stat.DEF) * (1 - e.pierce()))
                * (battle.data().counters(u.hero.element(), t.hero.element()) ? 1 + Rules.COUNTER_BONUS : 1)
                * (crit ? u.stat(Stat.CRIT_DMG) : 1)
                * (1 + cast.comboBonus(t))
                * Math.max(0, 1 + bonus)
                * (1 + t.stat(Stat.DMG_TAKEN))
                * (1 + Rules.LATE_BONUS * Math.max(0, battle.round() - Rules.LATE_ROUND + 1))
                * (1 - Rules.VARIANCE + 2 * Rules.VARIANCE * battle.rng().nextDouble());
        long amount = Math.max(1, Math.round(damage));
        double reflect = t.stat(Stat.REFLECT);
        long lost = hurt(cast, u, t, amount, "HIT", crit);
        battle.statuses().breakOn(t, u.hero.element());
        double steal = e.lifesteal() + u.stat(Stat.LIFESTEAL);
        if (steal > 0) heal(u, u, lost * steal);
        if (reflect > 0 && t.attacker != u.attacker && u.alive()) hurt(null, t, u, Math.max(1, Math.round(amount * reflect)), "REFLECT", false);
    }

    /** Sát thương đã tính sẵn: lan, chia sẻ, bị đẩy vào chỗ kín. */
    public void flat(Cast cast, Unit t, long amount, String kind) {
        if (t.alive() && amount > 0) hurt(cast, cast.actor(), t, amount, kind, false);
    }

    private long hurt(Cast cast, Unit u, Unit t, long amount, String kind, boolean crit) {
        long lost = lose(t, amount);
        if (cast != null) cast.recordHurt(t, amount);
        battle.log().add("HIT", "actor", u.uid, "target", t.uid, "kind", kind, "damage", amount, "crit", crit, "hp", t.hp, "shield", t.shield);
        if (!t.alive()) {
            if (cast != null) cast.recordKill(t);
            die(t);
        }
        return lost;
    }

    /** Mất máu từ hiệu ứng hoặc từ ô đang đứng; bỏ qua Thủ, không kích hoạt phản ứng. */
    void tick(Unit t, String status, String from, double power) {
        long amount = Math.round(power * (1 + t.stat(Stat.DMG_TAKEN)));
        if (!t.alive() || amount <= 0) return;
        lose(t, amount);
        battle.log().add("DOT", "target", t.uid, "status", status, "from", from, "damage", amount, "hp", t.hp, "shield", t.shield);
        if (!t.alive()) die(t);
    }

    private long lose(Unit t, long amount) {
        long absorbed = Math.min(t.shield, amount);
        t.shield -= absorbed;
        if (t.shield == 0) t.shieldRounds = 0;
        long lost = Math.min(t.has(Flag.UNDYING) ? t.hp - 1 : t.hp, amount - absorbed);
        t.hp -= lost;
        return lost;
    }

    private void die(Unit t) {
        t.reviveBlocked = t.has(Flag.BLOCK_REVIVE);
        t.statuses.clear();
        t.mark = null;
        t.shield = 0;
        t.shieldRounds = 0;
        t.lostTurn = false;
        t.displaced = 0;
        t.lastCell = t.cell;
        t.cell = -1;
        battle.log().add("DEATH", "target", t.uid);
        battle.deaths().add(t);
    }

    public void heal(Unit u, Unit t, double amount) {
        if (!t.alive()) return;
        long h = Math.min(t.maxHp - t.hp, Math.round(amount * (1 + u.stat(Stat.HEAL_DONE)) * (1 + t.stat(Stat.HEAL_TAKEN))));
        if (h <= 0) return;
        t.hp += h;
        battle.log().add("HEAL", "actor", u.uid, "target", t.uid, "amount", h, "hp", t.hp, "shield", t.shield);
    }

    public void shield(Unit u, Unit t, long amount, int rounds) {
        if (amount < t.shield) return;
        t.shield = amount;
        t.shieldRounds = Math.max(t.shieldRounds, rounds);
        battle.log().add("SHIELD", "actor", u.uid, "target", t.uid, "hp", t.hp, "shield", t.shield, "rounds", t.shieldRounds);
    }

    public void breakShield(Unit t) {
        if (t.shield == 0) return;
        t.shield = 0;
        t.shieldRounds = 0;
        battle.log().add("SHIELD", "target", t.uid, "hp", t.hp, "shield", 0L, "rounds", 0);
    }

    void fadeShield(Unit t) { if (t.shield > 0 && --t.shieldRounds <= 0) breakShield(t); }

    /** Mỗi tướng tối đa một lần mỗi trận. */
    public void revive(Unit t, double share) {
        if (t.alive() || t.revived || t.reviveBlocked) return;
        t.revived = true;
        t.hp = Math.max(1, Math.round(t.maxHp * share));
        battle.movement().placeRevived(t);
        battle.log().count("revive");
        battle.log().add("REVIVE", "target", t.uid, "hp", t.hp, "shield", 0L, "cell", t.cell);
    }
}
