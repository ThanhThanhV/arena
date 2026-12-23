package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class SupportVehicleCombatIntegrationTest {

    private final CombatEngineService engine = new CombatEngineService();

    private static CombatUnit makeUnit(String id, boolean playerSide, int slot, String name,
                                       long hp, long atk, long def, int spd) {
        SkillDefinition basic = OriginalHeroSkillAdapter.unavailableSkill();
        HeroTemplate tpl = new HeroTemplate(
                "T_" + id, name, "", Faction.SCIENCE, HeroRole.DPS, Rarity.SSR,
                (int) Math.min(Integer.MAX_VALUE, hp), (int) Math.min(Integer.MAX_VALUE, atk),
                (int) Math.min(Integer.MAX_VALUE, def), spd, 0.0, "Đánh thường",
                basic, basic, "", "", 0, 0, 0, 0, 0,
                null, "", "", 0, "sanim_125161", "#38bdf8", "#facc15"
        );
        HeroStatsDto stats = new HeroStatsDto(hp, atk, def, spd, 0, 0, 1.5, 1.0, 0, 0, 0, 0, 0, 0, 0, 0, hp + atk * 5);
        return new CombatUnit(id, playerSide, slot, tpl, 50, 1, 1, false, stats, Map.of(), true, false);
    }

    @Test
    void vehicleBuffEmittedAndReinforcementEntersFallenAllySlot() {
        CombatUnit allyWeak = makeUnit("P_1", true, 1, "Đồng đội mỏng", 100, 10, 0, 50);
        CombatUnit allyTank = makeUnit("P_3", true, 3, "Đồng đội bền", 5000, 10, 0, 40);
        CombatUnit relief = makeUnit("P_RELIEF", true, -1, "Viện Quân Số 6", 5000, 900, 50, 150);
        relief.setReinforcement(true);

        CombatUnit boss = makeUnit("E_1", false, 1, "Boss Nhanh", 3000, 500, 0, 200);
        FactionAuraDto aura = new FactionAuraDto("None", "", 0, 0, 0);
        CombatEngineService.SupportVehicleCombatSpec vehicle = new CombatEngineService.SupportVehicleCombatSpec(
                30, 2, 236, "Thiên Vương-Thần Giáp Cơ II", 1, "Buff +1% công toàn đội, +14% tốc viện quân", 0.14
        );

        BattleReportDto report = engine.simulate(
                1, "TEST", "Test Chiến Xa", "fightground_1",
                List.of(allyWeak, allyTank), List.of(boss),
                aura, aura, 42L,
                null, null, null, vehicle, relief
        );

        // 1) Viện Quân không nằm trong initialUnits nhưng có trong playerReinforcement
        assertEquals(3, report.initialUnits().size());
        assertNotNull(report.playerVehicle());
        assertEquals(236, report.playerVehicle().modelId());
        assertNotNull(report.playerReinforcement());
        assertEquals("P_RELIEF", report.playerReinforcement().unitId());

        // 2) Đầu hiệp 1 phát SUPPORT_VEHICLE_BUFF
        assertTrue(report.events().stream().anyMatch(e ->
                e.type() == BattleEventType.SUPPORT_VEHICLE_BUFF
                        && e.round() == 1
                        && "VEHICLE:236:1".equals(e.actorUnitId())));

        // 3) Khi đồng đội ở ô 1 gục, Viện Quân nhảy đúng vào ô 1 (amount == 1) và tấn công ở hiệp sau
        BattleEventDto enterEv = report.events().stream()
                .filter(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER)
                .findFirst().orElse(null);
        assertNotNull(enterEv, "Viện Quân phải xuất kích khi đồng đội ngã xuống!");
        assertEquals("P_RELIEF", enterEv.actorUnitId());
        assertEquals(1L, enterEv.amount(), "Viện Quân phải thế chỗ đúng ô đồng đội vừa gục ngã (slot 1)");

        boolean reliefAttacked = report.events().stream().anyMatch(e ->
                "P_RELIEF".equals(e.actorUnitId()) && e.type() == BattleEventType.BASIC_ATTACK);
        assertTrue(reliefAttacked, "Viện Quân phải tham gia tấn công ở hiệp kế tiếp!");
        assertTrue(report.victory(), "Nhờ Viện Quân, đội ta phải chiến thắng!");
    }

    @Test
    void reinforcementDoesNotEnterIfNoAllyDies() {
        CombatUnit ally = makeUnit("P_1", true, 1, "Siêu mạnh", 5000, 5000, 100, 300);
        CombatUnit relief = makeUnit("P_RELIEF", true, -1, "Viện Quân", 2000, 100, 10, 100);
        relief.setReinforcement(true);
        CombatUnit weakEnemy = makeUnit("E_1", false, 1, "Quái yếu", 100, 1, 0, 50);
        FactionAuraDto aura = new FactionAuraDto("None", "", 0, 0, 0);

        BattleReportDto report = engine.simulate(
                1, "TEST2", "Test Không Chết", "fightground_1",
                List.of(ally), List.of(weakEnemy),
                aura, aura, 7L,
                null, null, null, null, relief
        );

        assertTrue(report.victory());
        assertTrue(report.events().stream().noneMatch(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER));
    }

    @Test
    void reinforcementSavesTeamWhenSoleAllyDiesInRoundOne() {
        CombatUnit sole = makeUnit("P_4", true, 4, "Tướng lẻ", 50, 10, 0, 100);
        CombatUnit relief = makeUnit("P_RELIEF", true, -1, "Viện Quân Cứu Tinh", 5000, 4000, 50, 120);
        relief.setReinforcement(true);
        CombatUnit fastEnemy = makeUnit("E_4", false, 4, "Kẻ địch nhanh", 1000, 500, 0, 250);
        FactionAuraDto aura = new FactionAuraDto("None", "", 0, 0, 0);

        BattleReportDto report = engine.simulate(
                1, "TEST3", "Test Cứu Nguy", "fightground_1",
                List.of(sole), List.of(fastEnemy),
                aura, aura, 99L,
                null, null, null, null, relief
        );

        BattleEventDto enter = report.events().stream()
                .filter(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER)
                .findFirst().orElse(null);
        assertNotNull(enter, "Viện Quân phải cứu đội khi tướng duy nhất bị hạ gục!");
        assertEquals(4L, enter.amount());
        assertTrue(report.victory());
    }

    /** Viện Quân vào sân ở đầu hiệp SAU khi có đồng đội gục, và phe địch phải đánh trúng được Viện Quân. */
    @Test
    void reinforcementEntersNextRoundAndCanBeAttacked() {
        CombatUnit sole = makeUnit("P_4", true, 4, "Tướng lẻ", 50, 10, 0, 100);
        CombatUnit relief = makeUnit("P_RELIEF", true, -1, "Viện Quân", 5000, 10, 0, 120);
        relief.setReinforcement(true);
        CombatUnit enemy = makeUnit("E_4", false, 4, "Kẻ địch", 100_000, 500, 0, 250);
        FactionAuraDto aura = new FactionAuraDto("None", "", 0, 0, 0);

        BattleReportDto report = engine.simulate(
                1, "TEST4", "Test Viện Quân bị đánh", "fightground_1",
                List.of(sole), List.of(enemy), aura, aura, 5L,
                null, null, null, null, relief);

        BattleEventDto death = report.events().stream()
                .filter(e -> e.type() == BattleEventType.DEATH && "P_4".equals(e.targetUnitId()))
                .findFirst().orElseThrow();
        BattleEventDto enter = report.events().stream()
                .filter(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER)
                .findFirst().orElseThrow();
        assertEquals(death.round() + 1, enter.round());
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.BASIC_ATTACK
                && "E_4".equals(e.actorUnitId()) && "P_RELIEF".equals(e.targetUnitId())));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.DEATH
                && "P_RELIEF".equals(e.targetUnitId())), "Viện Quân 5000 HP phải bị hạ sau nhiều hiệp chịu đòn");
    }

    /** Buff Thần Giáp Cơ + cấp sao Viện Quân chỉ có hiệu lực ở hiệp 1 và 2. */
    @Test
    void openingBuffLastsExactlyTwoRounds() {
        List<Long> plain = damagePerRound(null, 0.0);
        List<Long> buffed = damagePerRound(new CombatUnit.OpeningBuff(0.06, 0.0, 0.0, 0.0), 0.11);
        assertTrue(buffed.get(0) > plain.get(0), "Hiệp 1 phải có buff");
        assertTrue(buffed.get(1) > plain.get(1), "Hiệp 2 phải có buff");
        assertEquals(plain.get(2), buffed.get(2), "Hiệp 3 buff phải hết");
    }

    private List<Long> damagePerRound(CombatUnit.OpeningBuff opening, double reliefAtkPct) {
        CombatUnit ally = makeUnit("P_1", true, 1, "Ta", 1_000_000, 10_000, 0, 300);
        CombatUnit relief = makeUnit("P_RELIEF", true, -1, "Viện Quân", 5000, 10, 0, 100);
        relief.setReinforcement(true);
        relief.setReliefTeamAtkPct(reliefAtkPct);
        CombatUnit enemy = makeUnit("E_1", false, 1, "Địch", 10_000_000, 1, 0, 50);
        FactionAuraDto aura = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = engine.simulate(
                1, "TEST5", "Test buff 2 hiệp", "fightground_1",
                List.of(ally), List.of(enemy), aura, aura, 11L, null, null, null,
                new CombatEngineService.SupportVehicleCombatSpec(110, 10, 239, "Dạ Xoa Vương", 4, "", 0.30, opening),
                relief);
        return java.util.stream.IntStream.rangeClosed(1, 3).mapToObj(r -> report.events().stream()
                .filter(e -> e.round() == r && e.type() == BattleEventType.BASIC_ATTACK && "P_1".equals(e.actorUnitId()))
                .mapToLong(BattleEventDto::amount).sum()).toList();
    }
}
