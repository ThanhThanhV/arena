package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalBufferCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.CombatPassiveType;
import com.academy.arena.domain.enums.DuelMonsterCode;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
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
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.OriginalHeroStatCalculatorService;
import com.academy.arena.service.StatCalculatorService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Kiểm chứng toàn bộ các lỗi đã sửa trong hệ thống tính chỉ số từ vật phẩm/mở rộng,
 * công thức sát thương, buff/debuff, DoT và sát thương bị động.
 */
class CombatMechanicsAndItemBonusesAuditTest {

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combatEngine = new CombatEngineService();
    private final StatCalculatorService statCalc = new StatCalculatorService();
    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    @Test
    void applyOriginalAttrMapAppliesAllFlatPercentAndSecondaryStatsWithoutDropping() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var progCat = new OriginalHeroProgressionCatalog(mapper, loader);
        var eqCat = new OriginalEquipmentCatalog(mapper, loader);
        var origStatCalc = new OriginalHeroStatCalculatorService(progCat, eqCat, statCalc);

        HeroStatsDto base = new HeroStatsDto(
                100_000, 10_000, 2_000, 500, 0.10,
                0.05, 1.50, 1.00, 0.02, 0.0,
                0.05, 0.05, 0.05, 0.05, 0.0, 0.05, 50_000
        );

        Map<Integer, Long> attrs = new LinkedHashMap<>();
        attrs.put(6, 5_000L);     // +5000 flat HP
        attrs.put(7, 800L);       // +800 flat ATK
        attrs.put(8, 200L);       // +200 flat DEF
        attrs.put(9, 25L);        // +25 flat SPD
        attrs.put(10, 1000L);     // +10% HP
        attrs.put(11, 1500L);     // +15% ATK
        attrs.put(12, 2000L);     // +20% DEF
        attrs.put(13, 1000L);     // +10% SPD
        attrs.put(14, 600L);      // +6% ST vật lý
        attrs.put(15, 900L);      // +9% ST ma pháp
        attrs.put(102, 500L);     // +5% Bạo kích
        attrs.put(103, 400L);     // +4% Kháng bạo
        attrs.put(120, 300L);     // +3% Miễn giảm bạo thương -> extra.critGuard
        attrs.put(104, 500L);     // +5% Né
        attrs.put(105, 600L);     // +6% Chính xác
        attrs.put(106, 1000L);    // +10% Bạo thương
        attrs.put(107, 700L);     // +7% Khống chế
        attrs.put(108, 800L);     // +8% Kháng khống
        attrs.put(109, 1000L);    // +10% Tăng ST
        attrs.put(110, 1200L);    // +12% Miễn giảm ST
        attrs.put(111, 500L);     // +5% Trị liệu
        attrs.put(112, 400L);     // +4% Được trị liệu

        HeroStatsDto phys = origStatCalc.applyOriginalAttrMap(base, attrs, false);
        HeroStatsDto mag = origStatCalc.applyOriginalAttrMap(base, attrs, true);

