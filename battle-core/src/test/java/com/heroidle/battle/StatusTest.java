package com.heroidle.battle;

import com.heroidle.battle.model.StatusDef;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Mỗi buff, debuff có một test chứng minh nó thay đổi trận đúng như khai báo. */
public class StatusTest extends BattleFixture {
    private static BattleReport selfBuff(String id, double value) { return duel(once(SELF, status(id, "'value':" + value + ",'rounds':3")), unit().spd(50)); }
    private static BattleReport debuffFoe(String id, double value) { return duel(once(NEAREST, status(id, "'value':" + value + ",'rounds':3")), unit().spd(50)); }

    @Test public void ATK_UP() { BattleReport r = selfBuff("ATK_UP", 0.5); assertDamage(150, hit(r, "A1", 0)); assertDamage(100, hit(r, "A1", 3)); }
    @Test public void ATK_DOWN() { assertDamage(50, hit(debuffFoe("ATK_DOWN", 0.5), "D1", 0)); }
    @Test public void MIGHT() { assertDamage(150, hit(selfBuff("MIGHT", 0.5), "A1", 0)); }
    @Test public void WEAKEN() { assertDamage(50, hit(debuffFoe("WEAKEN", 0.5), "D1", 0)); }
    @Test public void GUARD() { assertDamage(60, hit(selfBuff("GUARD", 0.4), "D1", 0)); assertDamage(30, hit(selfBuff("GUARD", 5), "D1", 0)); }
    @Test public void VULNERABLE() { assertDamage(150, hit(debuffFoe("VULNERABLE", 0.5), "A1", 0)); }
    @Test public void DEF_UP() { assertDamage(100 / 3.0, hit(duel(once(SELF, status("DEF_UP", "'value':1")).def(320), unit().spd(50)), "D1", 0)); }
    @Test public void DEF_DOWN() { assertDamage(100, hit(duel(once(NEAREST, status("DEF_DOWN", "'value':1")), dummy().def(320)), "A1", 0)); }
    @Test public void CRIT_UP() {
        BattleReport r = duel(once(SELF, status("CRIT_UP", "'value':9,'rounds':12")), dummy());
        assertTrue(events(r, "HIT", "actor", "A1", "crit", true).size() >= 5);
    }
    @Test public void CRIT_DOWN() {
        Build a = once(SELF, status("CRIT_UP", "'value':0.75,'rounds':12"));
        Build d = unit().atk(1).spd(150).skill1(1, 99, NEAREST, status("CRIT_DOWN", "'value':0.75,'rounds':12"));
        assertEquals(0, events(duel(a, d), "HIT", "actor", "A1", "crit", true).size());
    }
    @Test public void CRIT_DMG_UP() {
        BattleReport r = duel(once(SELF, status("CRIT_UP", "'value':9,'rounds':7") + "," + status("CRIT_DMG_UP", "'value':1.5,'rounds':7")), dummy());
        assertDamage(300, damage(events(r, "HIT", "actor", "A1", "crit", true).get(0)));
    }
    @Test public void SPD_UP() {
        BattleReport r = duel(unit().spd(5).skill1(1, 99, SELF, status("SPD_UP", "'value':5,'rounds':3")), dummy());
        assertEquals(List.of("D1", "A1", "A1", "D1"), values(events(r, "CAST"), "actor").subList(0, 4));
    }
    @Test public void SPD_DOWN() {
        BattleReport r = duel(unit().spd(5).skill1(1, 99, NEAREST, status("SPD_DOWN", "'value':0.9,'rounds':3")), dummy());
        assertEquals(List.of("D1", "A1", "A1", "D1"), values(events(r, "CAST"), "actor").subList(0, 4));
    }
    @Test public void HIT_UP() { assertEquals(1, stunAfter(0.01, status("HIT_UP", "'value':200"), null)); }
    @Test public void HIT_DOWN() { assertEquals(0, stunAfter(0.99, null, status("HIT_DOWN", "'value':1"))); }
    @Test public void RES_UP() {
        Build d = unit().spd(200).skill1(1, 99, SELF, status("RES_UP", "'value':1"));
        assertEquals(0, events(duel(unit().spd(100).skill1(1, 99, NEAREST, status("STUN", "'chance':0.99,'rounds':2")), d), "SKIP").size());
    }
    @Test public void RES_DOWN() { assertEquals(1, stunAfter(0.01, status("RES_DOWN", "'value':200"), null, NEAREST)); }

