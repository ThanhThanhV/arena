package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroExpansionService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/** Lời nguyền (TAB_Buffer Type 48, TAB_EffectShow[23]): bộc phát sau 2 lượt, cộng dồn từng tầng, kích nổ, nội tại 5 tướng Ám. */
@SpringBootTest
class OriginalCurseMechanicTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 1_000);

    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    // ---------- Số liệu từ bảng gốc ----------

    private SkillDefinition skill(long hero, long group, int level) {
        return adapter.compileActiveSkill(source.getSkillLevel(hero, group, level));
    }

    private void assertChances(long hero, long group, double pct, double... firstChance) {
        for (int lv = 1; lv <= 8; lv++) {
            SkillDefinition.CurseSpec c = skill(hero, group, lv).curse();
            assertNotNull(c, group + " Lv." + lv);
            assertEquals(firstChance[lv - 1], c.chances().get(0), 1e-9, group + " Lv." + lv);
            assertEquals(pct, c.atkPct(), 1e-9);
            assertEquals(2, c.duration());
        }
    }

    @Test
    void activeSkillsCarryTheOriginalCurseChancesAtAllEightLevels() {
        assertChances(51502, 515021, 0.30, .20, .30, .40, .416, .432, .448, .464, .48);
        assertChances(52501, 525011, 0.30, 1, 1, 1, 1, 1, 1, 1, 1);
        assertChances(52511, 525111, 0.30, .40, .50, .70, .728, .756, .784, .812, .84);
        assertChances(52511, 525113, 0.30, .40, .50, .70, .728, .756, .784, .812, .84);
        assertChances(52513, 525131, 0.30, .40, .60, .80, .83, .86, .90, .93, .96);
        assertChances(52513, 525133, 0.30, 1, 1, 1, 1, 1, 1, 1, 1);
        assertChances(53505, 535051, 0.30, 1, 1, 1, 1, 1, 1, 1, 1);
        assertChances(53505, 535053, 0.30, .40, .48, .58, .60, .62, .64, .66, .68);
        assertChances(53516, 535161, 0.30, 1, 1, 1, 1, 1, 1, 1, 1);
        assertChances(53516, 535163, 0.30, 1, 1, 1, 1, 1, 1, 1, 1);
        for (int lv = 1; lv <= 8; lv++) {
            assertEquals(List.of(1.0, 0.25), skill(52501, 525011, lv).curse().chances(), "Thần Thiên Trảm: 100% + 25%");
        }
    }

    @Test
    void detonationSurgeAndDebuffConditionsFollowTheTables() {
        for (int lv = 1; lv <= 8; lv++) {
            SkillDefinition.CurseSpec meliodas = skill(52501, 525013, lv).curse();
            assertTrue(meliodas.detonatesExisting());
            assertTrue(meliodas.chances().isEmpty(), "Hellblaze chỉ kích nổ, không gắn thêm");
            SkillDefinition.CurseSpec ainz = skill(52511, 525113, lv).curse();
            assertEquals(1, ainz.chances().size());
            assertEquals(lv == 1 ? 0.0 : 0.30, ainz.surgeChance(), 1e-9);
            assertEquals(lv == 1 ? 1.0 : 1.3, ainz.surgeDamageMult(), 1e-9);
            assertEquals(lv == 1 ? 0.0 : lv == 2 ? 0.80 : 1.0, ainz.surgeCurseChance(), 1e-9);
            SkillDefinition.CurseSpec orochi = skill(52513, 525133, lv).curse();
            assertTrue(orochi.requiresDebuff());
            assertEquals(lv == 1 ? 0.0 : 0.10, orochi.debuffLayerBonus(), 1e-9);
            assertEquals(lv == 1 ? 0.0 : 0.40, orochi.debuffLayerCap(), 1e-9);
        }
        // TAB_Buffer[22407110] = Choáng, u_EffectShow = {8}: mô tả của Killua chép nhầm từ Ainz
        assertNull(skill(22407, 224071, 1).curse());
        assertEquals(StatusEffectType.STUN, skill(22407, 224071, 1).effectType());
    }

    @Test
    void controlEffectsOfCurseSkillsKeepTheirOwnChance() {
        SkillDefinition menethil = skill(53505, 535053, 3);
        assertEquals(StatusEffectType.STUN, menethil.effectType());
        assertEquals(0.30, menethil.effectChance(), 1e-9);
        assertNull(skill(53505, 535053, 1).effectType(), "Lv.1 không có Choáng");
        SkillDefinition sasuke = skill(53516, 535161, 3);
        assertEquals(StatusEffectType.SILENCE, sasuke.effectType());
        assertEquals(0.55, sasuke.effectChance(), 1e-9);
        assertEquals(0.20, skill(52501, 525013, 3).effectChance(), 1e-9);
        SkillDefinition gilgamesh = skill(42502, 425021, 3);
        assertEquals(StatusEffectType.MAGIC_GUARD_DOWN, gilgamesh.effectType());
        assertEquals(1.0, gilgamesh.effectChance(), 1e-9);
        assertEquals(0.10, gilgamesh.effectPower(), 1e-9);
        double[] guardDown = {.45, .50, .55, .572, .594, .616, .638, .66};
        double[] ainzHeal = {.10, .12, .15, .156, .162, .168, .174, .18};
        for (int lv = 1; lv <= 8; lv++) {
            SkillDefinition slash = skill(52501, 525011, lv);
            assertEquals(StatusEffectType.MAGIC_GUARD_DOWN, slash.effectType());
            assertEquals(guardDown[lv - 1], slash.effectChance(), 1e-9);
            assertEquals(0.10, slash.effectPower(), 1e-9);
            assertEquals(ainzHeal[lv - 1], skill(52511, 525113, lv).healMaxHpPct(), 1e-9);
            assertTrue(skill(52511, 525113, lv).healSelfOnly());
        }
    }

    @Test
    void passivesAreReadFromTheirSkillRows() {
        double[] meliodas = {.40, .50, .60, .624, .648, .672, .696, .72};
        double[] meliodasDmg = {0, .10, .20, .208, .216, .224, .232, .24};
        double[] ainz = {.05, .10, .15, .156, .162, .168, .174, .18};
        double[] menethil = {.50, .65, .80, .832, .864, .896, .928, .96};
        double[] songoku = {.50, .50, .70, .728, .756, .784, .812, .84};
        for (int lv = 1; lv <= 8; lv++) {
            CombatUnit.CurseKitSpec k = kit(52501, 525014, lv);
            assertEquals(meliodas[lv - 1], k.basicAttackCurseChance(), 1e-9);
            assertEquals(meliodasDmg[lv - 1], k.basicAttackDamageBonus(), 1e-9);
            assertEquals(0.30, k.basicAttackCursePct(), 1e-9);
            k = kit(52511, 525114, lv);
            assertEquals(ainz[lv - 1], k.curseBonusAtkPct(), 1e-9);
            assertEquals(lv >= 3, k.detonateOnUltimate());
            assertEquals(lv >= 3 ? 2 : 0, k.selfCleanseOnSkill1());
            assertEquals(menethil[lv - 1], kit(53505, 535054, lv).onAttackedCurseChance(), 1e-9);
            assertEquals(songoku[lv - 1], kit(51502, 515024, lv).buffToCurseChance(), 1e-9);
            k = kit(54514, 545144, lv);
            assertEquals(lv == 1 ? 3 : lv == 2 ? 4 : 99, k.roundStartCleanseAllies());
            assertEquals(lv >= 3, k.roundStartCurseAllFoes());
        }
        assertNull(adapter.buildCurseKit(profiles.buildSyntheticProfile(43513L, 100, 10, 5)));
        assertNotNull(adapter.buildCurseKit(profiles.buildSyntheticProfile(52511L, 100, 10, 5)));
    }

    private static OriginalHeroExpansionService.CombatExtras aid(int group, int level) {
        return new OriginalHeroExpansionService.CombatExtras(Map.of(group, level), 0.0);
    }

    @Test
    void exclusiveWeaponAddsOneMoreCurseLayerToSkillOne() {
        CombatUnit p = unit("P_0", new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000),
                cast(1.0, 1, 99, SkillDefinition.CurseSpec.attach(0.30, 1.0)), NO_SKILL, Map.of());
        p.setExpansionSkills(new OriginalHeroExpansionService.CombatExtras(Map.of(), 1.0));
        assertEquals(600L, bursts(fight(List.of(p), List.of(dummy("E_0"))), "E_0").get(0).amount());
    }

    @Test
    void aidSkillsCloudAngelCursesOnHitAndLilithPunishesCursedTargets() {
        HeroStatsDto fast = new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000);
        CombatUnit cloud = unit("P_0", fast, NO_SKILL, NO_SKILL, Map.of());
        cloud.setExpansionSkills(aid(1405, 2));
        assertEquals(450L, bursts(fight(List.of(cloud), List.of(dummy("E_0"))), "E_0").get(0).amount(), "30% × 1.5");

        long[] dmg = new long[2];
        for (int i = 0; i < 2; i++) {
            CombatUnit lilith = unit("P_0", fast, cast(1.0, 1, 99, null), NO_SKILL, Map.of());
            if (i == 1) lilith.setExpansionSkills(aid(1415, 2));
            CombatUnit cursed = dummy("E_0");
            cursed.applyStatus(StatusEffectType.CURSE, 9, 1.0);
            dmg[i] = hit(fight(List.of(lilith), List.of(cursed)));
        }
        assertEquals(1.15, (double) dmg[1] / dmg[0], 0.01);
    }

    @Test
    void newStatusesChangeTheRightStats() {
        CombatUnit u = unit("E_0", new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.30, 1_000), NO_SKILL, NO_SKILL, Map.of());
        u.applyStatus(StatusEffectType.CRIT_DOWN, 2, 0.15);
        u.applyStatus(StatusEffectType.BLIND, 2, 0.10);
        u.applyStatus(StatusEffectType.MAGIC_GUARD_DOWN, 2, 0.10);
        assertEquals(0.15, u.getEffectiveCritRate(), 1e-9);
        assertEquals(0.90, u.getEffectiveAccuracy(), 1e-9);
        assertEquals(1.10, u.getDirectDamageReductionMultiplier(true), 1e-9);
        assertEquals(1.00, u.getDirectDamageReductionMultiplier(false), 1e-9);
        u.setExpansionSkills(aid(1418, 2));
        assertEquals(0.0, u.getAbnormalGuard(), 1e-9, "Aid level alone grants no attribute 127");
    }

    @Test
    void darkMagicianCardLowersCritCursesAndBuffsByCardLevel() {
        for (int lv : new int[]{1, 5, 6, 10}) {
            CombatUnit a = dummy("P_0");
            CombatUnit b = dummy("P_1");
            CombatUnit e = dummy("E_0");
            var slot = new CombatEngineService.DuelMonsterCombatSlot(null, "Hắc Ma Thuật Sư", "Hắc Ma Đạo", "#fff",
                    lv, lv <= 5 ? 3300 + 10 * lv : 3345 + lv, 33, 2, 0);
            var disk = new CombatEngineService.DuelDiskCombatSpec(1, 1, 1_000L, 1_000L, List.of(slot));
            BattleReportDto r = engine.simulate(1, "DM", "DM", "academy_courtyard", List.of(a, b), List.of(e),
                    NONE, NONE, 7L, null, disk);
            BattleEventDto onFoe = r.events().stream().filter(x -> x.type() == BattleEventType.DUEL_DISK_SKILL
                    && "E_0".equals(x.targetUnitId())).findFirst().orElseThrow();
            assertTrue(onFoe.targetStatuses().containsAll(List.of(StatusEffectType.CRIT_DOWN, StatusEffectType.CURSE)));
            assertFalse(onFoe.targetStatuses().contains(StatusEffectType.ATK_DOWN));
            assertEquals(lv <= 5 ? 1 : 2, r.events().stream().filter(x -> x.round() == 1
                    && x.type() == BattleEventType.DUEL_DISK_SKILL && x.appliedStatus() == StatusEffectType.ATK_UP).count());
        }
    }

    private CombatUnit.CurseKitSpec kit(long hero, long group, int level) {
        return adapter.buildCurseKit(List.of(source.getSkillLevel(hero, group, level)));
    }

    // ---------- Mô phỏng trận ----------

    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult,
                                   Map<TalentCode, Integer> talents) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.values()[0], HeroRole.values()[0], Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0,
                null, "", "", 0, "sanim_1", "#fff", "#fff");
        int slot = Integer.parseInt(id.substring(2));
        return new CombatUnit(id, id.startsWith("P"), slot, t, 60, 1, 1, false, stats, talents, true, true);
    }

    private static CombatUnit dummy(String id) {
        return unit(id, TANKY, NO_SKILL, NO_SKILL, Map.of());
    }

    private static SkillDefinition cast(double mult, int firstRound, int cooldown, SkillDefinition.CurseSpec curse) {
        return new SkillDefinition("Chiêu", "", SkillTargetType.ALL_ENEMIES, mult, 0.0, null, 0.0, 2, 0.0,
                firstRound, cooldown).withCurse(curse);
    }

    private BattleReportDto fight(List<CombatUnit> players, List<CombatUnit> enemies) {
        return engine.simulate(1, "CURSE", "Curse", "academy_courtyard", players, enemies, NONE, NONE, 7L);
    }

    private static List<BattleEventDto> bursts(BattleReportDto r, String target) {
        return r.events().stream().filter(e -> e.type() == BattleEventType.DOT_TICK
                && e.appliedStatus() == StatusEffectType.CURSE && target.equals(e.targetUnitId())).toList();
    }

    private static List<Integer> rounds(List<BattleEventDto> events) {
        return events.stream().map(BattleEventDto::round).toList();
    }

    @Test
    void curseBurstsOnceAfterTwoTurnsInsteadOfTickingEachTurn() {
        CombatUnit caster = unit("P_0", new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000),
                cast(1.0, 1, 99, SkillDefinition.CurseSpec.attach(0.30, 1.0)), NO_SKILL, Map.of());
        BattleReportDto r = fight(List.of(caster), List.of(dummy("E_0")));
        List<BattleEventDto> b = bursts(r, "E_0");
        assertEquals(List.of(2), rounds(b), "dính ở hiệp 1, hết 2 lượt ở cuối hiệp 2");
        assertEquals(300L, b.get(0).amount(), "30% của 1.000 Công");
        assertFalse(b.get(0).targetStatuses().contains(StatusEffectType.CURSE));
    }

    @Test
    void everyLayerKeepsItsOwnCountdownAndLayersAreUnlimited() {
        CombatUnit u = dummy("E_0");
        for (int i = 0; i < 5; i++) u.applyStatus(StatusEffectType.CURSE, 2, 100.0);
        assertEquals(5, u.getCurseStackCount());
        assertEquals(5, Collections.frequency(u.activeStatusList(), StatusEffectType.CURSE), "HUD hiện 5 tầng");
        u.tickStatusesEndOfRound();
        u.applyStatus(StatusEffectType.CURSE, 2, 40.0);
        u.tickStatusesEndOfRound();
        assertEquals(5, u.drainExpiredCurses().size());
        assertEquals(1, u.getCurseStackCount(), "tầng dính sau vẫn đếm riêng");
        u.tickStatusesEndOfRound();
        assertEquals(1, u.drainExpiredCurses().size());
        assertFalse(u.hasStatus(StatusEffectType.CURSE));
    }

    @Test
    void noCleanseEverRemovesTheCurse() {
        CombatUnit u = dummy("E_0");
        u.applyStatus(StatusEffectType.CURSE, 2, 100.0);
        u.applyStatus(StatusEffectType.CURSE, 2, 100.0);
        assertFalse(u.hasCleansableDebuff());
        u.applyStatus(StatusEffectType.ATK_DOWN, 9, 0.1);
        u.applyStatus(StatusEffectType.POISON, 9, 1.0);
        assertTrue(u.hasCleansableDebuff());
        // Lời Nguyền không chiếm lượt thanh tẩy của debuff khác
        assertEquals(1, u.cleanseDebuffs(1).size());
        assertEquals(1, u.cleanseRandomDebuffs(2, new java.util.Random(1)).size());
        assertTrue(u.cleanseDebuffs(99).isEmpty());
        assertTrue(u.cleanseRandomDebuffs(99, new java.util.Random(1)).isEmpty());
        assertTrue(u.cleanseOneNonControlDebuffExceptCurse(new java.util.Random(1)).isEmpty());
        assertEquals(List.of(StatusEffectType.CURSE, StatusEffectType.CURSE), u.activeStatusList());
        u.tickStatusesEndOfRound();
        u.tickStatusesEndOfRound();
        assertEquals(2, u.drainExpiredCurses().size(), "vẫn bộc phát đủ 2 tầng");
        u.applyStatus(StatusEffectType.IMMUNITY, 2, 0.0);
        assertFalse(u.applyStatus(StatusEffectType.CURSE, 2, 100.0));
    }

    @Test
    void purifyTalentLeavesTheCurseToBurst() {
        for (long seed = 1; seed <= 20; seed++) {
            CombatUnit e = unit("E_0", TANKY, NO_SKILL, NO_SKILL, Map.of(TalentCode.PURIFY_MIND, 4));
            e.applyStatus(StatusEffectType.CURSE, 2, 700.0);
            e.applyStatus(StatusEffectType.ATK_DOWN, 9, 0.1);
            BattleReportDto r = engine.simulate(1, "CURSE", "Curse", "academy_courtyard", List.of(dummy("P_0")), List.of(e),
                    NONE, NONE, seed);
            assertEquals(List.of(700L), bursts(r, "E_0").stream().map(BattleEventDto::amount).toList(), "seed " + seed);
            r.events().stream().filter(x -> TalentCode.PURIFY_MIND.getDisplayName().equals(x.skillName()) && x.round() == 1)
                    .forEach(x -> {
                        assertTrue(x.targetStatuses().contains(StatusEffectType.CURSE));
                        assertFalse(x.targetStatuses().contains(StatusEffectType.ATK_DOWN));
                    });
        }
    }

    @Test
    void deathStillClearsTheCurse() {
        CombatUnit u = dummy("E_0");
        u.applyStatus(StatusEffectType.CURSE, 2, 100.0);
        u.applyDamage(u.getMaxHp());
        u.revive(1_000L);
        assertEquals(0, u.getCurseStackCount());
        assertFalse(u.hasStatus(StatusEffectType.CURSE));
    }

    @Test
    void stunnedUnitsStillSufferTheBurst() {
        CombatUnit e = dummy("E_0");
        e.applyStatus(StatusEffectType.STUN, 9, 0.0);
        e.applyStatus(StatusEffectType.CURSE, 2, 500.0);
        assertEquals(List.of(2), rounds(bursts(fight(List.of(dummy("P_0")), List.of(e)), "E_0")));
    }

    @Test
    void tenacityOddGuardAndDamageReductionMitigateTheBurst() {
        CombatUnit e = unit("E_0", new HeroStatsDto(5_000_000, 1_000, 9_999, 50, 0.0, 0.0, 1.5, 1.0, 0.0, 0.0,
                        0.0, 0.10, 0.0, 0.0, 0.0, 0.0, 1_000),
                NO_SKILL, NO_SKILL, Map.of(TalentCode.TENACITY, 4, TalentCode.ODD_GUARD, 4));
        e.applyStatus(StatusEffectType.CURSE, 2, 10_000.0);
        assertEquals(4_696L, bursts(fight(List.of(dummy("P_0")), List.of(e)), "E_0").get(0).amount(),
                "10.000 × 90% × 80% × 1500/2300; phòng ngự không ảnh hưởng");
    }

    /** TAB_Describe[4411]: ST khác thường chịu Miễn thương chung, không chịu miễn vật lý / ma pháp. */
    @Test
    void abnormalDamageUsesGeneralReductionOnly() {
        HeroStatsDto plain = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1_000);
        HeroStatsDto general = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0, 1_000);
        HeroStatsDto typed = plain.withExtra(plain.extra().plus(id -> id == 16 || id == 17 ? 3_000 : 0));
        for (StatusEffectType type : List.of(StatusEffectType.CURSE, StatusEffectType.BURN, StatusEffectType.BLEED, StatusEffectType.POISON)) {
            assertEquals(10_000L, firstTick(plain, type), type + " không miễn thương");
            assertEquals(7_500L, firstTick(general, type), type + " Miễn thương 25%");
            assertEquals(10_000L, firstTick(typed, type), type + " miễn vật lý / ma pháp 30% không có tác dụng");
        }
    }

    private long firstTick(HeroStatsDto stats, StatusEffectType type) {
        CombatUnit e = unit("E_0", stats, NO_SKILL, NO_SKILL, Map.of());
        e.applyStatus(type, 2, 10_000.0);
        return fight(List.of(dummy("P_0")), List.of(e)).events().stream()
                .filter(x -> x.type() == BattleEventType.DOT_TICK && "E_0".equals(x.targetUnitId())).findFirst().orElseThrow().amount();
    }

    /** Q82: Dị Phòng giảm theo tỉ lệ nên Lời Nguyền hàng triệu vẫn giảm cùng số %. */
    @Test
    void oddGuardCutsTheSameShareOfHugeCurses() {
        HeroStatsDto huge = new HeroStatsDto(50_000_000, 1_000, 100, 50, 0.0, 1_000);
        double[] taken = {1.0, 1500.0 / 1700, 1500.0 / 1900, 1500.0 / 2100, 1500.0 / 2300};
        for (int g = 0; g <= 4; g++) {
            CombatUnit e = unit("E_0", huge, NO_SKILL, NO_SKILL, g == 0 ? Map.of() : Map.of(TalentCode.ODD_GUARD, g));
            e.applyStatus(StatusEffectType.CURSE, 2, 1_000_000.0);
            assertEquals(1_000_000 * taken[g], bursts(fight(List.of(dummy("P_0")), List.of(e)), "E_0").get(0).amount(), 1.0, "cấp " + g);
        }
    }

    @Test
    void detonationConsumesExistingLayersImmediately() {
        CombatUnit caster = unit("P_0", new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000),
                NO_SKILL, cast(1.0, 1, 99, new SkillDefinition.CurseSpec(List.of(), 0.2, 2, false, 0, 0, true, 0, 1, 0)), Map.of());
        CombatUnit e = dummy("E_0");
        e.applyStatus(StatusEffectType.CURSE, 2, 500.0);
        e.applyStatus(StatusEffectType.CURSE, 2, 700.0);
        List<BattleEventDto> b = bursts(fight(List.of(caster), List.of(e)), "E_0");
        assertEquals(List.of(1), rounds(b), "nổ ngay hiệp 1 và không bộc phát lần nữa");
        assertEquals(1_200L, b.get(0).amount());
    }

    @Test
    void detonationKillIsResolvedExactlyOnce() {
        CombatUnit caster = unit("P_0", new HeroStatsDto(5_000_000, 10, 100, 300, 0.0, 1_000),
                NO_SKILL, cast(1.0, 1, 99, new SkillDefinition.CurseSpec(List.of(), 0.2, 2, false, 0, 0, true, 0, 1, 0)), Map.of());
        CombatUnit e = unit("E_0", new HeroStatsDto(5_000, 10, 100, 50, 0.0, 1_000), NO_SKILL, NO_SKILL, Map.of());
        e.applyStatus(StatusEffectType.CURSE, 2, 9_000.0);
        BattleReportDto r = fight(List.of(caster), List.of(e));
        assertTrue(r.victory());
        assertEquals(1, r.events().stream().filter(x -> x.type() == BattleEventType.DEATH).count());
    }

    @Test
    void ainzAddsAttackPercentAndDetonatesOnlyOlderCurses() {
        CombatUnit ainz = unit("P_0", new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000),
                NO_SKILL, cast(1.0, 1, 99, SkillDefinition.CurseSpec.attach(0.30, 1.0)), Map.of());
        ainz.setCurseKit(kit(52511, 525114, 3));
        CombatUnit e = dummy("E_0");
        e.applyStatus(StatusEffectType.CURSE, 2, 700.0);
        List<BattleEventDto> b = bursts(fight(List.of(ainz), List.of(e)), "E_0");
        assertEquals(List.of(1, 2), rounds(b));
        assertEquals(700L, b.get(0).amount());
        assertEquals(450L, b.get(1).amount(), "(30% + 15%) × 1.000 Công");
    }

    @Test
    void conditionalCurseNeedsADebuffAndLayersRaiseSkillDamage() {
        SkillDefinition orochi = cast(1.0, 1, 99, skill(52513, 525133, 3).curse());
        HeroStatsDto fast = new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000);
        BattleReportDto clean = fight(List.of(unit("P_0", fast, orochi, NO_SKILL, Map.of())), List.of(dummy("E_0")));
        assertTrue(bursts(clean, "E_0").isEmpty());

        CombatUnit debuffed = dummy("E_0");
        for (int i = 0; i < 6; i++) debuffed.applyStatus(StatusEffectType.CURSE, 9, 1.0);
        BattleReportDto r = fight(List.of(unit("P_0", fast, orochi, NO_SKILL, Map.of())), List.of(debuffed));
        assertEquals(List.of(300L), bursts(r, "E_0").stream().filter(x -> x.round() == 2).map(BattleEventDto::amount).toList());
        double ratio = (double) hit(r) / hit(clean);
        assertEquals(1.40, ratio, 0.01, "6 tầng debuff chạm trần +40%");
    }

    private static long hit(BattleReportDto r) {
        return r.events().stream().filter(e -> e.type() == BattleEventType.ACTIVE_SKILL).findFirst().orElseThrow().amount();
    }

    @Test
    void menethilCursesAttackersAndTheCurseBurstsAtTheEndOfTheNextRound() {
        CombatUnit tank = dummy("P_0");
        tank.setCurseKit(new CombatUnit.CurseKitSpec(0, 0, 0, 0, 0, false, 1.0, 0, 0, false));
        BattleReportDto r = fight(List.of(tank), List.of(
                unit("E_0", new HeroStatsDto(5_000_000, 10, 100, 300, 0.0, 1_000), NO_SKILL, NO_SKILL, Map.of())));
        List<Integer> rounds = rounds(bursts(r, "E_0"));
        assertEquals(2, rounds.get(0), "dính trong hiệp 1 → bộc phát cuối hiệp 2");
        assertEquals(300L, bursts(r, "E_0").get(0).amount());
    }

    @Test
    void inoriCursesAllFoesAndCleansesEverythingButCurseAndControl() {
        CombatUnit inori = dummy("P_0");
        inori.setCurseKit(kit(54514, 545144, 3));
        CombatUnit ally = dummy("P_1");
        ally.applyStatus(StatusEffectType.CURSE, 9, 50.0);
        ally.applyStatus(StatusEffectType.STUN, 9, 0.0);
        ally.applyStatus(StatusEffectType.ATK_DOWN, 9, 0.1);
        BattleReportDto r = fight(List.of(inori, ally), List.of(dummy("E_0"), dummy("E_1")));
        for (String id : List.of("E_0", "E_1")) {
            assertEquals(2, bursts(r, id).get(0).round());
            assertEquals(300L, bursts(r, id).get(0).amount());
        }
        BattleEventDto cleanse = r.events().stream().filter(e -> e.type() == BattleEventType.PASSIVE_TRIGGER
                && "P_1".equals(e.targetUnitId())).findFirst().orElseThrow();
        assertEquals(1, cleanse.round());
        List<StatusEffectType> left = new ArrayList<>(cleanse.targetStatuses());
        assertFalse(left.contains(StatusEffectType.ATK_DOWN));
        assertTrue(left.containsAll(Arrays.asList(StatusEffectType.CURSE, StatusEffectType.STUN)));
    }

    @Test
    void meliodasBasicAttacksCurse() {
        CombatUnit m = unit("P_0", new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000), NO_SKILL, NO_SKILL, Map.of());
        m.setCurseKit(new CombatUnit.CurseKitSpec(1.0, 0.30, 0.20, 0, 0, false, 0, 0, 0, false));
        BattleReportDto r = fight(List.of(m), List.of(dummy("E_0")));
        assertEquals(300L, bursts(r, "E_0").get(0).amount());
        assertEquals(StatusEffectType.CURSE, r.events().stream()
                .filter(e -> e.type() == BattleEventType.BASIC_ATTACK && "P_0".equals(e.actorUnitId()))
                .findFirst().orElseThrow().appliedStatus());
    }
}
