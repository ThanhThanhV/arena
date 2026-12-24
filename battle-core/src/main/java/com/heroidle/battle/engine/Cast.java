package com.heroidle.battle.engine;

import com.heroidle.battle.effect.Scope;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Một lần tung chiêu: ai tung, trúng ai, gây bao nhiêu. Hiệu ứng chỉ tương tác với trận qua đối tượng này. */
public final class Cast {
    enum Kind { BASIC, SKILL, REACTION }

    private final BattleContext battle;
    private final Unit actor;
    private final Kind kind;
    private final boolean targetSideAttacker;
    private final int center;
    private final List<Integer> cells;
    private final List<Unit> targets;
    private final Map<Unit, Integer> origin = new HashMap<>();
    private final Map<Unit, Long> hurt;
    private final List<Unit> killed;
    private final Map<Unit, Double> comboBonus = new HashMap<>();
    private final boolean actorWasAlive;
    private long dealt;

    Cast(BattleContext battle, Unit actor, Kind kind, boolean targetSideAttacker, int center, List<Integer> cells, List<Unit> targets) {
        this(battle, actor, kind, targetSideAttacker, center, cells, targets, new LinkedHashMap<>(), new ArrayList<>());
    }

    private Cast(BattleContext battle, Unit actor, Kind kind, boolean targetSideAttacker, int center, List<Integer> cells, List<Unit> targets,
                 Map<Unit, Long> hurt, List<Unit> killed) {
        this.battle = battle;
        this.actor = actor;
        this.kind = kind;
        this.targetSideAttacker = targetSideAttacker;
        this.center = center;
        this.cells = List.copyOf(cells);
        this.targets = List.copyOf(targets);
        this.hurt = hurt;
        this.killed = killed;
        this.actorWasAlive = actor.alive();
        for (Unit t : targets) origin.put(t, t.lastCell);
    }

    /** Phần combo trên một mục tiêu; sát thương và người gục vẫn tính chung cho chiêu gốc. */
    Cast forCombo(Unit target, long dealt) {
        Cast c = new Cast(battle, actor, Kind.REACTION, targetSideAttacker, origin.get(target), List.of(origin.get(target)), List.of(target), hurt, killed);
        c.dealt = dealt;
        return c;
    }

    public BattleContext battle() { return battle; }
    public Unit actor() { return actor; }
    public List<Unit> targets() { return targets; }
    public List<Integer> cells() { return cells; }
    /** Vùng chiêu nằm trên lưới của bên tấn công hay không. */
    public boolean targetSideAttacker() { return targetSideAttacker; }
    /** Sát thương làm gốc cho hiệu ứng chia sẻ trong combo. */
    public long dealt() { return dealt; }
    public long dealtTo(Unit u) { return hurt.getOrDefault(u, 0L); }

    /** Người tung gục giữa chừng, ví dụ vì phản thương. Nội tại ON_DEATH của người đã gục thì không tính. */
    public boolean interrupted() { return actorWasAlive && !actor.alive(); }

    /** Người đứng cạnh mục tiêu, theo chỗ đứng lúc chiêu bắt đầu, kể cả khi mục tiêu đã gục. */
    public List<Unit> around(Unit target) { return battle.field().around(target, origin.get(target)); }

    /** Những người còn sống mà hiệu ứng áp lên. */
    public List<Unit> recipients(Scope scope) {
        Set<Unit> out = new LinkedHashSet<>();
        switch (scope) {
            case SELF -> out.add(actor);
            case TARGETS -> out.addAll(targets);
            case AROUND -> targets.forEach(t -> out.addAll(around(t)));
        }
        out.removeIf(u -> !u.alive());
        return List.copyOf(out);
    }

    Kind kind() { return kind; }
    int center() { return center; }
    boolean againstEnemy() { return targetSideAttacker != actor.attacker; }
    double comboBonus(Unit u) { return comboBonus.getOrDefault(u, 0.0); }
    void comboBonus(Unit u, double bonus) { comboBonus.put(u, bonus); }
    void recordHurt(Unit u, long amount) { hurt.merge(u, amount, Long::sum); }
    void recordKill(Unit u) { killed.add(u); }
    List<Unit> hurt() { return List.copyOf(hurt.keySet()); }
    List<Unit> killed() { return List.copyOf(killed); }
}
