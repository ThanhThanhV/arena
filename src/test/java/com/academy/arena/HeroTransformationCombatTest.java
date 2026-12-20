package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalBufferCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
class HeroTransformationCombatTest {

    @Autowired
    private CombatEngineService combatEngine;

    @Autowired
    private OriginalHeroSkillAdapter skillAdapter;

    private static HeroStatsDto stats(long hp, long atk, long def, int spd) {
        return new HeroStatsDto(hp, atk, def, spd, 0.25, 0.0, 1.50, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 10_000L);
    }

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("Không", "", 0, 0, 0);

    private static HeroTemplate dummyHero(String code, String name, String assetKey, SkillDefinition s1, SkillDefinition ult) {
        return new HeroTemplate(
                code, name, "", Faction.DEMON, HeroRole.DPS, Rarity.SSR,
                10000, 1000, 300, 100, 0.25, "Đánh Thường",
                s1, ult, "", "",
                0.0, 0.0, 0.0, 0, 0.0,
                null, "", "", 0.0,
                assetKey, "#7c3aed", "#facc15"
        );
    }

    private static SkillDefinition simpleHit(String name, double mult, int cd) {
        return new SkillDefinition(name, "", SkillTargetType.FRONT_SINGLE, mult, 0.0,
                null, 0.0, 0, 0.0, 1, cd);
    }

    @Test
    void songokuTransformsIntoSuperSaiyanAtHalfHpCastsKaiokenAndRevertsAfterFourTurns() {
        HeroTemplate gokuTpl = dummyHero("ORIGINAL_51502", "Songoku", "sanim_515021_1",
                simpleHit("Kamehameha", 2.0, 3), OriginalHeroSkillAdapter.unavailableSkill());
        CombatUnit goku = new CombatUnit("P_0", true, 0, gokuTpl, 100, 6, 1, false,
                stats(20_000, 1_800, 200, 120), Map.of(), true, false);
        // Skin _1 phải tự giữ hậu tố sang sanim_5150211_1 chuẩn Hero.lua:2338-2342
        goku.setTransformKit(skillAdapter.buildTransformKitForHeroId(51502L, 10, "sanim_515021_1"));

        HeroTemplate bossTpl = dummyHero("MONSTER_1", "Dummy Boss", "sanim_115141",
                simpleHit("Đập Mạnh", 2.5, 1), simpleHit("Đập Rất Mạnh", 2.5, 1));
        CombatUnit boss = new CombatUnit("E_0", false, 0, bossTpl, 100, 6, 1, true,
                stats(500_000, 5_500, 300, 200), Map.of(), true, false);

        BattleReportDto report = combatEngine.simulate(
                1, "TEST-GOKU", "Test Songoku Super Saiyan", "bg_1",
                List.of(goku), List.of(boss), NO_AURA, NO_AURA, 42L);

        List<BattleEventDto> transforms = report.events().stream()
                .filter(e -> e.type() == BattleEventType.TRANSFORM && "P_0".equals(e.actorUnitId()))
                .toList();
        assertThat(transforms).isNotEmpty();
        BattleEventDto enter = transforms.get(0);
        assertThat(enter.skillName()).isEqualTo("Super Saiyan");
        assertThat(enter.transformModelKey()).isEqualTo("sanim_5150211_1");
        assertThat(enter.amount()).isGreaterThan(0L); // hồi 20% HP

        // Trong trạng thái Super Saiyan phải tung Kaioken Kamehameha
        assertThat(report.events().stream()
                .anyMatch(e -> "P_0".equals(e.actorUnitId()) && "Kaioken Kamehameha".equals(e.skillName())))
                .isTrue();

        // Nếu Goku sống qua 4 lượt biến hình, phải phát sự kiện hồi nguyên dạng về sanim_515021_1
        if (transforms.size() >= 2) {
            BattleEventDto revert = transforms.get(1);
            assertThat(revert.skillName()).isEqualTo("Hồi nguyên dạng");
            assertThat(revert.transformModelKey()).isEqualTo("sanim_515021_1");
        }
    }

