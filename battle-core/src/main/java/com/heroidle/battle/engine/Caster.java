package com.heroidle.battle.engine;

import com.heroidle.battle.Rules;
import com.heroidle.battle.effect.Effect;
import com.heroidle.battle.effect.Effect.Phase;
import com.heroidle.battle.engine.Cast.Kind;
import com.heroidle.battle.model.AreaDef;
import com.heroidle.battle.model.AreaDef.Side;
import com.heroidle.battle.model.ComboDef;
import com.heroidle.battle.model.PassiveDef;
import com.heroidle.battle.model.PassiveDef.Trigger;
import com.heroidle.battle.model.SkillDef;
import com.heroidle.battle.model.StatusDef.Flag;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Tung chiêu, nổ combo và kích hoạt nội tại. */
final class Caster {
    private final BattleContext battle;
    private final Targeting targeting;

    Caster(BattleContext battle) {
        this.battle = battle;
        this.targeting = new Targeting(battle.field(), battle.rng());
    }

    /** forced: người buộc phải nhắm, null nếu chọn theo chiêu. */
    void cast(Unit u, SkillDef skill, Kind kind, Unit forced) {
        int center = forced != null ? forced.cell : targeting.center(u, skill.area());
        if (center < 0) return;
        Cast c = aim(u, kind, skill.area(), center);
        announce(c, skill.id(), false);
        boolean combo = run(c, skill.effects());
        if (kind == Kind.SKILL) fire(u, Trigger.ON_CAST, u);
        List<Unit> hurt = c.hurt();
        if (!hurt.isEmpty()) {
            fire(u, Trigger.ON_HIT, hurt.get(0));
            if (combo) fire(u, Trigger.ON_COMBO, hurt.get(0));
            for (Unit t : hurt) fire(t, Trigger.ON_HURT, u);
            for (Unit t : c.killed()) fire(u, Trigger.ON_KILL, t);
        }
        settle();
    }

    private Cast aim(Unit u, Kind kind, AreaDef area, int center) {
        boolean attackerSide = (area.side() == Side.ALLY) == u.attacker;
        List<Integer> cells = Grid.cells(area.shape(), center);
        return new Cast(battle, u, kind, attackerSide, center, cells, Field.at(battle.field().team(attackerSide), cells));
    }

    private void announce(Cast c, String skill, boolean passive) {
        battle.log().add("CAST", "actor", c.actor().uid, "skill", skill, "passive", passive ? true : null,
                "side", c.targetSideAttacker() ? "ATTACKER" : "DEFENDER", "cells", c.cells(), "targets", c.targets().stream().map(Unit::uid).toList());
    }

    /** Trả về true nếu có combo nổ. */
    private boolean run(Cast c, List<Effect> effects) {
        boolean skillOnEnemy = c.kind() == Kind.SKILL && c.againstEnemy();
        Map<Unit, ComboDef> combos = new LinkedHashMap<>();
        if (skillOnEnemy && effects.stream().anyMatch(e -> e.phase() == Phase.DAMAGE)) {
            for (Unit t : c.targets()) {
                ComboDef combo = t.mark == null ? null : battle.data().combo(t.mark, c.actor().hero.element());
                if (combo == null) continue;
                combos.put(t, combo);
                battle.log().count("combo." + combo.id());
                battle.log().add("COMBO", "actor", c.actor().uid, "target", t.uid, "combo", combo.id(), "mark", t.mark);
                t.mark = null;
                c.comboBonus(t, combo.damageBonus());
                combo.before().forEach(e -> e.apply(c.forCombo(t, 0)));
            }
        }
        phase(c, effects, Phase.DAMAGE);
        combos.forEach((t, combo) -> combo.after().forEach(e -> e.apply(c.forCombo(t, c.dealtTo(t)))));
        phase(c, effects, Phase.NORMAL);
        phase(c, effects, Phase.MOVE);
        if (skillOnEnemy) for (Unit t : c.targets()) if (t.alive() && !combos.containsKey(t)) mark(t, c.actor().hero.element());
        return !combos.isEmpty();
    }

    private static void phase(Cast c, List<Effect> effects, Phase phase) { for (Effect e : effects) if (e.phase() == phase) e.apply(c); }

    private void mark(Unit t, String element) {
        t.mark = element;
        t.markRounds = Rules.MARK_ROUNDS;
        battle.log().add("MARK", "target", t.uid, "element", element, "rounds", t.markRounds);
    }

    // ---------------------------------------------------------------- nội tại

    void fire(Unit u, Trigger trigger, Unit cause) {
        PassiveDef p = u.hero.passive();
        if (p == null || p.trigger() != trigger || (trigger != Trigger.ON_DEATH && !u.alive()) || u.has(Flag.BLOCK_PASSIVE)) return;
        if (trigger == Trigger.HP_BELOW && u.hp >= u.maxHp * p.hpBelow()) return;
        if (!withinLimit(u, p) || !battle.roll(p.chance())) return;
        Cast c;
        if (p.area() == null) {
            c = new Cast(battle, u, Kind.REACTION, cause.attacker, cause.lastCell, List.of(cause.lastCell), List.of(cause));
        } else {
            int center = targeting.center(u, p.area());
            if (center < 0) return;
            c = aim(u, Kind.REACTION, p.area(), center);
        }
        u.passiveThisTurn++;
        u.passiveThisRound++;
        u.passiveThisBattle++;
        battle.log().count("passive");
        announce(c, p.id(), true);
        run(c, p.effects());
    }

    private boolean withinLimit(Unit u, PassiveDef p) {
        if (u.passiveTurn != battle.turn) { u.passiveTurn = battle.turn; u.passiveThisTurn = 0; }
        if (u.passiveRound != battle.round) { u.passiveRound = battle.round; u.passiveThisRound = 0; }
        return (p.perTurn() == 0 || u.passiveThisTurn < p.perTurn())
                && (p.perRound() == 0 || u.passiveThisRound < p.perRound())
                && (p.perBattle() == 0 || u.passiveThisBattle < p.perBattle());
    }

    /**
     * Xử lý dây chuyền: có người gục, máu xuống thấp. Luôn dừng, vì mỗi tướng gục tối đa hai lần
     * và nội tại HP_BELOW bắt buộc có giới hạn mỗi trận.
     */
    void settle() {
        boolean changed = true;
        while (changed) {
            changed = false;
            while (!battle.deaths().isEmpty()) {
                Unit dead = battle.deaths().poll();
                fire(dead, Trigger.ON_DEATH, dead);
                for (Unit m : battle.field().allies(dead)) if (m != dead) fire(m, Trigger.ON_ALLY_DOWN, dead);
                changed = true;
            }
            for (Unit u : battle.field().all) {
                int before = u.passiveThisBattle;
                fire(u, Trigger.HP_BELOW, u);
                changed |= u.passiveThisBattle != before;
            }
        }
    }
}
