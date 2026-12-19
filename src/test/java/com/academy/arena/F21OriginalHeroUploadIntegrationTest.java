package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.OriginalHeroUploadDtos.ActionResultDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.OverviewDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroUploadStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.service.OriginalHeroUploadService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

/**
 * F21 — Kiểm thử tích hợp Điện Anh Linh chuẩn APK (UIHeroUpload, TAB_HeroSoul, TAB_HeroSoulReward,
 * TAB_GlobleValue[10468..10472], TAB_Vip[60007], Luật 118, I1, I8 & I13).
 */
@SpringBootTest
@Transactional
class F21OriginalHeroUploadIntegrationTest {

    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalHeroUploadStateRepository uploadStateRepo;
    @Autowired private OriginalItemStackRepository itemStackRepo;
    @Autowired private ResonanceSlotRepository resonanceSlotRepo;
    @Autowired private OriginalModeLineupRepository modeLineupRepo;
    @Autowired private OriginalHeroUploadService uploadService;

    private OriginalHeroInstance addHero(Long playerId, long heroId, int stars, int level) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(heroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(0);
        h.setShards(0);
        return heroRepo.save(h);
    }

    @Test
    void slotFormulaMatchesApkGlobalValuesAndVipBonus() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p.setPlayerLevel(110);
        playerRepo.save(p);

        OverviewDto lv110 = uploadService.getOverview();
        assertEquals(2, lv110.baseSlots());
        assertEquals(0, lv110.levelBonusSlots());
        assertEquals(2 + lv110.vipBonusSlots(), lv110.maxSlots());

        p.setPlayerLevel(125); // (125 - 110) / 5 = +3
        playerRepo.save(p);
        OverviewDto lv125 = uploadService.getOverview();
        assertEquals(3, lv125.levelBonusSlots());
        assertEquals(5 + lv125.vipBonusSlots(), lv125.maxSlots());