    @Test
    void songokuKaiokenKamehamehaTargetsVerticalLaneNotFrontRow() {
        HeroTemplate gokuTpl = dummyHero("ORIGINAL_51502", "Songoku", "sanim_515021",
                simpleHit("Kamehameha", 2.0, 3), OriginalHeroSkillAdapter.unavailableSkill());
        CombatUnit goku = new CombatUnit("P_0", true, 0, gokuTpl, 100, 6, 1, false,
                stats(20_000, 1_800, 200, 120), Map.of(), true, false);
        CombatUnit.TransformKitSpec kit = skillAdapter.buildTransformKitForHeroId(51502L, 10, "sanim_515021");
        assertThat(kit.transformedSkill1().targetType()).isEqualTo(SkillTargetType.LANE_PIERCE);
        goku.setTransformKit(kit);

        // Đội hình địch: cột trước (slot 0, 1, 2 = 3 lane khác nhau) + cùng lane 0 (slot 3, 6)
        HeroTemplate eTpl = dummyHero("MONSTER_E", "Dummy", "sanim_115141",
                simpleHit("Đánh", 1.5, 1), simpleHit("Đánh Mạnh", 1.5, 1));
        CombatUnit eLane0Front = new CombatUnit("E_0", false, 0, eTpl, 100, 6, 1, false,
                stats(500_000, 2_200, 200, 220), Map.of(), true, false);
        CombatUnit eLane1Front = new CombatUnit("E_1", false, 1, eTpl, 100, 6, 1, false,
                stats(500_000, 2_200, 200, 210), Map.of(), true, false);
        CombatUnit eLane2Front = new CombatUnit("E_2", false, 2, eTpl, 100, 6, 1, false,
                stats(500_000, 2_200, 200, 205), Map.of(), true, false);
        CombatUnit eLane0Mid = new CombatUnit("E_3", false, 3, eTpl, 100, 6, 1, false,
                stats(500_000, 2_200, 200, 100), Map.of(), true, false);
        CombatUnit eLane0Back = new CombatUnit("E_6", false, 6, eTpl, 100, 6, 1, false,
                stats(500_000, 2_200, 200, 90), Map.of(), true, false);

        BattleReportDto report = combatEngine.simulate(
                1, "TEST-GOKU-LANE", "Test Kaioken Lane Pierce", "bg_1",
                List.of(goku),
                List.of(eLane0Front, eLane1Front, eLane2Front, eLane0Mid, eLane0Back),
                NO_AURA, NO_AURA, 7L);

        List<String> kaiokenTargets = report.events().stream()
                .filter(e -> "P_0".equals(e.actorUnitId()) && "Kaioken Kamehameha".equals(e.skillName()) && e.targetUnitId() != null)
                .map(BattleEventDto::targetUnitId)
                .distinct()
                .toList();

        assertThat(kaiokenTargets).containsExactlyInAnyOrder("E_0", "E_3", "E_6");
    }

    @Test
    void astaTransformsIntoDevilFormCastsDevilSkillsAndRevivesOnceOnLethalHit() {
        HeroTemplate astaTpl = dummyHero("ORIGINAL_51519", "Asta", "sanim_515191",
                simpleHit("Lốc Đen", 1.1, 2), simpleHit("Trảm Ma-Trảm Vô Hạn", 3.1, 4));
        CombatUnit asta = new CombatUnit("P_0", true, 0, astaTpl, 100, 6, 1, false,
                stats(18_000, 2_000, 200, 120), Map.of(), true, false);
        asta.setTransformKit(skillAdapter.buildTransformKitForHeroId(51519L, 10, "sanim_515191"));

        HeroTemplate bossTpl = dummyHero("MONSTER_2", "Heavy Boss", "sanim_115141",
                simpleHit("Chém Nặng", 2.0, 1), simpleHit("Chém Hủy Diệt", 4.5, 2));
        CombatUnit boss = new CombatUnit("E_0", false, 0, bossTpl, 100, 6, 1, true,
                stats(500_000, 4_500, 300, 200), Map.of(), true, false);

        BattleReportDto report = combatEngine.simulate(
                1, "TEST-ASTA", "Test Asta Devil Union", "bg_1",
                List.of(asta), List.of(boss), NO_AURA, NO_AURA, 77L);

        assertThat(report.events().stream()
                .anyMatch(e -> e.type() == BattleEventType.TRANSFORM
                        && "P_0".equals(e.actorUnitId())
                        && "Đồng Hóa Ác Ma".equals(e.skillName())
                        && "sanim_5151911".equals(e.transformModelKey())))
                .isTrue();

        assertThat(report.events().stream()
                .anyMatch(e -> "P_0".equals(e.actorUnitId())
                        && ("Sao Băng Đen".equals(e.skillName()) || "Trảm Ma Vô Hạn-Bỉ Ngạn".equals(e.skillName()))))
                .isTrue();

        assertThat(report.events().stream()
                .anyMatch(e -> e.type() == BattleEventType.HEAL
                        && "P_0".equals(e.targetUnitId())
                        && "Đồng Hóa Ác Ma".equals(e.skillName())
                        && e.amount() > 0L))
                .isTrue();
    }

