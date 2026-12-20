package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Trận thật bằng tướng gốc: Belldandy (44506) bật Kết Giới Linh Hồn, Gojo (52517) phía địch phản đòn mỗi khi
 * phe ta hành động. Phản đòn là sát thương TẤN CÔNG nên phải được chia đều cho phe ta khi Kết Giới đang có.
 */
@SpringBootTest
@Transactional
class BelldandyGojoShareIntegrationTest {

    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private CombatEngineService combatEngine;

    private long hero(long playerId, long originalId, int level, int stars, int bt) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(originalId);
        h.setLevel(level);
        h.setStars(stars);
        h.setBreakthrough(bt);
        return originalHeroRepo.save(h).getId();
    }

    @Test
    void gojoCounterAgainstBelldandyTeamIsSharedWhileBarrierIsActive() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setFormationPattern(FormationPattern.APK_RING_WIND);
        playerRepo.save(player);
        long bell = hero(player.getId(), 44506L, 120, 10, 5);
        long tohka = hero(player.getId(), 41514L, 100, 5, 5);
        long ange = hero(player.getId(), 12516L, 100, 5, 5);
        long gojo = hero(player.getId(), 52517L, 40, 10, 2);

        var mine = teamBuilder.buildOriginalTeamForSlotIds(player, List.of(bell, tohka, ange));
        var gojoTeam = teamBuilder.buildOriginalTeamForSlotIds(player, List.of(gojo));
        List<CombatUnit> enemies = new ArrayList<>();
        for (CombatUnit u : gojoTeam.units()) enemies.add(u.asEnemyCopy());
        assertTrue(mine.units().stream().anyMatch(u -> u.getSoulBarrierExpireHealPct() > 0), "10★ Belldandy has Lv2+ barrier");

        BattleReportDto report = combatEngine.simulate(1, "3x3", "Bell vs Gojo", "academy_courtyard",
                mine.units(), enemies, mine.aura(), gojoTeam.aura(), 20261221L);
        List<BattleEventDto> ev = report.events();

        int barrierIdx = -1;
        for (int i = 0; i < ev.size(); i++) {
            BattleEventDto e = ev.get(i);
            if (e.appliedStatus() == StatusEffectType.DAMAGE_SHARE && e.type() != BattleEventType.DAMAGE_SHARED) { barrierIdx = i; break; }
        }
        assertTrue(barrierIdx >= 0, "Belldandy must cast Kết Giới Linh Hồn");

        int countersWhileBarrier = 0, sharedCounters = 0;
        for (int i = barrierIdx + 1; i < ev.size(); i++) {
            BattleEventDto e = ev.get(i);
            if (e.round() > ev.get(barrierIdx).round()) break; // barrier lasts this round for sure
            if (!"Thuật thức Phản Chuyển-Hách".equals(e.skillName()) || e.type() == BattleEventType.DAMAGE_SHARED) continue;
            countersWhileBarrier++;
            // recipient events are emitted right before the counter event
            boolean shared = false;
            for (int j = i - 1; j > barrierIdx && ev.get(j).type() == BattleEventType.DAMAGE_SHARED || (j > barrierIdx && ev.get(j).type() == BattleEventType.DEATH); j--) {
                if (ev.get(j).type() == BattleEventType.DAMAGE_SHARED && "Kết Giới Linh Hồn".equals(ev.get(j).skillName())) shared = true;
            }
            if (shared) sharedCounters++;
        }
        assertTrue(countersWhileBarrier > 0, "Gojo must counter while the barrier is up");
        assertEquals(countersWhileBarrier, sharedCounters, "Every Gojo counter during Kết Giới must be split across the team");
    }

    @Test
    void thorGuardsLowestHpBackRowAllyAgainstGojoCounterInRealBattle() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setFormationPattern(FormationPattern.APK_RING_WIND);
        playerRepo.save(player);
        long thor = hero(player.getId(), 43513L, 100, 10, 5);
        long tohka = hero(player.getId(), 41514L, 100, 5, 5);
        long ange = hero(player.getId(), 12516L, 100, 5, 5);
        long gojo = hero(player.getId(), 52517L, 40, 10, 2);
        // Nhẫn Phong: ô 3,4 nằm ở hàng sau (cột 2) → Thor (ô 0) bảo hộ Tohka/Angewomon
        var mine = teamBuilder.buildOriginalTeamForSlotIds(player, java.util.Arrays.asList(thor, null, null, tohka, ange));
        var gojoTeam = teamBuilder.buildOriginalTeamForSlotIds(player, List.of(gojo));
        List<CombatUnit> enemies = new ArrayList<>();
        for (CombatUnit u : gojoTeam.units()) enemies.add(u.asEnemyCopy());
        CombatUnit thorUnit = mine.units().stream().filter(u -> u.getThorAssistSpec() != null).findFirst().orElseThrow();
        assertEquals(2, thorUnit.getThorAssistSpec().protectedTargetCount(), "10★ Thor protects 2 back-row allies");

        BattleReportDto report = combatEngine.simulate(1, "3x3", "Thor vs Gojo", "academy_courtyard",
                mine.units(), enemies, mine.aura(), gojoTeam.aura(), 20261221L);
        List<BattleEventDto> ev = report.events();
        long guardsGiven = ev.stream().filter(e -> e.round() == 1 && e.type() == BattleEventType.PASSIVE_TRIGGER
                && "Tia Chớp Hiệp Trợ".equals(e.skillName())).count();
        assertEquals(2, guardsGiven, "Round start: Thor guards both back-row allies");
        long intercepts = ev.stream().filter(e -> e.type() == BattleEventType.DAMAGE_SHARED
                && "Tia Chớp Hiệp Trợ".equals(e.skillName()) && thorUnit.getUnitId().equals(e.targetUnitId())).count();
        assertTrue(intercepts > 0, "Thor must absorb part of Gojo's counters on guarded allies");
        // Mỗi lần chặn: Thor nhận ≈50% phần sát thương (sau miễn ST của Thor), đồng minh nhận phần còn lại
        for (int i = 0; i < ev.size(); i++) {
            BattleEventDto e = ev.get(i);
            if (e.type() != BattleEventType.DAMAGE_SHARED || !"Tia Chớp Hiệp Trợ".equals(e.skillName())) continue;
            BattleEventDto hit = ev.subList(i + 1, ev.size()).stream()
                    .filter(x -> x.type() != BattleEventType.DAMAGE_SHARED && x.type() != BattleEventType.DEATH).findFirst().orElseThrow();
            double thorSelfDr = thorUnit.getThorAssistSpec().selfDamageReduction();
            long expectedThor = Math.round(hit.amount() * (1.0 - thorSelfDr));
            assertTrue(Math.abs(e.amount() - expectedThor) <= 2,
                    "Thor takes the intercepted half (" + e.amount() + " vs ally part " + hit.amount() + ")");
        }
    }
}
