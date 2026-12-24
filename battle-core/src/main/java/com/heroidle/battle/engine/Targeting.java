package com.heroidle.battle.engine;

import com.heroidle.battle.model.AreaDef;
import com.heroidle.battle.model.AreaDef.Side;
import com.heroidle.battle.model.Stat;
import com.heroidle.battle.model.StatusDef.Flag;

import java.util.Comparator;
import java.util.List;
import java.util.Random;

/** Chọn tâm vùng của chiêu. */
final class Targeting {
    private final Field field;
    private final Random rng;

    Targeting(Field field, Random rng) { this.field = field; this.rng = rng; }

    /** Trả về ô tâm, -1 nếu không còn ai để chọn. */
    int center(Unit actor, AreaDef area) {
        List<Unit> pool = candidates(actor, area.side());
        if (pool.isEmpty()) return -1;
        return switch (area.anchor()) {
            case SELF -> actor.lastCell;
            case FIXED -> area.cell();
            case NEAREST -> nearest(actor, pool).cell;
            case LOWEST_HP -> pool.stream().min(Comparator.<Unit>comparingDouble(u -> (double) u.hp / u.maxHp).thenComparingInt(u -> u.cell)).orElseThrow().cell;
            case HIGHEST_ATK -> pool.stream().max(Comparator.<Unit>comparingDouble(u -> u.stat(Stat.ATK)).thenComparingInt(u -> -u.cell)).orElseThrow().cell;
            case RANDOM -> pool.get(rng.nextInt(pool.size())).cell;
            case MOST_TARGETS -> mostTargets(pool, area);
        };
    }

    private List<Unit> candidates(Unit actor, Side side) {
        List<Unit> alive = (side == Side.ENEMY ? field.foes(actor) : field.allies(actor)).stream().filter(Unit::alive).toList();
        if (side == Side.ALLY) return alive;
        List<Unit> visible = alive.stream().filter(u -> !u.has(Flag.HIDDEN)).toList();
        return visible.isEmpty() ? alive : visible;
    }

    /** Người đứng trước nhất cùng làn; hết làn đó thì sang làn gần nhất. */
    private static Unit nearest(Unit actor, List<Unit> pool) {
        int lane = Grid.lane(actor.lastCell);
        return pool.stream().min(Comparator.<Unit>comparingInt(u -> Math.abs(Grid.lane(u.cell) - lane)).thenComparingInt(u -> u.cell)).orElseThrow();
    }

    private static int mostTargets(List<Unit> pool, AreaDef area) {
        int best = 0, hits = -1;
        for (int c = 0; c < 9; c++) {
            int n = Field.at(pool, Grid.cells(area.shape(), c)).size();
            if (n > hits) { hits = n; best = c; }
        }
        return best;
    }
}
