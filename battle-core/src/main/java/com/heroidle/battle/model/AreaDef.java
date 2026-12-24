package com.heroidle.battle.model;

import com.heroidle.battle.support.Params;

/** Vùng tác dụng: phe nào, hình gì, lấy tâm ở đâu. */
public record AreaDef(Side side, Shape shape, Anchor anchor, int cell) {
    public enum Side { ENEMY, ALLY }
    public enum Shape { CELL, ROW, LANE, CROSS, BLOCK_2X2, ALL }
    public enum Anchor { NEAREST, LOWEST_HP, HIGHEST_ATK, MOST_TARGETS, RANDOM, FIXED, SELF }

    static AreaDef parse(Params p) {
        AreaDef a = new AreaDef(p.choice("side", Side.class), p.choice("shape", Shape.class),
                p.choice("anchor", Anchor.class), p.integer("cell", 4, 0));
        if (a.cell > 8) throw p.error("'cell' phải từ 0 đến 8");
        if (a.side == Side.ENEMY && a.anchor == Anchor.SELF) throw p.error("SELF chỉ dùng với phe ALLY");
        if (a.side == Side.ALLY && a.anchor == Anchor.NEAREST) throw p.error("NEAREST chỉ dùng với phe ENEMY");
        p.done();
        return a;
    }
}
