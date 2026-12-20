package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalResonanceCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalResonanceState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.dto.ResonanceDtos.AmplifyLevelCostDto;
import com.academy.arena.dto.ResonanceDtos.CandidateHeroDto;
import com.academy.arena.dto.ResonanceDtos.EquipInheritChildDto;
import com.academy.arena.dto.ResonanceDtos.EquipInheritDetailDto;
import com.academy.arena.dto.ResonanceDtos.EquipInheritGroupDto;
import com.academy.arena.dto.ResonanceDtos.InheritDetailItemDto;
import com.academy.arena.dto.ResonanceDtos.InheritHeroBriefDto;
import com.academy.arena.dto.ResonanceDtos.PillarHeroDto;
import com.academy.arena.dto.ResonanceDtos.RemoveSlotPreviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceEquipOverviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceHistoryDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceHistoryHeroDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceOverviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceSlotDto;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalResonanceStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;

/**
 * F20 — Hệ thống Tháp Cộng Hưởng chuẩn APK ({@code UIResonance.lua}, Luật 21 & Luật 108):
 * <ul>
 *   <li>Tab 1 — Cấp Cộng Hưởng ({@code TAB_Resonance} 35 ô, CD 24h & xóa CD 100 KC, mở ô bằng Đá Cộng Hưởng 1014 hoặc fallback 500 KC).</li>
 *   <li>Tăng Biên Độ Cộng Hưởng ({@code TAB_ResonanceLevel} 340..440, {@code TAB_ResonanceStar} 12★..23★, mở khóa ở Lv.140 + 6 trụ 13★ Lv.340, chuyển 6 trụ thành 6 ô thưởng #36..#41).</li>
 *   <li>Tab 2 — Kế Thừa Trang Bị ({@code TAB_ResonanceEquipopen} 6 Cha × 3 Con, {@code TAB_ResonanceEquip} lọc phẩm chất Đỏ 3★ / Hoàn Mỹ 3★ / Ấn V / Thiên Phú Cao Cấp, công tắc bật/tắt Ấn/Thiên Phú/Bảo Khí, chặn xếp trùng chuỗi vào 1 đội hình I4, tích hợp chỉ số I2 & chiến đấu I3).</li>
 * </ul>
 */
@Service
public class ResonanceService {

    public static final int PILLAR_COUNT = OriginalResonanceCatalog.PILLAR_COUNT;
    public static final int BASE_UNLOCKED_SLOTS = OriginalResonanceCatalog.BASE_UNLOCKED_SLOTS;
    public static final int MAX_SLOTS = OriginalResonanceCatalog.MAX_BASE_SLOTS;
    public static final long UNLOCK_SLOT_GEM_COST = OriginalResonanceCatalog.UNLOCK_SLOT_GEM_FALLBACK;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final ResonanceSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;

    private OriginalResonanceStateRepository stateRepo;
    private OriginalResonanceCatalog resonanceCatalog = new OriginalResonanceCatalog();
    private OriginalItemStackRepository itemStackRepo;
    private OriginalEquipmentCatalog equipmentCatalog;
    private OriginalEquipmentInstanceRepository equipRepo;
    private SigilRepository sigilRepo;
    private TalentItemRepository talentRepo;
    private RelicRepository relicRepo;
    private ObjectMapper objectMapper = new ObjectMapper();

