package com.heroidle.battle;

import com.heroidle.battle.model.ComboDef;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

public class ComboTest extends BattleFixture {
    /** A1 để dấu, A2 đánh 3 đòn vào mục tiêu có khiên và buff, đứng giữa 3 đồng đội. */
    private static BattleReport combo(String mark, String by) {
        Build first = unit().element(mark).spd(300).skill1(1, 99, NEAREST, HIT);
        Build second = unit().element(by).spd(200).skill1(1, 99, NEAREST, "{'type':'DAMAGE','ratio':1,'hits':3}");
        Build target = unit().element(by).atk(1).spd(400).skill1(1, 99, SELF, "{'type':'SHIELD','ratio':50000,'rounds':9}," + status("RES_UP", "'value':0,'rounds':9"));
        Build near = dummy().element(by);
        BattleReport r = fight(List.of(first.at(1), second.at(4)), List.of(target.at(1), near.at(0), near.at(2), near.at(4)));
        assertEquals(1, events(r, "COMBO").size(), "nổ đúng một lần dù đánh nhiều đòn");
        return r;
    }

    @Test public void CONDUCT() { assertEquals(2, events(combo("WATER", "LIGHT"), "HIT", "kind", "SHARED").size()); }
    @Test public void WILDFIRE() { assertEquals(4, events(combo("WOOD", "FIRE"), "STATUS_ADD", "status", "BURN").size()); }
    @Test public void THERMAL() { assertDamage(150, hit(combo("FIRE", "WATER"), "A2", 0)); }
    @Test public void ROOT() { assertEquals(1, events(combo("WATER", "WOOD"), "STATUS_ADD", "status", "SPD_DOWN").size()); }
    @Test public void PURIFY() {
        BattleReport r = combo("DARK", "LIGHT");
        assertEquals(0L, events(r, "HIT", "actor", "A2").get(0).get("shield"));
        assertEquals(1, events(r, "STATUS_REMOVE", "status", "RES_UP").size());
    }
    @Test public void DEVOUR() {
        Build light = unit().element("LIGHT").spd(300).skill1(1, 99, NEAREST, HIT);
        Build dark = unit().element("DARK").spd(200).skill1(1, 99, NEAREST, HIT);
        BattleReport r = fight(List.of(dark.at(1), light.at(4)), List.of(unit().atk(500).spd(400).at(1)));
        assertEquals(hit(r, "A1", 0) * 0.3, (Long) events(r, "HEAL").get(0).get("amount"), 1);
    }
    @Test public void moiComboCoTestCungTen() throws Exception { for (ComboDef c : DATA.combos()) ComboTest.class.getMethod(c.id()); }

    @Test public void danhThuongKhongDeDauVaKhongNo() {
        Build water = unit().element("WATER").spd(300), light = unit().element("LIGHT").spd(200);
        assertEquals(0, events(fight(List.of(water.at(1), light.skill1(1, 99, NEAREST, HIT).at(4)), List.of(dummy().at(1))), "COMBO").size());
        assertEquals(0, events(fight(List.of(unit().element("WATER").spd(300).skill1(1, 99, NEAREST, HIT).at(1), unit().element("LIGHT").at(4)), List.of(dummy().at(1))), "COMBO").size());
    }
    @Test public void dauHetSauHaiHiep() {
        Build water = unit().element("WATER").spd(300).skill1(1, 99, NEAREST, HIT);
        assertEquals(1, events(fight(List.of(water.at(1), unit().element("LIGHT").skill1(2, 99, NEAREST, HIT).at(4)), List.of(dummy().at(1))), "COMBO").size());
        assertEquals(0, events(fight(List.of(water.at(1), unit().element("LIGHT").skill1(3, 99, NEAREST, HIT).at(4)), List.of(dummy().at(1))), "COMBO").size());
    }
}
