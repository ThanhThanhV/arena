package com.heroidle.battle;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

/** Thứ tự đánh, lịch chiêu, khống chế. */
public class TurnTest extends BattleFixture {
    /** C1 khởi động 1 chu kỳ 3; C2 khởi động 2 chu kỳ 4. */
    private static Build tester() { return unit().atk(1).spd(50).skill1(1, 3, NEAREST, HIT).skill2(2, 4, NEAREST, HIT); }
    private static Build control(double spd, int start, String id, int rounds) {
        return unit().atk(1).spd(spd).skill1(start, 99, NEAREST, status(id, "'rounds':" + rounds));
    }

    @Test public void lichChieuDungBangThietKe() {
        assertEquals(List.of("s1", "s2", "basic", "s1", "basic", "s2", "s1", "basic", "basic", "s1", "s2", "basic"), uses(duel(tester(), dummy()), "A1"));
    }
    @Test public void choangDungLuotThiMatChieuVaHoiLaiTuDau() {
        BattleReport r = duel(tester(), control(200, 4, "STUN", 1));
        assertEquals(List.of("s1", "s2", "basic", "SKIP", "basic", "s2", "s1"), uses(r, "A1").subList(0, 7));
        assertEquals("s1", events(r, "SKIP").get(0).get("lostSkill"));
    }
    @Test public void choangKhiCaHaiSanSangChiMatC1() {
        assertEquals(List.of("SKIP", "s2", "basic"), uses(duel(tester(), control(200, 10, "STUN", 1)), "A1").subList(9, 12));
    }
    @Test public void choangMotHiepMaChamHonMucTieuThiTruot() {
        assertEquals(List.of("s1", "s2", "basic"), uses(duel(tester(), control(5, 1, "STUN", 1)), "A1").subList(0, 3));
    }
    @Test public void choangHaiHiepMaChamHonThiMatLuotHiepSau() {
        assertEquals(List.of("s1", "SKIP", "basic"), uses(duel(tester(), control(5, 1, "STUN", 2)), "A1").subList(0, 3));
    }
    @Test public void choangTruotKhongTangMienChoang() {
        BattleReport r = fight(List.of(tester().at(1)), List.of(control(5, 1, "STUN", 1).at(1), control(200, 2, "STUN", 1).at(4)));
        assertEquals(List.of("s1", "SKIP", "basic"), uses(r, "A1").subList(0, 3));
    }
    @Test public void matLuotXongThiMienChoangMotHiep() {
        String stun = status("STUN", "'rounds':1");
        BattleReport r = duel(tester(), unit().atk(1).spd(200).skill1(1, 2, NEAREST, stun).skill2(2, 2, NEAREST, stun));
        assertEquals(6, events(r, "SKIP").size());
        assertEquals(6, events(r, "RESIST").size());
    }
    @Test public void camLangChiDanhThuongVaGiuChieu() {
        assertEquals(List.of("basic", "s1", "s2"), uses(duel(tester(), control(200, 4, "SILENCE", 1)), "A1").subList(3, 6));
    }
    @Test public void khieuKhichEpDanhNguoiKhieuKhich() {
        BattleReport r = fight(List.of(tester().at(1)), List.of(dummy().at(1), control(200, 1, "TAUNT", 2).at(7)));
        assertEquals(List.of(List.of("D2"), List.of("D2"), List.of("D1")), values(events(r, "CAST", "actor", "A1"), "targets").subList(0, 3));
    }
    @Test public void dongBangTanKhiTrungHeLua() {
        BattleReport kept = duel(tester(), control(200, 1, "FREEZE", 3).element("WATER"));
        assertEquals(3, events(kept, "SKIP").size());
        BattleReport melted = fight(List.of(tester().at(1)), List.of(control(200, 1, "FREEZE", 3).element("WATER").at(1), unit().atk(1).spd(150).at(4)));
        assertEquals(0, events(melted, "SKIP").size());
    }
    @Test public void doiHoiChieu() {
        String push = "{'type':'COOLDOWN','turns':2}", pull = "{'type':'COOLDOWN','turns':-1}", allies = "{'side':'ALLY','shape':'ALL','anchor':'FIXED'}";
        assertEquals(List.of("basic", "basic", "s1", "s2"), uses(duel(tester(), unit().atk(1).spd(200).skill1(1, 99, NEAREST, push)), "A1").subList(0, 4));
        BattleReport faster = fight(List.of(tester().at(1), unit().skill1(2, 99, allies, pull).at(4)), List.of(dummy().at(1)));
        assertEquals("s1", uses(faster, "A1").get(2));
    }
    @Test public void danhThemLuotToiDaMotLanMoiHiep() {
        String extra = passive("ON_KILL", "'area':" + SELF, "{'type':'EXTRA_TURN'}");
        BattleReport r = fight(List.of(unit().atk(1000).passive(extra).at(1)), List.of(dummy().hp(1).at(0), dummy().hp(1).at(1), dummy().hp(1).at(2)));
        assertEquals(2, r.rounds());
    }
    @Test public void hetHiepBenPhongThuThang() {
        BattleReport r = duel(dummy(), dummy());
        assertEquals(Rules.MAX_ROUNDS, r.rounds());
        assertFalse(r.attackerWins());
    }
}