    /** Hiệp 1 chuẩn bị, hiệp 2 choáng với tỷ lệ cho trước; trả về số lượt đối thủ mất. */
    private static int stunAfter(double chance, String self, String onMe) { return stunAfter(chance, self, onMe, SELF); }
    private static int stunAfter(double chance, String prepare, String onMe, String area) {
        Build a = unit().spd(100).skill1(1, 99, area, prepare == null ? status("ATK_UP", "'value':0") : prepare)
                .skill2(2, 99, NEAREST, status("STUN", "'chance':" + chance + ",'rounds':1"));
        Build d = unit().spd(50);
        if (onMe != null) d.skill1(1, 99, NEAREST, onMe);
        return events(duel(a, d), "SKIP").size();
    }

    @Test public void MEND_UP() { assertEquals(200L, healed(status("MEND_UP", "'value':1"), SELF, unit().atk(500).spd(300))); }
    @Test public void HEAL_BLOCK() {
        assertEquals(50L, healed(status("ATK_UP", "'value':0"), SELF, unit().atk(500).spd(300).skill1(1, 99, NEAREST, HIT + "," + status("HEAL_BLOCK", "'value':0.5,'rounds':3"))));
    }
    private static Object healed(String first, String area, Build foe) {
        return events(duel(unit().spd(200).skill1(1, 99, area, first).skill2(2, 99, SELF, "{'type':'HEAL','ratio':1}"), foe), "HEAL").get(0).get("amount");
    }
    @Test public void DRAIN() { assertEquals(12, events(duel(unit().spd(50).skill2(1, 1, SELF, status("DRAIN", "'value':1,'rounds':9")).skill1(2, 2, NEAREST, HIT), unit()), "HEAL").size() * 2); }
    @Test public void THORNS() {
        BattleReport r = duel(once(SELF, status("THORNS", "'value':0.5,'rounds':1")), unit().spd(50));
        assertEquals(1, events(r, "HIT", "kind", "REFLECT").size());
        assertEquals(hit(r, "D1", 0) * 0.5, damage(events(r, "HIT", "kind", "REFLECT").get(0)), 1);
    }
    @Test public void MOMENTUM() {
        BattleReport r = duel(unit().passive(passive("ON_HIT", "'area':" + SELF, status("MOMENTUM", "'value':0.2,'rounds':3"))), dummy());
        assertDamage(120, hit(r, "A1", 1));
        assertDamage(200, hit(r, "A1", 6));
    }
    @Test public void KINSHIP() {
        BattleReport r = fight(List.of(once(SELF, status("KINSHIP", "'value':0.5,'rounds':3")).at(1), dummy().at(0), dummy().at(2)), List.of(dummy().at(1)));
        assertDamage(200, hit(r, "A1", 0));
    }
    @Test public void ISOLATED() {
        Build a = once(NEAREST, status("ISOLATED", "'value':1,'rounds':3"));
        assertDamage(200, hit(fight(List.of(a.at(1)), List.of(dummy().at(1), dummy().at(8))), "A1", 0));
        assertDamage(100, hit(fight(List.of(a.at(1)), List.of(dummy().at(1), dummy().at(2))), "A1", 0));
    }
    @Test public void REGEN() {
        BattleReport r = duel(once(SELF, status("REGEN", "'ratio':0.5,'rounds':2")), unit().atk(500).spd(300));
        assertEquals(List.of(50L, 50L), values(events(r, "HEAL"), "amount"));
    }
    @Test public void BURN() { stacks("BURN"); }
    @Test public void POISON() { stacks("POISON"); }
    @Test public void BLEED() { stacks("BLEED"); }
    private static void stacks(String id) {
        List<Object> d = values(events(duel(unit().skill2(1, 1, NEAREST, status(id, "'ratio':0.1,'rounds':3")), dummy()), "DOT", "status", id), "damage");
        assertEquals(List.of(10L, 20L, 30L, 40L, 50L, 50L), d.subList(0, 6));
    }
    @Test public void TIME_BOMB() {
        BattleReport r = duel(once(NEAREST, status("TIME_BOMB", "'ratio':3,'rounds':3")), dummy());
        assertEquals(List.of(300L), values(events(r, "DOT"), "damage"));
        assertEquals(3, r.events().subList(0, r.events().indexOf(events(r, "DOT").get(0))).stream().filter(e -> e.get("t").equals("ROUND")).count());
    }
    @Test public void BRACE() {
        Build push = once(NEAREST, "{'type':'MOVE','mode':'PUSH'}");
        assertEquals(0, events(duel(push, unit().spd(300).skill1(1, 99, SELF, status("BRACE", "'value':0.2"))), "MOVE").size());
    }
    @Test public void IMMUNITY() {
        BattleReport r = duel(once(NEAREST, status("BURN", "'ratio':1")), unit().spd(300).skill1(1, 99, SELF, status("IMMUNITY", "'rounds':1")));
        assertEquals(0, events(r, "DOT").size());
        assertEquals(1, events(r, "RESIST").size());
    }
    @Test public void STEALTH() {
        Build hide = unit().spd(300).skill1(1, 99, SELF, status("STEALTH", "'rounds':1"));
        BattleReport r = fight(List.of(unit().at(1)), List.of(hide.at(1), dummy().at(8)));
        assertEquals(List.of(List.of("D2"), List.of("D1")), values(events(r, "CAST", "actor", "A1"), "targets").subList(0, 2));
        assertEquals(List.of("D1"), events(duel(unit(), hide), "CAST", "actor", "A1").get(0).get("targets"), "một mình thì vẫn bị nhắm");
    }
    @Test public void UNDYING() {
        BattleReport r = duel(once(SELF, status("UNDYING", "'rounds':2")).hp(50), unit().spd(50).skill1(1, 99, NEAREST, "{'type':'DISPEL','count':9}," + HIT));
        assertEquals(List.of(1L, 1L, 0L), values(events(r, "HIT", "target", "A1"), "hp"));
    }
    @Test public void STUN() { assertEquals(1, events(duel(once(NEAREST, status("STUN", "'rounds':1")), unit().spd(50)), "SKIP").size()); }
    @Test public void FREEZE() { assertEquals(2, events(duel(once(NEAREST, status("FREEZE", "'rounds':2")).element("WATER"), unit().spd(50)), "SKIP").size()); }
    @Test public void SILENCE() { assertEquals("basic", uses(duel(once(NEAREST, status("SILENCE", "'rounds':1")), unit().spd(50).skill1(1, 5, NEAREST, HIT)), "D1").get(0)); }
    @Test public void TAUNT() {
        BattleReport r = fight(List.of(dummy().at(1), once(ALL_FOES, status("TAUNT", "'rounds':1")).at(7)), List.of(unit().spd(50).at(1)));
        assertEquals(List.of("A2"), events(r, "CAST", "actor", "D1").get(0).get("targets"));
    }
    @Test public void SEAL() {
        Build counter = unit().spd(50).passive(passive("ON_HURT", "", HIT));
        assertEquals(12, events(duel(unit(), counter), "CAST", "passive", true).size());
        assertEquals(9, events(duel(once(NEAREST, HIT + "," + status("SEAL", "'rounds':3")), counter), "CAST", "passive", true).size());
    }
    @Test public void DOOM() {
        Build healer = dummy().passive(passive("ON_ALLY_DOWN", "", "{'type':'REVIVE','hp':0.5}"));
        Build killer = unit().spd(200).skill2(1, 1, NEAREST, status("DOOM", "'rounds':3")).skill1(2, 2, NEAREST, "{'type':'DAMAGE','ratio':9}");
        assertEquals(0, events(fight(List.of(dummy().hp(100).at(1), healer.at(8)), List.of(killer.at(1))), "REVIVE", "target", "A1").size());
    }

