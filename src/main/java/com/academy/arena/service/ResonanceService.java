package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalResonanceCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.OriginalResonanceState;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.ResonanceDtos.AmplifyLevelCostDto;
import com.academy.arena.dto.ResonanceDtos.CandidateHeroDto;
import com.academy.arena.dto.ResonanceDtos.CapRaiseDto;
import com.academy.arena.dto.ResonanceDtos.EquipInheritChildDto;
import com.academy.arena.dto.ResonanceDtos.EquipInheritGroupDto;
import com.academy.arena.dto.ResonanceDtos.InheritHeroBriefDto;
import com.academy.arena.dto.ResonanceDtos.PillarHeroDto;
import com.academy.arena.dto.ResonanceDtos.RemoveSlotPreviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceEquipOverviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceHistoryDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceHistoryHeroDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceOverviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceSlotDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.OriginalResonanceStateRepository;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.BeanUtils;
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
 *   <li>Tab 1 — Cấp Cộng Hưởng ({@code TAB_Resonance} 35 ô, ô 1 miễn phí, ô sau mở bằng Đá Cộng Hưởng 1014, CD 24h & xóa CD 100 KC).</li>
 *   <li>Tăng Biên Độ Cộng Hưởng ({@code TAB_ResonanceLevel} 340..440, {@code TAB_ResonanceStar} 12★..23★, mở khóa ở Lv.140 + 6 trụ 13★ Lv.340, chuyển 6 trụ thành 6 ô thưởng #36..#41).</li>
 *   <li>Tab 2 — Kế Thừa Trang Bị ({@code TAB_ResonanceEquipopen} 6 Cha × 3 Con, {@code TAB_ResonanceEquip} lọc phẩm chất Đỏ 3★ / Hoàn Mỹ 3★ / Ấn V / Thiên Phú Cao Cấp).
 *       Con dùng toàn bộ Trang bị, Phụ Linh, Ấn Ký, Thiên Phú, Bảo Khí, Thẻ Tarot, Máy Dẫn Lực của Cha; riêng từng ô Ấn Ký / Thiên Phú / Bảo Khí
 *       có thể chuyển về đồ của mình. Khác nghề thì đổi loại theo {@code TAB_ResonanceSkill} / {@code TAB_ResonanceAtt}.</li>
 * </ul>
 */
@Service
public class ResonanceService {

    public static final int PILLAR_COUNT = OriginalResonanceCatalog.PILLAR_COUNT;
    public static final int MAX_SLOTS = OriginalResonanceCatalog.MAX_BASE_SLOTS;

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
    private OriginalC10Catalog c10Catalog;
    private FormationSlotRepository formationRepo;
    private OriginalModeLineupRepository modeLineupRepo;
    private OriginalSupportStateRepository supportStateRepo;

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

    @Autowired(required = false)
    public void setInheritanceDependencies(
            OriginalC10Catalog c10Catalog,
            FormationSlotRepository formationRepo,
            OriginalModeLineupRepository modeLineupRepo,
            OriginalSupportStateRepository supportStateRepo) {
        this.c10Catalog = c10Catalog;
        this.formationRepo = formationRepo;
        this.modeLineupRepo = modeLineupRepo;
        this.supportStateRepo = supportStateRepo;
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
        int unlockedSlots = resolveUnlockedSlots(player, state);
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

    /** RESONATE_OPENBOX: mở ô kế tiếp bằng Đá Cộng Hưởng (1014) theo TAB_Resonance.u_ClearKey, tối đa 35 ô. */
    @Transactional
    public ResonanceOverviewDto unlockNextSlot() {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceState state = getOrCreateState(player.getId());
        int unlocked = resolveUnlockedSlots(player, state);
        if (unlocked >= MAX_SLOTS) {
            throw new IllegalStateException("Đã mở khóa tối đa " + MAX_SLOTS + " ô Cộng Hưởng.");
        }
        int nextOneBased = unlocked + 1;
        int stoneCost = resonanceCatalog.getSlotStoneCost(nextOneBased);
        long owned = getItemCount(player.getId(), OriginalResonanceCatalog.ITEM_RESONANCE_STONE);
        if (owned < stoneCost) {
            throw new IllegalStateException("Không đủ Đá Cộng Hưởng (cần " + stoneCost + ", hiện có " + owned + ").");
        }
        consumeItem(player.getId(), OriginalResonanceCatalog.ITEM_RESONANCE_STONE, stoneCost);
        player.setResonanceExtraSlots(player.getResonanceExtraSlots() + 1);
        playerRepo.save(player);
        return buildAndSync(player, "Đã mở ô Cộng Hưởng #" + nextOneBased + "!");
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
        state.setTowerHistoryJson("[]");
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
        int currentLv = Math.max(OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL, state.getAmplifiedLevel());
        int maxLv = maxAmplifiedLevel(state);
        if (currentLv >= OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL) {
            throw new IllegalStateException("Tháp Cộng Hưởng đã đạt giới hạn tối đa Lv."
                    + OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL + ".");
        }
        if (currentLv >= maxLv) {
            throw new IllegalStateException("Đã chạm cực hạn hiện tại (Lv." + maxLv
                    + "). Hãy đặt thêm anh hùng 12★ trở lên vào Tháp để tăng giới hạn.");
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

    /** RESONATE_HISTORY / UIResonanceIncrease: anh hùng 12★+ từng ở trong Tháp và phần tăng cực hạn (TAB_Describe 3936, 3938). */
    @Transactional
    public ResonanceHistoryDto getHistory() {
        PlayerProfile player = lockDefaultPlayer();
        OriginalResonanceState state = getOrCreateState(player.getId());
        syncTowerHistory(player.getId(), state);

        int count12 = 0;
        int count13Plus = 0;
        int count18Plus = 0;
        int count23 = 0;
        List<ResonanceHistoryHeroDto> list = new ArrayList<>();
        for (TowerRecord r : parseTowerHistory(state).values()) {
            int bonus = resonanceCatalog.getStarMaxLevelBonus(r.star);
            if (bonus <= 0) continue;
            if (r.star == 12) count12++;
            else if (r.star >= 23) count23++;
            else if (r.star >= 18) count18Plus++;
            else count13Plus++;
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(r.heroId);
            list.add(new ResonanceHistoryHeroDto(
                    r.instanceId, r.heroId, base.name(), heroCatalog.getHero(r.heroId).path("modelId").asText(""),
                    base.race(), r.star, Math.max(1, r.lv), bonus
            ));
        }
        list.sort(Comparator.comparingInt(ResonanceHistoryHeroDto::stars).reversed()
                .thenComparing(Comparator.comparingInt(ResonanceHistoryHeroDto::level).reversed()));
        int curLv = state.isAmplified()
                ? Math.max(OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL, state.getAmplifiedLevel())
                : getEffectiveResonanceLevel(player.getId());
        return new ResonanceHistoryDto(
                state.isAmplified(), curLv, maxAmplifiedLevel(state), OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL,
                count12, count13Plus, count18Plus, count23,
                list.stream().mapToInt(ResonanceHistoryHeroDto::capBonus).sum(), List.copyOf(list)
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
    public ResonanceEquipOverviewDto assignEquipChild(int position, int childIndex, long instanceId, boolean unload) {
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
        List<String> lineups = lineupsSharedWithChain(player.getId(), g, hero.getId(), false);
        if (!lineups.isEmpty()) {
            if (!unload) {
                throw new IllegalStateException("Anh hùng đang ra trận cùng chuỗi kế thừa này: " + String.join(", ", lineups) + ".");
            }
            lineupsSharedWithChain(player.getId(), g, hero.getId(), true);
        }
        slot.childHeroId = hero.getId();
        slot.runeOwn = 0;
        slot.talentOwn = 0;
        slot.treasureOwn = 0;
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

    /** UISureAgainUnloads.checkIsLineBase: các đội hình đơn mà tướng sắp nhận kế thừa đang ra trận cùng chuỗi. */
    @Transactional(readOnly = true)
    public List<String> checkChildLineups(int position, long instanceId) {
        resonanceCatalog.getParentOpenLevel(position);
        long playerId = bootstrapService.getOrCreateDefaultPlayer().getId();
        OriginalResonanceState state = findStateReadOnly(playerId);
        return state == null ? List.of() : lineupsSharedWithChain(playerId, parseEquipState(state).group(position), instanceId, false);
    }

    /** RESONATE_CHANGE: chuyển một ô Ấn Ký / Thiên Phú / Bảo Khí giữa kế thừa và đồ của bản thân (Luật 108 #5). */
    @Transactional
    public ResonanceEquipOverviewDto toggleEquipChildInheritance(int position, int childIndex, InheritKind kind, int slotNumber, boolean own) {
        PlayerProfile player = lockDefaultPlayer();
        resonanceCatalog.getChildOpenRule(position, childIndex);
        if (slotNumber < 1 || slotNumber > kind.slots) {
            throw new IllegalArgumentException("Ô kế thừa không hợp lệ: " + slotNumber);
        }
        OriginalResonanceState state = getOrCreateState(player.getId());
        EquipState eqState = parseEquipState(state);
        EquipChildSlot slot = eqState.group(position).child(childIndex);
        if (slot.childHeroId == null) {
            throw new IllegalStateException("Ô kế thừa chưa có anh hùng.");
        }
        int bit = 1 << (slotNumber - 1);
        switch (kind) {
            case RUNE -> slot.runeOwn = own ? slot.runeOwn | bit : slot.runeOwn & ~bit;
            case TALENT -> slot.talentOwn = own ? slot.talentOwn | bit : slot.talentOwn & ~bit;
            case TREASURE -> slot.treasureOwn = own ? slot.treasureOwn | bit : slot.treasureOwn & ~bit;
        }
        saveEquipState(state, eqState);
        return buildEquipOverview(player, null);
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

    /** Ba nhóm chuyển được từng ô trong UIResonanceShow, kèm số ô. */
    public enum InheritKind {
        RUNE(2), TALENT(3), TREASURE(4);

        private final int slots;

        InheritKind(int slots) {
            this.slots = slots;
        }
    }

    /** Tướng Con: tướng Cha và các ô đang dùng đồ của mình (bit 0 = ô 1). Trang bị, Phụ Linh, Thẻ Tarot, Máy Dẫn Lực luôn theo Cha. */
    public record InheritLink(long parentHeroId, int runeOwn, int talentOwn, int treasureOwn) {
        /** Ô đang kế thừa, tức là bị khóa ở màn chi tiết tướng. slotIndex tính từ 0. */
        public boolean inherits(InheritKind kind, int slotIndex) {
            int own = switch (kind) {
                case RUNE -> runeOwn;
                case TALENT -> talentOwn;
                case TREASURE -> treasureOwn;
            };
            return (own & (1 << slotIndex)) == 0;
        }
    }

    /** null nếu tướng không nhận kế thừa. */
    @Transactional(readOnly = true)
    public InheritLink findInheritLink(long playerId, long heroInstanceId) {
        OriginalResonanceState state = findStateReadOnly(playerId);
        if (state == null) return null;
        for (EquipGroup g : parseEquipState(state).groups) {
            if (g.parentHeroId == null) continue;
            for (EquipChildSlot c : g.children) {
                if (Objects.equals(c.childHeroId, heroInstanceId)) {
                    return new InheritLink(g.parentHeroId, c.runeOwn, c.talentOwn, c.treasureOwn);
                }
            }
        }
        return null;
    }

    /** Đồ tướng thật sự dùng; link = null nếu tướng không nhận kế thừa (đồ giữ nguyên). */
    public record EffectiveLoadout(
            List<OriginalEquipmentInstance> equipments,
            List<TalentItemInstance> talents,
            List<SigilInstance> sigils,
            List<RelicInstance> relics,
            InheritLink link
    ) { }

    /**
     * I2 & I3 (Luật 108): thay đồ của tướng Con bằng đồ đạt phẩm chất của tướng Cha, từng ô một.
     * Khác nghề (Vật Công ↔ Pháp Công) thì đổi loại Ấn Ký, Thiên Phú, thuộc tính Bảo Khí. Bản đã đổi loại là bản sao, không được lưu xuống DB.
     */
    @Transactional(readOnly = true)
    public EffectiveLoadout resolveEffectiveLoadout(
            long playerId,
            long heroInstanceId,
            List<OriginalEquipmentInstance> ownEqs,
            List<TalentItemInstance> ownTalents,
            List<SigilInstance> ownSigils,
            List<RelicInstance> ownRelics) {
        InheritLink link = findInheritLink(playerId, heroInstanceId);
        OriginalHeroInstance child = link == null ? null : heroRepo.findByIdAndPlayerId(heroInstanceId, playerId).orElse(null);
        OriginalHeroInstance parent = child == null ? null : heroRepo.findByIdAndPlayerId(link.parentHeroId(), playerId).orElse(null);
        if (parent == null) {
            return new EffectiveLoadout(ownEqs, ownTalents, ownSigils, ownRelics, null);
        }
        long parentId = parent.getId();
        OriginalHeroBaseProfile childBase = sourceCatalog.getBaseProfile(child.getOriginalHeroId());
        int from = sourceCatalog.getBaseProfile(parent.getOriginalHeroId()).type();
        int to = childBase.type();

        List<OriginalEquipmentInstance> eqs = equipRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)
                .stream().filter(eq -> isQualifyingEquipment(equipmentCatalog.get(eq.getConfigId()))).toList();

        List<SigilInstance> sigils = new ArrayList<>();
        for (SigilInstance s : ownSigils) {
            if (!link.inherits(InheritKind.RUNE, slotOf(s.getEquippedSlotIndex()))) sigils.add(s);
        }
        for (SigilInstance s : sigilRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)) {
            int i = slotOf(s.getEquippedSlotIndex());
            if (!link.inherits(InheritKind.RUNE, i) || !isQualifyingSigil(s) || i >= childBase.runeSlots().size()) continue;
            OriginalHeroBaseProfile.RuneSlot rule = childBase.runeSlots().get(i);
            if (child.getLevel() >= rule.requiredHeroLevel() && child.getStars() >= rule.requiredHeroStars()) {
                sigils.add(convertSigil(s, from, to));
            }
        }

        List<TalentItemInstance> talents = new ArrayList<>();
        for (TalentItemInstance t : ownTalents) {
            if (!link.inherits(InheritKind.TALENT, slotOf(t.getEquippedSlotIndex()))) talents.add(t);
        }
        for (TalentItemInstance t : talentRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, parentId)) {
            int i = slotOf(t.getEquippedSlotIndex());
            if (link.inherits(InheritKind.TALENT, i) && isQualifyingTalent(t) && i < childBase.talentSlots().size()
                    && child.getStars() >= childBase.talentSlots().get(i).requiredHeroStars()) {
                talents.add(convertTalent(t, from, to));
            }
        }

        List<RelicInstance> relics = new ArrayList<>();
        for (RelicInstance r : ownRelics) {
            if (!link.inherits(InheritKind.TREASURE, relicSlot(r))) relics.add(r);
        }
        for (RelicInstance r : relicRepo.findByPlayerIdAndEquippedOriginalHeroInstanceId(playerId, parentId)) {
            if (link.inherits(InheritKind.TREASURE, relicSlot(r)) && isQualifyingRelic(r)) relics.add(convertRelic(r, from, to));
        }
        return new EffectiveLoadout(eqs, talents, sigils, relics, link);
    }

    private static int slotOf(Integer slotIndex) {
        return slotIndex == null ? 0 : slotIndex;
    }

    private static int relicSlot(RelicInstance r) {
        return OriginalC10Catalog.mapSlotTypeToApkPosition(r.getSlotType()) - 1;
    }

    /** TAB_ResonanceSkill: nhóm kỹ năng = mã chip gốc bỏ tiền tố 1.000.000. */
    private TalentCode convertCode(TalentCode code, int from, int to) {
        if (code == null) return null;
        int group = resonanceCatalog.convertSkillGroup(from, to, code.getOriginalChipId() - 990_000);
        for (TalentCode c : TalentCode.values()) {
            if (c.getOriginalChipId() - 990_000 == group) return c;
        }
        return code;
    }

    private TalentItemInstance convertTalent(TalentItemInstance t, int from, int to) {
        TalentCode code = convertCode(t.getTalentCode(), from, to);
        if (code == t.getTalentCode()) return t;
        TalentItemInstance copy = new TalentItemInstance();
        BeanUtils.copyProperties(t, copy);
        copy.setTalentCode(code);
        return copy;
    }

    private SigilInstance convertSigil(SigilInstance s, int from, int to) {
        TalentCode c1 = convertCode(s.getSkill1Code(), from, to);
        TalentCode c2 = convertCode(s.getSkill2Code(), from, to);
        if (c1 == s.getSkill1Code() && c2 == s.getSkill2Code()) return s;
        SigilInstance copy = new SigilInstance();
        BeanUtils.copyProperties(s, copy);
        copy.setRefineLevel(s.getRefineLevel()); // getter int, setter Integer nên BeanUtils bỏ qua
        copy.setSkill1Code(c1);
        copy.setSkill2Code(c2);
        return copy;
    }

    /** TAB_ResonanceAtt: 14 ↔ 15. Bảo Khí đã có sẵn thuộc tính đích thì không cộng dồn, chỉ giữ dòng cao hơn. */
    private RelicInstance convertRelic(RelicInstance r, int from, int to) {
        OriginalC10Catalog.TreasureDef def = c10Catalog == null ? null : c10Catalog.resolveTreasure(r);
        if (def == null) return r;
        List<OriginalC10Catalog.TreasureProp> props = new ArrayList<>(c10Catalog.propsOf(r, def));
        boolean changed = false;
        for (int i = 0; i < props.size(); i++) {
            OriginalC10Catalog.TreasureProp p = props.get(i);
            int att = c10Catalog.getRandomAtt(p.id()).attType();
            int want = resonanceCatalog.convertAttribute(from, to, att);
            if (want == att) continue;
            int same = -1;
            for (int j = 0; j < props.size(); j++) {
                if (c10Catalog.getRandomAtt(props.get(j).id()).attType() == want) same = j;
            }
            if (same >= 0) {
                OriginalC10Catalog.TreasureProp o = props.get(same);
                if (p.value() <= o.value()) continue;
                props.set(same, new OriginalC10Catalog.TreasureProp(o.id(), p.value(), o.wash()));
            } else {
                int target = c10Catalog.getRandomAtts().stream()
                        .filter(a -> a.attType() == want && a.id() / 100 == p.id() / 100)
                        .mapToInt(OriginalC10Catalog.TreasureRandomAttDef::id).findFirst().orElse(p.id());
                props.set(i, new OriginalC10Catalog.TreasureProp(target, p.value(), p.wash()));
            }
            changed = true;
        }
        if (!changed) return r;
        RelicInstance copy = new RelicInstance();
        BeanUtils.copyProperties(r, copy);
        copy.setProps(OriginalC10Catalog.formatProps(props));
        return copy;
    }

    /** Tên các đội hình đơn có cả heroId lẫn một tướng khác trong chuỗi; unload = true thì gỡ heroId khỏi các đội đó. */
    private List<String> lineupsSharedWithChain(long playerId, EquipGroup g, long heroId, boolean unload) {
        Set<Long> chain = new HashSet<>();
        if (g.parentHeroId != null) chain.add(g.parentHeroId);
        g.children.forEach(c -> { if (c.childHeroId != null) chain.add(c.childHeroId); });
        chain.remove(heroId);
        List<String> names = new ArrayList<>();
        if (chain.isEmpty()) return names;

        if (formationRepo != null) {
            List<FormationSlot> slots = formationRepo.findByPlayerIdOrderBySlotIndexAsc(playerId);
            OriginalSupportState support = supportStateRepo == null ? null : supportStateRepo.findByPlayerId(playerId).orElse(null);
            List<Long> ids = new ArrayList<>(slots.stream().map(FormationSlot::getOriginalHeroInstanceId).filter(Objects::nonNull).toList());
            if (support != null && support.getReliefOriginalHeroInstanceId() != null) ids.add(support.getReliefOriginalHeroInstanceId());
            if (ids.contains(heroId) && ids.stream().anyMatch(chain::contains)) {
                names.add(OriginalLineupType.LEVEL.getDisplayName());
                if (unload) {
                    for (FormationSlot s : slots) {
                        if (Objects.equals(s.getOriginalHeroInstanceId(), heroId)) {
                            s.setOriginalHeroInstanceId(null);
                            formationRepo.save(s);
                        }
                    }
                    if (support != null && Objects.equals(support.getReliefOriginalHeroInstanceId(), heroId)) {
                        support.setReliefOriginalHeroInstanceId(null);
                        supportStateRepo.save(support);
                    }
                }
            }
        }
        if (modeLineupRepo != null) {
            for (OriginalModeLineup l : modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId)) {
                if (l.getLineupType() == OriginalLineupType.LEVEL.getCode()
                        || OriginalResonanceCatalog.lineupAllowsChain(l.getLineupType())) continue;
                List<Long> ids = new ArrayList<>();
                for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) ids.add(l.getSlotInstanceId(i));
                ids.add(l.getReliefInstanceId());
                if (!ids.contains(heroId) || ids.stream().noneMatch(chain::contains)) continue;
                names.add(OriginalLineupType.fromCode(l.getLineupType()).getDisplayName());
                if (unload) {
                    for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
                        if (Objects.equals(l.getSlotInstanceId(i), heroId)) l.setSlotInstanceId(i, null);
                    }
                    if (Objects.equals(l.getReliefInstanceId(), heroId)) l.setReliefInstanceId(null);
                    modeLineupRepo.save(l);
                }
            }
        }
        return names;
    }

    // -------- Lịch sử Tháp (cực hạn Tăng Biên Độ)

    /** Bản ghi một anh hùng 12★+ từng ở trong Tháp sau khi Tăng Biên Độ. */
    private static final class TowerRecord {
        public long instanceId;
        public long heroId;
        public int star;
        public int lv;
    }

    private Map<Long, TowerRecord> parseTowerHistory(OriginalResonanceState state) {
        Map<Long, TowerRecord> out = new LinkedHashMap<>();
        if (state == null || state.getTowerHistoryJson() == null) return out;
        try {
            for (TowerRecord r : objectMapper.readValue(state.getTowerHistoryJson(), TowerRecord[].class)) out.put(r.instanceId, r);
        } catch (Exception ignored) { }
        return out;
    }

    /** Ghi thêm tướng 12★+ đang ở trong Tháp. Tháp đã Tăng Biên Độ từ trước khi có lịch sử: tính cả tướng đang sở hữu như cách cũ. */
    private void syncTowerHistory(long playerId, OriginalResonanceState state) {
        if (!state.isAmplified()) return;
        Map<Long, TowerRecord> history = parseTowerHistory(state);
        boolean legacy = state.getTowerHistoryJson() == null;
        Set<Long> inTower = new HashSet<>();
        for (ResonanceSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) inTower.add(s.getOriginalHeroInstanceId());
        boolean changed = legacy;
        for (OriginalHeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (resonanceCatalog.getStarMaxLevelBonus(h.getStars()) <= 0 || !(legacy || inTower.contains(h.getId()))) continue;
            TowerRecord r = history.get(h.getId());
            if (r != null && r.star >= h.getStars() && r.lv == h.getLevel()) continue;
            if (r == null) {
                r = new TowerRecord();
                r.instanceId = h.getId();
                history.put(h.getId(), r);
            }
            r.heroId = h.getOriginalHeroId();
            r.star = Math.max(r.star, h.getStars());
            r.lv = h.getLevel();
            changed = true;
        }
        if (!changed) return;
        try {
            state.setTowerHistoryJson(objectMapper.writeValueAsString(history.values()));
        } catch (com.fasterxml.jackson.core.JsonProcessingException e) {
            throw new IllegalStateException("Không lưu được lịch sử Tháp Cộng Hưởng.", e);
        }
        saveState(state);
    }

    private int maxAmplifiedLevel(OriginalResonanceState state) {
        int bonus = parseTowerHistory(state).values().stream().mapToInt(r -> resonanceCatalog.getStarMaxLevelBonus(r.star)).sum();
        return Math.max(state == null ? 0 : state.getAmplifiedLevel(), Math.min(
                OriginalResonanceCatalog.AMPLIFY_ABSOLUTE_MAX_LEVEL, OriginalResonanceCatalog.AMPLIFY_BASE_LEVEL + bonus));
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

        CapRaiseDto capRaise = null;
        if (state.isAmplified()) {
            Map<Long, TowerRecord> before = parseTowerHistory(state);
            int oldMax = maxAmplifiedLevel(state);
            syncTowerHistory(player.getId(), state);
            int newMax = maxAmplifiedLevel(state);
            if (!before.isEmpty() && newMax > oldMax) {
                List<TowerRecord> added = parseTowerHistory(state).values().stream()
                        .filter(r -> !before.containsKey(r.instanceId) || before.get(r.instanceId).star < r.star).toList();
                capRaise = new CapRaiseDto(oldMax, newMax, (int) added.stream().filter(r -> r.star == 12).count(),
                        (int) added.stream().filter(r -> r.star >= 13).count());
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

        int unlockedSlots = resolveUnlockedSlots(player, state);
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
        int maxAmplifiedLv = maxAmplifiedLevel(state);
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
                hasRedDot,
                capRaise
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
                        c.runeOwn,
                        c.talentOwn,
                        c.treasureOwn,
                        canUnlockNow
                ));
            }
            groupDtos.add(new EquipInheritGroupDto(pos, parentOpenLv, parentLvMet, parentBrief, List.copyOf(childDtos)));
        }

        // UIResonanceHeroSelect: chọn Cha thì ẩn tướng đang là Con và khóa tướng đang là Cha; chọn Con thì ngược lại
        Set<Long> parentIds = new HashSet<>();
        Set<Long> childIds = new HashSet<>();
        for (EquipGroup g : eqState.groups) {
            if (g.parentHeroId != null) parentIds.add(g.parentHeroId);
            g.children.forEach(c -> { if (c.childHeroId != null) childIds.add(c.childHeroId); });
        }
        List<CandidateHeroDto> parentCands = new ArrayList<>();
        List<CandidateHeroDto> childCands = new ArrayList<>();
        for (OriginalHeroInstance h : allOwned) {
            boolean isParent = parentIds.contains(h.getId());
            boolean isChild = childIds.contains(h.getId());
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            if (!isChild && h.getStars() >= OriginalResonanceCatalog.EQUIP_PARENT_MIN_STAR) parentCands.add(candidate(h, base, isParent));
            if (!isParent && h.getStars() >= OriginalResonanceCatalog.EQUIP_CHILD_MIN_STAR) childCands.add(candidate(h, base, isChild));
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

    private CandidateHeroDto candidate(OriginalHeroInstance h, OriginalHeroBaseProfile base, boolean locked) {
        return new CandidateHeroDto(h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                base.race(), Math.max(1, h.getLevel()), Math.max(1, h.getStars()), locked);
    }

    private InheritHeroBriefDto toInheritBrief(long playerId, OriginalHeroInstance hero) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return new InheritHeroBriefDto(
                hero.getId(), hero.getOriginalHeroId(), base.name(), resolveModelId(hero),
                base.race(), base.type(), Math.max(1, hero.getLevel()), Math.max(1, hero.getStars()));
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

    /** TAB_ResonanceEquip[3] = {5, 0}: Ấn Ký V (Đỏ, TAB_Item 1401105 Quality 5) trở lên. */
    public static boolean isQualifyingSigil(SigilInstance sigil) {
        return sigil != null && sigil.getGrade() != null && sigil.getGrade().getTier() >= SigilGrade.RED.getTier();
    }

    /** TAB_ResonanceEquip[4] = {4, 0}: Thiên Phú Cao Cấp (grade >= 3) trở lên. */
    public static boolean isQualifyingTalent(TalentItemInstance talent) {
        return talent != null && talent.getGrade() >= 3;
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

    private static int resolveUnlockedSlots(PlayerProfile player, OriginalResonanceState state) {
        // Trạng thái có từ trước (null) đã được mở sẵn 6 ô: giữ nguyên, không thu lại
        int base = state.getBaseSlots() == null ? OriginalResonanceCatalog.LEGACY_BASE_SLOTS : state.getBaseSlots();
        return Math.min(MAX_SLOTS, base + Math.max(0, player.getResonanceExtraSlots()));
    }

    private PlayerProfile lockDefaultPlayer() {
        return bootstrapService.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalResonanceState getOrCreateState(long playerId) {
        if (stateRepo == null) return new OriginalResonanceState(playerId);
        return stateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalResonanceState created = new OriginalResonanceState(playerId);
            // TAB_Resonance[1] không tốn Đá Cộng Hưởng: tài khoản mới có sẵn đúng 1 ô
            if (slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId).isEmpty()) {
                created.setBaseSlots(OriginalResonanceCatalog.FREE_SLOTS);
            }
            return stateRepo.save(created);
        });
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
        /** Bit 0 = ô 1; bit bật = ô dùng đồ của bản thân (resonate_pb: Rune / Fixed_skill / Treasure). */
        public int runeOwn;
        public int talentOwn;
        public int treasureOwn;

        /** Dữ liệu cũ lưu một công tắc cho cả nhóm. */
        public void setInheritRune(boolean on) { if (!on) runeOwn = (1 << InheritKind.RUNE.slots) - 1; }
        public void setInheritTalent(boolean on) { if (!on) talentOwn = (1 << InheritKind.TALENT.slots) - 1; }
        public void setInheritTreasure(boolean on) { if (!on) treasureOwn = (1 << InheritKind.TREASURE.slots) - 1; }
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
