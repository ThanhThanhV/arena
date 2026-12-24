package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Kịch bản kỹ năng gốc (TAB_Skill → TAB_Trigger → TAB_Buffer → TAB_Effect) của thẻ, Tiếp Ứng, Thẻ Tarot, Máy Dẫn Lực, Thế Thân. */
class OriginalCombatScriptTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(1_000_000, 1_000, 0, 90, 0.0, 1_000);

    private final CombatEngineService engine = new CombatEngineService();
    private final SkillScriptRunner runner = new SkillScriptRunner(engine);

    // ---------- Dữ liệu ----------

    @Test
    void everyExportedScriptIsUnderstood() throws Exception {
        JsonNode root = new ObjectMapper().readTree(getClass().getResourceAsStream("/static/classic/data/original-combat-script.json"));
        List<String> unknown = new ArrayList<>();
        root.get("skills").fields().forEachRemaining(e -> {
            String script = e.getValue().get(5).asText();
            if (!script.isBlank() && !CombatScript.isKnown(script)) unknown.add(e.getKey() + " " + script);
        });
        assertEquals(List.of(), unknown);
        root.get("cards").fieldNames().forEachRemaining(id ->
                assertNotNull(CombatScript.cardSkill(Integer.parseInt(id)), "Thẻ " + id + " phải có kỹ năng ra trận"));
    }

    // ---------- Thẻ Duel Disk và Tiếp Ứng ----------

    @Test
    void everyCardAndSupportSkillShowsAtLeastOneEvent() throws Exception {
        JsonNode root = new ObjectMapper().readTree(getClass().getResourceAsStream("/static/classic/data/original-combat-script.json"));
        Set<CombatScript.Skill> skills = new HashSet<>();
        root.get("cards").fieldNames().forEachRemaining(id -> skills.add(CombatScript.cardSkill(Integer.parseInt(id))));
        root.get("skills").fields().forEachRemaining(e -> {
            int group = e.getValue().get(0).asInt();
            if (group / 100 == 7000 || group / 100 == 70000) skills.add(CombatScript.skill(Integer.parseInt(e.getKey())));
        });
        assertTrue(skills.size() >= 145 + 100 + 30);
        for (CombatScript.Skill skill : skills) {
            for (int seed = 1; seed <= 4; seed++) {
                assertFalse(cast(skill, team("P_"), team("E_"), seed).isEmpty(), "Kỹ năng " + skill.id());
            }
        }
    }

    @Test
    void cardsUseDuelDiskStatsWithTheDescribedRatio() {
        List<CombatUnit> allies = team("P_");
        List<CombatUnit> foes = team("E_");
        foes.get(2).applyDamage(700_000);
        BattleEventDto hit = cast(CombatScript.cardSkill(1110), allies, foes, 3).get(0);
        assertEquals("E_4", hit.targetUnitId(), "Đạn Đen đánh kẻ có HP thấp nhất");
        assertEquals(25_500L, hit.amount(), "255% của 10.000 công Duel Disk");

        allies.get(2).applyDamage(750_000);
        assertEquals(60_000L, cast(CombatScript.cardSkill(1410), allies, foes, 3).get(0).amount(), "10% × 1,2 của 500.000 HP Duel Disk");

        cast(CombatScript.cardSkill(3110), allies, foes, 3);
        assertEquals(140, allies.get(0).getEffectiveSpd(), "90 + 5% của 1.000 tốc độ Duel Disk");
    }

    // ---------- Thẻ Tarot ----------

    @Test
    void totemStacksEveryRoundUpToTen() {
        CombatUnit u = unit("P_1", new HeroStatsDto(1_000_000, 10_000, 0, 90, 0.0, 1_000));
        carry(u, 13011);
        List<CombatUnit> foes = team("E_");
        for (int round = 1; round <= 12; round++) {
            runner.roundStart(round, List.of(u), foes, new Random(1), new ArrayList<>());
            assertEquals(10_000 + 100 * Math.min(10, round), u.getEffectiveAtk(), "Hiệp " + round);
            u.tickStatusesEndOfRound();
        }
    }

    @Test
    void mythicTotemAddsTenPercentHpDamageCappedByAttack() {
        long[] damage = new long[2];
        for (int i = 0; i < 2; i++) {
            CombatUnit u = unit("P_1", new HeroStatsDto(1_000_000, 1_000, 0, 90, 0.0, 1_000));
            if (i == 1) carry(u, 13013);
            List<CombatUnit> foes = List.of(unit("E_1", new HeroStatsDto(1_000_000, 1_000, 0, 10, 0.0, 1_000)));
            link(List.of(u), foes);
            runner.roundStart(1, List.of(u), foes, new Random(1), new ArrayList<>());
            engine.performBasicAttack(1, u, foes, new Random(5), new ArrayList<>(), 1.0);
            damage[i] = 1_000_000 - foes.get(0).getCurrentHp();
        }
        assertTrue(damage[1] - damage[0] >= 10_000 && damage[1] - damage[0] < 10_600, "10% HP = 100.000 nhưng trần là 10 lần công: " + damage[1]);
    }

    @Test
    void mythicTotemHealsAndShieldsOnlyInTheFirstRound() {
        CombatUnit u = unit("P_1", TANKY);
        carry(u, 13053);
        u.applyDamage(500_000);
        List<BattleEventDto> events = new ArrayList<>();
        runner.roundStart(1, List.of(u), team("E_"), new Random(1), events);
        assertEquals(90_000L, u.getShield());
        assertEquals("Thẻ Tarot", events.get(0).skillName());
        assertEquals(590_000L, u.getCurrentHp());
        u.tickStatusesEndOfRound();
        assertEquals(90_000L, u.getShield(), "Khiên duy trì 2 lượt");
        u.tickStatusesEndOfRound();
        runner.roundStart(3, List.of(u), team("E_"), new Random(1), events);
        assertEquals(0L, u.getShield());
    }

    // ---------- Máy Dẫn Lực và Thế Thân ----------

    @Test
    void orbmentFiresAfterActingOnRoundTwoThenEveryThreeRounds() {
        assertEquals(1, CombatScript.orbmentSkill(1810101, 0).level());
        assertEquals(2, CombatScript.orbmentSkill(1810101, 10).level());
        assertEquals(4, CombatScript.orbmentSkill(1810101, 30).level());

        CombatUnit u = unit("P_1", new HeroStatsDto(1_000_000, 10_000, 0, 90, 0.0, 1_000));
        carry(u, CombatScript.orbmentSkill(1810101, 30).id());
        List<CombatUnit> foes = team("E_");
        link(List.of(u), foes);
        List<Integer> rounds = new ArrayList<>();
        for (int round = 1; round <= 9; round++) {
            List<BattleEventDto> events = new ArrayList<>();
            runner.roundStart(round, List.of(u), foes, new Random(round), events);
            runner.afterTurn(round, u, foes, new Random(round), events);
            if (events.stream().anyMatch(e -> "Máy Dẫn Lực".equals(e.skillName()) && e.amount() > 0)) rounds.add(round);
            u.tickStatusesEndOfRound();
        }
        assertEquals(List.of(2, 5, 8), rounds);
    }

    @Test
    void standStrikesAfterBasicAttacksOnlyAndBuffsTheOwner() {
        int fired = 0;
        for (int seed = 1; seed <= 400; seed++) {
            CombatUnit u = unit("P_1", new HeroStatsDto(1_000_000, 1_000, 0, 90, 0.0, 1_000));
            carry(u, 11151404); // 60% đánh thêm 100% công vào Pháp Sư, +10% bạo kích trong 2 lượt
            List<CombatUnit> foes = team("E_");
            link(List.of(u), foes);
            Random rng = new Random(seed * 7919L);
            List<BattleEventDto> events = new ArrayList<>();
            runner.roundStart(1, List.of(u), foes, rng, events);
            runner.afterAttack(1, u, CombatUnit.AttackKind.SKILL1, foes, rng, events);
            assertTrue(events.isEmpty());
            engine.performBasicAttack(1, u, foes, rng, events, 1.0);
            List<BattleEventDto> stand = events.stream().filter(e -> "Thế Thân".equals(e.skillName())).toList();
            if (stand.isEmpty()) {
                assertEquals(0.0, u.getEffectiveCritRate(), 1e-9);
                continue;
            }
            fired++;
            assertEquals("E_4", stand.get(0).targetUnitId(), "Ưu tiên Pháp Sư");
            assertEquals(0.10, u.getEffectiveCritRate(), 1e-9);
        }
        assertEquals(0.60, fired / 400.0, 0.07);
    }

    // ---------- Thời hạn và HUD ----------

    @Test
    void roundStartCarriesUnitStatesAndOtherEventsDoNot() {
        BattleReportDto r = engine.simulate(1, "T", "T", "bg", team("P_"), team("E_"), NONE, NONE, 7L);
        for (BattleEventDto e : r.events()) {
            assertEquals(e.type() == BattleEventType.ROUND_START, e.unitStates() != null);
        }
        assertTrue(r.events().stream().filter(e -> e.type() == BattleEventType.ROUND_START).findFirst().orElseThrow()
                .unitStates().containsKey("E_0"));
    }

    @Test
    void gearSkillsNeverEraseEarlierEvents() {
        List<CombatUnit> allies = team("P_");
        allies.forEach(u -> { carry(u, 13053); u.applyDamage(500_000); });
        BattleReportDto r = engine.simulate(1, "T", "T", "bg", allies, team("E_"), NONE, NONE, 7L);
        assertEquals(BattleEventType.ROUND_START, r.events().get(0).type());
        assertEquals(4, r.events().stream().filter(e -> e.round() == 1 && "Thẻ Tarot".equals(e.skillName())).count());
        assertEquals(r.totalRounds(), r.events().stream().filter(e -> e.type() == BattleEventType.ROUND_START).count());
    }

    // ---------- Tinh luyện và thuộc tính PvP ----------

    @Test
    void sigilRefineReplacesTheFlatLineAndRollsOnePercentLine() {
        SigilInstance sigil = new SigilInstance();
        sigil.setSigilType(SigilType.ATTACK);
        sigil.setGrade(SigilGrade.GOLD);
        assertEquals(7, SigilRefine.flatAttr(SigilType.ATTACK));
        assertEquals(Math.round(95 * SigilGrade.GOLD.getStatMultiplier()), SigilRefine.oldFlat(sigil));
        assertEquals(4_746L, SigilRefine.FLAT_VALUES.get(7));

        Map<Integer, Integer> counts = new java.util.HashMap<>();
        Random rng = new Random(11);
        for (int i = 0; i < 25_000; i++) counts.merge(SigilRefine.rollPercentAttr(rng), 1, Integer::sum);
        assertEquals(0.40, counts.get(10) / 25_000.0, 0.02);
        assertEquals(0.40, counts.get(11) / 25_000.0, 0.02);
        assertEquals(0.08, counts.get(109) / 25_000.0, 0.01);
        assertEquals(0.12, counts.get(12) / 25_000.0, 0.01);
    }

    @Test
    void pvpAttributesOnlyWorkBetweenPlayerTeams() {
        HeroStatsDto stats = new HeroStatsDto(1_000_000, 10_000, 0, 200, 0.0, 1_000)
                .withExtra(HeroStatsDto.Extra.NONE.plus(attr -> attr == 121 ? 5_000 : 0));
        List<Long> first = new ArrayList<>();
        for (boolean pvp : new boolean[]{false, true}) {
            List<CombatUnit> allies = List.of(unit("P_1", stats));
            List<CombatUnit> foes = List.of(unit("E_1", TANKY));
            BattleReportDto r = pvp
                    ? engine.simulateVersus(1, "T", "T", "bg", allies, foes, NONE, NONE, 7L,
                    CombatEngineService.SideLoadout.NONE, CombatEngineService.SideLoadout.NONE)
                    : engine.simulate(1, "T", "T", "bg", allies, foes, NONE, NONE, 7L);
            first.add(r.events().stream().filter(e -> "P_1".equals(e.actorUnitId()) && e.amount() > 0).findFirst().orElseThrow().amount());
        }
        assertEquals(1.5, (double) first.get(1) / first.get(0), 0.01, "+50% tăng ST PvP");
    }

    // ---------- Dựng trận ----------

    private List<BattleEventDto> cast(CombatScript.Skill skill, List<CombatUnit> allies, List<CombatUnit> foes, long seed) {
        link(allies, foes);
        List<BattleEventDto> events = new ArrayList<>();
        runner.castExternal(1, new ScriptBuffs.Source(null, 10_000, 500_000, 1_000), skill.script(), allies, foes,
                new Random(seed * 7919L), events, (target, kind, amount, applied, crit, counter, msg, hits, out) ->
                        out.add(new BattleEventDto(1, kind, "X", target.getUnitId(), skill.name(), amount, target.getShield(),
                                target.getCurrentHp(), 0, 0, crit, counter, applied, List.of(), List.of(), msg)));
        return events;
    }

    private static void carry(CombatUnit unit, int skillId) {
        unit.setExpansionSkills(new OriginalHeroExpansionService.CombatExtras(Map.of(), 0.0, List.of(), List.of(skillId)));
    }

    private static void link(List<CombatUnit> allies, List<CombatUnit> foes) {
        allies.forEach(u -> { u.setTeam(allies); u.setOpponents(foes); });
        foes.forEach(u -> { u.setTeam(foes); u.setOpponents(allies); });
    }

    private static List<CombatUnit> team(String side) {
        return List.of(unit(side + "0", TANKY), unit(side + "1", TANKY), unit(side + "4", TANKY), unit(side + "7", TANKY));
    }

    private static CombatUnit unit(String id, HeroStatsDto stats) {
        int slot = Integer.parseInt(id.substring(2));
        HeroRole role = slot == 0 ? HeroRole.TANK : slot == 1 ? HeroRole.DPS : slot == 4 ? HeroRole.CONTROL : HeroRole.SUPPORT;
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.COMBAT, role, Rarity.SSR, 1, 1, 1, 1, 0.0, "Đánh thường",
                OriginalHeroSkillAdapter.unavailableSkill(), OriginalHeroSkillAdapter.unavailableSkill(), "", "", 0, 0, 0, 0, 0,
                null, "", "", 0, "sanim_1", "#fff", "#fff");
        return new CombatUnit(id, id.startsWith("P"), slot, t, 60, 1, 1, false, stats, Map.of(), true, false);
    }
}
