package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroDamageType;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Đồng bộ 48 thiên phú theo 49 chip gốc Học Viện Bá Vương (Vật Liên + Pháp Liên = Liên Phát).
 * Test thuần (không khởi động Spring) để chạy nhanh.
 */
class OriginalTalentSyncTest {

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService engine = new CombatEngineService();
    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);

    private static HeroStatsDto stats(long hp, long atk, long def, int spd) {
        return new HeroStatsDto(hp, atk, def, spd, 0.0, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 10_000);
    }

    private static HeroStatsDto critStats(long hp, long atk, long def, int spd) {
        return new HeroStatsDto(hp, atk, def, spd, 0.95, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 10_000);
    }

    private static boolean has(BattleReportDto r, BattleEventType type, String skill) {
        return r.events().stream().anyMatch(e -> e.type() == type && skill.equals(e.skillName()));
    }

    @Test
    void catalogMatchesOriginal48Chips() {
        assertEquals(48, TalentCode.values().length);
        Set<Integer> chips = Arrays.stream(TalentCode.values()).map(TalentCode::getOriginalChipId).collect(Collectors.toSet());
        assertEquals(48, chips.size());
        assertFalse(chips.contains(1000903), "Pháp Liên gộp vào Liên Phát (chip 1000902)");
        Set<TalentCode> exclusive = Arrays.stream(TalentCode.values()).filter(TalentCode::isExclusive).collect(Collectors.toSet());
        assertEquals(Set.of(TalentCode.AEGIS_WARD, TalentCode.GREED, TalentCode.ARCANE_POWER, TalentCode.DAMAGE_AMP), exclusive);
        // Độc quyền không xuất hiện trên Ấn Ký
        assertEquals(44, TalentCode.sigilPool().length);
        assertTrue(Arrays.stream(TalentCode.sigilPool()).noneMatch(TalentCode::isExclusive));
        assertFalse(TalentCode.nextInSigilPool(TalentCode.SWIFT_WIND).isExclusive());
        // Tên + số liệu theo gốc
        assertEquals("Bạo Nộ", TalentCode.BRUTAL_CRIT.getDisplayName());
        assertEquals(0.40, TalentCode.BRUTAL_CRIT.getPrimaryValue(4), 1e-9);
        assertEquals("Truy Kích", TalentCode.COMBO_STRIKE.getDisplayName());
        assertEquals("Thần Lực", TalentCode.DAMAGE_AMP.getDisplayName());
        assertEquals(1_800L, TalentCode.ODD_GUARD.getDecomposeShards());
        // Gốc không bán ở Tiệm Kỹ Năng
        for (TalentCode c : List.of(TalentCode.SHOCKWAVE, TalentCode.HOLY_SPIRIT, TalentCode.SOUL_BANISH,
                TalentCode.BATTLE_WILL, TalentCode.TENACITY)) {
            assertFalse(c.isSoldInShop(), c.name());
        }
        assertEquals(43, Arrays.stream(TalentCode.values()).filter(TalentCode::isSoldInShop).count());
        for (TalentCode c : TalentCode.values()) {
            assertEquals(4, c.getGradeDescriptions().size(), c.name());
        }
    }

    @Test
    void damageTypeSplitsPhysicalAndMagic() {
        assertTrue(HeroDamageType.isMagic(catalog.getHero("MAG_LYRA")));
        assertTrue(HeroDamageType.isMagic(catalog.getHero("SCI_KAEL")), "Kael: tia plasma / pháo lượng tử = Pháp Công");
        assertFalse(HeroDamageType.isMagic(catalog.getHero("DIV_THOR")), "Thor: búa Mjölnir = Vật Công");
        assertFalse(HeroDamageType.isMagic(catalog.getHero("CMB_BRAM")));
    }

    @Test
    void ironWallOnlyReducesPhysicalAndMagicWardOnlyMagic() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        CombatUnit phys = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(10_000, 2_000, 100, 100));
        CombatUnit mag = new CombatUnit("P_1", true, 1, lyra, 30, 1, false, stats(10_000, 2_000, 100, 100));
        CombatUnit wall = new CombatUnit("E_0", false, 0, bram, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.IRON_WALL, 4));
        CombatUnit ward = new CombatUnit("E_1", false, 1, bram, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.MAGIC_WARD, 4));
        assertEquals(0.80, invokeMult(phys, wall), 1e-9);
        assertEquals(1.00, invokeMult(mag, wall), 1e-9);
        assertEquals(0.80, invokeMult(mag, ward), 1e-9);
        assertEquals(1.00, invokeMult(phys, ward), 1e-9);
        // Thần Thể: giảm ST từ đơn vị mang Cuồng Bạo / Liên Phát
        CombatUnit fury = new CombatUnit("P_2", true, 2, kael, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.FURY_CRIT, 1));
        CombatUnit body = new CombatUnit("E_2", false, 2, lyra, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.DIVINE_BODY, 4));
        assertEquals(0.79, invokeMult(fury, body), 1e-9);
        assertEquals(1.00, invokeMult(phys, body), 1e-9);
    }

    private static double invokeMult(CombatUnit a, CombatUnit t) {
        try {
            var m = CombatEngineService.class.getDeclaredMethod("talentDamageMultiplier", CombatUnit.class, CombatUnit.class);
            m.setAccessible(true);
            return (double) m.invoke(null, a, t);
        } catch (ReflectiveOperationException e) {
            throw new IllegalStateException(e);
        }
    }

    @Test
    void lifeStealDependsOnDamageType() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");
        CombatUnit physWithHapThu = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.LIFE_STEAL, 4));
        CombatUnit magWithHapThu = new CombatUnit("P_1", true, 1, lyra, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.LIFE_STEAL, 4));
        CombatUnit magWithThamLam = new CombatUnit("P_2", true, 2, lyra, 30, 1, false, stats(10_000, 2_000, 100, 100),
                Map.of(TalentCode.GREED, 4));
        assertEquals(0.35, physWithHapThu.getEffectiveLifeSteal(), 1e-9);
        assertEquals(0.0, magWithHapThu.getEffectiveLifeSteal(), 1e-9);
        assertEquals(0.25, magWithThamLam.getEffectiveLifeSteal(), 1e-9);
    }

    @Test
    void comboStrikePursuesLowestHpEnemyAfterPhysicalKill() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        List<CombatUnit> foes = new ArrayList<>();
        for (int i = 0; i < 4; i++) {
            foes.add(new CombatUnit("E_" + i, false, i, bram, 10, 1, false, stats(3_000, 10, 0, 50)));
        }
        BattleReportDto r = engine.simulate(1, "T", "T", "bg",
                List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(50_000, 9_000, 100, 200),
                        Map.of(TalentCode.COMBO_STRIKE, 4))),
                foes, NONE, NONE, 7L);
        assertTrue(has(r, BattleEventType.PASSIVE_TRIGGER, "Truy Kích"), "Truy Kích phải kích hoạt khi vật công hạ gục");
        // Tối đa 2 lần mỗi lượt
        int maxPerTurn = 0;
        int cur = 0;
        for (BattleEventDto e : r.events()) {
            if ("P_0".equals(e.actorUnitId()) && (e.type() == BattleEventType.BASIC_ATTACK
                    || e.type() == BattleEventType.ACTIVE_SKILL || e.type() == BattleEventType.ULTIMATE)) {
                cur = 0;
            }
            if (e.type() == BattleEventType.PASSIVE_TRIGGER && "Truy Kích".equals(e.skillName())) {
                cur++;
                maxPerTurn = Math.max(maxPerTurn, cur);
            }
        }
        assertTrue(maxPerTurn <= 2, "Truy Kích tối đa 2 lần / lượt");
    }

    @Test
    void magicHeroNeverPursues() {
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        List<CombatUnit> foes = new ArrayList<>();
        for (int i = 0; i < 4; i++) {
            foes.add(new CombatUnit("E_" + i, false, i, bram, 10, 1, false, stats(3_000, 10, 0, 50)));
        }
        BattleReportDto r = engine.simulate(1, "T", "T", "bg",
                List.of(new CombatUnit("P_0", true, 0, lyra, 30, 1, false, critStats(50_000, 9_000, 100, 200),
                        Map.of(TalentCode.COMBO_STRIKE, 4, TalentCode.CRIT_PURSUIT, 4))),
                foes, NONE, NONE, 7L);
        assertFalse(has(r, BattleEventType.PASSIVE_TRIGGER, "Truy Kích"));
        assertFalse(has(r, BattleEventType.PASSIVE_TRIGGER, "Bạo Truy"));
    }

    @Test
    void holySpiritRevivesSoulWithinFiveRounds() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        // Đồng đội trâu giữ trận đủ lâu; người mang Thánh Linh máu giấy chết sớm
        CombatUnit soul = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(500, 100, 0, 300),
                Map.of(TalentCode.HOLY_SPIRIT, 1));
        CombatUnit tank = new CombatUnit("P_3", true, 3, bram, 30, 1, false, stats(5_000_000, 10, 50_000, 10));
        CombatUnit enemy = new CombatUnit("E_0", false, 0, bram, 30, 1, false, stats(5_000_000, 2_000, 50_000, 200));
        BattleReportDto r = engine.simulate(1, "T", "T", "bg", List.of(soul, tank), List.of(enemy), NONE, NONE, 3L);
        int deathRound = r.events().stream().filter(e -> e.type() == BattleEventType.DEATH && "P_0".equals(e.targetUnitId()))
                .mapToInt(BattleEventDto::round).min().orElseThrow();
        int reviveRound = r.events().stream().filter(e -> e.type() == BattleEventType.HEAL && "Thánh Linh".equals(e.skillName()))
                .mapToInt(BattleEventDto::round).min().orElseThrow();
        assertTrue(reviveRound > deathRound && reviveRound <= deathRound + 5,
                "Thánh Linh hồi sinh trong 5 hiệp (" + deathRound + " -> " + reviveRound + ")");
        assertEquals(1, r.events().stream().filter(e -> e.type() == BattleEventType.HEAL && "Thánh Linh".equals(e.skillName())).count(),
                "Thánh Linh chỉ hiệu quả 1 lần");
    }

    @Test
    void soulBanishBlocksHolySpirit() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        CombatUnit soul = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(500, 100, 0, 300),
                Map.of(TalentCode.HOLY_SPIRIT, 4));
        CombatUnit tank = new CombatUnit("P_3", true, 3, bram, 30, 1, false, stats(5_000_000, 10, 50_000, 10));
        CombatUnit banisher = new CombatUnit("E_0", false, 0, bram, 30, 1, false, stats(5_000_000, 2_000, 50_000, 200),
                Map.of(TalentCode.SOUL_BANISH, 1));
        BattleReportDto r = engine.simulate(1, "T", "T", "bg", List.of(soul, tank), List.of(banisher), NONE, NONE, 3L);
        assertTrue(has(r, BattleEventType.PASSIVE_TRIGGER, "Xua Hồn"));
        assertFalse(has(r, BattleEventType.HEAL, "Thánh Linh"));
    }

    @Test
    void battleStartAurasAndTeamShield() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        CombatUnit a = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(20_000, 500, 100, 100),
                Map.of(TalentCode.AEGIS_WARD, 4, TalentCode.START_GUARD, 4, TalentCode.VALOR, 4));
        CombatUnit b = new CombatUnit("P_1", true, 1, kael, 30, 1, false, stats(10_000, 500, 100, 100));
        CombatUnit e = new CombatUnit("E_0", false, 0, bram, 30, 1, false, stats(20_000, 500, 100, 100));
        BattleReportDto r = engine.simulate(1, "T", "T", "bg", List.of(a, b), List.of(e), NONE, NONE, 5L);
        long shieldEvents = r.events().stream().filter(ev -> ev.round() == 1 && "Khiên".equals(ev.skillName())
                && ev.appliedStatus() == StatusEffectType.SHIELD).count();
        assertEquals(2, shieldEvents, "Khiên phủ toàn đội");
        assertTrue(r.events().stream().anyMatch(ev -> "Khiên".equals(ev.skillName()) && ev.amount() == 3_200L),
                "Khiên = 16% HP người mang");
        assertTrue(has(r, BattleEventType.PASSIVE_TRIGGER, "Miễn S.Thương"));
        assertTrue(has(r, BattleEventType.PASSIVE_TRIGGER, "Anh Dũng"));
    }

    @Test
    void ultRecastRecastsAtHalfEffect() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        // Liên Phát lặp lại đúng đòn vừa dùng: đánh thường, kỹ năng hoặc tuyệt kỹ
        Set<BattleEventType> casts = Set.of(BattleEventType.BASIC_ATTACK, BattleEventType.ACTIVE_SKILL, BattleEventType.ULTIMATE);
        boolean seen = false;
        for (long seed = 1; seed < 30 && !seen; seed++) {
            BattleReportDto r = engine.simulate(1, "T", "T", "bg",
                    List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(500_000, 1_000, 100, 200),
                            Map.of(TalentCode.ULT_RECAST, 4))),
                    List.of(new CombatUnit("E_0", false, 0, bram, 30, 1, false, stats(5_000_000, 10, 100, 100))),
                    NONE, NONE, seed);
            List<BattleEventDto> ev = r.events();
            for (int i = 0; i < ev.size(); i++) {
                if (ev.get(i).type() == BattleEventType.PASSIVE_TRIGGER && "Liên Phát".equals(ev.get(i).skillName())) {
                    BattleEventDto first = null;
                    for (int k = i - 1; k >= 0; k--) {
                        if ("P_0".equals(ev.get(k).actorUnitId()) && casts.contains(ev.get(k).type())) {
                            first = ev.get(k);
                            break;
                        }
                    }
                    BattleEventDto again = null;
                    for (int k = i + 1; k < ev.size(); k++) {
                        if ("P_0".equals(ev.get(k).actorUnitId()) && casts.contains(ev.get(k).type())) {
                            again = ev.get(k);
                            break;
                        }
                    }
                    if (first != null && again != null && first.type() == again.type()
                            && first.round() == again.round() && !first.crit() && !again.crit()) {
                        double ratio = (double) again.amount() / first.amount();
                        assertTrue(ratio > 0.40 && ratio < 0.60, "Lần liên phát ~50% sát thương (" + ratio + ")");
                        seen = true;
                    }
                }
            }
        }
        assertTrue(seen, "Liên Phát phải kích hoạt ở ít nhất 1 seed");
    }

    @Test
    void dotReducedByTenacityAndOddGuard() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        CombatUnit u = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(10_000, 100, 100, 100),
                Map.of(TalentCode.TENACITY, 4, TalentCode.ODD_GUARD, 1));
        assertEquals(0.20, u.talentSecondary(TalentCode.TENACITY), 1e-9);
        assertEquals(200.0, u.talentPrimary(TalentCode.ODD_GUARD), 1e-9);
    }

    @Test
    void sacredMendBoostsHealReceivedAndHealCurseReduces() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công
        CombatUnit u = new CombatUnit("P_0", true, 0, kael, 30, 1, false, stats(10_000, 100, 100, 100),
                Map.of(TalentCode.SACRED_MEND, 4));
        u.applyDamage(5_000);
        assertEquals(1_200L, u.heal(1_000));
        u.applyStatus(StatusEffectType.HEAL_REDUCE, 3, 0.28);
        assertEquals(864L, u.heal(1_000));
    }
}