    @Test
    void orochiSwitchesToTransformedFormBelow40PctHpAndAsukaTriggersBerserkInRound2() {
        HeroTemplate orochiTpl = dummyHero("ORIGINAL_52513", "Orochi", "sanim_525131",
                simpleHit("Trụ Linh Khí", 1.2, 2), simpleHit("Mặt Trời Chiếu Sáng", 1.4, 4));
        CombatUnit orochi = new CombatUnit("P_0", true, 0, orochiTpl, 100, 6, 1, false,
                stats(20_000, 2_200, 200, 110), Map.of(), true, true);
        orochi.setTransformKit(skillAdapter.buildTransformKitForHeroId(52513L, 10, "sanim_525131"));

        HeroTemplate asukaTpl = dummyHero("ORIGINAL_43517", "Asuka Langley", "sanim_435171",
                new SkillDefinition("Vách Tim", "", SkillTargetType.ALL_ALLIES, 0.0, 0.0,
                        StatusEffectType.SHIELD, 1.0, 3, 0.25, 1, 4),
                OriginalHeroSkillAdapter.unavailableSkill());
        CombatUnit asuka = new CombatUnit("P_1", true, 1, asukaTpl, 100, 6, 1, false,
                stats(30_000, 1_500, 300, 130), Map.of(), true, false);
        asuka.setTransformKit(skillAdapter.buildTransformKitForHeroId(43517L, 10, "sanim_435171"));

        // Địch có tốc độ cao đánh mạnh khiến Orochi tụt <40% HP trước lượt của Orochi
        HeroTemplate strikerTpl = dummyHero("MONSTER_3", "Striker", "sanim_115141",
                simpleHit("Cắt Trảm", 3.5, 1), simpleHit("Cắt Trảm", 3.5, 1));
        CombatUnit e0 = new CombatUnit("E_0", false, 0, strikerTpl, 100, 6, 1, true,
                stats(300_000, 4_200, 200, 250), Map.of(), true, false);
        CombatUnit e1 = new CombatUnit("E_1", false, 1, strikerTpl, 100, 6, 1, false,
                stats(300_000, 500, 200, 80), Map.of(), true, false);
        CombatUnit e2 = new CombatUnit("E_2", false, 2, strikerTpl, 100, 6, 1, false,
                stats(300_000, 500, 200, 70), Map.of(), true, false);

        BattleReportDto report = combatEngine.simulate(
                1, "TEST-OROCHI-ASUKA", "Test Orochi & Asuka", "bg_1",
                List.of(orochi, asuka), List.of(e0, e1, e2), NO_AURA, NO_AURA, 99L);

        assertThat(report.events().stream()
                .anyMatch(e -> e.type() == BattleEventType.TRANSFORM
                        && "P_0".equals(e.actorUnitId())
                        && "Sau khi biến hình".equals(e.skillName())
                        && "sanim_5251311".equals(e.transformModelKey())))
                .isTrue();

        assertThat(report.events().stream()
                .anyMatch(e -> e.type() == BattleEventType.TRANSFORM
                        && "P_1".equals(e.actorUnitId())
                        && "Bạo tẩu".equals(e.skillName())))
                .isTrue();

        // Asuka Bạo tẩu phải đánh thường cường hóa lên nhiều mục tiêu
        assertThat(report.events().stream()
                .filter(e -> e.type() == BattleEventType.BASIC_ATTACK
                        && "P_1".equals(e.actorUnitId())
                        && "Bạo tẩu".equals(e.skillName()))
                .count()).isGreaterThanOrEqualTo(3L);
    }

