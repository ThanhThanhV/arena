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
import com.academy.arena.service.CombatEngineService.DuelDiskCombatSpec;
import com.academy.arena.service.CombatEngineService.DuelMonsterCombatSlot;
import com.academy.arena.service.CombatEngineService.SideLoadout;
import com.academy.arena.service.CombatEngineService.SupportCombatSpec;
import com.academy.arena.service.CombatEngineService.SupportVehicleCombatSpec;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.*;

/** So Tài: phe địch cũng dùng Tiếp Ứng, Duel Disk, Chiến Xa và Viện Quân như phe mình. */
class BothSidesLoadoutCombatTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private final CombatEngineService engine = new CombatEngineService();

    private static CombatUnit unit(String id, boolean player, int slot, long hp, long atk, int spd) {
        SkillDefinition none = OriginalHeroSkillAdapter.unavailableSkill();
        HeroTemplate tpl = new HeroTemplate("T_" + id, id, "", Faction.SCIENCE, HeroRole.DPS, Rarity.SSR,
                (int) hp, (int) atk, 0, spd, 0.0, "Đánh thường", none, none, "", "", 0, 0, 0, 0, 0,
                null, "", "", 0, "sanim_125161", "#38bdf8", "#facc15");
        return new CombatUnit(id, player, slot, tpl, 50, 1, 1, false,
                new HeroStatsDto(hp, atk, 0, spd, 0, 0, 1.5, 1.0, 0, 0, 0, 0, 0, 0, 0, 0, hp), Map.of(), true, false);
    }

    private static CombatUnit relief(long hp, long atk) {
        CombatUnit r = unit("P_RELIEF", true, -1, hp, atk, 150);
        r.setReinforcement(true);
        return r;
    }

    private static DuelDiskCombatSpec disk() {
        return new DuelDiskCombatSpec(10, 3, 10_000, 5_000, IntStream.range(0, 4).mapToObj(i ->
                new DuelMonsterCombatSlot(null, "Hắc Long Mắt Đỏ", "Hỏa Cầu", "#fff", 2, 1110, 11, 3, i, 1710100)).toList());
    }

    private static final SupportVehicleCombatSpec VEHICLE =
            new SupportVehicleCombatSpec(30, 2, 236, "Thần Giáp Cơ II", 1, "", 0.14);

    private static SideLoadout loadout(CombatUnit relief) {
        return new SideLoadout(null, disk(), new SupportCombatSpec(103, "Tiếp Ứng", 3, "Kỹ năng", 1, 1), VEHICLE, relief);
    }

    private static boolean from(BattleEventDto e, String prefix, boolean enemy) {
        return e.actorUnitId() != null && e.actorUnitId().startsWith(prefix) && e.actorUnitId().endsWith(":E") == enemy;
    }

    @Test
    void bothSidesCastSupportAndDuelDiskOnTheOpponent() throws Exception {
        BattleReportDto r = engine.simulateVersus(900, "SPAR", "T", "bg",
                List.of(unit("P_1", true, 1, 5_000_000, 10, 100)), List.of(unit("E_1", false, 1, 5_000_000, 10, 90)),
                NONE, NONE, 7L, loadout(relief(1_000, 10)), loadout(relief(1_000, 10)).asEnemy());

        for (boolean enemy : new boolean[]{false, true}) {
            List<BattleEventDto> duel = r.events().stream().filter(e -> from(e, "DUEL_CARD:", enemy)).toList();
            assertEquals(15, duel.stream().map(BattleEventDto::round).distinct().count(), "Duel Disk nổ mỗi hiệp, enemy=" + enemy);
            assertTrue(duel.stream().filter(e -> e.amount() > 0)
                    .allMatch(e -> e.targetUnitId().startsWith(enemy ? "P_" : "E_")), "Bài sát thương phải nhắm phe đối diện");
            assertEquals(List.of(2, 6, 10, 14), r.events().stream().filter(e -> from(e, "SUPPORT:", enemy))
                    .map(BattleEventDto::round).distinct().toList());
            assertEquals(1, r.events().stream().filter(e -> from(e, "VEHICLE:", enemy)).count());
        }
        assertTrue(r.events().stream().filter(e -> from(e, "", true) )
                .noneMatch(CombatEngineService::isPlayerDamageAgainstEnemy), "Đòn của địch không tính là sát thương của mình");

        assertEquals(103, r.enemyLoadout().supportId());
        assertEquals(4, r.enemyLoadout().duelSlots().size());
        assertEquals(1110, r.enemyLoadout().duelSlots().get(0).cardId());
        assertEquals(236, r.enemyVehicle().modelId());
        assertEquals("E_RELIEF", r.enemyReinforcement().unitId());
        assertFalse(r.enemyReinforcement().playerSide());

        // Video xem lại lưu nguyên báo cáo dạng JSON
        ObjectMapper json = new ObjectMapper();
        BattleReportDto back = json.readValue(json.writeValueAsString(r), BattleReportDto.class);
        assertEquals(r.enemyLoadout(), back.enemyLoadout());
    }

    @Test
    void enemyReinforcementEntersNextRoundAndKeepsTheBattleGoing() {
        BattleReportDto r = engine.simulateVersus(900, "SPAR", "T", "bg",
                List.of(unit("P_1", true, 1, 3_000, 900, 200)), List.of(unit("E_4", false, 4, 50, 10, 100)),
                NONE, NONE, 7L, SideLoadout.NONE,
                new SideLoadout(null, null, null, VEHICLE, relief(50_000, 2_000)).asEnemy());
        BattleEventDto death = r.events().stream().filter(e -> e.type() == BattleEventType.DEATH && "E_4".equals(e.targetUnitId()))
                .findFirst().orElseThrow();
        BattleEventDto enter = r.events().stream().filter(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER)
                .findFirst().orElseThrow();
        assertEquals("E_RELIEF", enter.actorUnitId());
        assertEquals(4L, enter.amount(), "Thế đúng ô vừa gục");
        assertEquals(death.round() + 1, enter.round());
        assertTrue(r.events().stream().anyMatch(e -> e.type() == BattleEventType.BASIC_ATTACK && "E_RELIEF".equals(e.actorUnitId())));
        assertFalse(r.victory(), "Viện Quân địch phải lật được trận");
    }

    @Test
    void asEnemyLeavesTheOriginalReliefUntouched() {
        CombatUnit mine = relief(1_000, 10);
        mine.setReliefTeamAtkPct(0.05);
        SideLoadout copy = loadout(mine).asEnemy();
        assertNotSame(mine, copy.reinforcement());
        assertTrue(copy.reinforcement().isReinforcement());
        assertEquals(0.05, copy.reinforcement().getReliefTeamAtkPct(), 1e-9);
        assertTrue(mine.isPlayerSide());
        assertEquals(new ArrayList<>(copy.duelDisk().slots()), loadout(mine).duelDisk().slots());
    }
}
