package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Liên Phát (Vật Liên / Pháp Liên) theo bản gốc: TAB_Trigger 1405..1413, TAB_Describe 1818.
 * Mẫu đối chiếu là report_1061 của client: đánh thường 4350301 gây 16.618 rồi liên kích 8.309,
 * kỹ năng 4350313 gây 65.168 rồi liên kích 32.584.
 */
class OriginalChainCastTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final Set<BattleEventType> CASTS = Set.of(
            BattleEventType.BASIC_ATTACK, BattleEventType.ACTIVE_SKILL, BattleEventType.ULTIMATE);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService engine = new CombatEngineService();

    private static HeroStatsDto stats(long hp, long atk, int spd, double crit) {
        return new HeroStatsDto(hp, atk, 100, spd, crit, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 10_000);
    }

    private List<BattleEventDto> fight(String hero, Map<TalentCode, Integer> talents, double crit, long foeHp, long seed) {
        CombatUnit actor = new CombatUnit("P_0", true, 0, catalog.getHero(hero), 30, 1, false,
                stats(500_000, 1_000, 300, crit), talents);
        List<CombatUnit> foes = new ArrayList<>();
        for (int i = 0; i < 3; i++) {
            foes.add(new CombatUnit("E_" + i, false, i, catalog.getHero("CMB_BRAM"), 30, 1, false,
                    stats(foeHp, 10, 100, 0.0), Map.of()));
        }
        BattleReportDto r = engine.simulate(1, "T", "T", "bg", List.of(actor), foes, NONE, NONE, seed);
        return r.events();
    }

    private static boolean isChain(BattleEventDto e) {
        return e.type() == BattleEventType.PASSIVE_TRIGGER && "Liên Phát".equals(e.skillName());
    }

    @Test
    void basicAttackSkillAndUltimateAllChainAtHalfDamage() {
        Map<BattleEventType, Integer> chained = new EnumMap<>(BattleEventType.class);
        Map<BattleEventType, Integer> compared = new EnumMap<>(BattleEventType.class);
        for (long seed = 1; seed <= 60; seed++) {
            List<BattleEventDto> ev = fight("CMB_RENGO", Map.of(TalentCode.ULT_RECAST, 4), 0.0, 5_000_000, seed);
            for (int i = 0; i < ev.size(); i++) {
                if (!isChain(ev.get(i))) continue;
                BattleEventDto before = null;
                for (int k = i - 1; k >= 0 && before == null; k--) {
                    if ("P_0".equals(ev.get(k).actorUnitId()) && CASTS.contains(ev.get(k).type())) before = ev.get(k);
                }
                BattleEventDto after = null;
                for (int k = i + 1; k < ev.size() && after == null; k++) {
                    if ("P_0".equals(ev.get(k).actorUnitId()) && CASTS.contains(ev.get(k).type())) after = ev.get(k);
                }
                assertNotNull(before);
                chained.merge(before.type(), 1, Integer::sum);
                if (after == null || after.round() != before.round() || before.crit() || after.crit()
                        || !before.targetUnitId().equals(after.targetUnitId())) continue;
                assertEquals(before.type(), after.type(), "Liên phát phải lặp lại đúng đòn vừa dùng");
                double ratio = (double) after.amount() / before.amount();
                assertTrue(ratio > 0.40 && ratio < 0.60, before.type() + " tỉ lệ " + ratio);
                compared.merge(before.type(), 1, Integer::sum);
            }
        }
        assertEquals(CASTS, chained.keySet(), "Đánh thường, kỹ năng và tuyệt kỹ đều liên phát được");
        assertTrue(compared.getOrDefault(BattleEventType.BASIC_ATTACK, 0) > 0, "Phải so được sát thương của đánh thường");
    }

    @Test
    void chainRateMatchesGradeAndNeverRepeatsInOneRound() {
        double[] expected = {0.20, 0.30, 0.40, 0.50};
        for (int grade = 1; grade <= 4; grade++) {
            int turns = 0;
            int chains = 0;
            // java.util.Random cho dãy gần giống nhau với seed liền kề → lấy seed rải đều
            java.util.SplittableRandom seeds = new java.util.SplittableRandom(20261222L + grade);
            for (int n = 0; n < 1_000; n++) {
                List<BattleEventDto> ev = fight("CMB_RENGO", Map.of(TalentCode.ULT_RECAST, grade), 0.0, 5_000_000, seeds.nextLong());
                turns += (int) ev.stream().filter(e -> "P_0".equals(e.actorUnitId()) && CASTS.contains(e.type()))
                        .map(BattleEventDto::round).distinct().count();
                Map<Integer, Long> perRound = ev.stream().filter(OriginalChainCastTest::isChain)
                        .collect(Collectors.groupingBy(BattleEventDto::round, Collectors.counting()));
                assertTrue(perRound.values().stream().allMatch(count -> count == 1), "Không nối chuỗi liên phát");
                chains += perRound.size();
            }
            assertEquals(expected[grade - 1], (double) chains / turns, 0.02, "Cấp " + grade);
        }
    }

    @Test
    void healingSkillsDoNotChain() {
        // Cả hai kỹ năng của Nova là hồi máu (HurtType 0) → chỉ đánh thường mới liên phát
        int chains = 0;
        for (long seed = 1; seed <= 40; seed++) {
            for (BattleEventDto e : fight("SCI_NOVA", Map.of(TalentCode.ULT_RECAST, 4), 0.0, 5_000_000, seed)) {
                if (!isChain(e)) continue;
                chains++;
                assertFalse(e.message().contains("Kỹ Năng [") || e.message().contains("Tuyệt Kỹ ["), e.message());
            }
        }
        assertTrue(chains > 0);
    }

    @Test
    void onlyTwoOfChainPursuitCritPursuitPerTurnAndChainGoesFirst() {
        Map<TalentCode, Integer> all = Map.of(TalentCode.ULT_RECAST, 4, TalentCode.COMBO_STRIKE, 4, TalentCode.CRIT_PURSUIT, 4);
        int full = 0;
        for (long seed = 1; seed <= 80; seed++) {
            Map<Integer, List<String>> perRound = fight("CMB_RENGO", all, 0.95, 3_000, seed).stream()
                    .filter(e -> "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.PASSIVE_TRIGGER
                            && Set.of("Liên Phát", "Truy Kích", "Bạo Truy").contains(e.skillName()))
                    .collect(Collectors.groupingBy(BattleEventDto::round,
                            Collectors.mapping(BattleEventDto::skillName, Collectors.toList())));
            for (List<String> names : perRound.values()) {
                assertTrue(names.size() <= 2, names.toString());
                assertEquals(names.size(), Set.copyOf(names).size(), "Mỗi loại chỉ nổ 1 lần: " + names);
                if (names.size() == 2) full++;
            }
        }
        assertTrue(full > 0);

        CombatUnit u = new CombatUnit("P_0", true, 0, catalog.getHero("CMB_RENGO"), 30, 1, false, stats(1, 1, 1, 0.0), all);
        u.setChainReserved(true);
        assertTrue(u.canFollowUp(TalentCode.COMBO_STRIKE));
        u.markFollowUp(TalentCode.COMBO_STRIKE);
        assertFalse(u.canFollowUp(TalentCode.CRIT_PURSUIT), "Suất còn lại đã giữ cho Liên Phát");
        u.resetTurnCounters();
        assertTrue(u.canFollowUp(TalentCode.CRIT_PURSUIT));
    }
}