    @Test
    void gojoOnSameTeamDoesNotSplitOrochiThreeTargetSkillAndDeathsAreContiguous() {
        SkillDefinition orochiS1 = new SkillDefinition(
                "Trụ Linh Khí", "Gây 105% ST ma pháp cho 3 kẻ địch HP thấp nhất",
                SkillTargetType.LOWEST_HP_ENEMIES_3, 2.5, 0.0,
                StatusEffectType.BURN, 0.40, 2, 0.25, 1, 2);
        HeroTemplate orochiTpl = dummyHero("ORIGINAL_52513", "Orochi", "sanim_525131",
                orochiS1, OriginalHeroSkillAdapter.unavailableSkill());
        CombatUnit orochi = new CombatUnit("P_0", true, 0, orochiTpl, 100, 10, 1, false,
                stats(40_000, 15_000, 500, 250), Map.of(), true, true);

        HeroTemplate gojoTpl = dummyHero("ORIGINAL_52517", "Gojo Satoru", "sanim_525171",
                OriginalHeroSkillAdapter.unavailableSkill(), OriginalHeroSkillAdapter.unavailableSkill());
        CombatUnit gojo = new CombatUnit("P_1", true, 1, gojoTpl, 100, 10, 1, false,
                stats(40_000, 8_000, 500, 200), Map.of(), true, true);
        gojo.setGojoKit(new CombatUnit.GojoKitSpec(1.5, 0.5, true, 0.05, 0.10, 0.20, true, 0.15));

        HeroTemplate mobTpl = dummyHero("MONSTER_LOW", "Lính", "sanim_115141",
                simpleHit("Đánh", 1.0, 1), OriginalHeroSkillAdapter.unavailableSkill());
        CombatUnit e0 = new CombatUnit("E_0", false, 0, mobTpl, 10, 5, 1, false, stats(1_000, 100, 50, 50), Map.of(), false, false);
        CombatUnit e1 = new CombatUnit("E_1", false, 1, mobTpl, 10, 5, 1, false, stats(1_000, 100, 50, 50), Map.of(), false, false);
        CombatUnit e2 = new CombatUnit("E_2", false, 2, mobTpl, 10, 5, 1, false, stats(1_000, 100, 50, 50), Map.of(), false, false);

        BattleReportDto report = combatEngine.simulate(
                1, "TEST-GOJO-OROCHI-AOE", "Test Gojo + Orochi 3-target AoE", "bg_1",
                List.of(orochi, gojo), List.of(e0, e1, e2), NO_AURA, NO_AURA, 123L);

        List<BattleEventDto> evs = report.events();
        int firstHitIdx = -1;
        for (int i = 0; i < evs.size(); i++) {
            BattleEventDto e = evs.get(i);
            if (e.type() == BattleEventType.ACTIVE_SKILL && "P_0".equals(e.actorUnitId())) {
                firstHitIdx = i;
                break;
            }
        }
        assertThat(firstHitIdx).isGreaterThanOrEqualTo(0);
        // Cả 3 hit ACTIVE_SKILL của Orochi phải LIỀN MẠCH nhau (không bị Gojo Lục Nhãn chen giữa làm tách thành 3 lần thi triển!)
        assertThat(evs.get(firstHitIdx).type()).isEqualTo(BattleEventType.ACTIVE_SKILL);
        assertThat(evs.get(firstHitIdx + 1).type()).isEqualTo(BattleEventType.ACTIVE_SKILL);
        assertThat(evs.get(firstHitIdx + 2).type()).isEqualTo(BattleEventType.ACTIVE_SKILL);
        assertThat(evs.get(firstHitIdx + 1).actorUnitId()).isEqualTo("P_0");
        assertThat(evs.get(firstHitIdx + 2).actorUnitId()).isEqualTo("P_0");

        // Ngay sau 3 hit là cả 3 sự kiện DEATH liền mạch để FE hạ gục đồng loạt 1 lúc
        assertThat(evs.get(firstHitIdx + 3).type()).isEqualTo(BattleEventType.DEATH);
        assertThat(evs.get(firstHitIdx + 4).type()).isEqualTo(BattleEventType.DEATH);
        assertThat(evs.get(firstHitIdx + 5).type()).isEqualTo(BattleEventType.DEATH);

        // Sau cả 3 DEATH, Gojo vẫn kích hoạt đủ 3 tầng Lục Nhãn (+Công) từ 3 kẻ địch tử vong
        long sixEyesKillProcs = evs.subList(firstHitIdx + 6, evs.size()).stream()
                .filter(e -> e.type() == BattleEventType.PASSIVE_TRIGGER
                        && "P_1".equals(e.actorUnitId())
                        && "Lục Nhãn".equals(e.skillName()))
                .count();
        assertThat(sixEyesKillProcs).isEqualTo(3L);
    }
}
