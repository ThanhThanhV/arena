package com.heroidle.battle.engine;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/** Hai đội, vị trí và các ô đang mang hiệu ứng. */
public final class Field {
    static final class Ground {
        final String status;
        final long damage;
        int rounds;
        Ground(String status, long damage, int rounds) { this.status = status; this.damage = damage; this.rounds = rounds; }
    }

    final List<Unit> attackers = new ArrayList<>(), defenders = new ArrayList<>(), all = new ArrayList<>();
    private final Ground[] attackerGround = new Ground[9], defenderGround = new Ground[9];

    void add(Unit u) { (u.attacker ? attackers : defenders).add(u); all.add(u); }

    List<Unit> team(boolean attacker) { return attacker ? attackers : defenders; }
    List<Unit> allies(Unit u) { return team(u.attacker); }
    List<Unit> foes(Unit u) { return team(!u.attacker); }

    static boolean anyAlive(List<Unit> team) { return team.stream().anyMatch(Unit::alive); }
    boolean over() { return !anyAlive(attackers) || !anyAlive(defenders); }

    static Unit at(List<Unit> team, int cell) {
        for (Unit u : team) if (u.alive() && u.cell == cell) return u;
        return null;
    }
    static List<Unit> at(List<Unit> team, List<Integer> cells) {
        return team.stream().filter(u -> u.alive() && cells.contains(u.cell)).sorted(Comparator.comparingInt(u -> u.cell)).toList();
    }

    /** Đồng đội của u đứng liền ô với cell. */
    List<Unit> around(Unit u, int cell) {
        return allies(u).stream().filter(n -> n != u && n.alive() && Grid.adjacent(n.cell, cell)).sorted(Comparator.comparingInt(n -> n.cell)).toList();
    }

    public void cover(boolean attackerSide, List<Integer> cells, String status, long damage, int rounds) {
        for (int c : cells) (attackerSide ? attackerGround : defenderGround)[c] = new Ground(status, damage, rounds);
    }
    Ground groundUnder(Unit u) { return (u.attacker ? attackerGround : defenderGround)[u.cell]; }
    void fadeGround() {
        for (Ground[] side : List.of(attackerGround, defenderGround)) {
            for (int i = 0; i < 9; i++) if (side[i] != null && --side[i].rounds <= 0) side[i] = null;
        }
    }
}
