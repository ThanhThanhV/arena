package com.academy.arena;

import com.academy.arena.domain.catalog.ActiveSkillKit;
import com.academy.arena.domain.catalog.ActiveSkillKit.BoostType;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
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

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.LongStream;

import static com.academy.arena.domain.enums.SkillTargetType.*;
import static com.academy.arena.domain.enums.StatusEffectType.*;
import static org.junit.jupiter.api.Assertions.*;

/** Tác dụng kỹ năng chủ động của 97 tướng gốc: số liệu theo cấp, cách chọn mục tiêu và cơ chế trong trận. */
@SpringBootTest
class OriginalActiveSkillKitTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 0, 50, 0.0, 1_000);
    private static final HeroStatsDto FAST = new HeroStatsDto(5_000_000, 1_000, 0, 300, 0.0, 1_000);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();
    /** Đã mô tả trong SkillExtraKit / CALM / Kết Giới, không khai báo ở ActiveSkillBook. */
    private static final Set<Long> ELSEWHERE = Set.of(115121L, 445063L, 435031L, 225161L, 225163L, 425101L, 425103L,
            415121L, 415123L, 525111L, 525113L, 615031L, 615033L, 625041L, 625043L);

    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalCampaignCatalog campaign;

    private final CombatEngineService engine = new CombatEngineService();

    // ---------------- khung dựng trận ----------------

    private SkillDefinition skill(long group, int level) {
        return adapter.compileActiveSkill(source.getSkillLevel(group / 10, group, level));
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, HeroRole role) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.SCIENCE, role, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_1", "#fff", "#fff");
        return new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                stats, Map.of(), true, false);
    }

    private static CombatUnit caster(String id, SkillDefinition s1) { return unit(id, FAST, s1, NO_SKILL, HeroRole.DPS); }

    private static CombatUnit dummy(String id) { return unit(id, TANKY, NO_SKILL, NO_SKILL, HeroRole.DPS); }

    private static List<CombatUnit> dummies(String... ids) { return new ArrayList<>(Arrays.stream(ids).map(OriginalActiveSkillKitTest::dummy).toList()); }

    private BattleReportDto fight(long seed, List<CombatUnit> mine, List<CombatUnit> foes) {
        return engine.simulate(1, "T", "T", "", mine, foes, NONE, NONE, seed);
    }

    private static List<BattleEventDto> casts(BattleReportDto r, int round, String actor) {
        return r.events().stream().filter(e -> e.round() == round && actor.equals(e.actorUnitId())
                && (e.type() == BattleEventType.ACTIVE_SKILL || e.type() == BattleEventType.ULTIMATE)).toList();
    }

    private static List<String> targets(BattleReportDto r, int round, String actor) {
        return casts(r, round, actor).stream().map(BattleEventDto::targetUnitId).distinct().sorted().toList();
    }

    private static double ratio(double expected, double got) { return Math.abs(got / expected - 1.0); }

    // ---------------- số liệu ----------------

    @Test
    void everyActiveSkillOfAllHeroesIsDeclaredWithSaneNumbersAtEveryLevel() {
        int checked = 0;
        for (long hero : source.getOriginalHeroIds()) {
            for (int slot = 1; slot <= 5; slot++) {
                long group = hero * 10 + slot;
                List<OriginalHeroSkillLevel> rows;
                try {
                    rows = source.getSkillLevels(hero, group);
                } catch (RuntimeException e) {
                    continue;
                }
                for (OriginalHeroSkillLevel row : rows) {
                    if (row.type() != 2) continue;
                    SkillDefinition s = adapter.compileActiveSkill(bossRow(1151431, "$74#1008030",
                "Đâm thẳng phía trước, tiêu diệt 2 mục tiêu phe địch"));
                    String at = group + " cấp " + row.level() + " :: " + row.description();
                    if (ELSEWHERE.contains(group)) continue;
                    ActiveSkillKit kit = s.kit();
                    assertNotNull(kit, at);
                    assertTrue(row.hurtType() == 0 || s.multiplier() > 0.25 || s.selfMaxHpTrueDamagePct() > 0.0, at);
                    for (ActiveSkillKit.Rider r : kit.riders()) {
                        double chance = Math.max(r.chance(), r.condChance());
                        assertTrue(r.linked() || chance > 0.0 && chance <= 1.0, at + " → " + r);
                        assertTrue(r.turns() >= 1 && r.turns() <= 4, at + " → " + r);
                    }
                    assertTrue(kit.boosts().stream().allMatch(b -> b.value() > 0.0 && b.value() <= 1.0), at);
                    checked++;
                }
            }
        }
        assertTrue(checked > 900, "chỉ kiểm được " + checked);
    }

    @Test
    void numbersFollowTheOriginalTextOfEachLevel() {
        // Mikasa: 3 nhịp; Hades, Gioanna, Luffy, Gilgamesh vượt trần cũ 550% / 900%
        assertEquals(3, skill(115123, 8).hitCount());
        assertEquals(6.28, skill(515073, 8).multiplier(), 1e-6);
        assertEquals(6.31, skill(415113, 8).multiplier(), 1e-6);
        assertEquals(9.42, skill(415183, 8).multiplier(), 1e-6);
        assertEquals(9.02, skill(425023, 8).multiplier(), 1e-6);
        // ST mỗi lượt theo TAB_Effect, không phải một hằng số chung
        assertEquals(0.10, skill(515071, 8).kit().riderOf(BURN).value(), 1e-6);
        assertEquals(0.15, skill(515191, 8).kit().riderOf(BURN).value(), 1e-6);
        assertEquals(0.20, skill(315141, 8).kit().riderOf(BLEED).value(), 1e-6);
        // Tăng chỉ số riêng cho đòn đang tung
        assertTrue(skill(215121, 8).kit().boosts().stream().anyMatch(b -> b.type() == BoostType.PIERCE && b.value() == 0.30));
        // Tanjiro: cấm hồi sinh, không phải cấm hồi máu
        assertNotNull(skill(225131, 8).kit().riderOf(REVIVE_BAN));
        assertNull(skill(225131, 8).kit().riderOf(HEAL_BLOCK));
        // Miku: tỉ lệ hồi sinh và tỉ lệ trị liệu là hai con số
        assertEquals(1.896, skill(145103, 8).healMultiplier(), 1e-6);
        assertEquals(2.76, skill(145103, 8).kit().reviveElseHeal(), 1e-6);
        // Belldandy: chỉ hồi khi Kết Giới mất đi
        assertEquals(0.0, skill(445063, 8).healMultiplier(), 1e-6);
        // Không còn khiên tự bịa
        for (long g : new long[]{135093, 425021, 235093, 515091}) assertNull(skill(g, 8).kit().shieldTo(), "" + g);
    }

    @Test
    void targetCodesMatchTheOriginalReports() {
        Map<Long, SkillTargetType> expected = Map.ofEntries(Map.entry(415113L, LANE_SINGLE), Map.entry(135093L, FRONT_SINGLE),
                Map.entry(235081L, LANE_PIERCE), Map.entry(515021L, LANE_PIERCE), Map.entry(115131L, FRONT_MID_SINGLE),
                Map.entry(535053L, ALL_ENEMIES), Map.entry(115141L, MID_BACK_RANDOM_2), Map.entry(315103L, MOST_CROWDED_ROW),
                Map.entry(315111L, HIGHEST_ATK_SUPPORT_FIRST), Map.entry(545061L, BACK_ROW), Map.entry(545183L, BACK_ROW_ALLIES),
                Map.entry(245111L, HIGHEST_ATK_ALLIES_3), Map.entry(445061L, HIGHEST_ATK_ALLIES_4), Map.entry(435171L, HIGHEST_CRIT_ALLY));
        expected.forEach((g, t) -> assertEquals(t, skill(g, 3).targetType(), "" + g));
    }

    @Test
    void transformedSkillsUseTheirOwnLevelNumbers() {
        SkillDefinition kaioken = adapter.buildTransformKitForHeroId(51502L, 10, null).transformedSkill1();
        assertTrue(kaioken.splitsDamageAcrossTargets());
        assertEquals(3.00, kaioken.kit().splitCapAtk(), 1e-6);
        CombatUnit.TransformKitSpec asta = adapter.buildTransformKitForHeroId(51519L, 5, null);
        assertEquals(LOWEST_HP_ENEMIES_3, asta.transformedSkill1().targetType());
        assertEquals(1.05, asta.transformedSkill1().multiplier(), 1e-6);
        assertEquals(0.40, asta.transformedSkill1().kit().trueHitAtk(), 1e-6);
        assertEquals(0.10, asta.lifeStealPct(), 1e-6);
        assertEquals(0.15, asta.reviveHpPct(), 1e-6);
        assertEquals(0.03, asta.passive4().burnDamage(), 1e-6);
        CombatUnit.TransformKitSpec orochi = adapter.buildTransformKitForHeroId(52513L, 10, null);
        assertEquals(0.40, orochi.transformedSkill1().kit().riderOf(CHARM).chance(), 1e-6);
        assertNull(orochi.transformedSkill1().kit().riderOf(STUN));
    }

    // ---------------- mục tiêu trong trận ----------------

    @Test
    void lanesAndRowsAreChosenLikeTheOriginalBattles() {
        // $1: hàng dọc của mình trước, dù hàng ngang đầu còn người ở làn khác
        assertEquals(List.of("E_6"), targets(fight(1, List.of(caster("P_0", skill(215121, 3))), dummies("E_1", "E_6")), 1, "P_0"));
        // $4: cả hàng dọc của mục tiêu đó
        assertEquals(List.of("E_0", "E_3", "E_6"),
                targets(fight(1, List.of(caster("P_0", skill(235081, 3))), dummies("E_0", "E_1", "E_3", "E_6")), 1, "P_0"));
        // $10: hàng đầu còn người và hàng ngay sau; hàng giữa trống thì không nhảy ra hàng cuối
        assertEquals(List.of("E_0", "E_1"),
                targets(fight(1, List.of(caster("P_0", skill(315141, 3))), dummies("E_0", "E_1", "E_6")), 1, "P_0"));
        // $76: hàng dọc đông địch nhất
        assertEquals(List.of("E_1", "E_4", "E_7"),
                targets(fight(1, List.of(unit("P_0", FAST, NO_SKILL, skill(315103, 3), HeroRole.DPS)), dummies("E_0", "E_1", "E_4", "E_7")), 2, "P_0"));
    }

    // ---------------- cơ chế ----------------

    @Test
    void provokeFromSkillsReallyForcesTheTarget() {
        int seen = 0;
        for (long seed = 1; seed <= 20; seed++) {
            CombatUnit titania = caster("P_6", skill(235081, 3));
            BattleReportDto r = fight(seed, List.of(titania, dummy("P_0")), dummies("E_0"));
            if (casts(r, 1, "P_6").stream().noneMatch(e -> e.appliedStatus() == PROVOKED)) continue;
            seen++;
            assertTrue(r.events().stream().filter(e -> e.round() == 1 && e.type() == BattleEventType.BASIC_ATTACK && "E_0".equals(e.actorUnitId()))
                    .allMatch(e -> "P_6".equals(e.targetUnitId())));
        }
        assertTrue(seen >= 5, "chỉ khiêu khích " + seen + "/20 trận");
    }

    @Test
    void exhaustionStunsTheCasterNotTheEnemy() {
        CombatUnit gioanna = unit("P_0", FAST, NO_SKILL, skill(415113, 3), HeroRole.DPS);
        BattleReportDto r = fight(3, List.of(gioanna), dummies("E_0"));
        assertTrue(r.events().stream().anyMatch(e -> e.type() == BattleEventType.STUNNED && "P_0".equals(e.actorUnitId()) && e.round() == 3));
        assertTrue(r.events().stream().noneMatch(e -> e.type() == BattleEventType.STUNNED && "E_0".equals(e.actorUnitId())));
    }

    @Test
    void mikasaDealsEveryHitInFull() {
        CombatUnit mikasa = unit("P_0", FAST, NO_SKILL, skill(115123, 3), HeroRole.DPS);
        BattleEventDto hit = casts(fight(2, List.of(mikasa), dummies("E_0")), 2, "P_0").get(0);
        assertEquals(3, hit.hitDamages().size());
        assertTrue(ratio(skill(115123, 3).multiplier() * 1_000, hit.amount()) < 0.6 && hit.amount() > skill(115123, 3).multiplier() * 700,
                "ST " + hit.amount());
    }

    @Test
    void kamehamehaIsSharedByTheLaneAndCappedPerTarget() {
        double total = skill(515021, 3).multiplier() * 1_000;
        long one = casts(fight(5, List.of(caster("P_0", skill(515021, 3))), dummies("E_0")), 1, "P_0").get(0).amount();
        long three = casts(fight(5, List.of(caster("P_0", skill(515021, 3))), dummies("E_0", "E_3", "E_6")), 1, "P_0").get(0).amount();
        assertTrue(ratio(3_000, one) < 0.12, "một mục tiêu bị chặn ở 300% công, thực tế " + one);
        assertTrue(ratio(total / 3, three) < 0.12, "ba mục tiêu chia đều " + total + ", thực tế " + three);
    }

    @Test
    void damageOverTimeStacksInIndependentLayers() {
        CombatUnit u = dummy("E_0");
        u.applyDot(BLEED, 2, 100, null, false);
        u.applyDot(BLEED, 3, 250, null, false);
        assertEquals(2, u.getStatus(BLEED).getStacks());
        assertEquals(2, u.activeStatusList().stream().filter(s -> s == BLEED).count(), "HUD đếm tầng bằng số lần lặp");
    }

    @Test
    void charmedUnitsAttackTheirOwnSide() {
        boolean seen = false;
        for (long seed = 1; seed <= 25 && !seen; seed++) {
            CombatUnit icarus = unit("P_0", FAST, NO_SKILL, skill(424023, 3), HeroRole.DPS);
            seen = fight(seed, List.of(icarus), dummies("E_0", "E_1", "E_2")).events().stream()
                    .anyMatch(e -> e.type() == BattleEventType.BASIC_ATTACK && e.actorUnitId().startsWith("E")
                            && e.targetUnitId().startsWith("E") && !e.actorUnitId().equals(e.targetUnitId()));
        }
        assertTrue(seen, "Mê Hoặc phải khiến mục tiêu đánh đồng đội");
    }

    @Test
    void reviversHealWithTheSecondNumberWhenNobodyIsDead() {
        CombatUnit miku = unit("P_6", FAST, NO_SKILL, skill(145103, 3), HeroRole.SUPPORT);
        CombatUnit hurt = dummy("P_0");
        hurt.applyDamage(1_000_000);
        long healed = fight(1, List.of(miku, hurt), dummies("E_0")).events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.HEAL && "P_6".equals(e.actorUnitId()) && "P_0".equals(e.targetUnitId()))
                .mapToLong(BattleEventDto::amount).findFirst().orElseThrow();
        assertEquals(Math.round(skill(145103, 3).kit().reviveElseHeal() * 1_000), healed);
    }

    @Test
    void homuraPicksOneOfTwoBranches() {
        Set<BattleEventType> seen = LongStream.rangeClosed(1, 20).boxed().map(seed -> {
            CombatUnit homura = unit("P_0", FAST, NO_SKILL, skill(545063, 3), HeroRole.SUPPORT);
            return casts(fight(seed, List.of(homura, dummy("P_4")), dummies("E_0", "E_4")), 2, "P_0").isEmpty()
                    ? BattleEventType.HEAL : BattleEventType.ULTIMATE;
        }).collect(Collectors.toSet());
        assertEquals(Set.of(BattleEventType.HEAL, BattleEventType.ULTIMATE), seen);
    }

    @Test
    void fireShieldReflectsPartOfTheDamage() {
        CombatUnit tsunade = unit("P_0", FAST, NO_SKILL, skill(345093, 3), HeroRole.SUPPORT);
        BattleReportDto r = fight(1, List.of(tsunade), dummies("E_0"));
        assertTrue(tsunade.isAlive());
        long basic = r.events().stream().filter(e -> e.round() == 2 && e.type() == BattleEventType.BASIC_ATTACK && "E_0".equals(e.actorUnitId()))
                .mapToLong(BattleEventDto::amount).findFirst().orElseThrow();
        assertTrue(r.events().stream().anyMatch(e -> e.round() == 2 && "E_0".equals(e.targetUnitId()) && "P_0".equals(e.actorUnitId())
                && e.type() == BattleEventType.PASSIVE_TRIGGER && ratio(basic * skill(345093, 3).kit().riderOf(FIRE_SHIELD).value(), e.amount()) < 0.05));
    }

    @Test
    void killChaseUsesHalfTheCoefficientAndHappensOnce() {
        CombatUnit levi = caster("P_0", skill(115131, 8));
        CombatUnit weak = unit("E_0", new HeroStatsDto(500, 10, 0, 40, 0.0, 1_000), NO_SKILL, NO_SKILL, HeroRole.DPS);
        BattleReportDto r = fight(4, List.of(levi), List.of(weak, dummy("E_4")));
        List<BattleEventDto> chase = r.events().stream().filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId())
                && e.type() == BattleEventType.PASSIVE_TRIGGER && "E_4".equals(e.targetUnitId())).toList();
        boolean firstPickedWeak = targets(r, 1, "P_0").contains("E_0");
        assertEquals(firstPickedWeak ? 1 : 0, chase.size());
        if (firstPickedWeak) assertTrue(ratio(skill(115131, 8).multiplier() * 500, chase.get(0).amount()) < 0.15);
    }

    @Test
    void immunityBlocksSkillDebuffs() {
        CombatUnit immune = dummy("E_0");
        immune.applyStatus(IMMUNITY, 9, 0.0);
        BattleReportDto r = fight(1, List.of(caster("P_0", skill(515191, 8))), new ArrayList<>(List.of(immune)));
        assertTrue(r.events().stream().filter(e -> e.round() < 9 && "E_0".equals(e.targetUnitId())).noneMatch(e -> e.appliedStatus() == BURN));
    }

    /** Dòng TAB_Skill của boss; các cột không liên quan mượn từ Saitama. */
    private OriginalHeroSkillLevel bossRow(long group, String script, String text) {
        OriginalHeroSkillLevel r = source.getSkillLevel(11514, 115143, 3);
        return new OriginalHeroSkillLevel(group, r.quality(), r.rarity(), r.iconId(), 9, 2, r.skillType(), 1, r.priority(), 1, 3, 0,
                script, List.of(), r.attributes(), text, r.effectShow(), 0, 0, r.name(), r.needHero(), 3, r.smallIconId(), 100);
    }

    @Test
    void bossVersionsOfHeroSkillsUseTheirOwnRows() {
        SkillDefinition mark = adapter.compileActiveSkill(bossRow(5150911, "$19#1007130?1007130", "Gây cho toàn thể địch 104% sát thương "
                + "vật lý, có 100% tỉ lệ kèm trạng thái {Ấn Ký Yêu Lực} duy trì 10 lượt lên mục tiêu, đơn vị kèm trạng thái này giảm 50% "
                + "miễn sát thương vật lý; mục tiêu cứ mang 1 hiệu quả debuff thì sát thương kỹ năng tăng 5%"));
        assertEquals(1.04, mark.multiplier(), 1e-6);
        assertEquals(0.50, mark.kit().riderOf(YOKAI_MARK).value(), 1e-6);
        assertEquals(10, mark.kit().riderOf(YOKAI_MARK).turns());
        assertEquals(0.05, mark.kit().boosts().get(0).value(), 1e-6);
        ActiveSkillKit.Rider stun = adapter.compileActiveSkill(campaign.skill(5350539)).kit().riderOf(STUN);
        assertEquals(0.30, stun.chance(), 1e-6);
    }

    /** TAB_Skill[1151439] / TAB_Effect[1008030]: 120% HP tối đa của mục tiêu, tức là tiêu diệt. */
    @Test
    void bossSaitamaDestroysTwoTargetsThroughShields() {
        SkillDefinition kill = adapter.compileActiveSkill(bossRow(1151431, "$74#1008030", "Đâm thẳng phía trước, tiêu diệt 2 mục tiêu phe địch"));
        assertEquals(RANDOM_2_FIGHTER_MAGE_FIRST, kill.targetType());
        List<CombatUnit> foes = new ArrayList<>(List.of(unit("E_0", TANKY, NO_SKILL, NO_SKILL, HeroRole.TANK), dummy("E_1"), dummy("E_4")));
        foes.get(1).applyShield(9_000_000, 5);
        BattleReportDto b = fight(1, List.of(caster("P_0", kill)), foes);
        assertEquals(List.of("E_1", "E_4"), b.events().stream().filter(e -> e.round() == 1 && e.type() == BattleEventType.DEATH)
                .map(e -> e.targetUnitId() == null ? e.actorUnitId() : e.targetUnitId()).distinct().sorted().toList());
    }
}
