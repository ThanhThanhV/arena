package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.HeroPassiveKit;
import com.academy.arena.service.OriginalHeroExpansionService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/** Lỗi tìm được khi rà từng tướng 5 sao (docs/KE_HOACH_RA_TUONG_5_SAO.md). */
@SpringBootTest
class FiveStarHeroAuditTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 1_000);
    private static final HeroStatsDto FAST = new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000);
    private static final HeroStatsDto FRAIL = new HeroStatsDto(10, 1_000, 0, 1, 0.0, 1_000);
    /** Né 45%, chính xác 100%. */
    private static final HeroStatsDto DODGY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 0.0, 1.5, 1.0, 0.45, 0.0,
            0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1_000L);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();

    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;

    private final CombatEngineService engine = new CombatEngineService();

    private SkillDefinition skill(long group, int level) {
        return adapter.compileActiveSkill(source.getSkillLevel(group / 10, group, level));
    }

    private HeroPassiveKit kit(long group, int level) {
        return HeroPassiveKit.of(List.of(source.getSkillLevel(group / 10, group, level)));
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, HeroPassiveKit kit, Faction faction) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", faction, HeroRole.DPS, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_1", "#fff", "#fff");
        CombatUnit u = new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false, stats, Map.of(), true, true);
        u.setPassiveKit(kit);
        return u;
    }

    private static CombatUnit dummy(String id, HeroStatsDto stats) {
        return unit(id, stats, NO_SKILL, NO_SKILL, null, Faction.SCIENCE);
    }

    private BattleReportDto fight(List<CombatUnit> mine, List<CombatUnit> foes, long seed) {
        return engine.simulate(1, "T", "T", "", mine, foes, NONE, NONE, seed * 0x9E3779B97F4A7C15L); // seed nhỏ cho số ngẫu nhiên đầu gần như nhau
    }

    private static List<BattleEventDto> hits(BattleReportDto r, int round, BattleEventType type) {
        return r.events().stream().filter(e -> e.round() == round && e.type() == type && "P_0".equals(e.actorUnitId())).toList();
    }

    @Test
    void enumaElishHitsEveryEnemyForTheSameDamage() {
        CombatUnit gil = unit("P_0", FAST, NO_SKILL, skill(425023, 3), null, Faction.DIVINE);
        List<CombatUnit> foes = List.of(dummy("E_0", TANKY), dummy("E_1", TANKY), dummy("E_2", TANKY), dummy("E_4", TANKY), dummy("E_7", TANKY));
        List<BattleEventDto> ult = hits(fight(List.of(gil), foes, 7L), 2, BattleEventType.ULTIMATE);
        assertEquals(5, ult.size());
        assertEquals(1, ult.stream().map(BattleEventDto::amount).distinct().count());
    }

    @Test
    void enumaElishCannotBeDodged() {
        for (long seed = 0; seed < 40; seed++) {
            CombatUnit gil = unit("P_0", FAST, NO_SKILL, skill(425023, 3), null, Faction.SCIENCE);
            BattleReportDto r = fight(List.of(gil), List.of(dummy("E_0", DODGY), dummy("E_4", DODGY)), seed);
            assertEquals(2, hits(r, 2, BattleEventType.ULTIMATE).size());
        }
    }

    @Test
    void aFullyDodgedSkillIsStillShownAndTheKingGuardIsAnnounced() {
        boolean seen = false;
        for (long seed = 0; seed < 80 && !seen; seed++) {
            CombatUnit gil = unit("P_0", FAST, skill(425021, 3), NO_SKILL, null, Faction.SCIENCE);
            BattleReportDto r = fight(List.of(gil), List.of(dummy("E_0", DODGY)), seed);
            List<BattleEventDto> cast = hits(r, 1, BattleEventType.ACTIVE_SKILL);
            assertEquals(1, cast.size());
            assertTrue(hits(r, 1, BattleEventType.BUFF).stream().anyMatch(e -> e.appliedStatus() == StatusEffectType.KING_GUARD));
            seen = cast.get(0).amount() == 0L;
        }
        assertTrue(seen);
    }

    @Test
    void gilgameshAuraEndsWhenHeDies() {
        CombatUnit gil = unit("P_0", FRAIL, NO_SKILL, NO_SKILL, kit(425024, 3), Faction.DIVINE);
        CombatUnit ally = unit("P_4", TANKY, NO_SKILL, NO_SKILL, null, Faction.DIVINE);
        BattleReportDto r = fight(List.of(gil, ally), List.of(dummy("E_0", TANKY)), 1L);
        assertTrue(r.events().stream().anyMatch(e -> e.round() == 1 && "P_4".equals(e.targetUnitId()) && e.appliedStatus() == StatusEffectType.ATK_UP));
        assertFalse(gil.isAlive());
        assertEquals(1_000L, ally.getEffectiveAtk());
    }

    @Test
    void hadesWeaponRemovesTheExhaustion() {
        for (long seed = 0; seed < 30; seed++) {
            CombatUnit hades = unit("P_0", FAST, NO_SKILL, skill(515073, 1), null, Faction.DEMON);
            hades.setExpansionSkills(new OriginalHeroExpansionService.CombatExtras(Map.of(), 0.0, List.of(15150741)));
            BattleReportDto r = fight(List.of(hades), List.of(dummy("E_0", TANKY)), seed);
            assertTrue(r.events().stream().noneMatch(e -> "P_0".equals(e.targetUnitId()) && e.appliedStatus() == StatusEffectType.STUN));
        }
    }

    @Test
    void reiSpeedAndAttackGoToTheSameTwoAllies() {
        for (long seed = 0; seed < 20; seed++) {
            CombatUnit rei = unit("P_0", FAST, skill(145111, 3), NO_SKILL, null, Faction.SCIENCE);
            BattleReportDto r = fight(List.of(rei, dummy("P_1", TANKY), dummy("P_4", TANKY), dummy("P_7", TANKY), dummy("P_8", TANKY)),
                    List.of(dummy("E_0", TANKY)), seed);
            long buffed = hits(r, 1, BattleEventType.BUFF).stream().map(BattleEventDto::targetUnitId).distinct().count();
            assertEquals(2L, buffed);
        }
    }

    @Test
    void hieiPrefersEnemiesLosingHp() {
        for (long seed = 0; seed < 20; seed++) {
            CombatUnit hiei = unit("P_0", FAST, NO_SKILL, skill(325163, 3), null, Faction.COMBAT);
            List<CombatUnit> foes = List.of(dummy("E_0", TANKY), dummy("E_1", TANKY), dummy("E_2", TANKY), dummy("E_4", TANKY), dummy("E_7", TANKY));
            foes.get(4).applyStatus(StatusEffectType.BLEED, 9, 1.0);
            BattleReportDto r = fight(List.of(hiei), foes, seed);
            assertTrue(hits(r, 2, BattleEventType.ULTIMATE).stream().anyMatch(e -> "E_7".equals(e.targetUnitId())));
        }
    }

    @Test
    void gojoDomainOnlyBoostsGojo() {
        CombatUnit gojo = unit("P_0", TANKY, NO_SKILL, NO_SKILL, null, Faction.DEMON);
        gojo.setGojoKit(new CombatUnit.GojoKitSpec(1.40, 0.50, false, 0.0, 0.0, 0.0, true, 0.25));
        CombatUnit ally = dummy("P_4", TANKY);
        CombatUnit foe = dummy("E_0", TANKY);
        fight(List.of(gojo, ally), List.of(foe), 2L);
        assertEquals(0.25, gojo.getEffectiveDamageBonus(), 1e-9);
        assertEquals(0.0, ally.getEffectiveDamageBonus(), 1e-9);
        assertEquals(1.0, foe.getDamageTakenMultiplier(), 1e-9);
    }

    @Test
    void dioInnerBleedRespectsControlResistance() {
        HeroStatsDto resist = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.80, 0.0, 0.0, 1_000L);
        CombatUnit dio = unit("P_0", FAST, NO_SKILL, NO_SKILL, kit(625044, 1), Faction.CHAOS);
        BattleReportDto r = fight(List.of(dio), List.of(dummy("E_0", resist)), 3L);
        assertTrue(r.events().stream().noneMatch(e -> e.appliedStatus() == StatusEffectType.INNER_BLEED));
    }

    @Test
    void openingHitAlreadyBenefitsFromTheOnAttackDebuff() {
        HeroStatsDto armored = new HeroStatsDto(5_000_000, 1_000, 5_000, 50, 0.0, 1_000);
        long weakest = Long.MAX_VALUE;
        long strongest = 0L;
        int with = 0;
        int without = 0;
        for (long seed = 1; seed <= 200; seed++) {
            CombatUnit angemon = unit("P_0", FAST, NO_SKILL, NO_SKILL, kit(125154, 3), Faction.SCIENCE);
            CombatUnit foe = dummy("E_0", armored);
            foe.applyDamage(2_500_000);
            BattleReportDto r = fight(List.of(angemon), List.of(foe), seed);
            BattleEventDto first = hits(r, 1, BattleEventType.BASIC_ATTACK).stream().filter(e -> "P_0".equals(e.actorUnitId())).findFirst().orElseThrow();
            boolean shredded = r.events().stream().anyMatch(e -> e.round() == 1 && "E_0".equals(e.targetUnitId()) && e.appliedStatus() == StatusEffectType.DEF_DOWN);
            if (shredded) { with++; weakest = Math.min(weakest, first.amount()); }
            else { without++; strongest = Math.max(strongest, first.amount()); }
        }
        assertTrue(with > 0 && without > 0, with + "/" + without);
        assertTrue(weakest > strongest, weakest + " <= " + strongest);
    }

    @Test
    void onlyDiosInnerBleedSurvivesCleansing() {
        CombatUnit dio = unit("P_0", FAST, NO_SKILL, NO_SKILL, kit(625044, 1), Faction.CHAOS);
        CombatUnit akuma = unit("P_1", FAST, NO_SKILL, NO_SKILL, kit(335084, 1), Faction.COMBAT);
        CombatUnit a = dummy("E_0", TANKY);
        CombatUnit b = dummy("E_1", TANKY);
        a.applyStatus(StatusEffectType.INNER_BLEED, 3, 10.0, dio);
        b.applyStatus(StatusEffectType.INNER_BLEED, 3, 10.0, akuma);
        a.cleanseDebuffs(99);
        b.cleanseDebuffs(99);
        assertTrue(a.hasStatus(StatusEffectType.INNER_BLEED));
        assertFalse(b.hasStatus(StatusEffectType.INNER_BLEED));
    }

    /** report_61503: Kurumi còn đúng 95% sát thương sau khi bị thu hồn; Yhwach nhận 10% công mỗi đồng đội, không phải 20%. */
    @Test
    void yhwachTakesTwiceWhatHisAlliesLose() {
        double[] shown = {0.04, 0.06, 0.10, 0.104, 0.108, 0.112, 0.116, 0.12};
        for (int lv = 1; lv <= 8; lv++) {
            CombatUnit yhwach = unit("P_0", FAST, NO_SKILL, skill(615033, 1), kit(615034, lv), Faction.CHAOS);
            CombatUnit a = dummy("P_4", TANKY);
            CombatUnit b = dummy("P_7", TANKY);
            fight(List.of(yhwach, a, b), List.of(dummy("E_0", TANKY)), lv);
            assertEquals(1_000 * (1 - shown[lv - 1] / 2), a.getEffectiveAtk(), 1.0, "Lv." + lv);
            assertEquals(1_000 * (1 + 2 * shown[lv - 1]), yhwach.getEffectiveAtk(), 1.0, "Lv." + lv);
        }
    }

    /** Mô tả ghi 10% / 15% / 20% nhưng bảng cho mọi cấp chung một buffer 20%. */
    @Test
    void ioriCritBonusFollowsTheSkillLevel() {
        double[] crit = {0.10, 0.15, 0.20, 0.20, 0.20, 0.20, 0.20, 0.20};
        for (int lv = 1; lv <= 8; lv++) {
            int hits = 0;
            int crits = 0;
            for (long seed = 1; seed <= 1_500; seed++) {
                CombatUnit iori = unit("P_0", FAST, NO_SKILL, skill(515153, lv), null, Faction.DEMON);
                BattleReportDto r = fight(List.of(iori), List.of(dummy("E_0", TANKY)), seed);
                for (BattleEventDto e : hits(r, 2, BattleEventType.ULTIMATE)) {
                    hits++;
                    if (e.crit()) crits++;
                }
            }
            assertEquals(crit[lv - 1], (double) crits / hits, 0.03, "Lv." + lv);
        }
    }

    /** Mô tả Lv.4-8 đứng yên ở 60%, bảng tăng 62 / 65 / 67 / 70 / 72% như mọi kỹ năng khác. */
    @Test
    void esdeseSlowChanceKeepsGrowingPastLevelThree() {
        double[] odds = {0.40, 0.50, 0.60, 0.62, 0.65, 0.67, 0.70, 0.72};
        for (int lv = 1; lv <= 8; lv++) {
            int slowed = 0;
            for (long seed = 1; seed <= 2_000; seed++) {
                CombatUnit esdese = unit("P_0", FAST, skill(225161, lv), NO_SKILL, null, Faction.MAGIC);
                BattleReportDto r = fight(List.of(esdese), List.of(dummy("E_0", TANKY)), seed);
                if (r.events().stream().anyMatch(e -> e.round() == 1 && e.appliedStatus() == StatusEffectType.SPD_DOWN)) slowed++;
            }
            assertEquals(odds[lv - 1], slowed / 2_000.0, 0.035, "Lv." + lv);
        }
    }

    /** TAB_Trigger[704..712]: Lv.1-2 $16 = 2 địch, từ Lv.3 $17 = 3 địch, không gieo tỉ lệ (report_1133). */
    @Test
    void railgunSealsRandomEnemies() {
        for (int lv : new int[]{1, 2, 3, 8}) {
            CombatUnit mikoto = unit("P_0", FAST, NO_SKILL, skill(425103, 3), kit(425104, lv), Faction.DIVINE);
            List<CombatUnit> foes = List.of(dummy("E_0", TANKY), dummy("E_1", TANKY), dummy("E_2", TANKY), dummy("E_4", TANKY), dummy("E_7", TANKY));
            BattleReportDto r = fight(List.of(mikoto), foes, lv);
            long sealed = r.events().stream().filter(e -> e.round() == 2 && e.appliedStatus() == StatusEffectType.SEAL)
                    .map(BattleEventDto::targetUnitId).distinct().count();
            assertEquals(lv >= 3 ? 3L : 2L, sealed, "Lv." + lv);
        }
    }

    @Test
    void dioStealsAttackAndTheIconSitsOnTheVictim() {
        boolean seen = false;
        for (long seed = 0; seed < 30 && !seen; seed++) {
            CombatUnit dio = unit("P_0", FAST, NO_SKILL, NO_SKILL, kit(625044, 3), Faction.CHAOS);
            BattleReportDto r = fight(List.of(dio), List.of(dummy("E_0", TANKY)), seed);
            assertTrue(r.events().stream().noneMatch(e -> e.targetStatuses() != null && e.targetStatuses().contains(StatusEffectType.ATK_DOWN)));
            seen = r.events().stream().anyMatch(e -> "E_0".equals(e.targetUnitId()) && e.targetStatuses().contains(StatusEffectType.ATK_STOLEN));
        }
        assertTrue(seen);
    }

    /** Vũ Khí Độc Quyền Bậc 3 của Hades, Beerus (hiện icon), Kirito, Tohka (buffer ẩn): thủ +5%. */
    @Test
    void gradeThreeWeaponsRaiseDefenceByFivePercent() {
        for (int id : new int[]{15150731, 15150831, 13151731, 14151431}) {
            CombatUnit hero = unit("P_0", TANKY, NO_SKILL, NO_SKILL, null, Faction.DEMON);
            long before = hero.getEffectiveDef();
            hero.setExpansionSkills(new OriginalHeroExpansionService.CombatExtras(Map.of(), 0.0, List.of(id)));
            BattleReportDto r = fight(List.of(hero), List.of(dummy("E_0", TANKY)), 1L);
            assertEquals(Math.round(before * 1.05), hero.getEffectiveDef(), 1L, "" + id);
            assertEquals(id == 15150731 || id == 15150831,
                    r.events().stream().anyMatch(e -> "P_0".equals(e.targetUnitId()) && e.appliedStatus() == StatusEffectType.DEF_UP), "" + id);
        }
    }

    /** TAB_Buffer[61503434]: CoexistType 5, CoexistValue 4. */
    @Test
    void yhwachHolySlayStopsAtFourStacks() {
        CombatUnit yhwach = unit("P_8", TANKY, NO_SKILL, NO_SKILL, kit(615034, 3), Faction.CHAOS);
        List<CombatUnit> team = new java.util.ArrayList<>(List.of(yhwach));
        for (int slot : new int[]{0, 1, 2, 3, 4}) team.add(dummy("P_" + slot, FRAIL));
        BattleReportDto r = fight(team, List.of(dummy("E_0", FAST), dummy("E_1", FAST), dummy("E_2", FAST), dummy("E_3", FAST), dummy("E_4", FAST), dummy("E_5", FAST)), 5L);
        assertTrue(r.events().stream().filter(e -> e.appliedStatus() == StatusEffectType.HOLY_SLAY).count() >= 5);
        assertEquals(0.40, yhwach.getEffectiveDamageBonus(), 1e-9);
    }
}