    public ResonanceService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            ResonanceSlotRepository slotRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroProgressionCatalog progressionCatalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
        this.progressionCatalog = progressionCatalog;
    }

    @Autowired(required = false)
    public void setF20Dependencies(
            OriginalResonanceStateRepository stateRepo,
            OriginalResonanceCatalog resonanceCatalog,
            OriginalItemStackRepository itemStackRepo,
            OriginalEquipmentCatalog equipmentCatalog,
            OriginalEquipmentInstanceRepository equipRepo,
            SigilRepository sigilRepo,
            TalentItemRepository talentRepo,
            RelicRepository relicRepo,
            ObjectMapper objectMapper) {
        this.stateRepo = stateRepo;
        if (resonanceCatalog != null) this.resonanceCatalog = resonanceCatalog;
        this.itemStackRepo = itemStackRepo;
        this.equipmentCatalog = equipmentCatalog;
        this.equipRepo = equipRepo;
        this.sigilRepo = sigilRepo;
        this.talentRepo = talentRepo;
        this.relicRepo = relicRepo;
        if (objectMapper != null) this.objectMapper = objectMapper;
    }

    // ======================== Tab 1: Cấp Cộng Hưởng & Tăng Biên Độ ========================

    @Transactional
    public ResonanceOverviewDto getOverview() {
        PlayerProfile player = lockDefaultPlayer();
        return buildAndSync(player, null);
    }

    @Transactional
    public ResonanceOverviewDto assignSlot(int slotIndex, long instanceId) {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceState state = getOrCreateState(player.getId());
        int unlockedSlots = resolveUnlockedSlots(player);
        boolean isBonusSlot = state.isAmplified()
                && slotIndex >= MAX_SLOTS
                && slotIndex < MAX_SLOTS + OriginalResonanceCatalog.AMPLIFIED_BONUS_SLOTS;
        if (!isBonusSlot && (slotIndex < 0 || slotIndex >= unlockedSlots)) {
            throw new IllegalArgumentException("Ô Cộng Hưởng #" + (slotIndex + 1) + " chưa mở khóa.");
        }
        if (slotRepo.findByPlayerIdAndSlotIndex(player.getId(), slotIndex).isPresent()) {
            throw new IllegalStateException("Ô Cộng Hưởng #" + (slotIndex + 1) + " đã có tướng.");
        }
        // Luật 21 #4: Kiểm tra thời gian hồi chiêu 24h của ô
        Map<Integer, Long> cooldowns = parseCooldowns(state);
        long nowSec = Instant.now().getEpochSecond();
        long cdEnd = cooldowns.getOrDefault(slotIndex, 0L);
        if (cdEnd > nowSec) {
            long remMin = Math.max(1L, (cdEnd - nowSec + 59) / 60);
            throw new IllegalStateException("Ô Cộng Hưởng #" + (slotIndex + 1)
                    + " đang hồi chiêu (còn ~" + remMin + " phút). Hãy chờ hoặc dùng "
                    + OriginalResonanceCatalog.CLEAN_CD_GEM_COST + " Kim Cương để làm mới ngay.");
        }

        OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(instanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể tướng #" + instanceId));
        if (slotRepo.findByPlayerIdAndOriginalHeroInstanceId(player.getId(), instanceId).isPresent()) {
            throw new IllegalStateException("Tướng này đã ở trong một ô Cộng Hưởng khác.");
        }

        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        Set<Long> slottedIds = new HashSet<>();
        for (ResonanceSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId())) {
            slottedIds.add(s.getOriginalHeroInstanceId());
        }
        if (!state.isAmplified()) {
            List<OriginalHeroInstance> pillars = computePillars(allOwned, slottedIds);
            boolean isPillar = pillars.stream().anyMatch(p -> p.getId().equals(hero.getId()));
            if (isPillar) {
                throw new IllegalStateException("Tướng đang làm Trụ Cộng Hưởng, không thể đặt vào ô đồng bộ.");
            }
        }

        int resonanceLevel = resolveEffectiveResonanceLevel(state, allOwned, slottedIds);
        ResonanceSlot slot = new ResonanceSlot();
        slot.setPlayerId(player.getId());
        slot.setSlotIndex(slotIndex);
        slot.setOriginalHeroInstanceId(hero.getId());
        slot.setSavedBaseLevel(Math.max(1, hero.getLevel()));
        slot.setSavedBaseBreakthrough(Math.max(0, hero.getBreakthrough()));
        slotRepo.save(slot);

        applySyncedLevel(hero, slot, resonanceLevel, state.isAmplified());
        heroRepo.save(hero);

        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return buildAndSync(player, "Đã đưa " + base.name() + " vào Cộng Hưởng (Cấp " + hero.getLevel() + ")!");
    }

    /** RESONATE_PRE_DEATTACH: xem trước tháo tướng khỏi ô Cộng Hưởng. */
    @Transactional(readOnly = true)
    public RemoveSlotPreviewDto previewRemoveSlot(int slotIndex) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        ResonanceSlot slot = slotRepo.findByPlayerIdAndSlotIndex(player.getId(), slotIndex)
                .orElseThrow(() -> new IllegalArgumentException("Ô Cộng Hưởng #" + (slotIndex + 1) + " đang trống."));
        OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(slot.getOriginalHeroInstanceId(), player.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng trong ô Cộng Hưởng #" + (slotIndex + 1)));
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return new RemoveSlotPreviewDto(
                slotIndex,
                hero.getId(),
                base.name(),
                Math.max(1, hero.getLevel()),
                Math.max(1, slot.getSavedBaseLevel()),
                OriginalResonanceCatalog.SLOT_COOLDOWN_SECONDS,
                OriginalResonanceCatalog.CLEAN_CD_GEM_COST
        );
    }

    /** RESONATE_DEATTACH: tháo tướng chủ động → hoàn cấp gốc & bắt đầu 24h CD cho ô (Luật 21 #4). */
    @Transactional
    public ResonanceOverviewDto removeSlot(int slotIndex) {
        PlayerProfile player = lockDefaultPlayer();
        ResonanceSlot slot = slotRepo.findByPlayerIdAndSlotIndex(player.getId(), slotIndex)
                .orElseThrow(() -> new IllegalArgumentException("Ô Cộng Hưởng #" + (slotIndex + 1) + " đang trống."));

        String heroName = "tướng";
        var heroOpt = heroRepo.findByIdAndPlayerId(slot.getOriginalHeroInstanceId(), player.getId());
        if (heroOpt.isPresent()) {
            OriginalHeroInstance hero = heroOpt.get();
            hero.setLevel(Math.max(1, slot.getSavedBaseLevel()));
            hero.setBreakthrough(Math.max(0, slot.getSavedBaseBreakthrough()));
            heroRepo.save(hero);
            heroName = sourceCatalog.getBaseProfile(hero.getOriginalHeroId()).name();
        }
        slotRepo.delete(slot);

        // Luật 21 #4: đặt hồi chiêu 24h (1440 phút) cho ô vừa tháo chủ động
        OriginalResonanceState state = getOrCreateState(player.getId());
        Map<Integer, Long> cooldowns = parseCooldowns(state);
        long nowSec = Instant.now().getEpochSecond();
        cooldowns.put(slotIndex, nowSec + OriginalResonanceCatalog.SLOT_COOLDOWN_SECONDS);
        saveCooldowns(state, cooldowns);

        return buildAndSync(player, "Đã tháo " + heroName + " khỏi ô Cộng Hưởng (trở về cấp gốc, ô vào hồi chiêu 24 giờ).");
    }

    /** RESONATE_CLEAN_CD: tốn 100 Kim Cương làm mới ngay thời gian hồi chiêu ô (TAB_Resonance.u_CdClear). */
    @Transactional
    public ResonanceOverviewDto cleanSlotCooldown(int slotIndex) {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceState state = getOrCreateState(player.getId());
        Map<Integer, Long> cooldowns = parseCooldowns(state);
        long nowSec = Instant.now().getEpochSecond();
        long cdEnd = cooldowns.getOrDefault(slotIndex, 0L);
        if (cdEnd <= nowSec) {
            throw new IllegalStateException("Ô Cộng Hưởng #" + (slotIndex + 1) + " không trong thời gian hồi chiêu.");
        }
        if (player.getGems() < OriginalResonanceCatalog.CLEAN_CD_GEM_COST) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + OriginalResonanceCatalog.CLEAN_CD_GEM_COST + ").");
        }
        player.setGems(player.getGems() - OriginalResonanceCatalog.CLEAN_CD_GEM_COST);
        playerRepo.save(player);
        cooldowns.remove(slotIndex);
        saveCooldowns(state, cooldowns);
        return buildAndSync(player, "Đã làm mới hồi chiêu ô Cộng Hưởng #" + (slotIndex + 1) + "!");
    }

    /**
     * Mở rộng ô Cộng Hưởng kế tiếp (tối đa 35 ô theo TAB_Resonance):
     * ưu tiên tiêu hao Đá Cộng Hưởng (1014) đúng Luật 21 #6 nếu đủ; nếu chưa đủ (hoặc chọn Kim Cương) cho phép dùng 500 Kim Cương.
     */
    @Transactional
    public ResonanceOverviewDto unlockNextSlot() {
        return unlockNextSlot(false);
    }

    @Transactional
    public ResonanceOverviewDto unlockNextSlot(boolean forceGems) {
        PlayerProfile player = lockDefaultPlayer();
        int unlocked = resolveUnlockedSlots(player);
        if (unlocked >= MAX_SLOTS) {
            throw new IllegalStateException("Đã mở khóa tối đa " + MAX_SLOTS + " ô Cộng Hưởng.");
        }
        int nextOneBased = unlocked + 1;
        int stoneCost = resonanceCatalog.getSlotStoneCost(nextOneBased);
        long ownedStones = getItemCount(player.getId(), OriginalResonanceCatalog.ITEM_RESONANCE_STONE);
        if (!forceGems && stoneCost > 0 && ownedStones >= stoneCost) {
            consumeItem(player.getId(), OriginalResonanceCatalog.ITEM_RESONANCE_STONE, stoneCost);
            player.setResonanceExtraSlots(player.getResonanceExtraSlots() + 1);
            playerRepo.save(player);
            return buildAndSync(player, "Đã dùng " + stoneCost + " Đá Cộng Hưởng mở khóa ô #" + nextOneBased + "!");
        }
        if (player.getGems() < UNLOCK_SLOT_GEM_COST) {
            String needMsg = stoneCost > 0
                    ? "Cần " + stoneCost + " Đá Cộng Hưởng hoặc " + UNLOCK_SLOT_GEM_COST + " Kim Cương."
                    : "Không đủ Kim Cương (cần " + UNLOCK_SLOT_GEM_COST + ").";
            throw new IllegalStateException("Không đủ tài nguyên mở ô Cộng Hưởng (" + needMsg + ")");
        }
        player.setGems(player.getGems() - UNLOCK_SLOT_GEM_COST);
        player.setResonanceExtraSlots(player.getResonanceExtraSlots() + 1);
        playerRepo.save(player);
        return buildAndSync(player, "Đã mở khóa ô Cộng Hưởng #" + nextOneBased + "!");
    }

    /**
     * RESONATE_ADVANCED: Kích hoạt Tăng Biên Độ Tháp Cộng Hưởng (Luật 21):
     * yêu cầu cấp người chơi >= 140 (TAB_GlobleValue[10355]) và 6 chủ tháp đều đạt >= 13★ & >= Lv.340.
     * Chuyển Tháp sang Lv.340 và đưa 6 chủ tháp về cấp gốc 1 trong 6 ô thưởng (#36..#41).
     */
    @Transactional
    public ResonanceOverviewDto activateAmplification() {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceState state = getOrCreateState(player.getId());
        if (state.isAmplified()) {
            throw new IllegalStateException("Tháp Cộng Hưởng đã kích hoạt Tăng Biên Độ.");
        }
        if (player.getPlayerLevel() < OriginalResonanceCatalog.AMPLIFY_REQUIRED_PLAYER_LEVEL) {
            throw new IllegalStateException("Cần nhân vật đạt Cấp "
                    + OriginalResonanceCatalog.AMPLIFY_REQUIRED_PLAYER_LEVEL + " mới có thể kích hoạt Tăng Biên Độ.");
        }
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        Set<Long> slottedIds = new HashSet<>();
        for (ResonanceSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId())) {
            slottedIds.add(s.getOriginalHeroInstanceId());
        }
        List<OriginalHeroInstance> pillars = computePillars(allOwned, slottedIds);
        if (!meetsAmplifyPillarRequirement(pillars)) {
            throw new IllegalStateException("Cần 6 chủ tháp toàn bộ đạt 13 sao cấp 340.");
        }

        state.setAmplified(true);
        state.setAmplifiedLevel(OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL);
        saveState(state);

        // Luật 21: 6 chủ tháp trở về cấp gốc 1 & đặt vào 6 ô biên độ mở rộng (slotIndex 35..40)
        for (int i = 0; i < pillars.size(); i++) {
            OriginalHeroInstance p = pillars.get(i);
            int bonusIndex = MAX_SLOTS + i;
            ResonanceSlot bonusSlot = slotRepo.findByPlayerIdAndSlotIndex(player.getId(), bonusIndex)
                    .orElseGet(ResonanceSlot::new);
            bonusSlot.setPlayerId(player.getId());
            bonusSlot.setSlotIndex(bonusIndex);
            bonusSlot.setOriginalHeroInstanceId(p.getId());
            bonusSlot.setSavedBaseLevel(1);
            bonusSlot.setSavedBaseBreakthrough(0);
            slotRepo.save(bonusSlot);
            applySyncedLevel(p, bonusSlot, OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL, true);
            heroRepo.save(p);
        }

        return buildAndSync(player,
                "Kích hoạt Tăng Biên Độ thành công! Tháp Cộng Hưởng đạt Lv.340 và mở thêm 6 ô đồng bộ!");
    }

    /**
     * RESONATE_UPLV: Nâng cấp Cấp Cộng Hưởng sau khi Tăng Biên Độ (340 → 440) theo bảng TAB_ResonanceLevel_1.lua.
     */
    @Transactional
    public ResonanceOverviewDto levelUpAmplified() {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceState state = getOrCreateState(player.getId());
        if (!state.isAmplified()) {
            throw new IllegalStateException("Cần kích hoạt Tăng Biên Độ Tháp Cộng Hưởng trước khi nâng cấp.");
        }
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        int currentLv = Math.max(OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL, state.getAmplifiedLevel());
        int maxLv = computeMaxAmplifiedLevel(allOwned);
        if (currentLv >= OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL) {
            throw new IllegalStateException("Tháp Cộng Hưởng đã đạt giới hạn tối đa Lv."
                    + OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL + ".");
        }
        if (currentLv >= maxLv) {
            throw new IllegalStateException("Đã chạm cực hạn hiện tại (Lv." + maxLv
                    + "). Hãy thức tỉnh thêm anh hùng 12★ trở lên để tăng giới hạn cấp Cộng Hưởng.");
        }
        OriginalResonanceCatalog.LevelUpCost cost = resonanceCatalog.getLevelUpCost(currentLv);
        if (cost == null) {
            throw new IllegalStateException("Không tìm thấy cấu hình nâng cấp cho Lv." + currentLv + ".");
        }
        if (player.getBreakthroughStones() < cost.breakthroughStones()) {
            throw new IllegalStateException("Không đủ Đá Tiến Bậc (cần " + cost.breakthroughStones() + ").");
        }
        if (player.getHeroExp() < cost.heroExp()) {
            throw new IllegalStateException("Không đủ EXP Anh Hùng (cần " + cost.heroExp() + ").");
        }
        if (player.getGold() < cost.gold()) {
            throw new IllegalStateException("Không đủ Vàng (cần " + cost.gold() + ").");
        }

        player.setBreakthroughStones(player.getBreakthroughStones() - cost.breakthroughStones());
        player.setHeroExp(player.getHeroExp() - cost.heroExp());
        player.setGold(player.getGold() - cost.gold());
        playerRepo.save(player);

        int newLv = currentLv + 1;
        state.setAmplifiedLevel(newLv);
        saveState(state);

        return buildAndSync(player, "Tăng cấp thành công! Cấp mọi anh hùng trong Tháp Cộng Hưởng đạt Lv." + newLv + "!");
    }

    /** RESONATE_HISTORY / UIResonanceIncrease: danh sách anh hùng 12★+ tăng cực hạn cấp Cộng Hưởng. */
    @Transactional(readOnly = true)
    public ResonanceHistoryDto getHistory() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalResonanceState state = findStateReadOnly(player.getId());
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());

        int count12 = 0;
        int count13Plus = 0;
        int count18Plus = 0;
        int count23 = 0;
        int totalBonus = 0;
        List<ResonanceHistoryHeroDto> list = new ArrayList<>();
        for (OriginalHeroInstance h : allOwned) {
            int bonus = resonanceCatalog.getStarMaxLevelBonus(h.getStars());
            if (bonus <= 0) continue;
            if (h.getStars() == 12) count12++;
            else if (h.getStars() >= 23) count23++;
            else if (h.getStars() >= 18) count18Plus++;
            else count13Plus++;
            totalBonus += bonus;
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            list.add(new ResonanceHistoryHeroDto(
                    h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                    base.race(), h.getStars(), Math.max(1, h.getLevel()), bonus
            ));
        }
        list.sort(Comparator.comparingInt(ResonanceHistoryHeroDto::stars).reversed()
                .thenComparing(Comparator.comparingInt(ResonanceHistoryHeroDto::level).reversed()));

        int maxLv = Math.min(
                OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL,
                OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL + totalBonus
        );
        int curLv = state != null && state.isAmplified()
                ? Math.max(OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL, state.getAmplifiedLevel())
                : getEffectiveResonanceLevel(player.getId());

        return new ResonanceHistoryDto(
                state != null && state.isAmplified(),
                curLv,
                maxLv,
                OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL,
                count12,
                count13Plus,
                count18Plus,
                count23,
                totalBonus,
                List.copyOf(list)
        );
    }

    // ======================== Tab 2: Kế Thừa Trang Bị (Luật 108) ========================

    @Transactional
    public ResonanceEquipOverviewDto getEquipOverview() {
        PlayerProfile player = lockDefaultPlayer();
        return buildEquipOverview(player, null);
    }

    @Transactional
    public ResonanceEquipOverviewDto assignEquipParent(int position, long instanceId) {
        PlayerProfile player = lockDefaultPlayer();
        int openLv = resonanceCatalog.getParentOpenLevel(position);
        if (player.getPlayerLevel() < openLv) {
            throw new IllegalStateException("Vị trí Kế Thừa #" + position + " mở khóa ở cấp " + openLv + ".");
        }
        OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(instanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy anh hùng #" + instanceId));
        if (hero.getStars() < OriginalResonanceCatalog.EQUIP_PARENT_MIN_STAR) {
            throw new IllegalStateException("Anh hùng truyền trang bị phải đạt tối thiểu "
                    + OriginalResonanceCatalog.EQUIP_PARENT_MIN_STAR + " sao.");
        }
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        Set<Long> ownedIds = ownedHeroIdSet(player.getId());
        pruneEquipState(eqState, ownedIds);

        if (isHeroInAnyEquipChain(eqState, hero.getId())) {
            throw new IllegalStateException("Anh hùng này đang tham gia một chuỗi Kế Thừa Trang Bị khác.");
        }
        EquipGroup g = eqState.group(position);
        if (g.parentHeroId != null) {
            throw new IllegalStateException("Vị trí #" + position + " đã có anh hùng truyền trang bị.");
        }
        g.parentHeroId = hero.getId();
        saveEquipState(state, eqState);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return buildEquipOverview(player, "Đã đặt " + base.name() + " làm anh hùng truyền trang bị ở vị trí #" + position + "!");
    }

    @Transactional
    public ResonanceEquipOverviewDto removeEquipParent(int position) {
        PlayerProfile player = lockDefaultPlayer();
        resonanceCatalog.getParentOpenLevel(position); // validate 1..6
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        EquipGroup g = eqState.group(position);
        if (g.parentHeroId == null) {
            throw new IllegalStateException("Vị trí #" + position + " chưa có anh hùng truyền trang bị.");
        }
        g.parentHeroId = null;
        for (EquipChildSlot c : g.children) {
            c.childHeroId = null;
        }
        saveEquipState(state, eqState);
        return buildEquipOverview(player, "Đã gỡ anh hùng truyền trang bị và hủy liên kết nhóm #" + position + ".");
    }

    @Transactional
    public ResonanceEquipOverviewDto unlockEquipChildSlot(int position, int childIndex) {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceCatalog.EquipOpenRule rule = resonanceCatalog.getChildOpenRule(position, childIndex);
        if (player.getPlayerLevel() < rule.openLv()) {
            throw new IllegalStateException("Ô kế thừa (" + position + "-" + childIndex + ") mở khóa ở cấp " + rule.openLv() + ".");
        }
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        EquipChildSlot slot = eqState.group(position).child(childIndex);
        if (childIndex == 1 || slot.unlocked) {
            throw new IllegalStateException("Ô kế thừa này đã mở khóa.");
        }
        if (rule.costItemId() > 0 && rule.costAmount() > 0) {
            long owned = getItemCount(player.getId(), rule.costItemId());
            if (owned < rule.costAmount()) {
                throw new IllegalStateException("Không đủ Thủy Tinh Kế Thừa (cần " + rule.costAmount() + ", hiện có " + owned + ").");
            }
            consumeItem(player.getId(), rule.costItemId(), rule.costAmount());
        }
        slot.unlocked = true;
        saveEquipState(state, eqState);
        return buildEquipOverview(player, "Đã mở khóa ô Kế Thừa #" + childIndex + " của nhóm #" + position + "!");
    }

    @Transactional
    public ResonanceEquipOverviewDto assignEquipChild(int position, int childIndex, long instanceId) {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceCatalog.EquipOpenRule rule = resonanceCatalog.getChildOpenRule(position, childIndex);
        if (player.getPlayerLevel() < rule.openLv()) {
            throw new IllegalStateException("Ô kế thừa mở khóa ở cấp " + rule.openLv() + ".");
        }
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        pruneEquipState(eqState, ownedHeroIdSet(player.getId()));

        EquipGroup g = eqState.group(position);
        if (g.parentHeroId == null) {
            throw new IllegalStateException("Hãy đặt anh hùng truyền trang bị (13★+) trước khi thêm anh hùng kế thừa.");
        }
        EquipChildSlot slot = g.child(childIndex);
        boolean isUnlocked = childIndex == 1 || slot.unlocked;
        if (!isUnlocked) {
            throw new IllegalStateException("Ô kế thừa này chưa được mở khóa bằng Thủy Tinh Kế Thừa.");
        }
        if (slot.childHeroId != null) {
            throw new IllegalStateException("Ô kế thừa này đã có anh hùng.");
        }
        OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(instanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy anh hùng #" + instanceId));
        if (hero.getStars() < OriginalResonanceCatalog.EQUIP_CHILD_MIN_STAR) {
            throw new IllegalStateException("Anh hùng kế thừa trang bị phải đạt tối thiểu "
                    + OriginalResonanceCatalog.EQUIP_CHILD_MIN_STAR + " sao.");
        }
        if (isHeroInAnyEquipChain(eqState, hero.getId())) {
            throw new IllegalStateException("Anh hùng này đang tham gia một chuỗi Kế Thừa Trang Bị khác.");
        }
        slot.childHeroId = hero.getId();
        saveEquipState(state, eqState);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return buildEquipOverview(player, "Đã liên kết " + base.name() + " kế thừa trang bị ở nhóm #" + position + "!");
    }

    @Transactional
    public ResonanceEquipOverviewDto removeEquipChild(int position, int childIndex) {
        PlayerProfile player = lockDefaultPlayer();
        resonanceCatalog.getChildOpenRule(position, childIndex);
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        EquipChildSlot slot = eqState.group(position).child(childIndex);
        if (slot.childHeroId == null) {
            throw new IllegalStateException("Ô kế thừa đang trống.");
        }
        slot.childHeroId = null;
        saveEquipState(state, eqState);
        return buildEquipOverview(player, "Đã hủy liên kết anh hùng kế thừa khỏi nhóm #" + position + ".");
    }

    /** RESONATE_CHANGE: bật/tắt kế thừa riêng cho Ấn Ký, Thiên Phú, Bảo Khí (Luật 108 #5). */
    @Transactional
    public ResonanceEquipOverviewDto toggleEquipChildInheritance(
            int position, int childIndex, Boolean inheritRune, Boolean inheritTalent, Boolean inheritTreasure) {
        PlayerProfile player = lockDefaultPlayer();
        resonanceCatalog.getChildOpenRule(position, childIndex);
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        EquipChildSlot slot = eqState.group(position).child(childIndex);
        if (slot.childHeroId == null) {
            throw new IllegalStateException("Ô kế thừa chưa có anh hùng.");
        }
        if (inheritRune != null) slot.inheritRune = inheritRune;
        if (inheritTalent != null) slot.inheritTalent = inheritTalent;
        if (inheritTreasure != null) slot.inheritTreasure = inheritTreasure;
        saveEquipState(state, eqState);
        return buildEquipOverview(player, "Đã cập nhật tùy chọn kế thừa (Ấn Ký / Thiên Phú / Bảo Khí).");
    }

    /** UIResonanceShow (Luật 108 #3-#5): trả về chi tiết Trang bị / Ấn Ký / Thiên Phú / Bảo Khí được kế thừa. */
    @Transactional(readOnly = true)
    public EquipInheritDetailDto getEquipChildDetail(int position, int childIndex) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        resonanceCatalog.getChildOpenRule(position, childIndex);
        OriginalResonanceState state = findStateReadOnly(player.getId());
        if (state == null) {
            throw new IllegalStateException("Chưa có dữ liệu Kế Thừa Trang Bị.");
        }
        EquipState eqState = parseEquipState(state);
        EquipGroup group = eqState.group(position);
        EquipChildSlot slot = group.child(childIndex);
        if (group.parentHeroId == null || slot.childHeroId == null) {
            throw new IllegalStateException("Ô kế thừa chưa gắn đủ tướng nguồn và tướng nhận.");
        }
        OriginalHeroInstance parent = heroRepo.findByIdAndPlayerId(group.parentHeroId, player.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy tướng nguồn kế thừa."));
        OriginalHeroInstance child = heroRepo.findByIdAndPlayerId(slot.childHeroId, player.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy tướng nhận kế thừa."));

        OriginalHeroBaseProfile pm = sourceCatalog.getBaseProfile(parent.getOriginalHeroId());
        OriginalHeroBaseProfile cm = sourceCatalog.getBaseProfile(child.getOriginalHeroId());
        boolean parentMagic = pm.type() == 2 || pm.type() == 4;
        boolean childMagic = cm.type() == 2 || cm.type() == 4;
        boolean crossClass = parentMagic != childMagic;

        List<InheritDetailItemDto> equips = new ArrayList<>();
        if (equipRepo != null && equipmentCatalog != null) {
            for (OriginalEquipmentInstance eq : equipRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(player.getId(), parent.getId())) {
                OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
                if (def == null) continue;
                boolean ok = isQualifyingEquipment(def);
                equips.add(new InheritDetailItemDto(
                        def.name(), ok, ok ? "Đang kế thừa" : "Cần Đỏ 3★+"));
            }
        }
        List<InheritDetailItemDto> runes = new ArrayList<>();
        if (sigilRepo != null) {
            for (SigilInstance s : sigilRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(player.getId(), parent.getId())) {
                boolean qual = isQualifyingSigil(s);
                boolean active = qual && slot.inheritRune;
                String nm = (s.getGrade() != null ? s.getGrade().getDisplayName() : "Ấn Ký")
                        + (s.getSkill1Code() != null ? " • " + s.getSkill1Code().getDisplayName() : "");
                runes.add(new InheritDetailItemDto(
                        nm, active, !qual ? "Cần Ấn Ký V (Đỏ)+" : (slot.inheritRune ? "Đang kế thừa" : "Đang tắt (dùng của mình)")));
            }
        }
        List<InheritDetailItemDto> talents = new ArrayList<>();
        if (talentRepo != null) {
            for (TalentItemInstance t : talentRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(player.getId(), parent.getId())) {
                boolean qual = isQualifyingTalent(t);
                boolean active = qual && slot.inheritTalent;
                String nm = (t.getTalentCode() != null ? t.getTalentCode().getDisplayName() : "Thiên Phú")
                        + " (Lv." + t.getGrade() + ")";
                talents.add(new InheritDetailItemDto(
                        nm, active, !qual ? "Cần Cao Cấp (Lv.4)" : (slot.inheritTalent ? "Đang kế thừa" : "Đang tắt (dùng của mình)")));
            }
        }
        List<InheritDetailItemDto> relics = new ArrayList<>();
        if (relicRepo != null) {
            for (RelicInstance r : relicRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceId(player.getId(), parent.getId())) {
                boolean qual = isQualifyingRelic(r);
                boolean active = qual && slot.inheritTreasure;
                String nm = (r.getGrade() != null ? r.getGrade().getDisplayName() : "Bảo Khí")
                        + (r.getSlotType() != null ? " • " + r.getSlotType().getDisplayName() : "")
                        + " (" + r.getStars() + "★)";
                relics.add(new InheritDetailItemDto(
                        nm, active, !qual ? "Cần Hoàn Mỹ 3★+" : (slot.inheritTreasure ? (crossClass ? "Đang kế thừa (chuyển nghề)" : "Đang kế thừa") : "Đang tắt (dùng của mình)")));
            }
        }
        return new EquipInheritDetailDto(
                position, childIndex, parent.getId(), pm.name(), child.getId(), cm.name(),
                crossClass, slot.inheritRune, slot.inheritTalent, slot.inheritTreasure,
                List.copyOf(equips), List.copyOf(runes), List.copyOf(talents), List.copyOf(relics)
        );
    }

    // ======================== Tích hợp I2 / I3 / I4 / I13 / F12 / Luật 21 #3 ========================

    /** F12 & nội bộ: trả về Cấp Cộng Hưởng thực tế (ưu tiên cấp Tăng Biên Độ 340..440 nếu đã kích hoạt). */
    @Transactional(readOnly = true)
    public int getEffectiveResonanceLevel(long playerId) {
        OriginalResonanceState state = findStateReadOnly(playerId);
        if (state != null && state.isAmplified() && state.getAmplifiedLevel() > 0) {
            return state.getAmplifiedLevel();
        }
        Set<Long> slottedIds = new HashSet<>();
        for (ResonanceSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (s.getOriginalHeroInstanceId() != null) {
                slottedIds.add(s.getOriginalHeroInstanceId());
            }
        }
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        return computeResonanceLevel(computePillars(allOwned, slottedIds));
    }

    /** Luật 21 #3: kiểm tra tướng có đang nằm trong ô Cộng Hưởng không (chặn tăng cấp/đột phá trực tiếp). */
    @Transactional(readOnly = true)
    public boolean isHeroInResonance(long playerId, long instanceId) {
        return slotRepo.findByPlayerIdAndOriginalHeroInstanceId(playerId, instanceId).isPresent();
    }

    /** Alias tương thích cho kiểm tra tướng đang ở trong ô Cộng Hưởng. */
    @Transactional(readOnly = true)
    public boolean isHeroInResonanceSlot(long playerId, long instanceId) {
        return isHeroInResonance(playerId, instanceId);
    }

    /** I4 (Luật 108 #1): chặn xếp trùng 2 tướng thuộc cùng 1 chuỗi Kế Thừa Trang Bị (Cha-Con hoặc Con-Con) vào cùng 1 đội hình đơn. */
    @Transactional(readOnly = true)
    public boolean hasEquipInheritanceConflict(long playerId, Set<Long> instanceIds) {
        return findInheritLineupConflict(playerId, instanceIds) != null;
    }

    /** I4 (Luật 108 #1): trả thông báo xung đột chuỗi Kế Thừa Trang Bị (null nếu hợp lệ). */
    @Transactional(readOnly = true)
    public String findInheritLineupConflict(long playerId, Set<Long> instanceIds) {
        if (instanceIds == null || instanceIds.size() < 2) return null;
        OriginalResonanceState state = findStateReadOnly(playerId);
        if (state == null) return null;
        EquipState eqState = parseEquipState(state);
        for (EquipGroup g : eqState.groups) {
            if (g.parentHeroId == null) continue;
            int countInGroup = 0;
            if (instanceIds.contains(g.parentHeroId)) countInGroup++;
            for (EquipChildSlot c : g.children) {
                if (c.childHeroId != null && instanceIds.contains(c.childHeroId)) {
                    countInGroup++;
                }
            }
            if (countInGroup >= 2) {
                return "Anh hùng trong cùng chuỗi Kế Thừa Trang Bị không thể cùng lúc ra trận trong 1 đội hình (Luật 108).";
            }
        }
        return null;
    }

    /** I13: gỡ sạch tham chiếu khi anh hùng bị tiêu hao/giải ước/điều trả khỏi chuỗi Kế Thừa Trang Bị. */
    @Transactional
    public void releaseHeroFromEquipInheritance(long playerId, long instanceId) {
        if (stateRepo == null) return;
        var opt = stateRepo.findByPlayerId(playerId);
        if (opt.isEmpty()) return;
        OriginalResonanceState state = opt.get();
        EquipState eqState = parseEquipState(state);
        boolean changed = false;
        for (EquipGroup g : eqState.groups) {
            if (Objects.equals(g.parentHeroId, instanceId)) {
                g.parentHeroId = null;
                for (EquipChildSlot c : g.children) {
                    c.childHeroId = null;
                }
                changed = true;
            } else {
                for (EquipChildSlot c : g.children) {
                    if (Objects.equals(c.childHeroId, instanceId)) {
                        c.childHeroId = null;
                        changed = true;
                    }
                }
            }
        }
        if (changed) {
            saveEquipState(state, eqState);
        }
    }

    /** Alias tương thích cho I13 giải phóng chuỗi Kế Thừa Trang Bị. */
    @Transactional
    public void releaseHeroFromInheritance(long playerId, long instanceId) {
        releaseHeroFromEquipInheritance(playerId, instanceId);
    }

    /** Lớp phủ Kế Thừa Trang Bị cho tướng Con (I2 & I3). */
    public record InheritedLoadoutOverlay(
            Long parentHeroId,
            List<OriginalEquipmentInstance> equips,
            List<SigilInstance> sigils,
            List<TalentItemInstance> talents,
            List<RelicInstance> relics
    ) { }

    /** Trả về lớp phủ trang bị/ấn/thiên phú/bảo khí kế thừa từ Cha (null nếu tướng không phải Con trong chuỗi). */
    @Transactional(readOnly = true)
    public InheritedLoadoutOverlay resolveInheritedLoadout(long playerId, long heroInstanceId) {
        OriginalResonanceState state = findStateReadOnly(playerId);
        if (state == null) return null;
        EquipState eqState = parseEquipState(state);
        Long parentId = null;
        EquipChildSlot matchedChild = null;
        for (EquipGroup g : eqState.groups) {
            if (g.parentHeroId == null) continue;
            for (EquipChildSlot c : g.children) {
                if (Objects.equals(c.childHeroId, heroInstanceId)) {
                    parentId = g.parentHeroId;
                    matchedChild = c;
                    break;
                }
            }
            if (parentId != null) break;
        }
        if (parentId == null || matchedChild == null) return null;

        List<OriginalEquipmentInstance> parentEqs = List.of();
        if (equipRepo != null && equipmentCatalog != null) {
            parentEqs = equipRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)
                    .stream().filter(eq -> isQualifyingEquipment(equipmentCatalog.get(eq.getConfigId()))).toList();
        }
        List<SigilInstance> parentSigils = null;
        if (matchedChild.inheritRune && sigilRepo != null) {
            List<SigilInstance> qual = sigilRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)
                    .stream().filter(ResonanceService::isQualifyingSigil).toList();
            if (!qual.isEmpty()) parentSigils = qual;
        }
        List<TalentItemInstance> parentTalents = null;
        if (matchedChild.inheritTalent && talentRepo != null) {
            List<TalentItemInstance> qual = talentRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)
                    .stream().filter(ResonanceService::isQualifyingTalent).toList();
            if (!qual.isEmpty()) parentTalents = qual;
        }
        List<RelicInstance> parentRelics = null;
        if (matchedChild.inheritTreasure && relicRepo != null) {
            List<RelicInstance> qual = relicRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceId(playerId, parentId)
                    .stream().filter(ResonanceService::isQualifyingRelic).toList();
            if (!qual.isEmpty()) parentRelics = qual;
        }
        return new InheritedLoadoutOverlay(parentId, parentEqs, parentSigils, parentTalents, parentRelics);
    }

    /** Kết quả trang bị/ấn/thiên phú/bảo khí sau khi áp dụng Kế Thừa Trang Bị (I2 & I3). */
    public record EffectiveLoadout(
            List<OriginalEquipmentInstance> equipments,
            List<TalentItemInstance> talents,
            List<SigilInstance> sigils,
            List<RelicInstance> relics,
            Long inheritedFromParentId
    ) { }

    /**
     * I2 & I3 (Luật 108 #3, #5): nếu {@code heroInstanceId} là anh hùng Con trong chuỗi Kế Thừa Trang Bị,
     * tự động hòa trộn trang bị Đỏ 3★+, Ấn Ký V+ (nếu bật), Thiên Phú Cao Cấp+ (nếu bật), Bảo Khí Hoàn Mỹ 3★+ (nếu bật) từ anh hùng Cha.
     */
    @Transactional(readOnly = true)
    public EffectiveLoadout resolveEffectiveLoadout(
            long playerId,
            long heroInstanceId,
            List<OriginalEquipmentInstance> ownEqs,
            List<TalentItemInstance> ownTalents,
            List<SigilInstance> ownSigils,
            List<RelicInstance> ownRelics) {
        List<OriginalEquipmentInstance> safeEq = ownEqs == null ? List.of() : ownEqs;
        List<TalentItemInstance> safeTal = ownTalents == null ? List.of() : ownTalents;
        List<SigilInstance> safeSig = ownSigils == null ? List.of() : ownSigils;
        List<RelicInstance> safeRel = ownRelics == null ? List.of() : ownRelics;

        OriginalResonanceState state = findStateReadOnly(playerId);
        if (state == null) {
            return new EffectiveLoadout(safeEq, safeTal, safeSig, safeRel, null);
        }
        EquipState eqState = parseEquipState(state);
        Long parentId = null;
        EquipChildSlot matchedChild = null;
        for (EquipGroup g : eqState.groups) {
            if (g.parentHeroId == null) continue;
            for (EquipChildSlot c : g.children) {
                if (Objects.equals(c.childHeroId, heroInstanceId)) {
                    parentId = g.parentHeroId;
                    matchedChild = c;
                    break;
                }
            }
            if (parentId != null) break;
        }
        if (parentId == null || matchedChild == null) {
            return new EffectiveLoadout(safeEq, safeTal, safeSig, safeRel, null);
        }

        // 1. Trang bị: lấy các món đạt Đỏ 3★+ (TAB_ResonanceEquip[1] = {5, 3}) của Cha, ô nào Cha không đạt thì giữ đồ riêng của Con
        List<OriginalEquipmentInstance> effectiveEqs = safeEq;
        if (equipRepo != null && equipmentCatalog != null) {
            Map<Integer, OriginalEquipmentInstance> bySlot = new LinkedHashMap<>();
            for (OriginalEquipmentInstance eq : safeEq) {
                OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
                bySlot.put(def.itemType(), eq);
            }
            for (OriginalEquipmentInstance peq : equipRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)) {
                OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(peq.getConfigId());
                if (isQualifyingEquipment(def)) {
                    bySlot.put(def.itemType(), peq);
                }
            }
            effectiveEqs = List.copyOf(bySlot.values());
        }

        // 2. Ấn Ký: nếu bật inheritRune → kế thừa Ấn Ký bậc V trở lên (tier >= 5) của Cha (Luật 108 #3, #5)
        List<SigilInstance> effectiveSigils = safeSig;
        if (matchedChild.inheritRune && sigilRepo != null) {
            List<SigilInstance> parentQual = sigilRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)
                    .stream().filter(ResonanceService::isQualifyingSigil).toList();
            if (!parentQual.isEmpty()) {
                effectiveSigils = parentQual;
            }
        }

        // 3. Thiên Phú: nếu bật inheritTalent → kế thừa Thiên Phú Cao Cấp+ (grade >= 3) của Cha (Luật 108 #3, #5)
        List<TalentItemInstance> effectiveTalents = safeTal;
        if (matchedChild.inheritTalent && talentRepo != null) {
            List<TalentItemInstance> parentQual = talentRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)
                    .stream().filter(ResonanceService::isQualifyingTalent).toList();
            if (!parentQual.isEmpty()) {
                effectiveTalents = parentQual;
            }
        }

        // 4. Bảo Khí: nếu bật inheritTreasure → kế thừa Bảo Khí Hoàn Mỹ / Truyền Thuyết 3★+ (tier >= 4 && stars >= 3) của Cha
        List<RelicInstance> effectiveRelics = safeRel;
        if (matchedChild.inheritTreasure && relicRepo != null) {
            List<RelicInstance> parentQual = relicRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceId(playerId, parentId)
                    .stream().filter(ResonanceService::isQualifyingRelic).toList();
            if (!parentQual.isEmpty()) {
                effectiveRelics = parentQual;
            }
        }

        return new EffectiveLoadout(effectiveEqs, effectiveTalents, effectiveSigils, effectiveRelics, parentId);
    }

    // ======================== Internal builders & helpers ========================

    private ResonanceOverviewDto buildAndSync(PlayerProfile player, String message) {
        OriginalResonanceState state = getOrCreateState(player.getId());
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        Map<Long, OriginalHeroInstance> byId = new HashMap<>();
        for (OriginalHeroInstance h : allOwned) {
            byId.put(h.getId(), h);
        }

        List<ResonanceSlot> rawSlots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId());
        Map<Integer, ResonanceSlot> activeByIndex = new HashMap<>();
        Set<Long> slottedHeroIds = new HashSet<>();
        for (ResonanceSlot s : rawSlots) {
            if (!byId.containsKey(s.getOriginalHeroInstanceId())) {
                slotRepo.delete(s);
                continue;
            }
            activeByIndex.put(s.getSlotIndex(), s);
            slottedHeroIds.add(s.getOriginalHeroInstanceId());
        }

        Map<Integer, Long> cooldowns = parseCooldowns(state);
        long nowSec = Instant.now().getEpochSecond();
        boolean prunedCd = cooldowns.entrySet().removeIf(e -> e.getValue() == null || e.getValue() <= nowSec);
        if (prunedCd) {
            saveCooldowns(state, cooldowns);
        }

        List<OriginalHeroInstance> pillars = state.isAmplified()
                ? List.of()
                : computePillars(allOwned, slottedHeroIds);
        Set<Long> pillarIds = new HashSet<>();
        for (OriginalHeroInstance p : pillars) {
            pillarIds.add(p.getId());
        }
        int resonanceLevel = state.isAmplified()
                ? Math.max(OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL, state.getAmplifiedLevel())
                : computeResonanceLevel(pillars);

        // Đồng bộ lại cấp cho tất cả tướng đang nằm trong ô Cộng Hưởng
        for (ResonanceSlot slot : activeByIndex.values()) {
            OriginalHeroInstance h = byId.get(slot.getOriginalHeroInstanceId());
            if (h != null && applySyncedLevel(h, slot, resonanceLevel, state.isAmplified())) {
                heroRepo.save(h);
            }
        }

        List<PillarHeroDto> pillarDtos = new ArrayList<>(pillars.size());
        for (OriginalHeroInstance p : pillars) {
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(p.getOriginalHeroId());
            pillarDtos.add(new PillarHeroDto(
                    p.getId(), p.getOriginalHeroId(), base.name(), resolveModelId(p),
                    base.race(), Math.max(1, p.getLevel()), Math.max(1, p.getStars())
            ));
        }

        int unlockedSlots = resolveUnlockedSlots(player);
        List<ResonanceSlotDto> slotDtos = new ArrayList<>(MAX_SLOTS);
        int usedBaseSlots = 0;
        for (int i = 0; i < MAX_SLOTS; i++) {
            boolean unlocked = i < unlockedSlots;
            ResonanceSlot s = activeByIndex.get(i);
            long cdEnd = cooldowns.getOrDefault(i, 0L);
            long cdRem = Math.max(0L, cdEnd - nowSec);
            if (s != null) {
                usedBaseSlots++;
                OriginalHeroInstance h = byId.get(s.getOriginalHeroInstanceId());
                OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
                slotDtos.add(new ResonanceSlotDto(
                        i, unlocked, h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                        base.race(), Math.max(1, h.getStars()), s.getSavedBaseLevel(), Math.max(1, h.getLevel()),
                        0L, 0L, false
                ));
            } else {
                slotDtos.add(new ResonanceSlotDto(
                        i, unlocked, null, null, null, null, 0, 0, 0, 0,
                        cdRem, cdRem > 0 ? cdEnd : 0L, false
                ));
            }
        }

        List<ResonanceSlotDto> bonusSlotDtos = new ArrayList<>();
        int usedBonusSlots = 0;
        if (state.isAmplified()) {
            for (int k = 0; k < OriginalResonanceCatalog.AMPLIFIED_BONUS_SLOTS; k++) {
                int idx = MAX_SLOTS + k;
                ResonanceSlot s = activeByIndex.get(idx);
                long cdEnd = cooldowns.getOrDefault(idx, 0L);
                long cdRem = Math.max(0L, cdEnd - nowSec);
                if (s != null) {
                    usedBonusSlots++;
                    OriginalHeroInstance h = byId.get(s.getOriginalHeroInstanceId());
                    OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
                    bonusSlotDtos.add(new ResonanceSlotDto(
                            idx, true, h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                            base.race(), Math.max(1, h.getStars()), s.getSavedBaseLevel(), Math.max(1, h.getLevel()),
                            0L, 0L, true
                    ));
                } else {
                    bonusSlotDtos.add(new ResonanceSlotDto(
                            idx, true, null, null, null, null, 0, 0, 0, 0,
                            cdRem, cdRem > 0 ? cdEnd : 0L, true
                    ));
                }
            }
        }

        List<CandidateHeroDto> candidates = new ArrayList<>();
        for (OriginalHeroInstance h : allOwned) {
            if (pillarIds.contains(h.getId()) || slottedHeroIds.contains(h.getId())) continue;
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            candidates.add(new CandidateHeroDto(
                    h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                    base.race(), Math.max(1, h.getLevel()), Math.max(1, h.getStars())
            ));
        }
        candidates.sort(Comparator.comparingInt(CandidateHeroDto::stars).reversed()
                .thenComparing(Comparator.comparingInt(CandidateHeroDto::level).reversed()));

        int nextSlotStoneCost = unlockedSlots < MAX_SLOTS ? resonanceCatalog.getSlotStoneCost(unlockedSlots + 1) : 0;
        long playerStones = getItemCount(player.getId(), OriginalResonanceCatalog.ITEM_RESONANCE_STONE);
        int maxAmplifiedLv = computeMaxAmplifiedLevel(allOwned);
        boolean canAmplify = !state.isAmplified()
                && player.getPlayerLevel() >= OriginalResonanceCatalog.AMPLIFY_REQUIRED_PLAYER_LEVEL
                && meetsAmplifyPillarRequirement(pillars);
        String ampReqText = state.isAmplified()
                ? "Đã kích hoạt Tăng Biên Độ (Lv." + resonanceLevel + "/" + maxAmplifiedLv + ")"
                : "Yêu cầu: Nhân vật Lv." + OriginalResonanceCatalog.AMPLIFY_REQUIRED_PLAYER_LEVEL
                + " & 6 chủ tháp 13★ Lv.340";

        AmplifyLevelCostDto nextCostDto = null;
        if (state.isAmplified()
                && resonanceLevel < maxAmplifiedLv
                && resonanceLevel < OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL) {
            OriginalResonanceCatalog.LevelUpCost c = resonanceCatalog.getLevelUpCost(resonanceLevel);
            if (c != null) {
                boolean afford = player.getBreakthroughStones() >= c.breakthroughStones()
                        && player.getHeroExp() >= c.heroExp()
                        && player.getGold() >= c.gold();
                nextCostDto = new AmplifyLevelCostDto(
                        resonanceLevel,
                        resonanceLevel + 1,
                        c.breakthroughStones(),
                        c.heroExp(),
                        c.gold(),
                        player.getBreakthroughStones(),
                        player.getHeroExp(),
                        player.getGold(),
                        afford
                );
            }
        }

        boolean canUnlockByStone = nextSlotStoneCost > 0 && playerStones >= nextSlotStoneCost;
        boolean canLevelUpNow = nextCostDto != null && nextCostDto.canAfford();
        boolean hasRedDot = canUnlockByStone || canAmplify || canLevelUpNow;

        return new ResonanceOverviewDto(
                resonanceLevel,
                state.isAmplified() ? OriginalResonanceCatalog.AMPLIFIED_BONUS_SLOTS : pillars.size(),
                unlockedSlots,
                MAX_SLOTS,
                usedBaseSlots + usedBonusSlots,
                unlockedSlots < MAX_SLOTS ? UNLOCK_SLOT_GEM_COST : 0L,
                player.getGems(),
                List.copyOf(pillarDtos),
                List.copyOf(slotDtos),
                List.copyOf(candidates),
                message,
                player.getPlayerLevel(),
                nextSlotStoneCost,
                playerStones,
                OriginalResonanceCatalog.CLEAN_CD_GEM_COST,
                state.isAmplified(),
                state.isAmplified() ? resonanceLevel : 0,
                maxAmplifiedLv,
                OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL,
                canAmplify,
                ampReqText,
                nextCostDto,
                List.copyOf(bonusSlotDtos),
                hasRedDot
        );
    }

    private ResonanceEquipOverviewDto buildEquipOverview(PlayerProfile player, String message) {
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        Map<Long, OriginalHeroInstance> byId = new HashMap<>();
        for (OriginalHeroInstance h : allOwned) byId.put(h.getId(), h);
        if (pruneEquipState(eqState, byId.keySet())) {
            saveEquipState(state, eqState);
        }

        long crystals = getItemCount(player.getId(), OriginalResonanceCatalog.ITEM_INHERIT_CRYSTAL);
        int activeChildren = 0;
        int unlockedChildSlots = 0;
        List<EquipInheritGroupDto> groupDtos = new ArrayList<>(OriginalResonanceCatalog.EQUIP_GROUP_COUNT);

        for (int pos = 1; pos <= OriginalResonanceCatalog.EQUIP_GROUP_COUNT; pos++) {
            int parentOpenLv = resonanceCatalog.getParentOpenLevel(pos);
            boolean parentLvMet = player.getPlayerLevel() >= parentOpenLv;
            EquipGroup g = eqState.group(pos);
            InheritHeroBriefDto parentBrief = g.parentHeroId != null && byId.containsKey(g.parentHeroId)
                    ? toInheritBrief(player.getId(), byId.get(g.parentHeroId))
                    : null;

            List<EquipInheritChildDto> childDtos = new ArrayList<>(OriginalResonanceCatalog.EQUIP_CHILDREN_PER_GROUP);
            for (int ci = 1; ci <= OriginalResonanceCatalog.EQUIP_CHILDREN_PER_GROUP; ci++) {
                OriginalResonanceCatalog.EquipOpenRule rule = resonanceCatalog.getChildOpenRule(pos, ci);
                EquipChildSlot c = g.child(ci);
                boolean lvMet = player.getPlayerLevel() >= rule.openLv();
                boolean unlocked = (ci == 1 && lvMet) || c.unlocked;
                if (unlocked) unlockedChildSlots++;
                InheritHeroBriefDto childBrief = c.childHeroId != null && byId.containsKey(c.childHeroId)
                        ? toInheritBrief(player.getId(), byId.get(c.childHeroId))
                        : null;
                if (childBrief != null) activeChildren++;
                boolean canUnlockNow = !unlocked && lvMet && ci > 1 && crystals >= rule.costAmount();
                childDtos.add(new EquipInheritChildDto(
                        ci,
                        rule.openLv(),
                        lvMet,
                        unlocked,
                        rule.costItemId(),
                        rule.costAmount(),
                        childBrief,
                        c.inheritRune,
                        c.inheritTalent,
                        c.inheritTreasure,
                        canUnlockNow
                ));
            }
            groupDtos.add(new EquipInheritGroupDto(pos, parentOpenLv, parentLvMet, parentBrief, List.copyOf(childDtos)));
        }

        Set<Long> usedInChain = collectAllEquipChainHeroIds(eqState);
        List<CandidateHeroDto> parentCands = new ArrayList<>();
        List<CandidateHeroDto> childCands = new ArrayList<>();
        for (OriginalHeroInstance h : allOwned) {
            if (usedInChain.contains(h.getId())) continue;
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            CandidateHeroDto dto = new CandidateHeroDto(
                    h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                    base.race(), Math.max(1, h.getLevel()), Math.max(1, h.getStars())
            );
            if (h.getStars() >= OriginalResonanceCatalog.EQUIP_PARENT_MIN_STAR) parentCands.add(dto);
            if (h.getStars() >= OriginalResonanceCatalog.EQUIP_CHILD_MIN_STAR) childCands.add(dto);
        }
        Comparator<CandidateHeroDto> candSort = Comparator.comparingInt(CandidateHeroDto::stars).reversed()
                .thenComparing(Comparator.comparingInt(CandidateHeroDto::level).reversed());
        parentCands.sort(candSort);
        childCands.sort(candSort);

        return new ResonanceEquipOverviewDto(
                player.getPlayerLevel(),
                crystals,
                activeChildren,
                unlockedChildSlots,
                OriginalResonanceCatalog.EQUIP_GROUP_COUNT * OriginalResonanceCatalog.EQUIP_CHILDREN_PER_GROUP,
                OriginalResonanceCatalog.EQUIP_PARENT_MIN_STAR,
                OriginalResonanceCatalog.EQUIP_CHILD_MIN_STAR,
                List.copyOf(groupDtos),
                List.copyOf(parentCands),
                List.copyOf(childCands),
                message
        );
    }

    private InheritHeroBriefDto toInheritBrief(long playerId, OriginalHeroInstance hero) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        int qualEq = 0;
        if (equipRepo != null && equipmentCatalog != null) {
            for (OriginalEquipmentInstance eq : equipRepo
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, hero.getId())) {
                if (isQualifyingEquipment(equipmentCatalog.get(eq.getConfigId()))) qualEq++;
            }
        }
        int qualSigil = sigilRepo == null ? 0 : (int) sigilRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, hero.getId())
                .stream().filter(ResonanceService::isQualifyingSigil).count();
        int qualTalent = talentRepo == null ? 0 : (int) talentRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, hero.getId())
                .stream().filter(ResonanceService::isQualifyingTalent).count();
        int qualRelic = relicRepo == null ? 0 : (int) relicRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceId(playerId, hero.getId())
                .stream().filter(ResonanceService::isQualifyingRelic).count();
        return new InheritHeroBriefDto(
                hero.getId(), hero.getOriginalHeroId(), base.name(), resolveModelId(hero),
                base.race(), base.type(), Math.max(1, hero.getLevel()), Math.max(1, hero.getStars()),
                qualEq, qualSigil, qualTalent, qualRelic
        );
    }

    /** TAB_ResonanceEquip[1] = {5, 3}: Trang bị Đỏ 3★ trở lên. */
    public static boolean isQualifyingEquipment(OriginalEquipmentCatalog.EquipmentItem def) {
        return def != null && (def.quality() > 5 || (def.quality() == 5 && def.star() >= 3));
    }

    /** TAB_ResonanceEquip[2] = {4, 3}: Bảo Khí Hoàn Mỹ / Truyền Thuyết 3★ trở lên. */
    public static boolean isQualifyingRelic(RelicInstance relic) {
        return relic != null && relic.getGrade() != null
                && relic.getGrade().getTier() >= 4 && relic.getStars() >= 3;
    }

    /** TAB_ResonanceEquip[3] = {5, 0}: Ấn Ký V (Vàng, tier >= 5) trở lên. */
    public static boolean isQualifyingSigil(SigilInstance sigil) {
        return sigil != null && sigil.getGrade() != null && sigil.getGrade().getTier() >= 5;
    }

    /** TAB_ResonanceEquip[4] = {4, 0}: Thiên Phú Cao Cấp (grade >= 3) trở lên. */
    public static boolean isQualifyingTalent(TalentItemInstance talent) {
        return talent != null && talent.getGrade() >= 3;
    }

    private int computeMaxAmplifiedLevel(List<OriginalHeroInstance> allOwned) {
        int bonus = 0;
        for (OriginalHeroInstance h : allOwned) {
            bonus += resonanceCatalog.getStarMaxLevelBonus(h.getStars());
        }
        return Math.min(
                OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL,
                OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL + bonus
        );
    }

    private static boolean meetsAmplifyPillarRequirement(List<OriginalHeroInstance> pillars) {
        if (pillars.size() < PILLAR_COUNT) return false;
        for (OriginalHeroInstance p : pillars) {
            if (p.getStars() < OriginalResonanceCatalog.AMPLIFY_REQUIRED_PILLAR_STAR
                    || p.getLevel() < OriginalResonanceCatalog.AMPLIFY_REQUIRED_PILLAR_LEVEL) {
                return false;
            }
        }
        return true;
    }

    private int resolveEffectiveResonanceLevel(
            OriginalResonanceState state, List<OriginalHeroInstance> allOwned, Set<Long> slottedIds) {
        if (state.isAmplified() && state.getAmplifiedLevel() > 0) {
            return state.getAmplifiedLevel();
        }
        return computeResonanceLevel(computePillars(allOwned, slottedIds));
    }

    private List<OriginalHeroInstance> computePillars(
            List<OriginalHeroInstance> allOwned, Set<Long> slottedHeroIds) {
        return allOwned.stream()
                .filter(h -> !slottedHeroIds.contains(h.getId()))
                .sorted(Comparator.comparingInt(OriginalHeroInstance::getLevel).reversed()
                        .thenComparing(Comparator.comparingInt(OriginalHeroInstance::getStars).reversed())
                        .thenComparingLong(OriginalHeroInstance::getId))
                .limit(PILLAR_COUNT)
                .toList();
    }

    private static int computeResonanceLevel(List<OriginalHeroInstance> pillars) {
        if (pillars.isEmpty()) return 1;
        return pillars.stream()
                .mapToInt(h -> Math.max(1, h.getLevel()))
                .min()
                .orElse(1);
    }

    private boolean applySyncedLevel(
            OriginalHeroInstance hero, ResonanceSlot slot, int resonanceLevel, boolean amplified) {
        int starCap = 340;
        try {
            starCap = Math.max(100, progressionCatalog.getStarModel(hero.getOriginalHeroId(), Math.max(1, hero.getStars())).maxLevel());
            if (hero.getStars() >= 13 && amplified) {
                starCap = Math.max(starCap, OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL);
            } else if (hero.getStars() >= 14) {
                starCap = Math.max(starCap, 390);
            }
        } catch (IllegalArgumentException ignored) {
            // giữ giới hạn an toàn
        }
        int targetLv = Math.max(Math.max(1, slot.getSavedBaseLevel()), Math.min(starCap, resonanceLevel));
        int targetBreak = Math.max(slot.getSavedBaseBreakthrough(), resolveBreakthroughForLevel(hero.getOriginalHeroId(), targetLv));
        if (hero.getLevel() == targetLv && hero.getBreakthrough() == targetBreak) {
            return false;
        }
        hero.setLevel(targetLv);
        hero.setBreakthrough(targetBreak);
        return true;
    }

    private int resolveBreakthroughForLevel(long originalHeroId, int level) {
        try {
            JsonNode rows = progressionCatalog.getHero(originalHeroId).path("breakthroughs");
            int chosen = 0;
            for (JsonNode row : rows) {
                JsonNode values = row.path("values");
                if (!values.isArray() || values.size() < 3) continue;
                int brkLv = values.get(1).asInt(0);
                int maxLv = values.get(2).asInt(100);
                chosen = brkLv;
                if (maxLv >= level) break;
            }
            return chosen;
        } catch (IllegalArgumentException ex) {
            return 0;
        }
    }

    private String resolveModelId(OriginalHeroInstance h) {
        if (h.getSelectedModelId() != null && !h.getSelectedModelId().isBlank()) {
            return h.getSelectedModelId();
        }
        return heroCatalog.getHero(h.getOriginalHeroId()).path("modelId").asText("");
    }

    private static int resolveUnlockedSlots(PlayerProfile player) {
        return Math.min(MAX_SLOTS, BASE_UNLOCKED_SLOTS + Math.max(0, player.getResonanceExtraSlots()));
    }

    private PlayerProfile lockDefaultPlayer() {
        return bootstrapService.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalResonanceState getOrCreateState(long playerId) {
        if (stateRepo == null) return new OriginalResonanceState(playerId);
        return stateRepo.findByPlayerId(playerId)
                .orElseGet(() -> stateRepo.save(new OriginalResonanceState(playerId)));
    }

    private OriginalResonanceState findStateReadOnly(long playerId) {
        if (stateRepo == null) return null;
        return stateRepo.findByPlayerId(playerId).orElse(null);
    }

    private void saveState(OriginalResonanceState state) {
        if (stateRepo != null) {
            stateRepo.save(state);
        }
    }

    private Map<Integer, Long> parseCooldowns(OriginalResonanceState state) {
        Map<Integer, Long> result = new HashMap<>();
        try {
            Map<String, Long> raw = objectMapper.readValue(
                    state.getSlotCooldownsJson(), new TypeReference<Map<String, Long>>() { });
            if (raw != null) {
                for (var e : raw.entrySet()) {
                    try {
                        result.put(Integer.parseInt(e.getKey()), e.getValue());
                    } catch (NumberFormatException ignored) { }
                }
            }
        } catch (Exception ignored) { }
        return result;
    }

    private void saveCooldowns(OriginalResonanceState state, Map<Integer, Long> map) {
        try {
            Map<String, Long> out = new LinkedHashMap<>();
            map.entrySet().stream()
                    .sorted(Map.Entry.comparingByKey())
                    .forEach(e -> out.put(String.valueOf(e.getKey()), e.getValue()));
            state.setSlotCooldownsJson(objectMapper.writeValueAsString(out));
            saveState(state);
        } catch (Exception ignored) { }
    }

    private long getItemCount(long playerId, int itemId) {
        if (itemStackRepo == null) return 0L;
        return itemStackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .map(OriginalItemStack::getCount).orElse(0L);
    }

    private void consumeItem(long playerId, int itemId, long amount) {
        if (amount <= 0) return;
        if (itemStackRepo == null) {
            throw new IllegalStateException("Chưa cấu hình kho vật phẩm gốc.");
        }
        OriginalItemStack stack = itemStackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseThrow(() -> new IllegalStateException("Không đủ vật phẩm #" + itemId + "."));
        if (stack.getCount() < amount) {
            throw new IllegalStateException("Không đủ vật phẩm #" + itemId + " (cần " + amount + ").");
        }
        long left = stack.getCount() - amount;
        if (left <= 0) {
            itemStackRepo.delete(stack);
        } else {
            stack.setCount(left);
            itemStackRepo.save(stack);
        }
    }

    private Set<Long> ownedHeroIdSet(long playerId) {
        Set<Long> set = new HashSet<>();
        for (OriginalHeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            set.add(h.getId());
        }
        return set;
    }

    // ======================== JSON persistence POJOs for Equip Inheritance ========================

    private static final class EquipState {
        public List<EquipGroup> groups = new ArrayList<>();

        EquipGroup group(int position) {
            ensureInitialized();
            return groups.get(position - 1);
        }

        void ensureInitialized() {
            if (groups == null) groups = new ArrayList<>();
            while (groups.size() < OriginalResonanceCatalog.EQUIP_GROUP_COUNT) {
                EquipGroup g = new EquipGroup();
                g.position = groups.size() + 1;
                groups.add(g);
            }
            for (int i = 0; i < groups.size(); i++) {
                EquipGroup g = groups.get(i);
                g.position = i + 1;
                g.ensureChildren();
            }
        }
    }

    private static final class EquipGroup {
        public int position;
        public Long parentHeroId;
        public List<EquipChildSlot> children = new ArrayList<>();

        EquipChildSlot child(int childIndex) {
            ensureChildren();
            return children.get(childIndex - 1);
        }

        void ensureChildren() {
            if (children == null) children = new ArrayList<>();
            while (children.size() < OriginalResonanceCatalog.EQUIP_CHILDREN_PER_GROUP) {
                EquipChildSlot c = new EquipChildSlot();
                c.childIndex = children.size() + 1;
                c.unlocked = (c.childIndex == 1);
                children.add(c);
            }
            for (int i = 0; i < children.size(); i++) {
                children.get(i).childIndex = i + 1;
            }
        }
    }

    private static final class EquipChildSlot {
        public int childIndex;
        public boolean unlocked;
        public Long childHeroId;
        public boolean inheritRune = true;
        public boolean inheritTalent = true;
        public boolean inheritTreasure = true;
    }

    private EquipState parseEquipState(OriginalResonanceState state) {
        EquipState eq = new EquipState();
        try {
            if (state.getEquipInheritanceJson() != null && state.getEquipInheritanceJson().contains("groups")) {
                eq = objectMapper.readValue(state.getEquipInheritanceJson(), EquipState.class);
            }
        } catch (Exception ignored) { }
        eq.ensureInitialized();
        return eq;
    }

    private void saveEquipState(OriginalResonanceState state, EquipState eq) {
        try {
            eq.ensureInitialized();
            state.setEquipInheritanceJson(objectMapper.writeValueAsString(eq));
            saveState(state);
        } catch (Exception ignored) { }
    }

    private static boolean pruneEquipState(EquipState eq, Set<Long> ownedIds) {
        boolean changed = false;
        for (EquipGroup g : eq.groups) {
            if (g.parentHeroId != null && !ownedIds.contains(g.parentHeroId)) {
                g.parentHeroId = null;
                for (EquipChildSlot c : g.children) c.childHeroId = null;
                changed = true;
            }
            for (EquipChildSlot c : g.children) {
                if (c.childHeroId != null && !ownedIds.contains(c.childHeroId)) {
                    c.childHeroId = null;
                    changed = true;
                }
            }
        }
        return changed;
    }

    private static Set<Long> collectAllEquipChainHeroIds(EquipState eq) {
        Set<Long> used = new HashSet<>();
        for (EquipGroup g : eq.groups) {
            if (g.parentHeroId != null) used.add(g.parentHeroId);
            for (EquipChildSlot c : g.children) {
                if (c.childHeroId != null) used.add(c.childHeroId);
            }
        }
        return used;
    }

    private static boolean isHeroInAnyEquipChain(EquipState eq, long heroId) {
        return collectAllEquipChainHeroIds(eq).contains(heroId);
    }
}
