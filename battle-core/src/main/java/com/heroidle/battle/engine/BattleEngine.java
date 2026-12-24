package com.heroidle.battle.engine;

import com.heroidle.battle.BattleReport;
import com.heroidle.battle.BattleSlot;
import com.heroidle.battle.Rules;
import com.heroidle.battle.engine.Cast.Kind;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.PassiveDef.Trigger;
import com.heroidle.battle.model.SkillDef;
import com.heroidle.battle.model.Stat;
import com.heroidle.battle.model.StatusDef.Flag;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Vòng đời một trận: hiệp, thứ tự, lượt đánh, cuối hiệp. Mỗi trận một đối tượng. */
public final class BattleEngine {
    private final BattleContext battle;
    private final Field field;
    private final Caster caster;
    private final long seed;

    public BattleEngine(BattleData data, List<BattleSlot> attackers, List<BattleSlot> defenders, long seed) {
        this.seed = seed;
        this.battle = new BattleContext(data, seed);
        this.field = battle.field();
        this.caster = new Caster(battle);
        enlist(attackers, true);
        enlist(defenders, false);
    }

    private void enlist(List<BattleSlot> team, boolean attacker) {
        for (int i = 0; i < team.size(); i++) {
            BattleSlot s = team.get(i);
            field.add(new Unit((attacker ? "A" : "D") + (i + 1), s.hero(), attacker, s.level(), s.cell(), field));
        }
    }

    public BattleReport run() {
        List<Map<String, Object>> units = field.all.stream().map(BattleEngine::describe).toList();
        int last = 0;
        while (!field.over() && last < Rules.MAX_ROUNDS) round(++last);
        boolean win = Field.anyAlive(field.attackers) && !Field.anyAlive(field.defenders);
        battle.log().add("END", "round", last, "winner", win ? "ATTACKER" : "DEFENDER");
        Map<String, Long> hp = new LinkedHashMap<>();
        for (Unit u : field.all) hp.put(u.uid, u.hp);
        return new BattleReport(win, last, seed, units, battle.log().events(), hp, battle.log().counters());
    }

    private static Map<String, Object> describe(Unit u) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("uid", u.uid);
        m.put("heroId", u.hero.id());
        m.put("level", u.level);
        m.put("cell", u.home);
        m.put("maxHp", u.maxHp);
        m.put("hp", u.hp);
        return m;
    }

    private void round(int number) {
        battle.round = number;
        battle.turn++;
        battle.log().add("ROUND", "round", number);
        if (number == 1) announce(Trigger.BATTLE_START);
        announce(Trigger.ROUND_START);
        for (Unit u : order()) {
            if (field.over()) return;
            if (u.alive()) turn(u);
        }
        if (!field.over()) endRound();
    }

    private void announce(Trigger trigger) {
        for (Unit u : order()) caster.fire(u, trigger, u);
        caster.settle();
    }

    /** Tốc Độ chốt ở đầu hiệp; bằng nhau thì bên tấn công trước, rồi đến ô nhỏ hơn. */
    private List<Unit> order() {
        Map<Unit, Double> speed = new LinkedHashMap<>();
        for (Unit u : field.all) if (u.alive()) speed.put(u, u.stat(Stat.SPD));
        List<Unit> l = new ArrayList<>(speed.keySet());
        l.sort(Comparator.<Unit>comparingDouble(u -> -speed.get(u)).thenComparing(u -> !u.attacker).thenComparingInt(u -> u.cell));
        return l;
    }

    private void turn(Unit u) {
        battle.current = u;
        do {
            battle.extraTurn = false;
            battle.turn++;
            act(u);
        } while (battle.extraTurn && u.alive() && !field.over());
        battle.current = null;
    }

    private void act(Unit u) {
        boolean ready1 = battle.round >= u.nextSkill1, ready2 = battle.round >= u.nextSkill2;
        if (u.has(Flag.SKIP_TURN)) {
            u.lostTurn = true;
            SkillDef lost = ready1 ? useSkill1(u) : ready2 ? useSkill2(u) : null;
            if (lost != null) battle.log().count("skillLost");
            battle.log().add("SKIP", "actor", u.uid, "lostSkill", lost == null ? null : lost.id());
            return;
        }
        if (u.has(Flag.BASIC_ONLY) || !ready1 && !ready2) {
            Unit forced = u.sourceOf(Flag.FORCED_TARGET);
            caster.cast(u, u.hero.basic(), Kind.BASIC, forced != null && forced.alive() ? forced : null);
        } else {
            caster.cast(u, ready1 ? useSkill1(u) : useSkill2(u), Kind.SKILL, null);
        }
    }

    private SkillDef useSkill1(Unit u) { u.nextSkill1 = battle.round + u.hero.skill1().cycle(); return u.hero.skill1(); }
    private SkillDef useSkill2(Unit u) { u.nextSkill2 = battle.round + u.hero.skill2().cycle(); return u.hero.skill2(); }

    private void endRound() {
        announce(Trigger.ROUND_END);
        for (Unit u : field.all) {
            battle.statuses().tickDamage(u);
            Field.Ground g = u.alive() ? field.groundUnder(u) : null;
            if (g != null) battle.combat().tick(u, g.status, "GROUND", g.damage);
        }
        for (Unit u : field.all) battle.statuses().tickHeal(u);
        for (Unit u : field.all) {
            if (!u.alive()) continue;
            battle.statuses().expire(u);
            battle.combat().fadeShield(u);
            if (u.mark != null && --u.markRounds <= 0) {
                battle.log().add("MARK", "target", u.uid, "element", u.mark, "rounds", 0);
                u.mark = null;
            }
        }
        field.fadeGround();
        caster.settle();
        battle.movement().returnHome(field.attackers);
        battle.movement().returnHome(field.defenders);
    }
}
