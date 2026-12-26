package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.OriginalBufferCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalHeroSkillCombatTest {

    @Autowired private OriginalBufferCatalog bufferCatalog;
    @Autowired private OriginalHeroCatalog heroCatalog;
    @Autowired private OriginalHeroCombatProfileService combatProfileService;
    @Autowired private OriginalHeroSkillAdapter skillAdapter;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private CombatEngineService combatEngine;
    @Autowired private OriginalHeroInstanceProgressionService progressionService;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private FormationSlotRepository formationSlotRepo;
    @Autowired private GameCatalog prototypeCatalog;

    @Test
    void loadsTabBufferCatalogAndCompilesAllPlayableHeroesCleanly() {
        assertTrue(bufferCatalog.size() >= 1500, "TAB_Buffer catalog should load extracted APK buffers");
        assertEquals(StatusEffectType.STUN, OriginalBufferCatalog.mapToStatusEffect(
                new OriginalBufferCatalog.BufferEntry(1, 1, "Choáng", 2, 22, 1, 0, 1, 0, "")));
        assertEquals(StatusEffectType.BLEED, OriginalBufferCatalog.mapToStatusEffect(
                new OriginalBufferCatalog.BufferEntry(2, 1, "Mất HP", 2, 21, 2, 0, 1, 0, "")));
        assertEquals(StatusEffectType.BURN, OriginalBufferCatalog.mapToStatusEffect(
                new OriginalBufferCatalog.BufferEntry(3, 1, "Thiêu đốt", 2, 21, 2, 0, 1, 0, "")));
        assertEquals(StatusEffectType.CURSE, OriginalBufferCatalog.mapToStatusEffect(
                new OriginalBufferCatalog.BufferEntry(4, 1, "Lời nguyền", 2, 48, 2, 48, 2, 0, "#53516311")));
        assertTrue(StatusEffectType.CURSE.isDamageOverTime(), "Curse must tick through the periodic-damage pipeline");
        assertNotEquals(StatusEffectType.CURSE, StatusEffectType.BURN, "Curse must remain independent from Burn");

        int compiledPlayable = 0;
        int heroesWithActiveSkill = 0;
        for (var heroJson : heroCatalog.getAllHeroes()) {
            if (!heroJson.path("playable").asBoolean(false)) continue;
            long heroId = heroJson.path("id").asLong();
            var profile = combatProfileService.getDefaultProfile(heroId);
            var kit = skillAdapter.compile(profile);
            assertNotNull(kit.activeSkill1());
            assertNotNull(kit.ultimateSkill());
            compiledPlayable++;
            if (kit.activeSkill1().firstCastRound() < Integer.MAX_VALUE) {
                heroesWithActiveSkill++;
                assertTrue(kit.activeSkill1().cooldown() >= 1);
            }
        }
        assertEquals(97, compiledPlayable);
        assertTrue(heroesWithActiveSkill >= 90,
                "Almost all 95 playable heroes must have unlocked active skills at initial star, got " + heroesWithActiveSkill);
    }

    @Test
    void belldandySoulBarrierAndThorAssistCompileFromOriginalApkProfiles() {
        var belldandyProfile = combatProfileService.buildSyntheticProfile(44506L, 100, 5, 5);
        var belldandyKit = skillAdapter.compile(belldandyProfile);
        var soulBarrier = List.of(belldandyKit.activeSkill1(), belldandyKit.ultimateSkill()).stream()
                .filter(skill -> skill.effectType() == StatusEffectType.DAMAGE_SHARE)
                .findFirst().orElse(null);
        assertNotNull(soulBarrier, "Belldandy must map the exact 44506310-series buffer to DAMAGE_SHARE");
        assertTrue(soulBarrier.grantsTeamBuff(), "Kết Giới Linh Hồn must be granted to all allies");
        assertEquals(1.0, soulBarrier.effectChance(), 0.000001);
        assertEquals(2, soulBarrier.effectDuration());
        assertTrue(soulBarrier.effectPower() >= 0.10, "Belldandy's magic damage reduction must be retained");

        var thorProfile = combatProfileService.buildSyntheticProfile(43513L, 100, 5, 5);
        var thorAssist = skillAdapter.buildThorAssistSpec(thorProfile);
        assertNotNull(thorAssist, "Thor's 435134 skill group must compile to a start-of-round guard");
        var thorSlot = thorProfile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.groupId() == 435134L && slot.sourceSkill() != null)
                .findFirst().orElseThrow();
        int thorLevel = Math.max(1, Math.min(8, thorSlot.sourceSkill().level()));
        double[] expectedAllyDr = {0.0, 0.10, 0.20, 0.208, 0.216, 0.224, 0.232, 0.24};
        double[] expectedSelfDr = {0.0, 0.0, 0.0, 0.01, 0.02, 0.03, 0.04, 0.05};
        assertEquals(thorLevel >= 3 ? 2 : 1, thorAssist.protectedTargetCount());
        assertEquals(expectedAllyDr[thorLevel - 1], thorAssist.allyDamageReduction(), 0.000001);
        assertEquals(expectedSelfDr[thorLevel - 1], thorAssist.selfDamageReduction(), 0.000001);
    }

    @Test
    void belldandyBarrierExpiryHealFollowsOriginalSkillLevels() {
        assertEquals(0.0, OriginalHeroSkillAdapter.parseSoulBarrierExpireHealPct(
                "Thi triển ánh sáng Thiên Giới, tăng 10% miễn S.Thương ma pháp, kèm hiệu quả {Kết Giới Linh Hồn} cho toàn thể phe ta, chia đều ST tấn công tất cả đơn vị phe ta chịu, duy trì 2 lượt"), 1e-9);
        assertEquals(0.82, OriginalHeroSkillAdapter.parseSoulBarrierExpireHealPct(
                "Thi triển ánh sáng Thiên Giới, tăng 10% miễn S.Thương ma pháp, kèm hiệu quả {Kết Giới Linh Hồn} cho toàn thể phe ta, chia đều ST tấn công tất cả đơn vị phe ta chịu, duy trì 2 lượt; Sau khi Kết Giới mất đi, tất cả đội hồi HP bằng 82% lực công"), 1e-9);
        assertEquals(1.18, OriginalHeroSkillAdapter.parseSoulBarrierExpireHealPct(
                "Thi triển ánh sáng Thiên Giới, tăng 18% miễn S.Thương ma pháp, kèm hiệu quả {Kết Giới Linh Hồn} cho toàn thể phe ta, chia đều ST tấn công tất cả đơn vị phe ta chịu, duy trì 2 lượt; Sau khi Kết Giới mất đi, tất cả đội hồi HP bằng 118% lực công"), 1e-9);

        // Hồ sơ thật từ TAB gốc: % hồi đúng theo cấp skill 445063 đang mở
        var profile = combatProfileService.buildSyntheticProfile(44506L, 100, 10, 5);
        var slot = profile.skills().stream()
                .filter(s -> s.unlocked() && s.groupId() == 445063L && s.sourceSkill() != null)
                .findFirst().orElseThrow();
        double expected = slot.sourceSkill().level() >= 2
                ? new double[]{0, 0.82, 0.98, 1.02, 1.06, 1.10, 1.14, 1.18}[Math.min(8, slot.sourceSkill().level()) - 1]
                : 0.0;
        assertTrue(expected > 0.0, "High-star Belldandy must have the Lv2+ barrier-expiry heal unlocked (skill lv " + slot.sourceSkill().level() + ")");
        assertEquals(expected, skillAdapter.buildSoulBarrierExpireHealPct(profile), 1e-9);
        assertEquals(0.0, skillAdapter.buildSoulBarrierExpireHealPct(combatProfileService.buildSyntheticProfile(43513L, 100, 10, 5)), 1e-9,
                "Only Belldandy carries the barrier-expiry heal");
    }

    @Test
    void executesCanonicalOriginalHeroesWithRealStatsSkillsAndFactionAuraInCombat() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setFormationPattern(FormationPattern.APK_RING_WIND);
        playerRepo.save(player);

        // Xếp 2 tướng chuẩn APK: Tohka (41514 - Thần Minh, Vật lý) & Angewomon (12516 - Khoa Học, Ma pháp)
        OriginalHeroInstance tohka = new OriginalHeroInstance();
        tohka.setPlayerId(player.getId());
        tohka.setOriginalHeroId(41514L);
        tohka.setLevel(100);
        tohka.setBreakthrough(5);
        tohka.setStars(5);
        tohka = originalHeroRepo.save(tohka);

        OriginalHeroInstance angewomon = new OriginalHeroInstance();
        angewomon.setPlayerId(player.getId());
        angewomon.setOriginalHeroId(12516L);
        angewomon.setLevel(100);
        angewomon.setBreakthrough(5);
        angewomon.setStars(5);
        angewomon = originalHeroRepo.save(angewomon);

        // Kiểm tra UIMyHero progression cũng trả về computedStats thật
        var tohkaProg = progressionService.getProgression(tohka.getId());
        assertNotNull(tohkaProg.computedStats());
        assertTrue(tohkaProg.computedStats().hp() >= 12923L);
        assertTrue(tohkaProg.computedStats().combatPower() > 0L);

        formationSlotRepo.deleteByPlayerId(player.getId());
        formationSlotRepo.flush();
        FormationSlot s0 = new FormationSlot();
        s0.setPlayerId(player.getId());
        s0.setSlotIndex(0);
        s0.setOriginalHeroInstanceId(tohka.getId());
        FormationSlot s1 = new FormationSlot();
        s1.setPlayerId(player.getId());
        s1.setSlotIndex(1);
        s1.setOriginalHeroInstanceId(angewomon.getId());
        formationSlotRepo.saveAll(List.of(s0, s1));

        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildActiveFormationTeam(player);
        assertEquals(2, team.units().size());
        assertTrue(team.totalPower() > 0L);

        // Tohka là hệ Thần Minh (HeroRace=5) nên kích hoạt ngay Hào Quang Thần Minh ×1 (HP +6%, Công +4%)!
        assertTrue(team.aura().hpBonusPct() >= 0.06, "Divine hero must trigger Divine faction aura");
        assertTrue(team.aura().atkBonusPct() >= 0.04);

        CombatUnit tohkaUnit = team.units().stream()
                .filter(u -> "ORIGINAL_41514".equals(u.getTemplate().code()))
                .findFirst().orElseThrow();
        CombatUnit angewomonUnit = team.units().stream()
                .filter(u -> "ORIGINAL_12516".equals(u.getTemplate().code()))
                .findFirst().orElseThrow();

        assertEquals(Faction.DIVINE, tohkaUnit.getTemplate().faction());
        assertFalse(tohkaUnit.isMagicDamage(), "Tohka should be Physical damage from TAB_Skill.HurtType=1");
        assertEquals(Faction.SCIENCE, angewomonUnit.getTemplate().faction());
        assertTrue(angewomonUnit.isMagicDamage(), "Angewomon should be Magic damage from TAB_Skill.HurtType=2");
        assertEquals(1, tohkaUnit.getTemplate().activeSkill1().firstCastRound());
        assertEquals(2, tohkaUnit.getTemplate().ultimateSkill().firstCastRound());

        // Đánh thử trận thật với CombatEngineService
        var dummyTpl = prototypeCatalog.getHero("SCI_KAEL");
        CombatUnit enemy1 = new CombatUnit("E_0", false, 0, dummyTpl, 50, 2, false,
                new HeroStatsDto(15_000, 300, 200, 100, 0.05, 5000));
        CombatUnit enemy2 = new CombatUnit("E_1", false, 1, dummyTpl, 50, 2, false,
                new HeroStatsDto(15_000, 300, 200, 90, 0.05, 5000));

        var report = combatEngine.simulate(
                1, "4-7", "Canonical Skill & Stat Combat Test", "academy_courtyard",
                team.units(), List.of(enemy1, enemy2),
                team.aura(), new FactionAuraDto("None", "", 0, 0, 0), 2026L
        );

        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.ACTIVE_SKILL),
                "Canonical heroes must cast KN1 (ACTIVE_SKILL) in battle");
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.ULTIMATE),
                "Canonical heroes must cast KN3 (ULTIMATE) in battle");
        assertTrue(report.victory(), "Lv100 Tohka + Angewomon must defeat Lv50 dummies");
    }

    @Test
    void enforcesExactHvbvSkillOrderAcrossSixRoundsForBothCooldownPatterns() {
        // Tohka (41514): KN1 StartRound=1, CoolDown=1 -> R1 KN1, R2 KN3, R3 KN1, R4 BASIC, R5 KN1, R6 KN3
        // Angewomon (12516): KN1 StartRound=1, CoolDown=3 -> R1 KN1, R2 KN3, R3 BASIC, R4 BASIC, R5 KN1, R6 KN3
        var tohkaKit = skillAdapter.compile(combatProfileService.getDefaultProfile(41514L));
        var angeKit = skillAdapter.compile(combatProfileService.getDefaultProfile(12516L));
        assertEquals(1, tohkaKit.activeSkill1().firstCastRound());
        assertEquals(2, tohkaKit.activeSkill1().cooldown(), "TAB_Skill CoolDown=1 -> chu kỳ 2 hiệp");
        assertEquals(2, tohkaKit.ultimateSkill().firstCastRound());
        assertEquals(4, tohkaKit.ultimateSkill().cooldown(), "TAB_Skill CoolDown=3 -> chu kỳ 4 hiệp");
        assertEquals(4, angeKit.activeSkill1().cooldown(), "TAB_Skill CoolDown=3 -> chu kỳ 4 hiệp");
        assertEquals(4, angeKit.ultimateSkill().cooldown());

        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setFormationPattern(FormationPattern.APK_RING_WIND);
        playerRepo.save(player);

        OriginalHeroInstance tohka = new OriginalHeroInstance();
        tohka.setPlayerId(player.getId());
        tohka.setOriginalHeroId(41514L);
        tohka.setLevel(100);
        tohka.setBreakthrough(5);
        tohka.setStars(5);
        tohka = originalHeroRepo.save(tohka);

        OriginalHeroInstance ange = new OriginalHeroInstance();
        ange.setPlayerId(player.getId());
        ange.setOriginalHeroId(12516L);
        ange.setLevel(100);
        ange.setBreakthrough(5);
        ange.setStars(5);
        ange = originalHeroRepo.save(ange);

        formationSlotRepo.deleteByPlayerId(player.getId());
        formationSlotRepo.flush();
        FormationSlot s0 = new FormationSlot();
        s0.setPlayerId(player.getId());
        s0.setSlotIndex(0);
        s0.setOriginalHeroInstanceId(tohka.getId());
        FormationSlot s1 = new FormationSlot();
        s1.setPlayerId(player.getId());
        s1.setSlotIndex(1);
        s1.setOriginalHeroInstanceId(ange.getId());
        formationSlotRepo.saveAll(List.of(s0, s1));

        var team = teamBuilder.buildActiveFormationTeam(player);
        // Boss cát HP cực lớn để quan sát đủ 6 hiệp không chết sớm
        var dummyTpl = prototypeCatalog.getHero("SCI_KAEL");
        CombatUnit sandbag = new CombatUnit("E_0", false, 0, dummyTpl, 50, 2, true,
                new HeroStatsDto(5_000_000, 10, 100, 10, 0.0, 5000));

        var report = combatEngine.simulate(
                1, "order-test", "Skill Order Verification", "academy_courtyard",
                team.units(), List.of(sandbag),
                team.aura(), new FactionAuraDto("None", "", 0, 0, 0), 777L
        );

        String tohkaUid = team.units().stream().filter(u -> "ORIGINAL_41514".equals(u.getTemplate().code())).findFirst().orElseThrow().getUnitId();
        String angeUid = team.units().stream().filter(u -> "ORIGINAL_12516".equals(u.getTemplate().code())).findFirst().orElseThrow().getUnitId();

        List<BattleEventType> tohkaSeq = new java.util.ArrayList<>();
        List<BattleEventType> angeSeq = new java.util.ArrayList<>();
        for (int r = 1; r <= 6; r++) {
            final int round = r;
            tohkaSeq.add(report.events().stream()
                    .filter(e -> e.round() == round && tohkaUid.equals(e.actorUnitId())
                            && (e.type() == BattleEventType.BASIC_ATTACK || e.type() == BattleEventType.ACTIVE_SKILL || e.type() == BattleEventType.ULTIMATE))
                    .map(e -> e.type()).findFirst().orElse(null));
            angeSeq.add(report.events().stream()
                    .filter(e -> e.round() == round && angeUid.equals(e.actorUnitId())
                            && (e.type() == BattleEventType.BASIC_ATTACK || e.type() == BattleEventType.ACTIVE_SKILL || e.type() == BattleEventType.ULTIMATE))
                    .map(e -> e.type()).findFirst().orElse(null));
        }

        assertEquals(List.of(
                BattleEventType.ACTIVE_SKILL,
                BattleEventType.ULTIMATE,
                BattleEventType.ACTIVE_SKILL,
                BattleEventType.BASIC_ATTACK,
                BattleEventType.ACTIVE_SKILL,
                BattleEventType.ULTIMATE
        ), tohkaSeq, "Tohka (CD=1,3) phải tung đúng thứ tự R1:KN1, R2:KN3, R3:KN1, R4:Đánh thường, R5:KN1, R6:KN3");

        assertEquals(List.of(
                BattleEventType.ACTIVE_SKILL,
                BattleEventType.ULTIMATE,
                BattleEventType.BASIC_ATTACK,
                BattleEventType.BASIC_ATTACK,
                BattleEventType.ACTIVE_SKILL,
                BattleEventType.ULTIMATE
        ), angeSeq, "Angewomon (CD=3,3) phải tung đúng thứ tự R1:KN1, R2:KN3, R3:Đánh thường, R4:Đánh thường, R5:KN1, R6:KN3");
    }

    @Test
    void gojoSatoruFollowsExactCanonicalDomainCounterSixEyesAndRound11BasicMechanics() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setFormationPattern(FormationPattern.APK_RING_WIND);
        playerRepo.save(player);

        OriginalHeroInstance gojo6 = new OriginalHeroInstance();
        gojo6.setPlayerId(player.getId());
        gojo6.setOriginalHeroId(52517L);
        gojo6.setLevel(100);
        gojo6.setBreakthrough(5);
        gojo6.setStars(6);
        gojo6 = originalHeroRepo.save(gojo6);

        var profile6 = combatProfileService.getOwnedProfile(gojo6.getId(), player.getId());
        var kit6 = skillAdapter.compile(profile6);
        assertTrue(kit6.magicDamage(), "Gojo Satoru (Pháp Sư) phải dùng sát thương Ma Pháp");
        var gojoSpec = skillAdapter.buildGojoKit(profile6);
        assertNotNull(gojoSpec);
        assertTrue(gojoSpec.domainUnlocked(), "Gojo 6★ phải mở Triển khai Khoảng Trống Vô Tận");
        assertTrue(gojoSpec.sixEyesUnlocked(), "Gojo 6★ phải mở Lục Nhãn");
        assertEquals(1.17, gojoSpec.redCounterMult(), 0.001);
        assertEquals(0.50, gojoSpec.basicAfter10Mult(), 0.001);

        formationSlotRepo.deleteByPlayerId(player.getId());
        formationSlotRepo.flush();
        FormationSlot s0 = new FormationSlot();
        s0.setPlayerId(player.getId());
        s0.setSlotIndex(0);
        s0.setOriginalHeroInstanceId(gojo6.getId());
        formationSlotRepo.save(s0);

        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildActiveFormationTeam(player);
        CombatUnit gojoUnit = team.units().get(0);
        assertNotNull(gojoUnit.getGojoKit());

        // Tạo 1 kẻ địch siêu trâu máu (2.000.000 HP) để kiểm chứng đủ cả 11 hiệp:
        // - Đầu hiệp 1: mở Lĩnh Vực (0 sát thương, tăng ST nhận vào) + Lục Nhãn 5 tầng miễn ST
        // - Hiệp 1..10: Gojo KHÔNG đánh thường, chỉ phản kích Phản Chuyển-Hách khi địch hành động
        // - Hiệp 11+: Gojo bắt đầu dùng Đánh Thường (50% công ma pháp)
        var dummyTpl = prototypeCatalog.getHero("SCI_KAEL");
        CombatUnit tankEnemy = new CombatUnit("E_0", false, 0, dummyTpl, 100, 3, false,
                new HeroStatsDto(2_000_000, 100, 200, 80, 0.0, 5000));

        var report = combatEngine.simulate(
                1, "GOJO", "Gojo Canonical Mechanics Test", "fightground_1004",
                List.of(gojoUnit), List.of(tankEnemy),
                team.aura(), new FactionAuraDto("None", "", 0, 0, 0), 2026L
        );

        String gojoUid = gojoUnit.getUnitId();
        assertTrue(report.events().stream().anyMatch(e -> e.round() == 1
                        && e.type() == BattleEventType.BUFF
                        && gojoUid.equals(e.actorUnitId())
                        && "Triển khai {Khoảng Trống Vô Tận}".equals(e.skillName())),
                "Đầu Hiệp 1 Gojo 6★ phải mở Triển khai {Khoảng Trống Vô Tận}");
        assertTrue(tankEnemy.getDomainVulnerabilityBonus() >= 0.15,
                "Địch phải chịu hiệu ứng Lĩnh Vực tăng sát thương nhận vào");
        assertTrue(report.events().stream().anyMatch(e -> e.round() == 1
                        && e.type() == BattleEventType.PASSIVE_TRIGGER
                        && gojoUid.equals(e.actorUnitId())
                        && "Lục Nhãn".equals(e.skillName())),
                "Đầu Hiệp 1 Gojo phải kích hoạt 5 tầng Miễn S.Thương Lục Nhãn");

        long basicsInFirst10 = report.events().stream()
                .filter(e -> e.round() <= 10 && gojoUid.equals(e.actorUnitId()) && e.type() == BattleEventType.BASIC_ATTACK)
                .count();
        assertEquals(0L, basicsInFirst10, "10 hiệp đầu Gojo không tự hành động đánh thường");

        long countersInFirst10 = report.events().stream()
                .filter(e -> e.round() <= 10 && gojoUid.equals(e.actorUnitId())
                        && e.type() == BattleEventType.ACTIVE_SKILL
                        && "Thuật thức Phản Chuyển-Hách".equals(e.skillName()))
                .count();
        assertTrue(countersInFirst10 >= 10, "Mỗi khi địch hành động trong 10 hiệp đầu Gojo phải phản kích Phản Chuyển-Hách, got=" + countersInFirst10);

        long basicsAfter10 = report.events().stream()
                .filter(e -> e.round() >= 11 && gojoUid.equals(e.actorUnitId()) && e.type() == BattleEventType.BASIC_ATTACK)
                .count();
        assertTrue(basicsAfter10 >= 1, "Từ hiệp 11 trở đi Gojo phải bắt đầu dùng Đánh Thường (50% ma pháp)");
    }

    @Test
    void verifiesApkExactSkillTargetsMultiHitsIgnoreControlAndTrueDamage() {
        // 1. Yatogami Tohka (41514): Sandalphon ($37+$19) phải đánh ALL_ENEMIES (không chọn nhầm ALL_ALLIES!), Halvanhelev ($76) đánh MOST_CROWDED_ROW
        var tohka = skillAdapter.compile(combatProfileService.getDefaultProfile(41514L));
        assertEquals(SkillTargetType.ALL_ENEMIES, tohka.activeSkill1().targetType());
        assertEquals(SkillTargetType.MOST_CROWDED_ROW, tohka.ultimateSkill().targetType());

        // 2. Iori Yagami (51515): Viêm Âu ($16, IgnoreCtr) = RANDOM_2 + ignoreControl; Yatagarasu ($32+$22, IgnoreCtr) = HIGHEST_ATK_ENEMIES_3 + >=1.50x + ignoreControl
        var iori = skillAdapter.compile(combatProfileService.getDefaultProfile(51515L));
        assertEquals(SkillTargetType.RANDOM_2, iori.activeSkill1().targetType());
        assertTrue(iori.activeSkill1().ignoreControl());
        assertEquals(SkillTargetType.HIGHEST_ATK_ENEMIES_3, iori.ultimateSkill().targetType());
        assertTrue(iori.ultimateSkill().multiplier() >= 1.50, "Yatagarasu must be >=150%, got " + iori.ultimateSkill().multiplier());
        assertTrue(iori.ultimateSkill().ignoreControl());

        // 3. Sasuke (53516): Viêm Độn-Sasuke (535163, HurtType=0, IgnoreCtr=1) phải gây 15% Max HP sát thương thực toàn thể địch + ignoreControl!
        var sasuke = skillAdapter.compile(combatProfileService.getDefaultProfile(53516L));
        assertEquals(SkillTargetType.ALL_ENEMIES, sasuke.ultimateSkill().targetType());
        assertTrue(sasuke.ultimateSkill().ignoreControl());
        assertTrue(sasuke.ultimateSkill().selfMaxHpTrueDamagePct() >= 0.15,
                "Sasuke Ult must deal >=15% self Max HP true damage, got " + sasuke.ultimateSkill().selfMaxHpTrueDamagePct());

        // 4. Kirito (31517): Star Burst Stream ("124% x2") phải có 2 hit tổng 248%
        var kirito = skillAdapter.compile(combatProfileService.getDefaultProfile(31517L));
        assertEquals(2, kirito.ultimateSkill().hitCount());
        assertTrue(kirito.ultimateSkill().multiplier() >= 2.45, "Star Burst Stream 124%x2=248%, got " + kirito.ultimateSkill().multiplier());

        // 5. Asta (51519): Trảm Ma-Trảm Vô Hạn ("3 lần tổng 310%") phải có 3 hit tổng 310%
        var asta = skillAdapter.compile(combatProfileService.getDefaultProfile(51519L));
        assertEquals(3, asta.ultimateSkill().hitCount());
        assertTrue(asta.ultimateSkill().multiplier() >= 3.09);

        // 6. Gilgamesh (42502): Enuma Elish chia đều lên ALL_ENEMIES (522%+) & Luffy (41518): Thương Viên Thần Cao Su (565%+)
        var gil = skillAdapter.compile(combatProfileService.getDefaultProfile(42502L));
        assertEquals(SkillTargetType.ALL_ENEMIES, gil.ultimateSkill().targetType());
        assertTrue(gil.ultimateSkill().splitsDamageAcrossTargets());
        assertTrue(gil.ultimateSkill().multiplier() >= 5.20);
        var luffy = skillAdapter.compile(combatProfileService.getDefaultProfile(41518L));
        assertEquals(SkillTargetType.ALL_ENEMIES, luffy.ultimateSkill().targetType());
        assertTrue(luffy.ultimateSkill().splitsDamageAcrossTargets());
        assertTrue(luffy.ultimateSkill().multiplier() >= 5.60);

        // 7. SELF ($32) & IgnoreCtr: Mikasa (11512), Thần Sấm Thor (43513, tên đúng không bị dính Saber!), Titania (23508), Kamuy (33405)
        var mikasa = skillAdapter.compile(combatProfileService.getDefaultProfile(11512L));
        assertEquals(SkillTargetType.SELF, mikasa.activeSkill1().targetType());
        assertTrue(mikasa.activeSkill1().ignoreControl());
        var thor = skillAdapter.compile(combatProfileService.getDefaultProfile(43513L));
        assertEquals("Búa Sấm Thức Tỉnh", thor.activeSkill1().name());
        assertEquals("Búa Sấm Trỗi Dậy", thor.ultimateSkill().name());
        assertEquals(SkillTargetType.SELF, thor.ultimateSkill().targetType());
        assertTrue(thor.ultimateSkill().healSelfOnly());

        // 8. Các mã $op mới chuẩn APK: Ainz ($18->RANDOM_4 & Bầu Trời Rơi Xuống tự hồi HP), Orochi ($26->LOWEST_HP_ENEMIES_3),
        //    Kuroki Gai ($30->HIGHEST_SPD_ENEMIES_3), Levi ($7->FRONT_MID_SINGLE), Saitama ($12->MID_BACK_RANDOM_2),
        //    Bayonetta ($111->BACK_ROW_ALLIES), Rimuru Lv.1 (vá typo Duel Disk -> 181% + Choáng)
        var ainz = skillAdapter.compile(combatProfileService.getDefaultProfile(52511L));
        assertEquals(SkillTargetType.RANDOM_4, ainz.activeSkill1().targetType());
        assertTrue(ainz.ultimateSkill().healSelfOnly());
        assertEquals(SkillTargetType.LOWEST_HP_ENEMIES_3, skillAdapter.compile(combatProfileService.getDefaultProfile(52513L)).activeSkill1().targetType());
        assertEquals(SkillTargetType.HIGHEST_SPD_ENEMIES_3, skillAdapter.compile(combatProfileService.getDefaultProfile(52510L)).activeSkill1().targetType());
        assertEquals(SkillTargetType.FRONT_MID_SINGLE, skillAdapter.compile(combatProfileService.getDefaultProfile(11513L)).activeSkill1().targetType());
        assertEquals(SkillTargetType.MID_BACK_RANDOM_2, skillAdapter.compile(combatProfileService.getDefaultProfile(11514L)).activeSkill1().targetType());
        assertEquals(SkillTargetType.BACK_ROW_ALLIES, skillAdapter.compile(combatProfileService.getDefaultProfile(54518L)).ultimateSkill().targetType());
        var rimuru = skillAdapter.compile(combatProfileService.getDefaultProfile(63501L));
        assertTrue(rimuru.activeSkill1().multiplier() >= 1.80, "Rimuru Lv1 S1 must be 181%, got " + rimuru.activeSkill1().multiplier());
        assertEquals(StatusEffectType.STUN, rimuru.activeSkill1().effectType());

        // 9. Kiểm chứng chạy trận thực tế: Sasuke 53516 tung Tuyệt Kỹ Viêm Độn-Sasuke ở hiệp 2 phải gây sát thương thực (>0) lên địch!
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance sasukeInst = new OriginalHeroInstance();
        sasukeInst.setPlayerId(player.getId());
        sasukeInst.setOriginalHeroId(53516L);
        sasukeInst.setLevel(100);
        sasukeInst.setBreakthrough(5);
        sasukeInst.setStars(5);
        sasukeInst = originalHeroRepo.save(sasukeInst);
        formationSlotRepo.deleteByPlayerId(player.getId());
        formationSlotRepo.flush();
        FormationSlot fs = new FormationSlot();
        fs.setPlayerId(player.getId());
        fs.setSlotIndex(0);
        fs.setOriginalHeroInstanceId(sasukeInst.getId());
        formationSlotRepo.save(fs);

        var team = teamBuilder.buildActiveFormationTeam(player);
        var dummyTpl = prototypeCatalog.getHero("SCI_KAEL");
        CombatUnit e1 = new CombatUnit("E_0", false, 0, dummyTpl, 100, 3, false, new HeroStatsDto(200_000, 100, 5000, 80, 0.0, 5000));
        CombatUnit e2 = new CombatUnit("E_1", false, 1, dummyTpl, 100, 3, false, new HeroStatsDto(200_000, 100, 5000, 75, 0.0, 5000));
        var report = combatEngine.simulate(1, "SASUKE", "Sasuke True Damage Ult Test", "fightground_1004",
                team.units(), List.of(e1, e2), team.aura(), new FactionAuraDto("None", "", 0, 0, 0), 2026L);
        long sasukeUltHits = report.events().stream()
                .filter(e -> e.type() == BattleEventType.ULTIMATE && "Viêm Độn-Sasuke".equals(e.skillName()) && e.amount() > 0)
                .count();
        assertTrue(sasukeUltHits >= 2, "Sasuke Viêm Độn-Sasuke must deal >0 true damage to ALL enemies, got hits=" + sasukeUltHits);
    }
}
