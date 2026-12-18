package com.academy.arena;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.service.StatCalculatorService;
import org.junit.jupiter.api.Test;

import java.util.List;

import static com.academy.arena.domain.enums.Faction.*;
import static org.junit.jupiter.api.Assertions.*;

/**
 * Epic 11 — kiểm tra các quy tắc đã chỉnh cho khớp bản gốc Học Viện Bá Vương
 * (docs/HVBV_GAP_ANALYSIS.md, mục C2).
 */
class OriginalParityTest {

    private final StatCalculatorService stats = new StatCalculatorService();

    private static void assertAura(FactionAuraDto aura, double hp, double atk) {
        assertEquals(hp, aura.hpBonusPct(), 1e-9, "HP% của " + aura.name());
        assertEquals(atk, aura.atkBonusPct(), 1e-9, "Công% của " + aura.name());
        assertEquals(0.0, aura.spdBonusPct(), 1e-9, "Bản gốc không có buff Tốc ở Hào Quang Hệ");
    }

    @Test
    void factionColorsFollowOriginal() {
        assertEquals("#22c55e", MAGIC.getColorHex(), "Ma Pháp xanh lá");
        assertEquals("#ef4444", COMBAT.getColorHex(), "Chiến Đấu đỏ");
        assertEquals("#a855f7", DEMON.getColorHex(), "Ác Ma tím");
        assertTrue(SCIENCE.getCounterDesc().contains("+20% Chính xác"));
    }

    @Test
    void fiveDistinctFactionsGiveHarmonyOnly() {
        FactionAuraDto aura = stats.computeFactionAura(List.of(SCIENCE, MAGIC, COMBAT, DEMON, DIVINE));
        assertEquals("Hòa Hợp", aura.name());
        // Buff Ác Ma / Thần Minh (1 tướng = HP+6%, Công+4%) không cộng thêm khi đã có Hòa Hợp
        assertAura(aura, 0.17, 0.12);
    }

    @Test
    void factionBuffsStackAcrossFactions() {
        // Ảnh gốc: 2 Ma Pháp + 2 Chiến Đấu → "Tổng hiệu quả Buff: HP +14%, Công +10%"
        assertAura(stats.computeFactionAura(List.of(MAGIC, MAGIC, COMBAT, COMBAT, SCIENCE)), 0.14, 0.10);
    }

    @Test
    void triadFactionTiersFromTwoToFive() {
        assertAura(stats.computeFactionAura(List.of(MAGIC)), 0.0, 0.0);
        assertAura(stats.computeFactionAura(List.of(MAGIC, MAGIC)), 0.07, 0.05);
        assertAura(stats.computeFactionAura(List.of(MAGIC, MAGIC, MAGIC)), 0.11, 0.08);
        assertAura(stats.computeFactionAura(List.of(MAGIC, MAGIC, MAGIC, MAGIC)), 0.16, 0.12);
        // đủ 5 Ma Pháp: thêm +3% Công (demo "+3% chỉ số riêng")
        assertAura(stats.computeFactionAura(List.of(MAGIC, MAGIC, MAGIC, MAGIC, MAGIC)), 0.22, 0.19);
    }

    @Test
    void demonAndDivineCountFromOneHero() {
        assertAura(stats.computeFactionAura(List.of(DEMON)), 0.06, 0.04);
        // đủ 5 Thần Minh: thêm +3% HP
        assertAura(stats.computeFactionAura(List.of(DIVINE, DIVINE, DIVINE, DIVINE, DIVINE)), 0.33, 0.20);
        // 1 Ác Ma + 2 Khoa Học: 6/4 + 7/5
        assertAura(stats.computeFactionAura(List.of(DEMON, SCIENCE, SCIENCE)), 0.13, 0.09);
    }

    @Test
    void lonelyTriadHeroesGiveNoAura() {
        FactionAuraDto aura = stats.computeFactionAura(List.of(SCIENCE, MAGIC, COMBAT));
        assertEquals("Đội Hình Tự Do", aura.name());
        assertAura(aura, 0.0, 0.0);
    }

    @Test
    void counterStillWorksBothWays() {
        assertTrue(Faction.DEMON.counters(Faction.DIVINE));
        assertTrue(Faction.SCIENCE.counters(Faction.MAGIC));
        assertFalse(Faction.MAGIC.counters(Faction.SCIENCE));
    }

    @Test
    void chaosCountersAndAuraFollowOriginalApkTables() {
        // TAB_RaceRestraint.lua: Hỗn Loạn khắc 3 hệ thường (+25% ST, +20% CX), khắc Thần/Ma (+15% ST, +12% CX), không bị ai khắc
        for (Faction f : Faction.values()) {
            assertFalse(f.counters(CHAOS), f + " không được khắc Hỗn Loạn");
        }
        assertEquals(0.25, CHAOS.counterDamageBonus(SCIENCE), 1e-9);
        assertEquals(0.20, CHAOS.counterAccuracyBonus(MAGIC), 1e-9);
        assertEquals(0.15, CHAOS.counterDamageBonus(DIVINE), 1e-9);
        assertEquals(0.12, CHAOS.counterAccuracyBonus(DEMON), 1e-9);
        assertEquals(0.15, DIVINE.counterDamageBonus(SCIENCE), 1e-9);
        assertEquals(0.15, DEMON.counterDamageBonus(COMBAT), 1e-9);

        // TAB_ArrangmentAtt.lua: Hỗn Loạn kích hoạt từ 1 tướng (9%/6%), mốc 5 = HP+36%, Công+26% (+3% Tốc)
        FactionAuraDto one = stats.computeFactionAura(List.of(CHAOS));
        assertEquals(0.09, one.hpBonusPct(), 1e-9);
        assertEquals(0.06, one.atkBonusPct(), 1e-9);
        FactionAuraDto five = stats.computeFactionAura(List.of(CHAOS, CHAOS, CHAOS, CHAOS, CHAOS));
        assertEquals(0.36, five.hpBonusPct(), 1e-9, "HP% của " + five.name());
        assertEquals(0.26, five.atkBonusPct(), 1e-9, "Công% của " + five.name());
        assertEquals(0.03, five.spdBonusPct(), 1e-9);
        // Hỗn Loạn không tính vào Hòa Hợp: 4 hệ chính + 1 Hỗn Loạn ≠ Hòa Hợp
        assertNotEquals("Hòa Hợp", stats.computeFactionAura(List.of(SCIENCE, MAGIC, COMBAT, DEMON, CHAOS)).name());
    }

    @Test
    void ultRecastTalentMergesPhysicalAndMagicChain() {
        // Vật Liên / Pháp Liên của bản gốc = tung lại Tuyệt Kỹ; game này gộp thành 1 thiên phú
        com.academy.arena.domain.enums.TalentCode t = com.academy.arena.domain.enums.TalentCode.ULT_RECAST;
        assertEquals("Liên Phát", t.getDisplayName());
        assertEquals(0.20, t.getPrimaryValue(1), 1e-9);
        assertEquals(0.50, t.getPrimaryValue(4), 1e-9);
        assertEquals(0.50, t.getSecondaryValue(4), 1e-9); // lần liên phát chỉ 50% hiệu quả như bản gốc
        assertTrue(t.getSummary().contains("Vật Liên"));
    }
}
