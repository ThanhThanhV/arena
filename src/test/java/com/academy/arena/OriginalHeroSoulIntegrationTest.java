package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalForgeCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.OriginalResonanceState;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.OriginalHeroSoulDtos.SoulOverviewDto;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.OriginalResonanceStateRepository;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroSoulService;
import com.academy.arena.service.OriginalHeroStatCalculatorService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class OriginalHeroSoulIntegrationTest {

    private static final long HERO_RACE1_ID = 23509L; // Kujo Jotaro (race 1 - Phong, 4 skills)

    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private OriginalResonanceStateRepository resonanceRepo;
    @Autowired private OriginalEquipmentCatalog equipmentCatalog;
    @Autowired private OriginalForgeCatalog forgeCatalog;
    @Autowired private OriginalHeroSourceCatalog sourceCatalog;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private OriginalHeroSoulService soulService;
    @Autowired private OriginalHeroCombatProfileService combatProfileService;
    @Autowired private OriginalHeroStatCalculatorService statCalcService;

    private OriginalEquipmentInstance equipWeapon(long playerId, long heroInstId, int quality, int star) {
        var def = equipmentCatalog.getByType(4001).stream()
                .filter(e -> e.quality() == quality && e.star() == star)
                .findFirst()
                .orElseThrow();
        OriginalEquipmentInstance eq = new OriginalEquipmentInstance();
        eq.setPlayerId(playerId);
        eq.setConfigId(def.configId());
        eq.setEquippedOriginalHeroInstanceId(heroInstId);
        eq.setEquippedSlotIndex(0);
        return equipRepo.save(eq);
    }

    @Test
    void fullSoulLifecycleOpenUpgradeCombatHookAndRecast() {
        assertEquals(24, forgeCatalog.openRuleCount());
        assertEquals(24, forgeCatalog.levelRuleCount());

        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p.setGems(10_000L);
        playerRepo.save(p);

        // 1. Tạo tướng 10★ (race 1) và cấp tài nguyên Phụ Linh
        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(p.getId());
        hero.setOriginalHeroId(HERO_RACE1_ID);
        hero.setLevel(100);
        hero.setBreakthrough(4);
        hero.setStars(10);
        hero = heroRepo.save(hero);

        int race = sourceCatalog.getBaseProfile(HERO_RACE1_ID).race();
        var openRule = forgeCatalog.getOpenRule(race, 1);
        int dollItemId = openRule.restitutionItemId();
        rewardService.addStack(p.getId(), dollItemId, 2);
        rewardService.addStack(p.getId(), 1018, 500);
        rewardService.addStack(p.getId(), 1019, 2000);

        // 2. Chưa mặc đồ Đỏ → chặn mở ô
        long heroId = hero.getId();
        assertThrows(IllegalStateException.class, () -> soulService.openHole(heroId, 1, null, dollItemId));

        // 3. Mặc vũ khí Đỏ 1★ (Quality=5, Star=1) → mở ô thành công bằng Búp Bê 5★
        OriginalEquipmentInstance eq1 = equipWeapon(p.getId(), heroId, 5, 1);
        var beforeProfile = combatProfileService.getOwnedProfile(heroId, p.getId());
        HeroStatsDto beforeStats = statCalcService.computeCoreWithPassivesAndEquipment(beforeProfile, List.of(eq1));
        int baseSkillLv = beforeProfile.skills().get(0).unlockedLevel();

        SoulOverviewDto opened = soulService.openHole(heroId, 1, null, dollItemId);
        assertTrue(opened.eligible());
        assertEquals(0, opened.holes().get(0).soulLevel());
        assertEquals(1L, rewardService.stackCount(p.getId(), dollItemId));

        // Kiểm tra u_ClearAttr (+500 HP, +200 Công, +1% Công) đã cộng thật vào chỉ số tướng
        var afterOpenProfile = combatProfileService.getOwnedProfile(heroId, p.getId());
        HeroStatsDto afterOpenStats = statCalcService.computeCoreWithPassivesAndEquipment(afterOpenProfile, List.of(eq1));
        assertTrue(afterOpenStats.hp() > beforeStats.hp(), "Mở Phụ Linh phải cộng +u_ClearAttr vào HP");
        assertTrue(afterOpenStats.atk() > beforeStats.atk(), "Mở Phụ Linh phải cộng +u_ClearAttr vào Công");

        // 4. Tăng cấp 0 → 1 (yêu cầu Đỏ 1★, tốn 1018×50 + 1019×200) → kỹ năng vị trí 1 tăng +1 cấp trong CombatProfile
        SoulOverviewDto lv1 = soulService.upgradeHole(heroId, 1);
        assertEquals(1, lv1.holes().get(0).soulLevel());
        assertEquals(baseSkillLv + 1, lv1.holes().get(0).effectiveSkillLevel());
        assertEquals(450L, rewardService.stackCount(p.getId(), 1018));
        assertEquals(1800L, rewardService.stackCount(p.getId(), 1019));

        var lv1Profile = combatProfileService.getOwnedProfile(heroId, p.getId());
        assertEquals(baseSkillLv + 1, lv1Profile.skills().get(0).unlockedLevel(),
                "CombatProfile phải phản ánh cấp kỹ năng tăng thêm từ Phụ Linh");

        // 5. Tăng cấp 1 → 2 yêu cầu Đỏ 2★ → trang bị đang là Đỏ 1★ phải bị chặn
        assertThrows(IllegalStateException.class, () -> soulService.upgradeHole(heroId, 1));

        // 6. Đổi sang vũ khí Đỏ 2★ → nâng tiếp lên cấp 2 thành công
        eq1.setEquippedOriginalHeroInstanceId(null);
        eq1.setEquippedSlotIndex(null);
        equipRepo.save(eq1);
        equipWeapon(p.getId(), heroId, 5, 2);

        SoulOverviewDto lv2 = soulService.upgradeHole(heroId, 1);
        assertEquals(2, lv2.holes().get(0).soulLevel());
        assertEquals(350L, rewardService.stackCount(p.getId(), 1018));
        assertEquals(1400L, rewardService.stackCount(p.getId(), 1019));
        assertEquals(baseSkillLv + 2, combatProfileService.getOwnedProfile(heroId, p.getId()).skills().get(0).unlockedLevel());

        // 7. Trùng phụ (Recast) → tốn 50 KC, hoàn 100% Búp Bê 5★ + 150 Ma Tinh + 600 Đá Phụ Linh, reset về -1
        long gemsBefore = playerRepo.findById(p.getId()).orElseThrow().getGems();
        SoulOverviewDto recast = soulService.recastHole(heroId, 1);
        assertEquals(-1, recast.holes().get(0).soulLevel());
        assertEquals(gemsBefore - 50L, playerRepo.findById(p.getId()).orElseThrow().getGems());
        assertEquals(2L, rewardService.stackCount(p.getId(), dollItemId));
        assertEquals(500L, rewardService.stackCount(p.getId(), 1018));
        assertEquals(2000L, rewardService.stackCount(p.getId(), 1019));
        assertEquals(baseSkillLv, combatProfileService.getOwnedProfile(heroId, p.getId()).skills().get(0).unlockedLevel());
    }

    @Test
    void blocksResonatingHeroAndLockedHeroFodder() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();

        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(p.getId());
        hero.setOriginalHeroId(HERO_RACE1_ID);
        hero.setLevel(100);
        hero.setBreakthrough(4);
        hero.setStars(10);
        hero = heroRepo.save(hero);
        equipWeapon(p.getId(), hero.getId(), 5, 2);

        // Phôi tướng khóa không được tiêu hao
        OriginalHeroInstance lockedFodder = new OriginalHeroInstance();
        lockedFodder.setPlayerId(p.getId());
        lockedFodder.setOriginalHeroId(HERO_RACE1_ID);
        lockedFodder.setLevel(1);
        lockedFodder.setStars(5);
        lockedFodder.setLocked(true);
        lockedFodder = heroRepo.save(lockedFodder);

        long heroId = hero.getId();
        long fodderId = lockedFodder.getId();
        assertThrows(IllegalStateException.class, () -> soulService.openHole(heroId, 1, fodderId, null));

        // Tướng đang nhận Kế Thừa Trang Bị (sunData = ResonanceCache.isSunHero) bị khóa thao tác Phụ Linh
        OriginalResonanceState rs = resonanceRepo.findByPlayerId(p.getId()).orElseGet(() -> new OriginalResonanceState(p.getId()));
        rs.setEquipInheritanceJson("{\"groups\":[{\"position\":1,\"parentHeroId\":" + fodderId
                + ",\"children\":[{\"childIndex\":1,\"unlocked\":true,\"childHeroId\":" + heroId + "}]}]}");
        resonanceRepo.save(rs);

        SoulOverviewDto ov = soulService.getOverview(heroId);
        assertTrue(ov.resonating());
        lockedFodder.setLocked(false);
        heroRepo.save(lockedFodder);
        assertThrows(IllegalStateException.class, () -> soulService.openHole(heroId, 1, fodderId, null));
    }
}