    @Test public void goCaiGanTruocNhat() {
        Build a = unit().spd(50).skill1(1, 99, SELF, "{'type':'CLEANSE','count':1}");
        BattleReport r = duel(a, unit().spd(200).skill1(1, 99, NEAREST, status("WEAKEN", "'value':0.1,'rounds':9") + "," + status("ATK_DOWN", "'value':0.1,'rounds':9")));
        assertEquals("WEAKEN", events(r, "STATUS_REMOVE").get(0).get("status"));
    }
    @Test public void cuopBuffGiuTriSo() {
        BattleReport r = duel(unit().spd(50).skill1(1, 99, NEAREST, "{'type':'STEAL_BUFF'}"), once(SELF, status("ATK_UP", "'value':1,'rounds':5")));
        assertDamage(200, hit(r, "A1", 0));
        assertDamage(100, hit(r, "D1", 0));
    }

    @Test public void khongBuffNaoThieuTest() {
        List<String> missing = new ArrayList<>();
        for (StatusDef d : DATA.statuses().values()) {
            try { StatusTest.class.getMethod(d.id()); } catch (NoSuchMethodException e) { missing.add(d.id()); }
        }
        assertEquals(List.of(), missing, "mỗi mục trong statuses.json cần một test cùng tên");
    }
}
