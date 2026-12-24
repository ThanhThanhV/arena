package com.heroidle.battle;

import com.heroidle.battle.model.PassiveDef.Trigger;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** Mỗi thời điểm kích hoạt nội tại có một test. */
public class PassiveTest extends BattleFixture {
    private static int fired(BattleReport r) { return events(r, "CAST", "passive", true).size(); }
    private static final String BUFF = status("ATK_UP", "'value':0");
    private static Build with(String trigger, String rest) { return unit().passive(passive(trigger, "'area':" + SELF + (rest.isEmpty() ? "" : "," + rest), BUFF)); }

    @Test public void BATTLE_START() { assertEquals(1, fired(duel(with("BATTLE_START", ""), dummy()))); }
    @Test public void ROUND_START() { assertEquals(12, fired(duel(with("ROUND_START", ""), dummy()))); }
    @Test public void ROUND_END() { assertEquals(12, fired(duel(with("ROUND_END", ""), dummy()))); }
    @Test public void ON_CAST() { assertEquals(4, fired(duel(with("ON_CAST", "").skill1(1, 3, NEAREST, HIT), dummy()))); }
    @Test public void ON_HIT() { assertEquals(12, fired(duel(with("ON_HIT", ""), dummy()))); }
    @Test public void ON_HURT() {
        Build counter = unit().passive(passive("ON_HURT", "", HIT));
        BattleReport r = duel(counter, counter);
        assertEquals(24, fired(r), "phản kích không kích hoạt phản kích");
        assertEquals(48, events(r, "HIT").size());
    }
    @Test public void ON_KILL() { assertEquals(2, fired(fight(List.of(with("ON_KILL", "").atk(1000).at(1)), List.of(dummy().hp(1).at(0), dummy().hp(1).at(1))))); }
    @Test public void ON_COMBO() {
        Build water = unit().element("WATER").spd(300).skill1(1, 99, NEAREST, HIT);
        assertEquals(1, fired(fight(List.of(with("ON_COMBO", "").element("LIGHT").skill1(1, 4, NEAREST, HIT).at(1), water.at(4)), List.of(dummy().at(1)))));
    }
    @Test public void ON_DEATH() {
        Build bomb = dummy().hp(1).passive(passive("ON_DEATH", "'area':" + ALL_FOES, "{'type':'DAMAGE','ratio':50}"));
        BattleReport r = fight(List.of(unit().at(1)), List.of(bomb.at(1), dummy().at(4)));
        assertEquals(1, fired(r));
        assertDamage(50, hit(r, "D1", 0));
    }
    @Test public void ON_ALLY_DOWN() { assertEquals(1, fired(fight(List.of(dummy().hp(1).at(1), with("ON_ALLY_DOWN", "").at(4)), List.of(unit().at(1))))); }
    @Test public void HP_BELOW() { assertEquals(1, fired(duel(with("HP_BELOW", "'hpBelow':0.5").hp(1000), unit()))); }
    @Test public void moiTriggerCoTestCungTen() throws Exception { for (Trigger t : Trigger.values()) PassiveTest.class.getMethod(t.name()); }

    @Test public void gioiHanTheoLuotHiepTran() {
        List<BattleSlot> three = List.of(unit().at(1), unit().at(4), unit().at(7));
        assertEquals(36, fired(fight(List.of(with("ON_HURT", "").at(1)), three)));
        assertEquals(12, fired(fight(List.of(with("ON_HURT", "'perRound':1").at(1)), three)));
        assertEquals(5, fired(fight(List.of(with("ON_HURT", "'perBattle':5").at(1)), three)));
        assertEquals(36, fired(fight(List.of(with("ON_HURT", "'perTurn':1").at(1)), three)));
    }
}