        // Kiểm chứng bảng VIPType 60007 (TAB_Vip[435..451])
        assertEquals(0, OriginalHeroUploadService.vipUploadSlotBonus(4));
        assertEquals(1, OriginalHeroUploadService.vipUploadSlotBonus(5));
        assertEquals(3, OriginalHeroUploadService.vipUploadSlotBonus(8));
        assertEquals(5, OriginalHeroUploadService.vipUploadSlotBonus(11));
        assertEquals(8, OriginalHeroUploadService.vipUploadSlotBonus(14));
        assertEquals(10, OriginalHeroUploadService.vipUploadSlotBonus(18));
    }

    @Test
    void enforcesRule118GuardsI1RefundI13CleanupPeakScoreAndDollOrHeroReborn() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p.setPlayerLevel(130); // maxSlots = 2 + 4 = 6
        p.setGold(1_000_000L);
        p.setHeroExp(1_000_000L);
        p.setGems(5_000L);
        playerRepo.save(p);

        // Giữ 1 tướng dự bị để không vi phạm điều kiện giữ tối thiểu 1 tướng
        addHero(p.getId(), 12516L, 5, 1);

        // 1) Luật 118 #2: chặn Hỗn Loạn (race 7), tư chất < 16 (12516 q=13), sao != 5, pendingProphet, và đội hình chế độ RANKDEF
        OriginalHeroInstance chaos = addHero(p.getId(), 61503L, 5, 1);
        assertThrows(IllegalStateException.class, () -> uploadService.uploadHeroes(List.of(chaos.getId())));

        OriginalHeroInstance lowQuality = addHero(p.getId(), 12516L, 5, 1);
        assertThrows(IllegalStateException.class, () -> uploadService.uploadHeroes(List.of(lowQuality.getId())));

        OriginalHeroInstance sixStar = addHero(p.getId(), 11512L, 6, 1);
        assertThrows(IllegalStateException.class, () -> uploadService.uploadHeroes(List.of(sixStar.getId())));

        OriginalHeroInstance pending = addHero(p.getId(), 11512L, 5, 1);
        p.setPendingProphetInstanceId(pending.getId());
        playerRepo.save(p);
        assertThrows(IllegalStateException.class, () -> uploadService.uploadHeroes(List.of(pending.getId())));
        p.setPendingProphetInstanceId(null);
        playerRepo.save(p);

        OriginalHeroInstance inRankDef = addHero(p.getId(), 11512L, 5, 1);
        OriginalModeLineup defLineup = new OriginalModeLineup();
        defLineup.setPlayerId(p.getId());
        defLineup.setLineupType(OriginalLineupType.RANKDEF.getCode());
        defLineup.setFormationPattern(FormationPattern.APK_LINH_DU);
        defLineup.setSlotInstanceId(0, inRankDef.getId());
        modeLineupRepo.save(defLineup);
        assertThrows(IllegalStateException.class, () -> uploadService.uploadHeroes(List.of(inRankDef.getId())));
        modeLineupRepo.delete(defLineup);

        // 2) Tải lên Mikasa (11512, base Lv.1 nhưng đang ở Cộng Hưởng Lv.200) & Gojo (52517, base Lv.10, score 150)
        OriginalHeroInstance mikasa = addHero(p.getId(), 11512L, 5, 200);
        ResonanceSlot rs = new ResonanceSlot();
        rs.setPlayerId(p.getId());
        rs.setSlotIndex(0);
        rs.setOriginalHeroInstanceId(mikasa.getId());
        rs.setSavedBaseLevel(1);
        rs.setSavedBaseBreakthrough(0);
        resonanceSlotRepo.save(rs);

        OriginalHeroInstance gojo = addHero(p.getId(), 52517L, 5, 10); // score 150, race 5 → Búp Bê 10025

        long goldBefore = playerRepo.findById(p.getId()).orElseThrow().getGold();
        long doll1Before = itemStackRepo.findByPlayerIdAndItemId(p.getId(), 10021).map(OriginalItemStack::getCount).orElse(0L);
        long doll5Before = itemStackRepo.findByPlayerIdAndItemId(p.getId(), 10025).map(OriginalItemStack::getCount).orElse(0L);

        ActionResultDto uploaded = uploadService.uploadHeroes(List.of(mikasa.getId(), gojo.getId()));
        assertEquals(200, uploaded.totalScore());
        // I13: xóa sạch ResonanceSlot (không hoàn ảo Lv.200 của Mikasa; chỉ hoàn Lv.1..10 của Gojo)
        assertTrue(resonanceSlotRepo.findByPlayerIdAndOriginalHeroInstanceId(p.getId(), mikasa.getId()).isEmpty());
        long goldGain = playerRepo.findById(p.getId()).orElseThrow().getGold() - goldBefore;
        assertTrue(goldGain > 0 && goldGain < 100_000L, "Chỉ hoàn tài nguyên Lv.1..10 của Gojo, không hoàn ảo Lv.200 Cộng Hưởng");
        // I1: nhận đủ Búp Bê 5★ phe Khoa Học (10021) & Ác Ma (10025)
        assertEquals(doll1Before + 1, itemStackRepo.findByPlayerIdAndItemId(p.getId(), 10021).map(OriginalItemStack::getCount).orElse(0L));
        assertEquals(doll5Before + 1, itemStackRepo.findByPlayerIdAndItemId(p.getId(), 10025).map(OriginalItemStack::getCount).orElse(0L));

        OverviewDto ovAfterUpload = uploadService.getOverview();
        assertEquals(200, ovAfterUpload.totalScore());
        assertEquals(200, ovAfterUpload.peakScore());
        assertEquals(2, ovAfterUpload.currentTierId());
        assertTrue(ovAfterUpload.hasRedDot());

        // 3) Luật 118 #4: Giáng Thế Mikasa bằng 1 Búp Bê Khoa Học (10021) + 30 KC → điểm hiện tại còn 150 nhưng peakScore vẫn 200!
        long gemsBefore = playerRepo.findById(p.getId()).orElseThrow().getGems();
        ActionResultDto rebornByDoll = uploadService.rebornHero(0, true, null);
        assertEquals(150, rebornByDoll.totalScore());
        assertEquals(gemsBefore - 30, playerRepo.findById(p.getId()).orElseThrow().getGems());
        assertEquals(doll1Before, itemStackRepo.findByPlayerIdAndItemId(p.getId(), 10021).map(OriginalItemStack::getCount).orElse(0L));

        OverviewDto ovAfterReborn = uploadService.getOverview();
        assertEquals(150, ovAfterReborn.totalScore());
        assertEquals(200, ovAfterReborn.peakScore());

        // Nhận Quà Ngày + Thành Tựu mốc 2 (minScore = 101)
        assertFalse(uploadService.claimDailyGift().award().isEmpty());
        assertFalse(uploadService.claimAchievement(2).award().isEmpty());

        // 4) Luật 118 #4: Giáng Thế Gojo bằng 1 tướng 5★ cùng phe Ác Ma (52501)
        OriginalHeroInstance demonFodder = addHero(p.getId(), 52501L, 5, 1);
        ActionResultDto rebornByHero = uploadService.rebornHero(0, false, demonFodder.getId());
        assertEquals(0, rebornByHero.totalScore());
        assertTrue(heroRepo.findById(demonFodder.getId()).isEmpty());
        assertEquals(200, uploadStateRepo.findByPlayerId(p.getId()).orElseThrow().getPeakScore());
    }
}
