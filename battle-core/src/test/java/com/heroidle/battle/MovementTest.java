package com.heroidle.battle;

import org.junit.jupiter.api.Test;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

public class MovementTest extends BattleFixture {
    private static final List<BattleSlot> TEAM = List.of(dummy().at(0), dummy().at(2), dummy().at(7), dummy().at(8));
    private static String move(String mode, int rounds) { return "{'type':'MOVE','mode':'" + mode + "','rounds':" + rounds + "}"; }
    private static BattleReport moveAll(String mode) { return fight(List.of(once(ALL_FOES, move(mode, 2)).at(1)), TEAM); }

    @Test public void dayHaiHiepRoiVeOGoc() {
        BattleReport r = duel(once(NEAREST, move("PUSH", 2)), dummy());
        assertEquals(4, events(r, "MOVE").get(0).get("to"));
        int reset = r.events().indexOf(events(r, "MOVE_RESET").get(0));
        assertEquals(2, r.events().subList(0, reset).stream().filter(e -> e.get("t").equals("ROUND")).count());
    }
    @Test public void hetChoThiChiuThemSatThuong() {
        BattleReport r = fight(List.of(once(NEAREST, HIT + "," + move("PUSH", 2)).at(1)), List.of(dummy().at(1), dummy().at(4)));
        assertEquals(0, events(r, "MOVE").size());
        assertEquals(hit(r, "A1", 0) * 0.2, damage(events(r, "HIT", "kind", "BLOCKED").get(0)), 1);
    }
    @Test public void keoLenMotHang() { assertEquals(List.of(4, 5), values(events(moveAll("PULL"), "MOVE"), "to")); }
    @Test public void doiChoVoiNguoiDungSauNhat() {
        assertEquals(List.of(7, 0), values(events(fight(List.of(once(NEAREST, move("SWAP", 2)).at(0)), TEAM), "MOVE"), "to"));
    }
    @Test public void gomVaoTam() { assertEquals(4, events(moveAll("GATHER"), "MOVE").get(0).get("to")); }
    @Test public void daoHang() { assertEquals(Set.of(6, 8, 1, 2), new HashSet<>(values(events(moveAll("FLIP_ROWS"), "MOVE"), "to"))); }
    @Test public void xaoNgauNhien() { assertFalse(events(moveAll("SHUFFLE"), "MOVE").isEmpty()); }
    @Test public void moiHiepDoiToiDaMotLan() {
        Build push = once(NEAREST, move("PUSH", 2));
        assertEquals(1, events(fight(List.of(push.at(1), push.at(4)), List.of(dummy().at(1))), "MOVE").size());
    }
    /** D1 về nhà khi D2 đang đứng ở đó: hai người đổi chỗ, D2 giữ thời hạn rồi tự về sau. */
    @Test public void veNhaMaCoNguoiThiDoiCho() {
        // Hiệp 1: D1 (ô 1) bị đẩy xuống ô 4 trong 3 hiệp. Hiệp 2: đảo hàng đưa D2 (ô 7) lên ô 1 trong 3 hiệp.
        BattleReport r = fight(List.of(once(NEAREST, move("PUSH", 3)).at(1), unit().skill1(2, 99, ALL_FOES, move("FLIP_ROWS", 3)).at(4)),
                List.of(dummy().at(1), dummy().at(7)));
        var resets = events(r, "MOVE_RESET");
        assertEquals(List.of("D1", "D2"), values(resets, "target"));
        assertEquals("D2", resets.get(0).get("swappedWith"));
        assertEquals(List.of(4, 7), List.of(resets.get(1).get("from"), resets.get(1).get("to")));
    }
}
