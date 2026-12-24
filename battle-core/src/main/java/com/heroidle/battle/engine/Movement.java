package com.heroidle.battle.engine;

import com.heroidle.battle.Rules;
import com.heroidle.battle.effect.MoveEffect;
import com.heroidle.battle.model.StatusDef.Flag;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Dời chỗ và đưa tướng về ô gốc. */
public final class Movement {
    private final BattleContext battle;

    Movement(BattleContext battle) { this.battle = battle; }

    private boolean movable(Unit t) { return t.alive() && !t.has(Flag.BLOCK_MOVE) && t.movedRound != battle.round(); }

    public void move(Cast cast, MoveEffect e) {
        List<Unit> team = battle.field().team(cast.targetSideAttacker());
        switch (e.mode()) {
            case PUSH -> step(cast, e, team, 3);
            case PULL -> step(cast, e, team, -3);
            case SWAP -> { if (battle.roll(e.chance())) relocate(swap(team, cast.center()), e); }
            case GATHER -> { if (battle.roll(e.chance())) gather(cast, e, team); }
            case FLIP_ROWS -> { if (battle.roll(e.chance())) relocate(flipRows(team), e); }
            case SHUFFLE -> { if (battle.roll(e.chance())) relocate(shuffle(team), e); }
        }
    }

    private void step(Cast cast, MoveEffect e, List<Unit> team, int delta) {
        // Người đi trước theo hướng dời xét trước, để nhường ô cho người phía sau
        List<Unit> order = new ArrayList<>(cast.targets());
        order.sort(Comparator.comparingInt(t -> -Integer.signum(delta) * t.cell));
        for (Unit t : order) {
            if (!movable(t) || !battle.roll(e.chance())) continue;
            int dest = t.cell + delta;
            if (dest >= 0 && dest < 9 && Field.at(team, dest) == null) relocate(Map.of(t, dest), e);
            else if (cast.againstEnemy()) battle.combat().flat(cast, t, Math.round(cast.dealtTo(t) * Rules.BLOCKED_PUSH_BONUS), "BLOCKED");
        }
    }

    private Map<Unit, Integer> swap(List<Unit> team, int center) {
        Unit a = Field.at(team, center);
        if (a == null || !movable(a)) return Map.of();
        Unit b = team.stream().filter(t -> t != a && movable(t))
                .max(Comparator.<Unit>comparingInt(t -> Grid.row(t.cell)).thenComparingInt(t -> -t.cell)).orElse(null);
        return b == null ? Map.of() : pair(a, b.cell, b, a.cell);
    }

    private Map<Unit, Integer> flipRows(List<Unit> team) {
        Map<Unit, Integer> to = new LinkedHashMap<>();
        for (int lane = 0; lane < 3; lane++) {
            Unit front = Field.at(team, lane), back = Field.at(team, lane + 6);
            if (front != null && !movable(front) || back != null && !movable(back)) continue;
            to.putAll(pair(front, lane + 6, back, lane));
        }
        return to;
    }

    private Map<Unit, Integer> shuffle(List<Unit> team) {
        List<Unit> moving = team.stream().filter(this::movable).toList();
        List<Integer> free = new ArrayList<>();
        for (int c = 0; c < 9; c++) {
            Unit o = Field.at(team, c);
            if (o == null || moving.contains(o)) free.add(c);
        }
        Collections.shuffle(free, battle.rng());
        Map<Unit, Integer> to = new LinkedHashMap<>();
        for (int i = 0; i < moving.size(); i++) if (moving.get(i).cell != free.get(i)) to.put(moving.get(i), free.get(i));
        return to;
    }

    private void gather(Cast cast, MoveEffect e, List<Unit> team) {
        int center = cast.center();
        List<Unit> order = cast.targets().stream().filter(t -> movable(t) && t.cell != center)
                .sorted(Comparator.<Unit>comparingInt(t -> Grid.dist(t.cell, center)).thenComparingInt(t -> t.cell)).toList();
        for (Unit t : order) {
            int best = t.cell;
            for (int c = 0; c < 9; c++) if (Field.at(team, c) == null && Grid.dist(c, center) < Grid.dist(best, center)) best = c;
            if (best != t.cell) relocate(Map.of(t, best), e);
        }
    }

    private static Map<Unit, Integer> pair(Unit a, int aTo, Unit b, int bTo) {
        Map<Unit, Integer> to = new LinkedHashMap<>();
        if (a != null) to.put(a, aTo);
        if (b != null) to.put(b, bTo);
        return to;
    }

    private void relocate(Map<Unit, Integer> to, MoveEffect e) {
        Map<Unit, Integer> from = new LinkedHashMap<>();
        to.forEach((t, cell) -> { from.put(t, t.cell); stand(t, cell); });
        to.forEach((t, cell) -> {
            t.movedRound = battle.round();
            t.displaced = cell == t.home ? 0 : Math.max(t.displaced, e.rounds());
            battle.log().count("move." + e.mode());
            battle.log().add("MOVE", "target", t.uid, "from", from.get(t), "to", cell, "by", e.mode().name(), "rounds", t.displaced);
        });
    }

    private static void stand(Unit t, int cell) { t.cell = cell; t.lastCell = cell; }

    /** Hết hạn thì về ô gốc. Ô gốc đang có đồng đội, chắc chắn cũng đang bị dời, thì hai người đổi chỗ. */
    void returnHome(List<Unit> team) {
        List<Unit> due = new ArrayList<>();
        for (Unit t : team) if (t.alive() && t.displaced > 0 && --t.displaced == 0) due.add(t);
        due.sort(Comparator.comparingInt(t -> t.home));
        for (Unit t : due) {
            if (t.cell == t.home) continue;
            int from = t.cell;
            Unit other = Field.at(team, t.home);
            stand(t, t.home);
            if (other != null) {
                stand(other, from);
                if (from == other.home) other.displaced = 0;
                battle.log().count("returnSwap");
            }
            battle.log().add("MOVE_RESET", "target", t.uid, "from", from, "to", t.home, "swappedWith", other == null ? null : other.uid);
        }
    }

    /** Đứng ở ô gốc; ô gốc có người thì đứng ô trống gần nhất đến cuối hiệp. */
    void placeRevived(Unit t) {
        List<Unit> team = battle.field().allies(t);
        int best = -1;
        for (int c = 0; c < 9; c++) {
            Unit o = Field.at(team, c);
            if ((o == null || o == t) && (best < 0 || Grid.dist(c, t.home) < Grid.dist(best, t.home))) best = c;
        }
        stand(t, best);
        t.displaced = best == t.home ? 0 : 1;
    }
}
