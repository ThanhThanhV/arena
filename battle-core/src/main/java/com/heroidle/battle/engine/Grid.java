package com.heroidle.battle.engine;

import com.heroidle.battle.model.AreaDef.Shape;

import java.util.ArrayList;
import java.util.List;

/** Hình học lưới 3×3: ô = hàng × 3 + làn, hàng 0 ở trước. */
final class Grid {
    private Grid() { }

    static int row(int c) { return c / 3; }
    static int lane(int c) { return c % 3; }
    static int dist(int a, int b) { return Math.abs(row(a) - row(b)) + Math.abs(lane(a) - lane(b)); }
    static boolean adjacent(int a, int b) { return a >= 0 && b >= 0 && dist(a, b) == 1; }

    /** BLOCK_2X2: ô tâm là góc trước-trái, tự lùi vào nếu sát mép lưới. */
    static List<Integer> cells(Shape shape, int center) {
        List<Integer> out = new ArrayList<>();
        int r = Math.min(row(center), 1), l = Math.min(lane(center), 1);
        for (int c = 0; c < 9; c++) {
            boolean in = switch (shape) {
                case CELL -> c == center;
                case ROW -> row(c) == row(center);
                case LANE -> lane(c) == lane(center);
                case CROSS -> dist(c, center) <= 1;
                case BLOCK_2X2 -> row(c) >= r && row(c) <= r + 1 && lane(c) >= l && lane(c) <= l + 1;
                case ALL -> true;
            };
            if (in) out.add(c);
        }
        return out;
    }
}
