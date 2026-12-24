package com.heroidle.battle;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Công thức sát thương, khiên, hồi máu, hồi sinh. */
public class DamageTest extends BattleFixture {
    @Test public void viDuTrongThietKe() {
        BattleSlot a = new BattleSlot(unit().atk(120 / 1.72).skill1(1, 99, NEAREST, "{'type':'DAMAGE','ratio':1.8}").hero(), 1, 10);
        BattleSlot d = dummy().element("WOOD").def(60).at(1);
        double sum = 0;
        for (int seed = 0; seed < 400; seed++) sum += hit(SIM.simulate(List.of(a), List.of(d), seed), "A1", 0);
        assertEquals(231.4, sum / 400, 2);
    }
    @Test public void tuHiep8SatThuongTangDan() {
        BattleReport r = duel(unit().atk(1000), dummy());
        assertDamage(1000, hit(r, "A1", 6));
        assertDamage(1150, hit(r, "A1", 7));
        assertDamage(1750, hit(r, "A1", 11));
    }
    @Test public void xuyenThu() {
        assertDamage(50, hit(duel(once(NEAREST, HIT), dummy().def(320)), "A1", 0));
        assertDamage(100, hit(duel(once(NEAREST, "{'type':'DAMAGE','ratio':1,'pierce':1}"), dummy().def(320)), "A1", 0));
    }
    @Test public void ketLieuKhiMauThap() {
        BattleReport r = duel(unit().skill2(1, 1, NEAREST, "{'type':'DAMAGE','ratio':1,'execute':{'below':0.5,'bonus':1}}"), dummy().hp(1000));
        assertDamage(100, hit(r, "A1", 0));
        assertDamage(200, hit(r, "A1", 6));
    }
    @Test public void hutMau() {
        BattleReport r = duel(unit().spd(5).skill1(1, 99, NEAREST, "{'type':'DAMAGE','ratio':1,'lifesteal':0.5}"), unit().atk(200));
        assertEquals(hit(r, "A1", 0) * 0.5, (Long) events(r, "HEAL").get(0).get("amount"), 1);
    }
    @Test public void lanSangNguoiDungCanhNgoaiVung() {
        BattleReport r = fight(List.of(once(NEAREST, "{'type':'DAMAGE','ratio':1,'splash':0.5}").at(1)), List.of(dummy().at(1), dummy().at(0), dummy().at(8)));
        assertEquals(List.of("D2"), values(events(r, "HIT", "kind", "SPLASH"), "target"));
    }
    @Test public void khienDoTruocVaHetHan() {
        BattleReport r = duel(once(SELF, "{'type':'SHIELD','ratio':3,'rounds':2}"), unit().spd(50));
        List<Object> hp = values(events(r, "HIT", "actor", "D1"), "hp");
        assertEquals(100000L, hp.get(1));
        assertTrue((Long) hp.get(2) < 100000L);
    }
    @Test public void phaKhienTruocKhiDanh() {
        BattleReport r = duel(unit().spd(50).skill1(1, 99, NEAREST, HIT + ",{'type':'BREAK_SHIELD'}").skill2(2, 99, NEAREST, "{'type':'BREAK_SHIELD'}," + HIT),
                once(SELF, "{'type':'SHIELD','ratio':9,'rounds':5}"));
        assertTrue((Long) events(r, "HIT", "actor", "A1").get(0).get("shield") > 0, "khai báo sau thì vỡ sau");
        assertEquals(0L, events(r, "HIT", "actor", "A1").get(1).get("shield"));
    }
    @Test public void hoiMau() {
        BattleReport r = duel(once(SELF, "{'type':'HEAL','ratio':1}"), unit().atk(500).spd(300));
        assertEquals(100L, events(r, "HEAL").get(0).get("amount"));
    }
    @Test public void hoiSinhMotLanMoiTuong() {
        Build healer = dummy().passive(passive("ON_ALLY_DOWN", "", "{'type':'REVIVE','hp':0.5}"));
        BattleReport r = fight(List.of(dummy().hp(100).at(1), healer.at(7), healer.at(8)), List.of(unit().atk(1000).at(1)));
        assertEquals(List.of(50L), values(events(r, "REVIVE"), "hp"));
        assertEquals(2, events(r, "DEATH", "target", "A1").size());
    }
    @Test public void oChayTinhTheoChoDangDung() {
        BattleReport r = fight(List.of(once(NEAREST, "{'type':'GROUND','status':'BURN','ratio':0.5,'rounds':2}").at(1)), List.of(dummy().at(1), dummy().at(4)));
        assertEquals(List.of("D1", "D1"), values(events(r, "DOT", "from", "GROUND"), "target"));
        assertEquals(List.of(50L, 50L), values(events(r, "DOT"), "damage"));
    }
}