        assertEquals(115_000L, phys.hp());
        assertEquals(12_300L, phys.atk());
        assertEquals(2_600L, phys.def());
        assertEquals(575, phys.spd());
        assertEquals(0.15, phys.critRate(), 1e-6);
        assertEquals(0.09, phys.critResist(), 1e-6);   // 0.05 + 0.04 (103); 120 là chỉ số riêng
        assertEquals(0.03, phys.extra().critGuard(), 1e-9);
        assertEquals(0.04, phys.extra().healReceived(), 1e-9);
        assertEquals(1.60, phys.critDamage(), 1e-6);
        assertEquals(0.07, phys.dodge(), 1e-6);
        assertEquals(1.06, phys.accuracy(), 1e-6);
        assertEquals(0.12, phys.effectHit(), 1e-6);
        assertEquals(0.13, phys.effectResist(), 1e-6);
        assertEquals(0.21, phys.damageBonus(), 1e-6);  // 0.05 + 0.10 (109) + 0.06 (14 phys)
        assertEquals(0.24, mag.damageBonus(), 1e-6);   // 0.05 + 0.10 (109) + 0.09 (15 mag)
        assertEquals(0.17, phys.damageReduction(), 1e-6);
        assertEquals(0.10, phys.healBonus(), 1e-6);    // 0.05 + 0.05 (111); 112 là được trị liệu
        assertTrue(phys.combatPower() > base.combatPower());
    }

    @Test
    void c10RuneRefineLv2AndRelicSubStat109MapToDamageBonusNotCritDamageAndPreserveExtraPower() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var progCat = new OriginalHeroProgressionCatalog(mapper, loader);
        var srcCat = new OriginalHeroSourceCatalog(mapper, loader);
        var eqCat = new OriginalEquipmentCatalog(mapper, loader);
        var origStatCalc = new OriginalHeroStatCalculatorService(progCat, eqCat, statCalc);

        var heroCat = new OriginalHeroCatalog(mapper, loader);
        var profileSvc = new OriginalHeroCombatProfileService(heroCat, srcCat, progCat, null, null);
        var profile = profileSvc.getDefaultProfile(41514L);

        SigilInstance refinedSigil = new SigilInstance();
        refinedSigil.setPlayerId(1L);
        refinedSigil.setSigilType(SigilType.ATTACK);
        refinedSigil.setGrade(SigilGrade.GOLD);
        refinedSigil.setSkill1Code(TalentCode.FURY_CRIT);
        refinedSigil.setSkill1Grade(1);
        refinedSigil.setRefineLevel(2);
        refinedSigil.setRefineAttr(109); // dòng % rút được: +5% Tăng ST

        RelicInstance relic109 = new RelicInstance();
        relic109.setPlayerId(1L);
        relic109.setSlotType(RelicSlotType.CROWN);
        relic109.setSetType(RelicSetType.CRIMSON_FLAME);
        relic109.setGrade(RelicGrade.PERFECT);
        relic109.setOriginalConfigId(107313); // Hoàn Mỹ 1 sao, ô 3
        relic109.setProps("5:200:0;11:300:0"); // +2% bạo kích, +3% trị liệu

        RelicInstance relic112 = new RelicInstance();
        relic112.setPlayerId(1L);
        relic112.setSlotType(RelicSlotType.CHALICE);
        relic112.setSetType(RelicSetType.CRIMSON_FLAME);
        relic112.setGrade(RelicGrade.PERFECT);
        relic112.setOriginalConfigId(101312); // khác bộ nên không có hiệu quả bộ
        relic112.setProps("16:200:0;14:200:0"); // +2% né, +2% kháng bạo

        HeroStatsDto noC10 = origStatCalc.computeHeroStats(profile, List.of(), List.of(), List.of(), List.of(), 0);
        HeroStatsDto withC10 = origStatCalc.computeHeroStats(profile, List.of(), List.of(), List.of(refinedSigil), List.of(relic109, relic112), 0);

        assertEquals(noC10.damageBonus() + 0.05, withC10.damageBonus(), 1e-6, "RuneRefine Lv2 (+5%) must add to damageBonus");
        assertEquals(noC10.critDamage(), withC10.critDamage(), 1e-6, "Attribute 109 must NOT leak into critDamage");
        assertEquals(noC10.healBonus() + 0.03, withC10.healBonus(), 1e-6, "Bảo Khí 111 must add to healBonus");
        assertEquals(noC10.dodge() + 0.02, withC10.dodge(), 1e-6, "Bảo Khí 104 must add to dodge");
        assertEquals(noC10.critResist() + 0.02, withC10.critResist(), 1e-6, "Bảo Khí 103 must add to critResist");
        assertEquals(noC10.damageReduction(), withC10.damageReduction(), 1e-6, "Attribute 112 must NOT leak into damageReduction");
    }

    @Test
    void guildTechPreservesExtraCombatPower() {
        HeroStatsDto withExtra = new HeroStatsDto(
                50_000, 5_000, 1_000, 200, 0.10,
                0, 1.50, 1.00, 0, 0, 0, 0, 0, 0, 0, 0,
                statCalc.computeCombatPower(50_000, 5_000, 1_000, 200, 0.10) + 12_345L
        );
        HeroStatsDto afterTech = statCalc.applyGuildTech(withExtra, HeroRole.DPS, 5);
        long baseOnlyAfter = statCalc.computeCombatPower(afterTech.hp(), afterTech.atk(), afterTech.def(), afterTech.spd(), afterTech.critRate());
        assertEquals(baseOnlyAfter + 12_345L, afterTech.combatPower(), "applyGuildTech must preserve extra combatPower (e.g. skillFightAdd)");
    }

    @Test
    void applyStatusDoesNotDowngradeStrongerBuffOrShortenDuration() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroStatsDto stats = new HeroStatsDto(30_000, 4_000, 1_000, 200, 0.0, 10_000);
        CombatUnit u = new CombatUnit("P_0", true, 0, hero, 30, 1, false, stats, Map.of());

        u.applyStatus(StatusEffectType.ATK_UP, 3, 0.35);
        u.applyStatus(StatusEffectType.ATK_UP, 1, 0.15); // weaker & shorter
        assertEquals(3, u.getStatus(StatusEffectType.ATK_UP).getRemainingTurns());
        assertEquals(0.35, u.getStatus(StatusEffectType.ATK_UP).getValue(), 1e-6);

        u.applyStatus(StatusEffectType.DEF_DOWN, 2, 0.30);
        u.applyStatus(StatusEffectType.DEF_DOWN, 1, 0.10); // weaker & shorter
        assertEquals(2, u.getStatus(StatusEffectType.DEF_DOWN).getRemainingTurns());
        assertEquals(0.30, u.getStatus(StatusEffectType.DEF_DOWN).getValue(), 1e-6);

        u.applyShield(5_000, 3);
        u.applyShield(2_000, 1); // TAB_Buffer Type 32, CoexistType 2: mỗi khiên một lớp, cộng dồn
        assertEquals(7_000L, u.getShield());
        u.tickStatusesEndOfRound();
        assertEquals(5_000L, u.getShield());
        u.applyShield(1_000, 3);
        u.applyDamage(5_500L);
        assertEquals(500L, u.getShield(), "trừ lớp cũ trước");
        assertEquals(3, u.getStatus(StatusEffectType.SHIELD).getRemainingTurns());
    }

    @Test
    void duelCardDamageCountsAsPlayerDamageAndRespectsTargetDamageReduction() {
        BattleEventDto origCardDmg = new BattleEventDto(
                1, BattleEventType.DUEL_DISK_SKILL, "DUEL_CARD:3101:5:0", "E_0",
                "Rồng Trắng Mắt Xanh", 5000L, 0L, 15_000L, 0, 0,
                false, false, null, List.of(), List.of(), "Duel Card hit"
        );
        assertTrue(CombatEngineService.isPlayerDamageAgainstEnemy(origCardDmg),
                "DUEL_CARD:* damage events against enemies MUST count as player damage");

        // Verify Duel Disk damage respects target's damageReduction
        HeroTemplate pTpl = catalog.getHero("SCI_KAEL");
        HeroTemplate eTpl = catalog.getHero("CMB_BRAM");
        HeroStatsDto pStats = new HeroStatsDto(50_000, 2_000, 200, 100, 0.0, 5_000);
        HeroStatsDto eNoDr = new HeroStatsDto(100_000, 100, 500, 50, 0.0, 0, 1.5, 1.0, 0, 0, 0, 0.0, 0, 0, 0, 0, 5_000);
        HeroStatsDto eWithDr = new HeroStatsDto(100_000, 100, 500, 50, 0.0, 0, 1.5, 1.0, 0, 0, 0, 0.50, 0, 0, 0, 0, 5_000);

        var slot = new CombatEngineService.DuelMonsterCombatSlot(
                DuelMonsterCode.BLUE_EYES_DRAGON, "Rồng Trắng", "Bạch Quang", "#60a5fa", 1, 3101, 31, 5, 0);
        var disk = new CombatEngineService.DuelDiskCombatSpec(10, 1, 10_000, 5_000, List.of(slot));

        BattleReportDto rNoDr = combatEngine.simulate(1, "DR-1", "No DR", "bg",
                List.of(new CombatUnit("P_0", true, 0, pTpl, 50, 1, false, pStats)),
                List.of(new CombatUnit("E_0", false, 0, eTpl, 50, 1, false, eNoDr)),
                NO_AURA, NO_AURA, 11L, null, disk);
        BattleReportDto rWithDr = combatEngine.simulate(1, "DR-2", "With DR", "bg",
                List.of(new CombatUnit("P_0", true, 0, pTpl, 50, 1, false, pStats)),
                List.of(new CombatUnit("E_0", false, 0, eTpl, 50, 1, false, eWithDr)),
                NO_AURA, NO_AURA, 11L, null, disk);

        long dmgNoDr = rNoDr.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.DUEL_DISK_SKILL && "E_0".equals(e.targetUnitId()))
                .findFirst().orElseThrow().amount();
        long dmgWithDr = rWithDr.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.DUEL_DISK_SKILL && "E_0".equals(e.targetUnitId()))
                .findFirst().orElseThrow().amount();

        assertTrue(dmgWithDr < dmgNoDr * 0.60, "50% damageReduction must cut Duel Disk damage by ~50% (got " + dmgWithDr + " vs " + dmgNoDr + ")");
    }

    @Test
    void gojoSixEyesChaseOnReviveEmitsDeathEventWhenItKillsRevivedEnemy() {
        HeroTemplate gojoTpl = catalog.getHero("MAG_LYRA");
        HeroTemplate victimTpl = catalog.getHero("CMB_BRAM");

        // Gojo with massive ATK & Six Eyes unlocked; enemy with GUARDIAN_LIFE (revives with 10% HP = 1000 HP)
        HeroStatsDto gojoStats = new HeroStatsDto(200_000, 50_000, 500, 100, 0.0, 50_000);
        HeroStatsDto victimStats = new HeroStatsDto(10_000, 100, 100, 250, 0.0, 5_000);

        boolean verifiedChaseKillDeath = false;
        for (long seed = 1; seed <= 30; seed++) {
            CombatUnit gojo = new CombatUnit("P_0", true, 0, gojoTpl, 100, 4, 1, false, gojoStats, Map.of(), true, true);
            gojo.setGojoKit(new CombatUnit.GojoKitSpec(1.68, 0.50, true, 0.06, 0.12, 0.20, true, 0.30));
            CombatUnit victim = new CombatUnit("E_0", false, 0, victimTpl, 50, 1, 1, false, victimStats, Map.of(TalentCode.GUARDIAN_LIFE, 4));

            BattleReportDto rep = combatEngine.simulate(1, "GJ-1", "Gojo Chase Kill", "bg",
                    List.of(gojo), List.of(victim), NO_AURA, NO_AURA, seed);

            boolean revived = rep.events().stream()
                    .anyMatch(e -> e.type() == BattleEventType.HEAL && "Hộ Mệnh".equals(e.skillName()));
            boolean chased = rep.events().stream()
                    .anyMatch(e -> "Lục Nhãn".equals(e.skillName()) && "E_0".equals(e.targetUnitId()));
            boolean died = rep.events().stream()
                    .anyMatch(e -> e.type() == BattleEventType.DEATH && "E_0".equals(e.targetUnitId()));
            if (revived && chased) {
                assertTrue(died, "When Gojo Six Eyes chase kills a revived enemy, DEATH event MUST be emitted!");
                assertTrue(rep.victory());
                verifiedChaseKillDeath = true;
                break;
            }
        }
        assertTrue(verifiedChaseKillDeath, "Expected at least one seed where enemy revives via GUARDIAN_LIFE and is killed by Gojo Six Eyes chase");
    }

    @Test
    void gojoRedCounterDoesNotLifeStealFromShieldAbsorbedDamage() {
        HeroTemplate gojoTpl = catalog.getHero("MAG_LYRA");
        HeroTemplate attackerTpl = catalog.getHero("CMB_BRAM");

        HeroStatsDto gojoStats = new HeroStatsDto(50_000, 1_500, 200, 100, 0.0, 10_000);
        HeroStatsDto attackerStats = new HeroStatsDto(200_000, 200, 500, 250, 0.0, 20_000);

        CombatUnit gojo = new CombatUnit("P_0", true, 0, gojoTpl, 80, 4, 1, false, gojoStats, Map.of(TalentCode.GREED, 4), true, true);
        gojo.applyDamage(10_000); // Injured so life steal would heal if wrongly triggered
        gojo.setGojoKit(new CombatUnit.GojoKitSpec(1.00, 0.50, false, 0.0, 0.0, 0.0, false, 0.0));
        // Enemy starts with massive AEGIS_WARD shield (16% of 200k = 32k shield)
        CombatUnit enemy = new CombatUnit("E_0", false, 0, attackerTpl, 80, 4, 1, false, attackerStats, Map.of(TalentCode.AEGIS_WARD, 4));

        BattleReportDto rep = combatEngine.simulate(1, "GJ-LS", "Gojo Shield No Steal", "bg",
                List.of(gojo), List.of(enemy), NO_AURA, NO_AURA, 5L);

        boolean healedByGreedR1 = rep.events().stream()
                .anyMatch(e -> e.round() == 1 && e.type() == BattleEventType.HEAL && "Tham Lam".equals(e.skillName()));
        assertFalse(healedByGreedR1, "Gojo Red Counter MUST NOT life-steal when 100% of damage is absorbed by target shield");
    }

    @Test
    void sigilRefineLevel3DoesNotAddTheGradeTwice() {
        SigilInstance s = new SigilInstance();
        s.setSigilType(SigilType.ATTACK);
        s.setGrade(SigilGrade.GOLD);
        s.setSkill1Code(TalentCode.FURY_CRIT);
        s.setSkill1Grade(3);
        s.setSkill2Code(TalentCode.BRUTAL_CRIT);
        s.setSkill2Grade(2);
        s.setRefineLevel(2);
        // Lúc tinh luyện cấp 3, dịch vụ đã cộng bậc vào skill1Grade / skill2Grade: khi tính chỉ số không cộng lần nữa
        var before = StatCalculatorService.mergeTalentAndSigilSkills(List.of(), List.of(s));
        assertEquals(3, before.get(TalentCode.FURY_CRIT));
        assertEquals(2, before.get(TalentCode.BRUTAL_CRIT));

        s.setRefineLevel(3);
        var after = StatCalculatorService.mergeTalentAndSigilSkills(List.of(), List.of(s));
        assertEquals(before, after);
    }

    @Test
    void skillAdapterCompilesMultiHitSplitAoeCleanseGuardReviveHybridAndPassivesAccurately() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var heroCat = new OriginalHeroCatalog(mapper, loader);
        var srcCat = new OriginalHeroSourceCatalog(mapper, loader);
        var progCat = new OriginalHeroProgressionCatalog(mapper, loader);
        var bufCat = new OriginalBufferCatalog(mapper, loader);
        var profileSvc = new OriginalHeroCombatProfileService(heroCat, srcCat, progCat, null, null);
        var adapter = new OriginalHeroSkillAdapter(bufCat);

        // 1. Multi-hit: Mikasa (11512) "3 lần 106%" -> hitCount=3, total multiplier=3.18 (NOT 1.06!)
        var mikasaKit = adapter.compile(profileSvc.getDefaultProfile(11512L));
        var mikasaMulti = mikasaKit.activeSkill1().hitCount() > 1 ? mikasaKit.activeSkill1() : mikasaKit.ultimateSkill();
        assertEquals(3, mikasaMulti.hitCount());
        assertTrue(mikasaMulti.multiplier() >= 3.0, "3x 106% must yield total multiplier ~3.18, got " + mikasaMulti.multiplier());

        // 2. Split AoE: Luffy (41518) "565% phân chia cho tất cả mục tiêu"
        var luffyKit = adapter.compile(profileSvc.getDefaultProfile(41518L));
        var luffySplit = luffyKit.activeSkill1().splitsDamageAcrossTargets() ? luffyKit.activeSkill1() : luffyKit.ultimateSkill();
        assertTrue(luffySplit.splitsDamageAcrossTargets(), "Luffy split AoE skill must set splitsDamageAcrossTargets=true");
        assertTrue(luffySplit.multiplier() >= 5.0, "Split AoE multiplier should retain ~5.65 total before splitting");

        // 3. "không thể thanh tẩy" must NOT trigger cleansesAllies (Akame 31510 Độc Chú)
        var akameKit = adapter.compile(profileSvc.getDefaultProfile(31510L));
        assertFalse(akameKit.activeSkill1().cleansesAllies(), "'không thể thanh tẩy' must NOT be parsed as cleansesAllies");
        assertFalse(akameKit.ultimateSkill().cleansesAllies(), "'không thể thanh tẩy' must NOT be parsed as cleansesAllies");

        // 4. Active Revive: Miku (14510) & Rem (24511)
        var mikuKit = adapter.compile(profileSvc.getDefaultProfile(14510L));
        assertTrue(mikuKit.activeSkill1().revivesAlly() || mikuKit.ultimateSkill().revivesAlly(), "Miku must have revivesAlly=true");

        // 5. Hybrid Attack+Heal: 2B (11407) skillLifeStealPct=0.30, Rei (14511) healMultiplier>0 on attack skill
        var twoBKit = adapter.compile(profileSvc.getDefaultProfile(11407L));
        assertTrue(twoBKit.activeSkill1().skillLifeStealPct() >= 0.25 || twoBKit.ultimateSkill().skillLifeStealPct() >= 0.25,
                "2B attack+lifesteal skill must parse skillLifeStealPct");
        var reiKit = adapter.compile(profileSvc.getDefaultProfile(14511L));
        boolean reiHasAttackHeal = (reiKit.activeSkill1().multiplier() > 0 && reiKit.activeSkill1().healMultiplier() > 0)
                || (reiKit.ultimateSkill().multiplier() > 0 && reiKit.ultimateSkill().healMultiplier() > 0);
        assertTrue(reiHasAttackHeal, "Rei hybrid skill must keep both attack multiplier and healMultiplier");

        // 6. Canonical Combat Passives: Jotaro (23509) COUNTER_ATTACK 80%; Valkyrie (43501) và Asuna (31514) do HeroPassiveKit xử lý riêng
        var jotaroKit = adapter.compile(profileSvc.getDefaultProfile(23509L));
        assertEquals(CombatPassiveType.COUNTER_ATTACK, jotaroKit.combatPassiveType());
        assertEquals(0.80, jotaroKit.passiveCounterChance(), 1e-6);

        var valkyrieKit = adapter.compile(profileSvc.getDefaultProfile(43501L));
        assertNull(valkyrieKit.combatPassiveType());

        var asunaKit = adapter.compile(profileSvc.getDefaultProfile(31514L));
        assertNull(asunaKit.combatPassiveType());
    }

    @Test
    void activeReviveSkillRevivesDeadAllyAndHybridSkillHealsWhileAttacking() {
        SkillDefinition reviveSkill = new SkillDefinition(
                "Thủy Linh Hồi Sinh", "Hồi sinh đồng đội", SkillTargetType.LOWEST_HP_ALLY,
                0.0, 1.50, null, 0.0, 0, 0.0, false, 0.0, 0.0, 1, 3,
                false, false, false, 1, 0.0, false, true, false, 0.0, false
        );
        SkillDefinition hybridSkill = new SkillDefinition(
                "Hút Huyết Trảm", "Gây 200% ST và hồi 30% ST", SkillTargetType.FRONT_SINGLE,
                2.00, 0.0, null, 0.0, 0, 0.0, false, 0.0, 0.0, 1, 2,
                false, false, false, 1, 0.0, false, false, false, 0.30, true
        );
        HeroTemplate reviverTpl = new HeroTemplate(
                "TEST_REV", "Reviver", "", Faction.MAGIC, HeroRole.SUPPORT, Rarity.SSR,
                50_000, 3_000, 500, 200, 0.0, "Đánh", reviveSkill, reviveSkill, "", "",
                0, 0, 0, 0, 0, null, "", "", 0, "a", "#fff", "#fff"
        );
        HeroTemplate hybridTpl = new HeroTemplate(
                "TEST_HYB", "Hybrid", "", Faction.COMBAT, HeroRole.DPS, Rarity.SSR,
                50_000, 4_000, 500, 220, 0.0, "Đánh", hybridSkill, hybridSkill, "", "",
                0, 0, 0, 0, 0, null, "", "", 0, "a", "#fff", "#fff"
        );
        HeroTemplate dummyTpl = catalog.getHero("CMB_BRAM");

        HeroStatsDto pStats = new HeroStatsDto(50_000, 4_000, 500, 220, 0.0, 10_000);
        HeroStatsDto eStats = new HeroStatsDto(200_000, 50, 200, 50, 0.0, 5_000);

        CombatUnit reviver = new CombatUnit("P_0", true, 0, reviverTpl, 50, 1, false, pStats);
        CombatUnit fallenAlly = new CombatUnit("P_1", true, 1, hybridTpl, 50, 1, false, pStats);
        fallenAlly.applyDamage(999_999L); // Kill before battle starts
        assertFalse(fallenAlly.isAlive());

        CombatUnit hybrid = new CombatUnit("P_2", true, 2, hybridTpl, 50, 1, false, pStats);
        hybrid.applyDamage(15_000L); // Injure hybrid so skill lifesteal can heal

        CombatUnit enemy = new CombatUnit("E_0", false, 0, dummyTpl, 50, 1, false, eStats);

        BattleReportDto rep = combatEngine.simulate(1, "RH-1", "Revive & Hybrid", "bg",
                List.of(reviver, fallenAlly, hybrid), List.of(enemy), NO_AURA, NO_AURA, 12L);

        boolean sawRevive = rep.events().stream()
                .anyMatch(e -> e.round() == 1 && e.type() == BattleEventType.HEAL
                        && "P_0".equals(e.actorUnitId()) && "P_1".equals(e.targetUnitId())
                        && e.message().contains("hồi sinh"));
        assertTrue(sawRevive, "Active revive skill MUST revive dead ally P_1 on Round 1!");

        boolean sawHybridHeal = rep.events().stream()
                .anyMatch(e -> e.round() == 1 && e.type() == BattleEventType.HEAL
                        && "P_2".equals(e.actorUnitId()) && "P_2".equals(e.targetUnitId())
                        && e.amount() > 0);
        assertTrue(sawHybridHeal, "Hybrid attack+lifesteal skill MUST heal P_2 after dealing damage!");
    }

    @Test
    void splitAoeDividesDamageAcrossTargetsInsteadOfFullDamageToEach() {
        SkillDefinition splitSkill = new SkillDefinition(
                "Phân Chia", "500% phân chia", SkillTargetType.ALL_ENEMIES,
                5.00, 0.0, null, 0.0, 0, 0.0, false, 0.0, 0.0, 1, 3,
                false, false, false, 1, 0.0, true, false, false, 0.0, false
        );
        HeroTemplate tpl = new HeroTemplate(
                "TEST_SPLIT", "Splitter", "", Faction.COMBAT, HeroRole.DPS, Rarity.SSR,
                50_000, 2_000, 500, 250, 0.0, "Đánh", splitSkill, splitSkill, "", "",
                0, 0, 0, 0, 0, null, "", "", 0, "a", "#fff", "#fff"
        );
        HeroTemplate dummy = catalog.getHero("CMB_BRAM");
        HeroStatsDto pStats = new HeroStatsDto(50_000, 2_000, 500, 250, 0.0, 10_000);
        HeroStatsDto eStats = new HeroStatsDto(100_000, 10, 0, 50, 0.0, 5_000);

        List<CombatUnit> fiveFoes = List.of(
                new CombatUnit("E_0", false, 0, dummy, 50, 1, false, eStats),
                new CombatUnit("E_1", false, 1, dummy, 50, 1, false, eStats),
                new CombatUnit("E_2", false, 2, dummy, 50, 1, false, eStats),
                new CombatUnit("E_3", false, 3, dummy, 50, 1, false, eStats),
                new CombatUnit("E_4", false, 4, dummy, 50, 1, false, eStats)
        );
        BattleReportDto rep = combatEngine.simulate(1, "SP-1", "Split AoE", "bg",
                List.of(new CombatUnit("P_0", true, 0, tpl, 50, 1, false, pStats)),
                fiveFoes, NO_AURA, NO_AURA, 7L);

        long totalR1 = rep.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.ACTIVE_SKILL && "P_0".equals(e.actorUnitId()))
                .mapToLong(BattleEventDto::amount).sum();
        // 500% of 2000 ATK = ~10,000 total split across 5 targets (~2,000 each), NOT 50,000!
        assertTrue(totalR1 < 15_000L, "500% split AoE across 5 foes should total ~10,000, got " + totalR1);
    }

    @Test
    void allTenOriginalSupportSkillsTriggerOnRounds2And6WithCorrectEffects() {
        HeroTemplate dummy = catalog.getHero("CMB_BRAM");
        HeroStatsDto tanky = new HeroStatsDto(500_000, 100, 500, 100, 0.0, 10_000);

        for (int hid = 101; hid <= 110; hid++) {
            CombatUnit p0 = new CombatUnit("P_0", true, 0, dummy, 50, 1, false, tanky);
            p0.applyDamage(100_000L); // để Hoshino Ai (109) có HP mất để hồi
            CombatUnit p1 = new CombatUnit("P_1", true, 1, dummy, 50, 1, false, tanky);
            CombatUnit e0 = new CombatUnit("E_0", false, 0, dummy, 50, 1, false, tanky);
            CombatUnit e1 = new CombatUnit("E_1", false, 1, dummy, 50, 1, false, tanky);

            var spec = new CombatEngineService.SupportCombatSpec(hid, "Sup" + hid, hid - 100, "Skill" + hid, 5, 1);
            BattleReportDto rep = combatEngine.simulate(1, "SUP-" + hid, "Support " + hid, "bg",
                    List.of(p0, p1), List.of(e0, e1), NO_AURA, NO_AURA, 100L + hid, null, null, spec);

            String tag = "SUPPORT:" + hid + ":" + (hid - 100);
            List<BattleEventDto> supEvs = rep.events().stream()
                    .filter(ev -> tag.equals(ev.actorUnitId()))
                    .toList();
            assertFalse(supEvs.isEmpty(), "Tiếp Ứng #" + hid + " phải phát sự kiện trong trận kéo dài >= 2 hiệp");
            assertTrue(supEvs.stream().anyMatch(ev -> ev.round() == 2), "Tiếp Ứng #" + hid + " phải kích hoạt ở hiệp 2");
            assertTrue(supEvs.stream().anyMatch(ev -> ev.round() == 6), "Tiếp Ứng #" + hid + " phải kích hoạt lại ở hiệp 6");
            assertTrue(supEvs.stream().allMatch(ev -> ev.round() >= 2 && (ev.round() - 2) % 4 == 0),
                    "Tiếp Ứng #" + hid + " chỉ được kích ở hiệp 2/6/10/14");
            // Chuẩn TAB_Rule[34]: mỗi hiệp kích hoạt chỉ phát ĐÚNG 1 lần (không bị lặp đầu + cuối hiệp!)
            long r2TargetCount = supEvs.stream().filter(ev -> ev.round() == 2).count();
            long r2DistinctTargets = supEvs.stream().filter(ev -> ev.round() == 2).map(BattleEventDto::targetUnitId).distinct().count();
            assertEquals(r2DistinctTargets, r2TargetCount,
                    "Tiếp Ứng #" + hid + " không được kích hoạt 2 lần trong cùng hiệp 2");
            if (hid == 109) {
                assertTrue(supEvs.stream().anyMatch(ev -> ev.type() == BattleEventType.HEAL && ev.amount() > 0),
                        "Hoshino Ai (109) phải hồi HP cho đồng minh");
            } else if (hid == 107) {
                assertTrue(supEvs.stream().anyMatch(ev -> ev.appliedStatus() == StatusEffectType.SHIELD && ev.amount() > 0),
                        "C.C. (107) phải tạo Hộ Thuẫn cho đồng minh");
            }
        }
    }

    @Test
    void originalDuelCardTypesExecuteDistinctApkEffectsInCombat() {
        HeroTemplate dummy = catalog.getHero("CMB_BRAM");
        HeroStatsDto tanky = new HeroStatsDto(300_000, 1_500, 400, 100, 0.0, 10_000);

        // Kiểm tra 4 thẻ tiêu biểu từng bị fallback sai: 15 (CRIT_UP đồng minh), 31 (AoE + SPD_UP), 37 (hấp thu tốc SPD_DOWN/SPD_UP), 38 (thanh tẩy + hồi HP đồng minh)
        int[] cardTypes = {15, 31, 37, 38};
        StatusEffectType[] expectedStatuses = {
                StatusEffectType.CRIT_UP,
                StatusEffectType.SPD_UP,
                StatusEffectType.SPD_DOWN,
                null
        };
        for (int idx = 0; idx < cardTypes.length; idx++) {
            int type = cardTypes[idx];
            CombatUnit p0 = new CombatUnit("P_0", true, 0, dummy, 50, 1, false, tanky);
            p0.applyDamage(80_000L);
            p0.applyStatus(StatusEffectType.BURN, 2, 500);
            CombatUnit e0 = new CombatUnit("E_0", false, 0, dummy, 50, 1, false, tanky);
            CombatUnit e1 = new CombatUnit("E_1", false, 1, dummy, 50, 1, false, tanky);

            var slot = new CombatEngineService.DuelMonsterCombatSlot(
                    com.academy.arena.domain.enums.DuelMonsterCode.RED_EYES_DRAGON,
                    "Card" + type, "Skill" + type, "#ffb74d", 3, type * 100 + 10, type, 4, 0
            );
            var disk = new CombatEngineService.DuelDiskCombatSpec(30, 2, 120_000L, 12_000L, List.of(slot));
            BattleReportDto rep = combatEngine.simulate(1, "DD-" + type, "DuelCard " + type, "bg",
                    List.of(p0), List.of(e0, e1), NO_AURA, NO_AURA, 55L + type, null, disk, null);

            List<BattleEventDto> r1Duel = rep.events().stream()
                    .filter(ev -> ev.round() == 1 && ev.type() == BattleEventType.DUEL_DISK_SKILL)
                    .toList();
            assertFalse(r1Duel.isEmpty(), "Duel Card type " + type + " phải kích hoạt ở hiệp 1");
            if (expectedStatuses[idx] != null) {
                StatusEffectType exp = expectedStatuses[idx];
                assertTrue(r1Duel.stream().anyMatch(ev -> ev.appliedStatus() == exp),
                        "Duel Card type " + type + " phải áp dụng trạng thái " + exp);
            } else {
                // Type 38 Raviel: phải hồi HP cho đồng minh P_0 và thanh tẩy BURN
                assertTrue(r1Duel.stream().anyMatch(ev -> "P_0".equals(ev.targetUnitId()) && ev.amount() > 0),
                        "Raviel (type 38) phải hồi HP cho đồng minh P_0");
            }
        }
    }

    @Test
    void originalArtifactsFireEvery3RoundsAndHolyGrailDealsTrueDamagePlusHeals() {
        HeroTemplate dummy = catalog.getHero("CMB_BRAM");
        HeroStatsDto tanky = new HeroStatsDto(200_000, 100, 5_000, 100, 0.0, 10_000);
        CombatUnit p0 = new CombatUnit("P_0", true, 0, dummy, 50, 1, false, tanky);
        p0.applyDamage(50_000L);
        CombatUnit e0 = new CombatUnit("E_0", false, 0, dummy, 50, 1, false, tanky);
        CombatUnit e1 = new CombatUnit("E_1", false, 1, dummy, 50, 1, false, tanky);

        var def = new com.academy.arena.domain.catalog.ArtifactDefinition(
                "ORIG_ART_4", "Chén Thánh", "Chén Thánh", "ST thực + hồi HP", 3,
                com.academy.arena.domain.enums.SkillTargetType.RANDOM_2, 1.0, 0.05, 0.0,
                null, 0.0, 2, 0, 0.0, 0.0, 0, 0L, "#fbbf24"
        );
        var spec = new CombatEngineService.ArtifactCombatSpec("ORIG_ART_4", "Chén Thánh", "#fbbf24", 1, def);
        BattleReportDto rep = combatEngine.simulate(1, "ART-4", "Holy Grail", "bg",
                List.of(p0), List.of(e0, e1), NO_AURA, NO_AURA, 77L, spec, null, null);

        List<BattleEventDto> artEvs = rep.events().stream()
                .filter(e -> e.type() == BattleEventType.ARTIFACT_SKILL)
                .toList();
        assertFalse(artEvs.isEmpty(), "Chén Thánh phải kích hoạt trong trận");
        assertTrue(artEvs.stream().allMatch(e -> e.round() % 3 == 0),
                "Thần Khí gốc chỉ được kích hoạt mỗi 3 hiệp (3, 6, 9, 12, 15) khớp Weapon.lua");
        assertTrue(artEvs.stream().anyMatch(e -> e.round() == 3 && e.targetUnitId().startsWith("E_") && e.amount() == 1680L),
                "Chén Thánh Lv.1 phải gây đúng 1680 ST thực cho địch (TAB_Skill 600004)");
        assertTrue(artEvs.stream().anyMatch(e -> e.round() == 3 && "P_0".equals(e.targetUnitId()) && e.amount() > 0),
                "Chén Thánh Lv.1 đồng thời phải hồi HP cho đồng minh HP thấp nhất");
        assertTrue(artEvs.stream().allMatch(e -> "ARTIFACT:4".equals(e.actorUnitId())),
                "Sự kiện Thần Khí gốc phải gắn actorUnitId = ARTIFACT:<id> để UI trận đấu phát đúng Spine");
    }

    @Test
    void bowArtifactLowersAccuracyAndCarriesSkinShape() {
        HeroTemplate dummy = catalog.getHero("CMB_BRAM");
        HeroStatsDto tanky = new HeroStatsDto(500_000, 100, 5_000, 100, 0.0, 10_000);
        CombatUnit p0 = new CombatUnit("P_0", true, 0, dummy, 50, 1, false, tanky);
        CombatUnit e0 = new CombatUnit("E_0", false, 0, dummy, 50, 1, false, tanky);
        var def = new com.academy.arena.domain.catalog.ArtifactDefinition(
                "ORIG_ART_3", "Cung Xạ Thủ", "Cung Xạ Thủ", "", 3,
                com.academy.arena.domain.enums.SkillTargetType.RANDOM_2, 1.0, 0.0, 0.0,
                com.academy.arena.domain.enums.StatusEffectType.BLIND, 1.0, 2, 0, 0.0, 0.0, 0, 0L, "#34d399");
        var spec = new CombatEngineService.ArtifactCombatSpec("ORIG_ART_3", "Tessaiga", "#34d399", 16, def, 0.0, 0.0, 0.0, 60007);
        BattleReportDto rep = combatEngine.simulate(1, "ART-3", "Bow", "bg",
                List.of(p0), List.of(e0), NO_AURA, NO_AURA, 77L, spec, null, null);
        BattleEventDto hit = rep.events().stream().filter(e -> e.type() == BattleEventType.ARTIFACT_SKILL).findFirst().orElseThrow();
        assertEquals("ARTIFACT:3:60007", hit.actorUnitId(), "Thẻ nguồn mang hình dáng Ảo Hóa để UI phát đúng hiệu ứng");
        assertEquals(com.academy.arena.domain.enums.StatusEffectType.BLIND, hit.appliedStatus(), "TAB_Skill 600003 giảm chính xác, không phải giảm thủ");
        assertEquals(201_358L, hit.amount());
    }
}
