package com.heroidle.battle;

import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Dựng lại trận chỉ từ biên bản như client sẽ làm, rồi so với kết quả thật. */
final class Replay {
    private Replay() { }

    static void verify(BattleReport r) {
        Map<String, Long> hp = new HashMap<>();
        Map<String, Integer> cell = new HashMap<>();
        for (var u : r.units()) {
            hp.put((String) u.get("uid"), (Long) u.get("hp"));
            cell.put((String) u.get("uid"), (Integer) u.get("cell"));
        }
        for (int i = 0; i < r.events().size(); i++) {
            var e = r.events().get(i);
            String t = (String) e.get("target");
            if (e.get("hp") instanceof Long h) { assertTrue(h >= 0); hp.put(t, h); }
            switch ((String) e.get("t")) {
                case "MOVE", "MOVE_RESET" -> {
                    assertEquals(cell.get(t), e.get("from"));
                    cell.put(t, (Integer) e.get("to"));
                    if (e.get("swappedWith") != null) cell.put((String) e.get("swappedWith"), (Integer) e.get("from"));
                }
                case "REVIVE" -> cell.put(t, (Integer) e.get("cell"));
                case "DEATH" -> { assertEquals(Long.valueOf(0), hp.get(t)); cell.remove(t); }
                default -> { }
            }
            // Các MOVE của cùng một chiêu xảy ra đồng thời nên chỉ kiểm tra sau cái cuối
            boolean moving = e.get("t").equals("MOVE") && i + 1 < r.events().size() && r.events().get(i + 1).get("t").equals("MOVE");
            if (!moving) for (String side : List.of("A", "D")) {
                List<Integer> cells = cell.entrySet().stream().filter(x -> x.getKey().startsWith(side)).map(Map.Entry::getValue).toList();
                assertEquals(cells.size(), new HashSet<>(cells).size(), "hai tướng chung ô");
            }
        }
        assertEquals(r.finalHp(), hp);
    }
}
