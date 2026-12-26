package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalEquipCompCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog.EquipmentItem;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.OriginalEquipComposeLog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.C10CatalogSummaryDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipAutoComposeItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipAutoComposePreviewDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipCompRecipeDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipComposeLogDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipComposeLogItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSmeltResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSuiteBonusDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSynthesizeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipmentSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalEquipmentItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalHeroLoadoutDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicCostDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicDetailDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicExchangeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicExchangeTargetDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicFodderDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicPropDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicSellResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicSuitLineDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicSynthesizeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicWashResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneItemBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneRefineCostItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneRefinePreviewDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneRefineResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentBagBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentForgetResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentUpgradeResultDto;
import com.academy.arena.repository.OriginalEquipComposeLogRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import org.springframework.http.HttpStatus;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;

/**
 * Quản lý toàn bộ trang bị canonical cho OriginalHeroInstance:
 * - GĐ 3.5: Kho đồ theo TAB_Item.configId (69 cấu hình 4001..4004) & mặc/tháo/mặc nhanh/cường hóa.
 * - GĐ 3.6: Ấn Ký (Rune) theo đúng điều kiện cấp/sao của TAB_Hero.u_Rune.
 * - GĐ 3.7: Thiên Phú (3 ô) & Bảo Khí (4 ô + kích hoạt hiệu ứng bộ 2/4 món).
 */
@Service
public class OriginalHeroLoadoutService {

    private static final int DEFAULT_FORGET_COST_ITEM_ID = OriginalRewardService.DIAMOND;
    private static final long DEFAULT_FORGET_COST_AMOUNT = 50L;
    private static final int REFINE_STONE_ITEM_ID = 1057;
    private static final int MAX_ENHANCE_LEVEL = 20;

    private record LearnUpgradeSpec(int chipNeed, int matItemId, long matNeed) { }
    private record LearnForgetSpec(int costItemId, long costAmount, int refundItemId, long refundAmount) { }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final OriginalEquipmentInstanceRepository equipRepo;
    private final SigilRepository sigilRepo;
    private final TalentItemRepository talentRepo;
    private final RelicRepository relicRepo;

    public OriginalHeroLoadoutService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalEquipmentCatalog equipmentCatalog,
            OriginalEquipmentInstanceRepository equipRepo,
            SigilRepository sigilRepo,
            TalentItemRepository talentRepo,
            RelicRepository relicRepo) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.sourceCatalog = sourceCatalog;
        this.equipmentCatalog = equipmentCatalog;
        this.equipRepo = equipRepo;
        this.sigilRepo = sigilRepo;
        this.talentRepo = talentRepo;
        this.relicRepo = relicRepo;
    }

    private OriginalMissionService missionService;
    private OriginalC10Catalog c10Catalog;
    private OriginalEquipCompCatalog equipCompCatalog;
    private OriginalRewardService rewardService;
    private OriginalRisksService originalRisksService;
    private com.academy.arena.domain.catalog.OriginalItemCatalog itemCatalog;
    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setItemCatalog(com.academy.arena.domain.catalog.OriginalItemCatalog itemCatalog) {
        this.itemCatalog = itemCatalog;
    }
    private OriginalEquipComposeLogRepository equipComposeLogRepo;

    @Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }
    private ObjectMapper objectMapper;

    @Autowired(required = false)
    public void setOriginalRisksService(OriginalRisksService originalRisksService) {
        this.originalRisksService = originalRisksService;
    }

    @Autowired(required = false)
    public void setEquipComposeLogDeps(OriginalEquipComposeLogRepository repo, ObjectMapper objectMapper) {
        this.equipComposeLogRepo = repo;
        this.objectMapper = objectMapper;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setC10Catalog(OriginalC10Catalog c10Catalog) {
        this.c10Catalog = c10Catalog;
    }

    @Autowired(required = false)
    public void setEquipCompCatalog(OriginalEquipCompCatalog equipCompCatalog) {
        this.equipCompCatalog = equipCompCatalog;
    }

    @Autowired(required = false)
    public void setRewardService(OriginalRewardService rewardService) {
        this.rewardService = rewardService;
    }

    // ------------------------------------------------------------------ Kho trang bị canonical (TAB_Item)

    @Transactional
    public List<OriginalEquipmentItemDto> getEquipmentInventory() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        return equipRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .map(this::toEquipDto)
                .toList();
    }

    @Transactional
    public OriginalEquipmentItemDto craftEquipment(int configId) {
        EquipmentItem def = equipmentCatalog.get(configId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        long goldCost = Math.max(1_000L, (long) def.sellPrice() * 4L);
        if (p.getGold() < goldCost) {
            throw new IllegalStateException("Không đủ Vàng để chế tạo " + def.name() + " (cần " + goldCost + ").");
        }
        p.setGold(p.getGold() - goldCost);
        playerRepo.save(p);

        OriginalEquipmentInstance inst = new OriginalEquipmentInstance();
        inst.setPlayerId(p.getId());
        inst.setConfigId(configId);
        inst.setEnhanceLevel(0);
        inst = equipRepo.save(inst);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_CRAFT_EQUIP, 1);
        }
        return toEquipDto(inst);
    }

    @Transactional
    public OriginalEquipmentItemDto enhanceEquipment(long equipmentId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalEquipmentInstance inst = equipRepo.findByIdAndPlayerId(equipmentId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy trang bị."));
        if (inst.getEnhanceLevel() >= MAX_ENHANCE_LEVEL) {
            throw new IllegalStateException("Trang bị đã đạt cấp cường hóa tối đa (" + MAX_ENHANCE_LEVEL + ").");
        }
        long goldCost = 500L * (inst.getEnhanceLevel() + 1L);
        if (p.getGold() < goldCost) {
            throw new IllegalStateException("Không đủ Vàng cường hóa (cần " + goldCost + ").");
        }
        p.setGold(p.getGold() - goldCost);
        inst.setEnhanceLevel(inst.getEnhanceLevel() + 1);
        playerRepo.save(p);
        return toEquipDto(equipRepo.save(inst));
    }

    // ------------------------------------------------------------------ Tổng quan Loadout của 1 OriginalHeroInstance

    @Transactional
    public OriginalHeroLoadoutDto getLoadout(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        return buildLoadout(p.getId(), hero);
    }

    // ------------------------------------------------------------------ Trang bị 4 ô (TAB_Hero.u_Equip)

    @Transactional
    public OriginalHeroLoadoutDto equipEquipment(long instanceId, int slotIndex, long equipmentId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, null, 0);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        if (slotIndex < 0 || slotIndex >= base.equipmentTypes().size()) {
            throw new IllegalArgumentException("Ô trang bị không hợp lệ: " + slotIndex);
        }
        int expectedType = base.equipmentTypes().get(slotIndex);

        OriginalEquipmentInstance item = equipRepo.findByIdAndPlayerId(equipmentId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy trang bị."));
        EquipmentItem def = equipmentCatalog.get(item.getConfigId());
        if (def.itemType() != expectedType) {
            throw new IllegalStateException("Trang bị loại " + def.itemType() + " không khớp ô " + slotIndex + " (cần " + expectedType + ").");
        }
        if (item.getEquippedOriginalHeroInstanceId() != null
                && !Objects.equals(item.getEquippedOriginalHeroInstanceId(), hero.getId())) {
            throw new IllegalStateException("Trang bị đang được tướng khác mặc.");
        }

        equipRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    if (!Objects.equals(prev.getId(), item.getId())) {
                        prev.setEquippedOriginalHeroInstanceId(null);
                        prev.setEquippedSlotIndex(null);
                        equipRepo.save(prev);
                    }
                });

        item.setEquippedOriginalHeroInstanceId(hero.getId());
        item.setEquippedSlotIndex(slotIndex);
        equipRepo.save(item);
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto unequipEquipment(long instanceId, int slotIndex) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, null, 0);
        equipRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    prev.setEquippedOriginalHeroInstanceId(null);
                    prev.setEquippedSlotIndex(null);
                    equipRepo.save(prev);
                });
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto quickEquipEquipment(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, null, 0);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        List<OriginalEquipmentInstance> allItems = equipRepo.findByPlayerIdOrderByIdAsc(p.getId());

        for (int slot = 0; slot < base.equipmentTypes().size(); slot++) {
            int expectedType = base.equipmentTypes().get(slot);
            final int slotFinal = slot;
            OriginalEquipmentInstance current = allItems.stream()
                    .filter(i -> Objects.equals(i.getEquippedOriginalHeroInstanceId(), hero.getId())
                            && Objects.equals(i.getEquippedSlotIndex(), slotFinal))
                    .findFirst().orElse(null);

            OriginalEquipmentInstance best = allItems.stream()
                    .filter(i -> i.getEquippedOriginalHeroInstanceId() == null)
                    .filter(i -> equipmentCatalog.get(i.getConfigId()).itemType() == expectedType)
                    .max(Comparator.comparingInt((OriginalEquipmentInstance i) -> equipmentScore(i)))
                    .orElse(null);

            if (best != null && (current == null || equipmentScore(best) > equipmentScore(current))) {
                if (current != null) {
                    current.setEquippedOriginalHeroInstanceId(null);
                    current.setEquippedSlotIndex(null);
                    equipRepo.save(current);
                }
                best.setEquippedOriginalHeroInstanceId(hero.getId());
                best.setEquippedSlotIndex(slot);
                equipRepo.save(best);
            }
        }
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto unequipAllEquipment(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, null, 0);
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(p.getId(), hero.getId())) {
            eq.setEquippedOriginalHeroInstanceId(null);
            eq.setEquippedSlotIndex(null);
            equipRepo.save(eq);
        }
        return buildLoadout(p.getId(), hero);
    }

    // ------------------------------------------------------------------ Ấn Ký / Rune (TAB_Hero.u_Rune)

    @Transactional
    public OriginalHeroLoadoutDto equipRune(long instanceId, int slotIndex, long sigilId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, ResonanceService.InheritKind.RUNE, slotIndex);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        if (slotIndex < 0 || slotIndex >= base.runeSlots().size()) {
            throw new IllegalArgumentException("Ô Ấn Ký không hợp lệ: " + slotIndex);
        }
        OriginalHeroBaseProfile.RuneSlot rule = base.runeSlots().get(slotIndex);
        if (!isRuneSlotUnlocked(hero, rule)) {
            throw new IllegalStateException("Ô Ấn Ký " + (slotIndex + 1) + " yêu cầu cấp " + rule.requiredHeroLevel()
                    + " và " + rule.requiredHeroStars() + "★.");
        }
        SigilInstance sigil = sigilRepo.findByIdAndPlayerId(sigilId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Ấn Ký."));
        if (sigil.getEquippedHeroId() != null || (sigil.getEquippedOriginalHeroInstanceId() != null
                && !Objects.equals(sigil.getEquippedOriginalHeroInstanceId(), hero.getId()))) {
            throw new IllegalStateException("Ấn Ký này đang được tướng khác trang bị.");
        }

        sigilRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    prev.setEquippedOriginalHeroInstanceId(null);
                    prev.setEquippedSlotIndex(null);
                    sigilRepo.save(prev);
                });

        sigil.setEquippedOriginalHeroInstanceId(hero.getId());
        sigil.setEquippedSlotIndex(slotIndex);
        sigilRepo.save(sigil);
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto unequipRune(long instanceId, int slotIndex) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, ResonanceService.InheritKind.RUNE, slotIndex);
        sigilRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    prev.setEquippedOriginalHeroInstanceId(null);
                    prev.setEquippedSlotIndex(null);
                    sigilRepo.save(prev);
                });
        return buildLoadout(p.getId(), hero);
    }

    // ------------------------------------------------------------------ Thiên Phú (TAB_Hero.u_Talent + TAB_LearnSkill)

    @Transactional
    public OriginalHeroLoadoutDto equipTalent(long instanceId, int slotIndex, long talentItemId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, ResonanceService.InheritKind.TALENT, slotIndex);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        List<OriginalHeroBaseProfile.TalentSlot> slots = base.talentSlots();
        if (slots.isEmpty()) {
            throw new IllegalStateException("Anh hùng này chưa hỗ trợ hệ thống Thiên Phú (TAB_Hero.u_Talent trống).");
        }
        if (slotIndex < 0 || slotIndex >= slots.size()) {
            throw new IllegalArgumentException("Ô Thiên Phú không hợp lệ: " + slotIndex);
        }
        int reqStars = slots.get(slotIndex).requiredHeroStars();
        if (hero.getStars() < reqStars) {
            throw new IllegalStateException("Ô Thiên Phú " + (slotIndex + 1) + " mở ở " + reqStars + "★.");
        }
        TalentItemInstance item = talentRepo.findByIdAndPlayerId(talentItemId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy chip Thiên Phú."));
        if (item.getEquippedHeroId() != null || (item.getEquippedOriginalHeroInstanceId() != null
                && !Objects.equals(item.getEquippedOriginalHeroInstanceId(), hero.getId()))) {
            throw new IllegalStateException("Thiên Phú này đang được tướng khác trang bị.");
        }

        List<TalentItemInstance> equipped = talentRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(p.getId(), hero.getId());
        for (TalentItemInstance ex : equipped) {
            if (!ex.getId().equals(item.getId()) && !Objects.equals(ex.getEquippedSlotIndex(), slotIndex) && ex.getTalentCode() == item.getTalentCode()) {
                throw new IllegalStateException("Tướng đã trang bị Thiên Phú [" + item.getTalentCode().getDisplayName() + "] ở ô khác.");
            }
        }

        talentRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    prev.setEquippedOriginalHeroInstanceId(null);
                    prev.setEquippedSlotIndex(null);
                    talentRepo.save(prev);
                });

        item.setEquippedOriginalHeroInstanceId(hero.getId());
        item.setEquippedSlotIndex(slotIndex);
        talentRepo.save(item);
        return buildLoadout(p.getId(), hero);
    }

    /**
     * F10 — HERO_LEARN_UP (TAB_LearnSkill.u_NeedItem):
     * - Lv.1→2: 3 chip cùng loại bậc I + 10.000 Mảnh Ấn Ký (8028)
     * - Lv.2→3: 5 chip cùng loại bậc I + 20.000 Mảnh Ấn Ký (8028)
     * - Lv.3→4: 10 chip cùng loại bậc I + 100 Đá Tinh Luyện (1057)
     */
    @Transactional
    public TalentUpgradeResultDto upgradeTalent(long instanceId, int slotIndex) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, ResonanceService.InheritKind.TALENT, slotIndex);
        TalentItemInstance eq = talentRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .orElseThrow(() -> new IllegalStateException("Ô Thiên Phú " + (slotIndex + 1) + " đang trống."));

        int curGrade = Math.max(1, eq.getGrade());
        if (curGrade >= TalentCode.MAX_GRADE) {
            throw new IllegalStateException("Thiên Phú [" + eq.getTalentCode().getDisplayName() + "] đã đạt bậc tối đa (IV).");
        }
        int nextGrade = curGrade + 1;
        LearnUpgradeSpec spec = resolveLearnUpgradeSpec(eq.getTalentCode().getOriginalChipId(), nextGrade);

        List<TalentItemInstance> fodders = talentRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .filter(t -> TalentService.isUnequipped(t)
                        && t.getTalentCode() == eq.getTalentCode()
                        && t.getGrade() == 1
                        && !Objects.equals(t.getId(), eq.getId()))
                .toList();
        if (fodders.size() < spec.chipNeed()) {
            throw new IllegalStateException("Cần " + spec.chipNeed() + " chip ["
                    + eq.getTalentCode().getDisplayName() + " I] trong túi để thăng cấp (hiện có " + fodders.size() + ").");
        }

        if (spec.matNeed() > 0 && spec.matItemId() > 0) {
            if (spec.matItemId() == OriginalRewardService.SIGIL_SHARD) {
                if (p.getSigilShards() < spec.matNeed()) {
                    throw new IllegalStateException("Không đủ Mảnh Ấn Ký (cần " + spec.matNeed() + ", hiện có " + p.getSigilShards() + ").");
                }
                p.setSigilShards(p.getSigilShards() - spec.matNeed());
                playerRepo.save(p);
                if (rewardService != null) {
                    rewardService.syncSigilShardsStack(p.getId(), p.getSigilShards());
                }
            } else {
                long owned = rewardService != null ? rewardService.stackCount(p.getId(), spec.matItemId()) : 0L;
                if (owned < spec.matNeed()) {
                    throw new IllegalStateException("Không đủ " + materialLabel(spec.matItemId())
                            + " (cần " + spec.matNeed() + ", hiện có " + owned + ").");
                }
                if (rewardService != null) {
                    rewardService.addStack(p.getId(), spec.matItemId(), -spec.matNeed());
                }
            }
        }

        if (spec.chipNeed() > 0) {
            talentRepo.deleteAll(fodders.subList(0, spec.chipNeed()));
        }
        eq.setGrade(nextGrade);
        talentRepo.saveAndFlush(eq);

        OriginalHeroLoadoutDto loadout = buildLoadout(p.getId(), hero);
        return new TalentUpgradeResultDto(
                "Thăng cấp [" + eq.getTalentCode().getDisplayName() + "] lên " + TalentCode.gradeLabel(nextGrade) + " thành công!",
                loadout,
                nextGrade,
                spec.chipNeed(),
                spec.matItemId(),
                spec.matNeed()
        );
    }

    /**
     * F10 — HERO_LEARN_FORGET (TAB_LearnSkill.u_Cost & u_Forget):
     * - Tiêu hao 50 Kim Cương (8002), xóa kỹ năng đã lĩnh hội trên ô và hoàn trả vật liệu dưỡng (8028):
     *   Lv.1 → 1.250, Lv.2 → 11.000, Lv.3 → 32.250, Lv.4 → 84.000 Mảnh Ấn Ký.
     */
    @Transactional
    public TalentForgetResultDto forgetTalent(long instanceId, int slotIndex) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, ResonanceService.InheritKind.TALENT, slotIndex);
        TalentItemInstance eq = talentRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .orElseThrow(() -> new IllegalStateException("Ô Thiên Phú " + (slotIndex + 1) + " đang trống."));

        int curGrade = Math.max(1, Math.min(TalentCode.MAX_GRADE, eq.getGrade()));
        String talentName = eq.getTalentCode().getDisplayName();
        LearnForgetSpec spec = resolveLearnForgetSpec(eq.getTalentCode().getOriginalChipId(), curGrade);

        if (spec.costAmount() > 0) {
            if (spec.costItemId() == OriginalRewardService.DIAMOND) {
                if (p.getGems() < spec.costAmount()) {
                    throw new IllegalStateException("Không đủ Kim Cương để Quên kỹ năng (cần " + spec.costAmount() + " KC).");
                }
                p.setGems(p.getGems() - spec.costAmount());
            } else if (rewardService != null) {
                long owned = rewardService.stackCount(p.getId(), spec.costItemId());
                if (owned < spec.costAmount()) {
                    throw new IllegalStateException("Không đủ " + materialLabel(spec.costItemId())
                            + " để Quên kỹ năng (cần " + spec.costAmount() + ", hiện có " + owned + ").");
                }
                rewardService.addStack(p.getId(), spec.costItemId(), -spec.costAmount());
            }
        }

        talentRepo.delete(eq);
        talentRepo.flush();

        if (spec.refundAmount() > 0) {
            if (rewardService != null) {
                rewardService.grant(p, List.of(new OriginalDropService.ItemStack(spec.refundItemId(), spec.refundAmount())));
            } else if (spec.refundItemId() == OriginalRewardService.SIGIL_SHARD) {
                p.setSigilShards(p.getSigilShards() + spec.refundAmount());
            }
        }
        playerRepo.save(p);

        OriginalHeroLoadoutDto loadout = buildLoadout(p.getId(), hero);
        return new TalentForgetResultDto(
                "Đã Quên [" + talentName + " " + TalentCode.gradeLabel(curGrade) + "] — hoàn trả +"
                        + String.format("%,d", spec.refundAmount()).replace(',', '.') + " " + materialLabel(spec.refundItemId()) + "!",
                loadout,
                spec.costItemId(),
                spec.costAmount(),
                spec.refundItemId(),
                spec.refundAmount()
        );
    }

    @Transactional
    public OriginalHeroLoadoutDto unequipTalent(long instanceId, int slotIndex) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        assertNotInherited(p, hero, ResonanceService.InheritKind.TALENT, slotIndex);
        talentRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    prev.setEquippedOriginalHeroInstanceId(null);
                    prev.setEquippedSlotIndex(null);
                    talentRepo.save(prev);
                });
        return buildLoadout(p.getId(), hero);
    }

    // ------------------------------------------------------------------ Bảo Khí (4 ô)

    @Transactional
    public OriginalHeroLoadoutDto equipRelic(long instanceId, long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        RelicInstance relic = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        assertNotInherited(p, hero, ResonanceService.InheritKind.TREASURE, relicSlotIndex(relic.getSlotType()));
        if (relic.getEquippedHeroId() != null || (relic.getEquippedOriginalHeroInstanceId() != null
                && !Objects.equals(relic.getEquippedOriginalHeroInstanceId(), hero.getId()))) {
            throw new IllegalStateException("Bảo Khí này đang được tướng khác trang bị.");
        }
        for (RelicInstance prev : relicRepo.findByPlayerIdAndEquippedOriginalHeroInstanceId(p.getId(), hero.getId())) {
            if (prev.getSlotType() == relic.getSlotType() && !Objects.equals(prev.getId(), relic.getId())) {
                prev.setEquippedOriginalHeroInstanceId(null);
                relicRepo.save(prev);
            }
        }
        relic.setEquippedOriginalHeroInstanceId(hero.getId());
        relicRepo.save(relic);
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto unequipRelic(long instanceId, long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        RelicInstance relic = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        assertNotInherited(p, hero, ResonanceService.InheritKind.TREASURE, relicSlotIndex(relic.getSlotType()));
        if (Objects.equals(relic.getEquippedOriginalHeroInstanceId(), hero.getId())) {
            relic.setEquippedOriginalHeroInstanceId(null);
            relicRepo.save(relic);
        }
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto quickEquipRelics(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        ResonanceService.InheritLink link = inheritLink(p.getId(), hero.getId());
        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(p.getId());
        for (RelicSlotType slotType : RelicSlotType.values()) {
            if (link != null && link.inherits(ResonanceService.InheritKind.TREASURE, relicSlotIndex(slotType))) continue;
            RelicInstance current = all.stream()
                    .filter(r -> Objects.equals(r.getEquippedOriginalHeroInstanceId(), hero.getId()) && r.getSlotType() == slotType)
                    .findFirst().orElse(null);
            RelicInstance best = all.stream()
                    .filter(r -> r.getEquippedHeroId() == null && r.getEquippedOriginalHeroInstanceId() == null && r.getSlotType() == slotType)
                    .max(Comparator.comparingInt(this::relicScore))
                    .orElse(null);
            if (best != null && (current == null || relicScore(best) > relicScore(current))) {
                if (current != null) {
                    current.setEquippedOriginalHeroInstanceId(null);
                    relicRepo.save(current);
                }
                best.setEquippedOriginalHeroInstanceId(hero.getId());
                relicRepo.save(best);
            }
        }
        return buildLoadout(p.getId(), hero);
    }

    @Transactional
    public OriginalHeroLoadoutDto unequipAllRelics(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        ResonanceService.InheritLink link = inheritLink(p.getId(), hero.getId());
        for (RelicInstance r : relicRepo.findByPlayerIdAndEquippedOriginalHeroInstanceId(p.getId(), hero.getId())) {
            if (link != null && link.inherits(ResonanceService.InheritKind.TREASURE, relicSlotIndex(r.getSlotType()))) continue;
            r.setEquippedOriginalHeroInstanceId(null);
            relicRepo.save(r);
        }
        return buildLoadout(p.getId(), hero);
    }

    private OriginalTotemCardStore totemCards;

    @Autowired
    public void setTotemCards(OriginalTotemCardStore totemCards) {
        this.totemCards = totemCards;
    }

    /** Gỡ toàn bộ Trang bị / Rune / Thiên Phú / Bảo Khí của 1 bản thể (dùng khi Tái sinh / Điều trả / làm phôi). */
    public void unequipEverythingFromHero(long playerId, long originalHeroInstanceId) {
        // Nơi gọi thường xóa luôn OriginalHeroExpansionState: cất Lv & Bậc Thẻ Tarot trước
        totemCards.keepFromHero(originalHeroInstanceId);
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, originalHeroInstanceId)) {
            eq.setEquippedOriginalHeroInstanceId(null);
            eq.setEquippedSlotIndex(null);
            equipRepo.save(eq);
        }
        for (SigilInstance sg : sigilRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, originalHeroInstanceId)) {
            sg.setEquippedOriginalHeroInstanceId(null);
            sg.setEquippedSlotIndex(null);
            sigilRepo.save(sg);
        }
        for (TalentItemInstance ti : talentRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, originalHeroInstanceId)) {
            ti.setEquippedOriginalHeroInstanceId(null);
            ti.setEquippedSlotIndex(null);
            talentRepo.save(ti);
        }
        for (RelicInstance rl : relicRepo.findByPlayerIdAndEquippedOriginalHeroInstanceId(playerId, originalHeroInstanceId)) {
            rl.setEquippedOriginalHeroInstanceId(null);
            relicRepo.save(rl);
        }
        if (originalRisksService != null) {
            originalRisksService.releaseHeroFromMissions(playerId, originalHeroInstanceId);
        }
        if (resonanceServiceProvider != null) {
            ResonanceService rs = resonanceServiceProvider.getIfAvailable();
            if (rs != null) {
                rs.releaseHeroFromInheritance(playerId, originalHeroInstanceId);
            }
        }
    }

    // ------------------------------------------------------------------ C10: Tinh luyện Ấn Ký (TAB_RuneRefine) & Tẩy luyện Bảo Khí (TAB_TreasureRandomAtt)

    public C10CatalogSummaryDto getC10CatalogSummary() {
        if (c10Catalog == null) {
            return new C10CatalogSummaryDto(0, 0, 0, 0, 50, 200, List.of());
        }
        return new C10CatalogSummaryDto(
                c10Catalog.getLearnSkills().size(),
                c10Catalog.getAllRuneRefines().size(),
                c10Catalog.getTreasureCount(),
                c10Catalog.getTreasureSets().size(),
                c10Catalog.getNormalWashGemCost(),
                c10Catalog.getHighWashGemCost(),
                c10Catalog.getTreasureSets().stream().map(OriginalC10Catalog.TreasureSetDef::name).toList()
        );
    }

    /** Xem trước nguyên liệu & hiệu quả Tinh Luyện Ấn Ký (TAB_RuneRefine) trước khi người chơi bấm xác nhận. */
    @Transactional(readOnly = true)
    public RuneRefinePreviewDto getRuneRefinePreview(long sigilId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        SigilInstance sg = sigilRepo.findByIdAndPlayerId(sigilId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Ấn Ký."));
        int curLv = sg.getRefineLevel();
        boolean gradeOk = sg.getGrade() == SigilGrade.RED || sg.getGrade() == SigilGrade.GOLD;
        boolean canRef = gradeOk && curLv < 3;
        int nextLv = canRef ? curLv + 1 : curLv;

        String nextBonusDesc = SigilRefine.preview(sg, canRef ? nextLv : 0);

        List<RuneRefineCostItemDto> costs = new ArrayList<>();
        boolean hasAllItems = false;
        if (canRef && c10Catalog != null) {
            var def = c10Catalog.getRuneRefine(nextLv);
            if (def != null && !def.cost().isEmpty()) {
                hasAllItems = true;
                for (int[] c : def.cost()) {
                    if (c.length < 2 || c[1] <= 0) continue;
                    int itemId = c[0];
                    long req = c[1];
                    long owned = switch (itemId) {
                        case OriginalRewardService.GOLD -> p.getGold();
                        case OriginalRewardService.DIAMOND -> p.getGems();
                        case OriginalRewardService.SIGIL_SHARD -> p.getSigilShards();
                        default -> rewardService != null ? rewardService.stackCount(p.getId(), itemId) : 0L;
                    };
                    if (owned < req) hasAllItems = false;
                    var it = itemCatalog != null ? itemCatalog.get(itemId) : null;
                    String nm = it != null ? it.name() : switch (itemId) {
                        case 1056 -> "Tinh Thạch Ấn Ký";
                        case 1057 -> "Đá Tinh Luyện";
                        case OriginalRewardService.GOLD -> "Vàng";
                        case OriginalRewardService.SIGIL_SHARD -> "Mảnh Ấn Ký";
                        default -> "Vật phẩm #" + itemId;
                    };
                    long icon = it != null ? it.icon() : itemId;
                    int quality = it != null ? it.quality() : 4;
                    costs.add(new RuneRefineCostItemDto(itemId, nm, icon, quality, req, owned));
                }
            }
        }
        long fallbackGems = canRef ? nextLv * 200L : 0L;
        boolean canPay = canRef && (hasAllItems || p.getGems() >= fallbackGems);
        return new RuneRefinePreviewDto(
                sg.getId(),
                sg.getSigilType().getDisplayName(),
                sg.getGrade().getDisplayName(),
                curLv,
                nextLv,
                3,
                canRef,
                nextBonusDesc,
                costs,
                hasAllItems,
                fallbackGems,
                p.getGems(),
                canPay
        );
    }

    /**
     * C10 — Tinh Luyện Ấn Ký Đỏ/Vàng theo TAB_RuneRefine (Lv.1..3):
     * - Dùng Đá Tinh Luyện (1057) & Tinh Thạch (1056) nếu đủ trong túi gốc, ngược lại cho phép bù bằng Kim Cương (200/400/600 KC).
     * - Lv.1: thay trị số dòng phẳng của ấn; Lv.2: thêm 1 dòng % ngẫu nhiên; Lv.3: nâng cấp kỹ năng Ấn Ký +1 bậc (tối đa IV).
     */
    @Transactional
    public RuneRefineResultDto refineRune(long sigilId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        SigilInstance sg = sigilRepo.findByIdAndPlayerId(sigilId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Ấn Ký."));
        if (sg.getGrade() != SigilGrade.RED && sg.getGrade() != SigilGrade.GOLD) {
            throw new IllegalStateException("Chỉ Ấn Ký phẩm Đỏ hoặc Vàng mới có thể Tinh Luyện (TAB_RuneRefine).");
        }
        int curLv = sg.getRefineLevel();
        if (curLv >= 3) {
            throw new IllegalStateException("Ấn Ký đã đạt Tinh Luyện tối đa (+3).");
        }
        int nextLv = curLv + 1;
        boolean paidByItems = false;
        if (c10Catalog != null && rewardService != null) {
            var def = c10Catalog.getRuneRefine(nextLv);
            if (def != null && !def.cost().isEmpty()) {
                boolean hasAll = true;
                for (int[] c : def.cost()) {
                    if (c.length >= 2 && rewardService.stackCount(p.getId(), c[0]) < c[1]) {
                        hasAll = false;
                        break;
                    }
                }
                if (hasAll) {
                    for (int[] c : def.cost()) {
                        if (c.length >= 2) rewardService.addStack(p.getId(), c[0], -c[1]);
                    }
                    paidByItems = true;
                }
            }
        }
        if (!paidByItems) {
            long gemCost = nextLv * 200L;
            if (p.getGems() < gemCost) {
                throw new IllegalStateException("Cần Đá Tinh Luyện Ấn Ký hoặc " + gemCost + " Kim Cương để Tinh Luyện +" + nextLv + ".");
            }
            p.setGems(p.getGems() - gemCost);
            playerRepo.save(p);
        }

        sg.setRefineLevel(nextLv);
        if (nextLv == 2) sg.setRefineAttr(SigilRefine.rollPercentAttr(RELIC_RNG));
        if (nextLv == 3) {
            sg.setSkill1Grade(Math.min(TalentCode.MAX_GRADE, sg.getSkill1Grade() + 1));
            if (sg.getSkill2Code() != null && sg.getSkill2Grade() != null) {
                sg.setSkill2Grade(Math.min(TalentCode.MAX_GRADE, sg.getSkill2Grade() + 1));
            }
        }
        sg = sigilRepo.save(sg);
        String msg = nextLv == 3
                ? "Tinh Luyện Ấn Ký lên +3 thành công! Kỹ năng Ấn Ký tăng +1 bậc!"
                : "Tinh Luyện Ấn Ký lên +" + nextLv + " thành công!";
        return new RuneRefineResultDto(msg, toRuneBrief(sg), p.getGems());
    }

    // ------------------------------------------------------------------ Bảo Khí: tẩy luyện, ghép, đổi, bán (TAB_Treasure / TAB_TreasureRule)

    private static final java.util.Random RELIC_RNG = new java.security.SecureRandom();

    private RelicInstance ownRelicOr404(long playerId, long relicId) {
        return relicRepo.findByIdAndPlayerId(relicId, playerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
    }

    private OriginalC10Catalog.TreasureDef treasureOf(RelicInstance r) {
        OriginalC10Catalog.TreasureDef def = c10Catalog == null ? null : c10Catalog.resolveTreasure(r);
        if (def == null) throw new IllegalStateException("Không tìm thấy dữ liệu gốc của Bảo Khí này.");
        return def;
    }

    private RelicCostDto costDto(PlayerProfile p, int itemId, long need) {
        var it = itemCatalog == null ? null : itemCatalog.get(itemId);
        long owned = itemId == OriginalRewardService.GOLD ? p.getGold()
                : itemId == OriginalRewardService.DIAMOND ? p.getGems() : rewardService.stackCount(p.getId(), itemId);
        return new RelicCostDto(itemId, it == null ? "Vật phẩm #" + itemId : it.name(), it == null ? itemId : it.icon(),
                it == null ? 1 : it.quality(), need, owned);
    }

    private List<RelicCostDto> costDtos(PlayerProfile p, List<int[]> costs) {
        return costs.stream().map(c -> costDto(p, c[0], c[1])).toList();
    }

    /** Kiểm tra đủ hết rồi mới trừ. */
    private void payCosts(PlayerProfile p, List<int[]> costs) {
        Map<Integer, Long> need = new java.util.LinkedHashMap<>();
        for (int[] c : costs) need.merge(c[0], (long) c[1], Long::sum);
        need.forEach((id, n) -> {
            RelicCostDto c = costDto(p, id, n);
            if (c.owned() < n) throw new IllegalStateException(c.name() + " không đủ (cần " + n + ", có " + c.owned() + ").");
        });
        need.forEach((id, n) -> {
            if (id == OriginalRewardService.GOLD) p.setGold(p.getGold() - n);
            else if (id == OriginalRewardService.DIAMOND) p.setGems(p.getGems() - n);
            else rewardService.addStack(p.getId(), id, -n);
        });
        playerRepo.save(p);
    }

    /** Ghi lại Bảo Khí theo cấu hình gốc; các cột hệ cũ chỉ là bản gần đúng để tương thích. */
    private static void applyTreasure(RelicInstance r, OriginalC10Catalog.TreasureDef def, List<OriginalC10Catalog.TreasureProp> props) {
        r.setOriginalConfigId(def.configId());
        r.setSlotType(OriginalC10Catalog.mapApkPositionToSlotType(def.position()));
        r.setSetType(OriginalC10Catalog.mapApkSetToRelicSet(def.setType()));
        r.setStars(def.star());
        r.setProps(OriginalC10Catalog.formatProps(props));
        r.setPendingProps(null);
    }

    private int lockCost(int locked) {
        return locked <= 0 ? 0 : locked == 1 ? c10Catalog.getNormalWashGemCost() : c10Catalog.getHighWashGemCost();
    }

    /** Tiền bán: u_Sell cộng hoàn trả 100% nguyên liệu tẩy luyện (TAB_Describe 2778). */
    private static List<int[]> sellRewards(RelicInstance r, OriginalC10Catalog.TreasureDef def) {
        Map<Integer, Integer> out = new java.util.LinkedHashMap<>();
        for (int[] c : def.sell()) out.merge(c[0], c[1], Integer::sum);
        if (r.getWashCount() > 0) for (int[] c : def.wash()) out.merge(c[0], c[1] * r.getWashCount(), Integer::sum);
        return out.entrySet().stream().map(e -> new int[]{e.getKey(), e.getValue()}).toList();
    }

    private List<RelicPropDto> propDtos(List<OriginalC10Catalog.TreasureProp> props) {
        return props.stream().map(x -> {
            OriginalC10Catalog.TreasureRandomAttDef a = c10Catalog.getRandomAtt(x.id());
            double ratio = c10Catalog.propRatio(x);
            int tier = (int) a.color().stream().filter(t -> ratio * 10_000 > t).count();
            return propDto(x.id(), a.attType(), x.value(), a.attMax(), c10Catalog.isMaxed(x), ratio, tier);
        }).toList();
    }

    private static RelicPropDto propDto(int id, int attType, int value, int max, boolean maxed, double ratio, int tier) {
        return new RelicPropDto(id, attType, value, max, maxed, ratio, tier, OriginalC10Catalog.attributeIcon(attType),
                OriginalC10Catalog.attributeLabel(attType), OriginalC10Catalog.attributeValue(attType, value),
                OriginalC10Catalog.formatAttribute(attType, value));
    }

    /** Vật liệu ghép: cùng loại, chưa mặc; món ít lần tẩy xếp trước như nút thêm nhanh của bản gốc. */
    private List<RelicInstance> fodderCandidates(long playerId, RelicInstance main, OriginalC10Catalog.TreasureDef def) {
        return relicRepo.findByPlayerIdOrderByIdAsc(playerId).stream()
                .filter(r -> !Objects.equals(r.getId(), main.getId()) && RelicService.isUnequipped(r)
                        && treasureOf(r).configId() == def.configId())
                .sorted(Comparator.comparingInt(RelicInstance::getWashCount).thenComparing(RelicInstance::getId))
                .toList();
    }

    @Transactional(readOnly = true)
    public RelicDetailDto getRelicDetail(long relicId) {
        return getRelicDetail(relicId, null);
    }

    /** inheritorId = tướng đang kế thừa Bảo Khí này: thuộc tính hiện theo nghề của tướng đó (UITipsTreasure.getChildAtt). */
    @Transactional(readOnly = true)
    public RelicDetailDto getRelicDetail(long relicId, Long inheritorId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        RelicInstance own = ownRelicOr404(p.getId(), relicId);
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        RelicInstance r = inheritorId == null || rs == null ? own
                : rs.resolveEffectiveLoadout(p.getId(), inheritorId, List.of(), List.of(), List.of(), List.of()).relics().stream()
                        .filter(x -> Objects.equals(x.getId(), relicId)).findFirst().orElse(own);
        OriginalC10Catalog.TreasureDef def = treasureOf(r);
        List<RelicInstance> worn = r.getEquippedOriginalHeroInstanceId() == null ? List.of()
                : relicRepo.findByPlayerIdAndEquippedOriginalHeroInstanceId(p.getId(), r.getEquippedOriginalHeroInstanceId());
        OriginalC10Catalog.TreasureSuit suit = c10Catalog.suitsOf(worn).stream().filter(x -> x.setType() == def.setType())
                .findFirst().orElse(new OriginalC10Catalog.TreasureSuit(def.setType(), def.setName(), 0, def.star()));
        return new RelicDetailDto(
                toRelicBrief(r), def.grade(), def.quality(), !RelicService.isUnequipped(r),
                def.grade() >= c10Catalog.getWashGrade() && !def.randomAtt().isEmpty(),
                def.grade() >= c10Catalog.getExchangeGrade(),
                propDto(0, def.baseAttType(), def.baseAttValue(), def.baseAttValue(), true, 1.0, 0),
                propDtos(c10Catalog.propsOf(r, def)), propDtos(OriginalC10Catalog.parseProps(r.getPendingProps())),
                costDtos(p, def.wash()), List.of(0L, (long) lockCost(1), (long) lockCost(2)), p.getGems(),
                costDtos(p, def.synthesis()),
                def.synthesis().isEmpty() ? List.of() : fodderCandidates(p.getId(), r, def).stream().limit(60)
                        .map(f -> new RelicFodderDto(f.getId(), def.name(), def.icon(), def.quality(), def.star(), f.getWashCount(),
                                propDtos(c10Catalog.propsOf(f, def)))).toList(),
                costDtos(p, sellRewards(r, def)), suit.count(), suit.star(),
                c10Catalog.suitBonuses(def.setType(), suit.star()).stream()
                        .map(b -> new RelicSuitLineDto(b[0], c10Catalog.suitBonusText(b), suit.count() >= b[0])).toList());
    }

    /** Một lần tẩy: trừ u_Wash (+ Kim Cương khóa dòng), kết quả nằm chờ tới khi bấm Lưu (UITreasureWash.lua). */
    @Transactional
    public RelicWashResultDto washRelic(long relicId, java.util.Collection<Integer> lockedLines) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance r = ownRelicOr404(p.getId(), relicId);
        OriginalC10Catalog.TreasureDef def = treasureOf(r);
        List<OriginalC10Catalog.TreasureProp> props = c10Catalog.propsOf(r, def);
        if (def.grade() < c10Catalog.getWashGrade() || props.isEmpty()) {
            throw new IllegalStateException("Không thể tẩy luyện"); // TAB_Describe 2731
        }
        java.util.Set<Integer> locked = new java.util.TreeSet<>(lockedLines == null ? List.of() : lockedLines);
        if (locked.stream().anyMatch(i -> i == null || i < 0 || i >= props.size())) {
            throw new IllegalArgumentException("Dòng thuộc tính cần khóa không hợp lệ.");
        }
        if (locked.size() == props.size() && props.stream().allMatch(c10Catalog::isMaxed)) {
            throw new IllegalStateException("Đã đạt giá trị thuộc tính tối đa và đã khóa loại hình thuộc tính, không thể tẩy luyện"); // 2809
        }
        List<int[]> costs = new ArrayList<>(def.wash());
        if (!locked.isEmpty()) costs.add(new int[]{OriginalRewardService.DIAMOND, lockCost(locked.size())});
        payCosts(p, costs);
        r.setProps(OriginalC10Catalog.formatProps(props));
        List<OriginalC10Catalog.TreasureProp> next = c10Catalog.washTreasureProps(def, props, locked, RELIC_RNG);
        r.setPendingProps(OriginalC10Catalog.formatProps(next));
        r.setWashCount(r.getWashCount() + 1);
        r = relicRepo.save(r);
        return new RelicWashResultDto("Tẩy luyện ra: " + c10Catalog.propsText(next), toRelicBrief(r), p.getGems());
    }

    /** TREASURE_REPLACE: lưu kết quả tẩy luyện đang chờ. */
    @Transactional
    public RelicWashResultDto replaceRelicWash(long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance r = ownRelicOr404(p.getId(), relicId);
        List<OriginalC10Catalog.TreasureProp> next = OriginalC10Catalog.parseProps(r.getPendingProps());
        if (next.isEmpty()) throw new IllegalStateException("Chưa có kết quả Tẩy Luyện mới để lưu.");
        r.setProps(r.getPendingProps());
        r.setPendingProps(null);
        r = relicRepo.save(r);
        return new RelicWashResultDto("Đã lưu: " + c10Catalog.propsText(next), toRelicBrief(r), p.getGems());
    }

    /**
     * Ghép 3 Bảo Khí cùng loại thành 1 món cao hơn 1 sao (u_Synthesis). Người chơi chọn dòng thuộc tính giữ lại từ cả 3 món.
     *
     * @param fodderIds 2 vật liệu; bỏ trống = 2 món ít lần tẩy nhất
     * @param keep      các dòng giữ lại dạng "idBảoKhí:dòng"; bỏ trống = giữ dòng của món chính
     */
    @Transactional
    public RelicSynthesizeResultDto synthesizeRelic(long relicId, List<Long> fodderIds, List<String> keep) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance main = ownRelicOr404(p.getId(), relicId);
        OriginalC10Catalog.TreasureDef def = treasureOf(main);
        OriginalC10Catalog.TreasureDef nextDef = c10Catalog.getTreasure(def.configId() + 10);
        if (def.synthesis().isEmpty() || nextDef == null || nextDef.star() != def.star() + 1) {
            throw new IllegalStateException("Bảo Khí đã đạt sao tối đa.");
        }
        List<RelicInstance> candidates = fodderCandidates(p.getId(), main, def);
        List<RelicInstance> fodders;
        if (fodderIds == null || fodderIds.isEmpty()) {
            fodders = candidates.stream().limit(2).toList();
        } else {
            java.util.Set<Long> wanted = new java.util.LinkedHashSet<>(fodderIds);
            fodders = candidates.stream().filter(r -> wanted.contains(r.getId())).toList();
            if (wanted.size() != 2) fodders = List.of();
        }
        if (fodders.size() != 2) throw new IllegalStateException("Số lượng Bảo Khí cần để ghép không đủ"); // TAB_Describe 2789
        List<RelicInstance> all = List.of(main, fodders.get(0), fodders.get(1));

        int lines = def.randomAtt().size();
        List<OriginalC10Catalog.TreasureProp> kept = new ArrayList<>();
        if (keep == null || keep.isEmpty()) {
            kept.addAll(c10Catalog.propsOf(main, def));
        } else {
            for (String k : new java.util.LinkedHashSet<>(keep)) {
                String[] f = k.split(":");
                RelicInstance from = f.length != 2 ? null : all.stream().filter(r -> String.valueOf(r.getId()).equals(f[0])).findFirst().orElse(null);
                List<OriginalC10Catalog.TreasureProp> props = from == null ? List.of() : c10Catalog.propsOf(from, def);
                int line = f.length == 2 && f[1].matches("\\d") ? Integer.parseInt(f[1]) : -1;
                if (line < 0 || line >= props.size()) throw new IllegalArgumentException("Thuộc tính giữ lại không hợp lệ.");
                kept.add(props.get(line));
            }
        }
        if (kept.size() != lines) {
            throw new IllegalStateException("Hiện có thể chọn " + lines + " thuộc tính ngẫu nhiên để ghép Bảo Khí"); // 2815
        }
        if (kept.stream().map(OriginalC10Catalog.TreasureProp::id).distinct().count() != lines) {
            throw new IllegalStateException("Cùng 1 thuộc tính chỉ được chọn 1"); // 2759
        }
        payCosts(p, def.synthesis());
        int washes = all.stream().mapToInt(RelicInstance::getWashCount).sum();
        relicRepo.deleteAll(fodders);
        applyTreasure(main, nextDef, c10Catalog.carryProps(kept, nextDef, true, RELIC_RNG));
        main.setWashCount(washes);
        RelicBriefDto brief = toRelicBrief(relicRepo.save(main));
        return new RelicSynthesizeResultDto("Ghép thành công " + brief.originalName() + "!", brief, 2);
    }

    /** Mọi Bảo Khí Hoàn Mỹ cùng sao có thể đổi sang (UITreasureChoose.lua). */
    @Transactional(readOnly = true)
    public List<RelicExchangeTargetDto> getRelicExchangeTargets(long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalC10Catalog.TreasureDef def = treasureOf(ownRelicOr404(p.getId(), relicId));
        if (def.grade() < c10Catalog.getExchangeGrade()) return List.of();
        List<RelicExchangeTargetDto> out = new ArrayList<>();
        for (OriginalC10Catalog.TreasureSetDef set : c10Catalog.getTreasureSets()) {
            String suit = c10Catalog.suitBonuses(set.setType(), def.star()).stream()
                    .map(b -> b[0] + " món: " + c10Catalog.suitBonusText(b)).collect(java.util.stream.Collectors.joining("\n"));
            for (int pos = 1; pos <= 4; pos++) {
                OriginalC10Catalog.TreasureDef t = c10Catalog.getTreasure((100 + set.setType()) * 1000 + def.grade() * 100 + def.star() * 10 + pos);
                if (t == null || t.exchange().isEmpty()) continue;
                out.add(new RelicExchangeTargetDto(t.configId(), t.name(), t.setType(), t.setName(), t.position(), t.positionName(),
                        t.icon(), t.quality(), t.star(), OriginalC10Catalog.formatAttribute(t.baseAttType(), t.baseAttValue()), suit,
                        t.exchange().get(0)[1], t.configId() == def.configId()));
            }
        }
        return out;
    }

    /** Đổi Bảo Khí Hoàn Mỹ sang món Hoàn Mỹ khác cùng sao, giá u_Exchange của món đích. */
    @Transactional
    public RelicExchangeResultDto exchangeRelic(long relicId, int targetConfigId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance r = ownRelicOr404(p.getId(), relicId);
        OriginalC10Catalog.TreasureDef def = treasureOf(r);
        OriginalC10Catalog.TreasureDef to = c10Catalog.getTreasure(targetConfigId);
        if (def.grade() < c10Catalog.getExchangeGrade()) {
            throw new IllegalStateException("Chỉ Bảo Khí Hoàn Mỹ mới có thể đổi.");
        }
        if (to == null || to.grade() != def.grade() || to.star() != def.star() || to.configId() == def.configId() || to.exchange().isEmpty()) {
            throw new IllegalArgumentException("Hãy chọn mục tiêu chuyển hóa"); // TAB_Describe 2785
        }
        if (to.position() != def.position() && !RelicService.isUnequipped(r)) {
            throw new IllegalStateException("Bảo Khí đang mặc chỉ đổi được sang món cùng ô, hãy tháo ra trước.");
        }
        payCosts(p, to.exchange());
        applyTreasure(r, to, c10Catalog.carryProps(c10Catalog.propsOf(r, def), to, false, RELIC_RNG));
        RelicBriefDto brief = toRelicBrief(relicRepo.save(r));
        return new RelicExchangeResultDto("Đã đổi thành " + brief.originalName() + "!", brief, to.exchange().get(0)[1], p.getGems());
    }

    /** Bán Bảo Khí chưa mặc: u_Sell + hoàn trả nguyên liệu tẩy luyện. */
    @Transactional
    public RelicSellResultDto sellRelic(long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance r = ownRelicOr404(p.getId(), relicId);
        if (!RelicService.isUnequipped(r)) {
            throw new IllegalStateException("Không thể bán Bảo Khí đang được trang bị! Hãy tháo ra trước.");
        }
        OriginalC10Catalog.TreasureDef def = treasureOf(r);
        List<int[]> rewards = sellRewards(r, def);
        List<RelicCostDto> dto = rewards.stream().map(c -> costDto(p, c[0], c[1])).toList();
        relicRepo.delete(r);
        rewardService.grant(p, rewards.stream().map(c -> new OriginalDropService.ItemStack(c[0], c[1])).toList());
        playerRepo.save(p);
        return new RelicSellResultDto("Đã bán " + def.name(), dto, p.getGold());
    }

    // ------------------------------------------------------------------ G12: Ghép trang bị 3→1 (TAB_EquipComp) & Nung chảy trang bị thừa

    @Transactional(readOnly = true)
    public List<EquipCompRecipeDto> getEquipCompRecipes() {
        if (equipCompCatalog == null) return List.of();
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        Map<Integer, Integer> unequippedByConfig = new java.util.HashMap<>();
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (eq.getEquippedOriginalHeroInstanceId() == null) {
                unequippedByConfig.merge(eq.getConfigId(), 1, Integer::sum);
            }
        }
        List<EquipCompRecipeDto> out = new ArrayList<>();
        for (var r : equipCompCatalog.getAll()) {
            EquipmentItem targetDef = equipmentCatalog.get(r.targetConfigId());
            if (targetDef == null) continue;
            EquipmentItem needDef = equipmentCatalog.get(r.needConfigId());
            int owned = unequippedByConfig.getOrDefault(r.needConfigId(), 0);
            int maxByMat = r.needNum() > 0 ? owned / r.needNum() : 0;
            int maxByGold = r.goldCost() > 0 ? (int) Math.min(999, p.getGold() / r.goldCost()) : maxByMat;
            out.add(new EquipCompRecipeDto(
                    r.targetConfigId(), targetDef.name(), targetDef.quality(), targetDef.star(),
                    targetDef.icon(), targetDef.itemType(),
                    r.needConfigId(), needDef != null ? needDef.name() : r.needName(), r.needNum(), r.goldCost(),
                    owned, Math.min(maxByMat, maxByGold),
                    r.type(),
                    needDef != null ? needDef.quality() : Math.max(0, targetDef.quality() - 1),
                    needDef != null ? needDef.star() : 1,
                    needDef != null ? needDef.icon() : r.needConfigId()
            ));
        }
        return out;
    }

    @Transactional
    public EquipSynthesizeResultDto synthesizeEquipment(int targetConfigId, int requestedTimes) {
        if (equipCompCatalog == null) {
            throw new IllegalStateException("Catalog ghép trang bị chưa sẵn sàng.");
        }
        var recipe = equipCompCatalog.getByTarget(targetConfigId);
        if (recipe == null) {
            throw new IllegalArgumentException("Trang bị #" + targetConfigId + " không có công thức ghép TAB_EquipComp.");
        }
        int times = Math.max(1, Math.min(50, requestedTimes));
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        List<OriginalEquipmentInstance> fodders = equipRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .filter(e -> e.getEquippedOriginalHeroInstanceId() == null && e.getConfigId() == recipe.needConfigId())
                .sorted(Comparator.comparingInt(OriginalEquipmentInstance::getEnhanceLevel).thenComparingLong(OriginalEquipmentInstance::getId))
                .toList();
        int needTotal = recipe.needNum() * times;
        if (fodders.size() < needTotal) {
            throw new IllegalStateException("Cần " + needTotal + "× " + recipe.needName() + " (hiện có " + fodders.size() + ").");
        }
        long goldNeed = recipe.goldCost() * times;
        if (p.getGold() < goldNeed) {
            throw new IllegalStateException("Không đủ Vàng để ghép (cần " + goldNeed + " Vàng).");
        }
        p.setGold(p.getGold() - goldNeed);
        playerRepo.save(p);
        equipRepo.deleteAll(fodders.subList(0, needTotal));

        List<OriginalEquipmentItemDto> created = new ArrayList<>();
        for (int i = 0; i < times; i++) {
            OriginalEquipmentInstance inst = new OriginalEquipmentInstance();
            inst.setPlayerId(p.getId());
            inst.setConfigId(recipe.targetConfigId());
            inst.setEnhanceLevel(0);
            created.add(toEquipDto(equipRepo.save(inst)));
        }
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_CRAFT_EQUIP, times);
        }
        EquipmentItem targetDef = equipmentCatalog.get(recipe.targetConfigId());
        recordEquipComposeLog(p.getId(), "COMPOSE", goldNeed, List.of(new EquipComposeLogItemDto(
                recipe.targetConfigId(),
                targetDef != null ? targetDef.name() : recipe.targetName(),
                targetDef != null ? targetDef.quality() : 2,
                targetDef != null ? targetDef.star() : 1,
                targetDef != null ? targetDef.icon() : recipe.targetConfigId(),
                times
        )));
        return new EquipSynthesizeResultDto(
                "Ghép thành công " + times + "× " + recipe.targetName() + "!",
                times, goldNeed, created
        );
    }

    /** MSG_ITEM_AUTO_COMPOSE_PRE_REQ — Xem trước danh sách trang bị & chi phí Vàng khi Ghép nhanh (không ghi DB). */
    @Transactional(readOnly = true)
    public EquipAutoComposePreviewDto previewSynthesizeAllEquipments(int itemType) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        if (equipCompCatalog == null) {
            return new EquipAutoComposePreviewDto(itemType, 0L, p.getGold(), true, 0, List.of());
        }
        Map<Integer, Integer> counts = new java.util.HashMap<>();
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (eq.getEquippedOriginalHeroInstanceId() == null) {
                counts.merge(eq.getConfigId(), 1, Integer::sum);
            }
        }
        Map<Integer, Integer> produced = new java.util.LinkedHashMap<>();
        long totalGold = 0L;
        int totalCount = 0;
        long simGold = p.getGold();

        for (int pass = 0; pass < 10; pass++) {
            boolean didAny = false;
            for (var r : equipCompCatalog.getAll()) {
                EquipmentItem targetDef = equipmentCatalog.get(r.targetConfigId());
                if (targetDef == null) continue;
                if (itemType > 0 && targetDef.itemType() != itemType) continue;
                int have = counts.getOrDefault(r.needConfigId(), 0);
                if (r.needNum() <= 0 || have < r.needNum()) continue;
                int canMake = have / r.needNum();
                if (r.goldCost() > 0) {
                    canMake = (int) Math.min(canMake, simGold / r.goldCost());
                }
                if (canMake <= 0) continue;
                long cost = r.goldCost() * canMake;
                simGold -= cost;
                totalGold += cost;
                counts.put(r.needConfigId(), have - canMake * r.needNum());
                counts.merge(r.targetConfigId(), canMake, Integer::sum);
                // Nếu nguyên liệu vừa tiêu thụ là sản phẩm tạo ra từ pass trước, cập nhật số dư hiển thị cuối
                if (produced.containsKey(r.needConfigId())) {
                    int remProd = produced.get(r.needConfigId()) - canMake * r.needNum();
                    if (remProd <= 0) produced.remove(r.needConfigId());
                    else produced.put(r.needConfigId(), remProd);
                }
                produced.merge(r.targetConfigId(), canMake, Integer::sum);
                totalCount += canMake;
                didAny = true;
                break;
            }
            if (!didAny) break;
        }

        List<EquipAutoComposeItemDto> items = new ArrayList<>();
        for (var entry : produced.entrySet()) {
            EquipmentItem def = equipmentCatalog.get(entry.getKey());
            if (def == null) continue;
            items.add(new EquipAutoComposeItemDto(
                    entry.getKey(), def.name(), def.quality(), def.star(), def.icon(), entry.getValue()
            ));
        }
        items.sort(Comparator.comparingInt(EquipAutoComposeItemDto::quality).reversed()
                .thenComparingInt(EquipAutoComposeItemDto::star).reversed()
                .thenComparingInt(EquipAutoComposeItemDto::configId));
        return new EquipAutoComposePreviewDto(itemType, totalGold, p.getGold(), p.getGold() >= totalGold, totalCount, items);
    }

    @Transactional
    public EquipSynthesizeResultDto synthesizeAllEquipments() {
        return synthesizeAllEquipments(0);
    }

    /** MSG_ITEM_AUTO_COMPOSE_REQ — Ghép nhanh nhiều tầng từ thấp lên cao (itemType=0 toàn bộ hoặc 4001..4004 theo ô). */
    @Transactional
    public EquipSynthesizeResultDto synthesizeAllEquipments(int itemType) {
        if (equipCompCatalog == null) {
            throw new IllegalStateException("Catalog ghép trang bị chưa sẵn sàng.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        int totalCreated = 0;
        long totalGold = 0L;
        List<OriginalEquipmentItemDto> created = new ArrayList<>();
        Map<Integer, Integer> producedByCfg = new java.util.LinkedHashMap<>();
        // Lặp ghép tầng từ thấp lên cao (tối đa 10 vòng tránh vòng lặp vô hạn)
        for (int pass = 0; pass < 10; pass++) {
            boolean didAny = false;
            List<OriginalEquipmentInstance> all = equipRepo.findByPlayerIdOrderByIdAsc(p.getId());
            Map<Integer, List<OriginalEquipmentInstance>> byCfg = new java.util.HashMap<>();
            for (OriginalEquipmentInstance eq : all) {
                if (eq.getEquippedOriginalHeroInstanceId() == null) {
                    byCfg.computeIfAbsent(eq.getConfigId(), k -> new ArrayList<>()).add(eq);
                }
            }
            for (var r : equipCompCatalog.getAll()) {
                EquipmentItem targetDef = equipmentCatalog.get(r.targetConfigId());
                if (targetDef == null) continue;
                if (itemType > 0 && targetDef.itemType() != itemType) continue;
                List<OriginalEquipmentInstance> pool = byCfg.getOrDefault(r.needConfigId(), List.of());
                if (r.needNum() <= 0 || pool.size() < r.needNum()) continue;
                int canMake = pool.size() / r.needNum();
                if (r.goldCost() > 0) {
                    canMake = (int) Math.min(canMake, p.getGold() / r.goldCost());
                }
                if (canMake <= 0) continue;
                long cost = r.goldCost() * canMake;
                p.setGold(p.getGold() - cost);
                totalGold += cost;
                int consume = canMake * r.needNum();
                List<OriginalEquipmentInstance> toDel = new ArrayList<>(pool.subList(0, consume));
                equipRepo.deleteAll(toDel);
                for (int i = 0; i < canMake; i++) {
                    OriginalEquipmentInstance inst = new OriginalEquipmentInstance();
                    inst.setPlayerId(p.getId());
                    inst.setConfigId(r.targetConfigId());
                    inst.setEnhanceLevel(0);
                    created.add(toEquipDto(equipRepo.save(inst)));
                    totalCreated++;
                }
                if (producedByCfg.containsKey(r.needConfigId())) {
                    int rem = producedByCfg.get(r.needConfigId()) - consume;
                    if (rem <= 0) producedByCfg.remove(r.needConfigId());
                    else producedByCfg.put(r.needConfigId(), rem);
                }
                producedByCfg.merge(r.targetConfigId(), canMake, Integer::sum);
                didAny = true;
                break; // reload pool cleanly after cascade step
            }
            if (!didAny) break;
        }
        if (totalCreated == 0) {
            throw new IllegalStateException("Chưa đủ bộ 3 trang bị cùng bậc để ghép nhanh.");
        }
        playerRepo.save(p);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_CRAFT_EQUIP, totalCreated);
        }
        List<EquipComposeLogItemDto> logItems = new ArrayList<>();
        for (var e : producedByCfg.entrySet()) {
            EquipmentItem def = equipmentCatalog.get(e.getKey());
            if (def == null) continue;
            logItems.add(new EquipComposeLogItemDto(
                    e.getKey(), def.name(), def.quality(), def.star(), def.icon(), e.getValue()
            ));
        }
        recordEquipComposeLog(p.getId(), "AUTO_COMPOSE", totalGold, logItems);
        return new EquipSynthesizeResultDto(
                "Ghép nhanh thành công " + totalCreated + " trang bị bậc cao!",
                totalCreated, totalGold, created
        );
    }

    @Transactional
    public EquipSmeltResultDto smeltLowEquipments(int maxQuality) {
        int safeMaxQ = Math.max(0, Math.min(4, maxQuality));
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        List<OriginalEquipmentInstance> targets = new ArrayList<>();
        long goldGain = 0L;
        long forgePoints = 0L;
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (eq.getEquippedOriginalHeroInstanceId() != null) continue;
            EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
            if (def == null || def.quality() > safeMaxQ) continue;
            targets.add(eq);
            goldGain += Math.max(200L, def.sellPrice());
            forgePoints += Math.max(5L, (long) (def.quality() + 1) * 10L);
        }
        if (targets.isEmpty()) {
            throw new IllegalStateException("Không có trang bị thừa (phẩm ≤ " + safeMaxQ + ") để nung chảy.");
        }
        equipRepo.deleteAll(targets);
        if (rewardService != null) {
            List<OriginalDropService.ItemStack> stacks = new ArrayList<>();
            if (goldGain > 0) stacks.add(new OriginalDropService.ItemStack(OriginalRewardService.GOLD, goldGain));
            if (forgePoints > 0) stacks.add(new OriginalDropService.ItemStack(8021, forgePoints));
            rewardService.grant(p, stacks);
        } else {
            p.setGold(p.getGold() + goldGain);
        }
        playerRepo.save(p);
        recordEquipComposeLog(p.getId(), "SMELT", goldGain, List.of(
                new EquipComposeLogItemDto(8021, "Điểm Đúc", 4, 1, 8021, forgePoints)
        ));
        return new EquipSmeltResultDto(
                "Đã nung chảy " + targets.size() + " trang bị → +" + goldGain + " Vàng & +" + forgePoints + " Điểm Đúc!",
                targets.size(), goldGain, forgePoints
        );
    }

    /** MSG_ITEM_COMPOSE_LOG_REQ — Lấy tối đa 50 bản ghi lịch sử ghép / ghép nhanh / nung chảy trang bị mới nhất. */
    @Transactional(readOnly = true)
    public List<EquipComposeLogDto> getEquipComposeLogs() {
        if (equipComposeLogRepo == null) return List.of();
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        List<OriginalEquipComposeLog> logs = equipComposeLogRepo.findTop50ByPlayerIdOrderByCreatedAtDescIdDesc(p.getId());
        List<EquipComposeLogDto> out = new ArrayList<>(logs.size());
        for (OriginalEquipComposeLog log : logs) {
            List<EquipComposeLogItemDto> items = List.of();
            if (objectMapper != null && log.getItemsJson() != null && !log.getItemsJson().isBlank()) {
                try {
                    items = objectMapper.readValue(log.getItemsJson(), new TypeReference<List<EquipComposeLogItemDto>>() { });
                } catch (Exception ignored) { }
            }
            out.add(new EquipComposeLogDto(
                    log.getId() != null ? log.getId() : 0L,
                    log.getActionType(),
                    log.getGoldAmount(),
                    log.getCreatedAt() != null ? log.getCreatedAt().toString() : "",
                    items
            ));
        }
        return out;
    }

    private void recordEquipComposeLog(long playerId, String actionType, long goldAmount, List<EquipComposeLogItemDto> items) {
        if (equipComposeLogRepo == null) return;
        OriginalEquipComposeLog log = new OriginalEquipComposeLog();
        log.setPlayerId(playerId);
        log.setActionType(actionType);
        log.setGoldAmount(goldAmount);
        try {
            log.setItemsJson(objectMapper != null ? objectMapper.writeValueAsString(items) : "[]");
        } catch (Exception ignored) {
            log.setItemsJson("[]");
        }
        equipComposeLogRepo.save(log);
    }

    // ------------------------------------------------------------------ helpers

    /**
     * Đồ đang mặc của tướng thuộc người chơi khác, đã tính Kế Thừa Trang Bị như lúc ra trận.
     * Không trả về kho đồ còn lại của họ.
     */
    @Transactional(readOnly = true)
    public OriginalHeroLoadoutDto viewLoadout(long ownerId, OriginalHeroInstance hero) {
        OriginalHeroLoadoutDto l = buildLoadout(ownerId, hero);
        return new OriginalHeroLoadoutDto(l.instanceId(), l.originalHeroId(), l.heroName(), l.level(), l.stars(),
                l.equipmentSlots().stream().map(s -> new EquipmentSlotStateDto(s.slotIndex(), s.itemType(), s.slotLabel(),
                        s.equipped(), List.of(), s.inherited())).toList(),
                l.runeSlots(), List.of(), l.talentSlots(), List.of(), l.equippedRelics(), List.of(),
                l.activeRelicSetBonuses(), l.equipSuiteBonuses(), l.inheritParentId(), l.inheritedRelicSlots());
    }

    private ResonanceService.InheritLink inheritLink(long playerId, long heroInstanceId) {
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        return rs == null ? null : rs.findInheritLink(playerId, heroInstanceId);
    }

    /** UIMyHero: ô đang kế thừa thì không mặc, tháo, thay hay nâng được; kind = null là 4 ô trang bị. */
    private void assertNotInherited(PlayerProfile p, OriginalHeroInstance hero, ResonanceService.InheritKind kind, int slotIndex) {
        ResonanceService.InheritLink link = inheritLink(p.getId(), hero.getId());
        if (link != null && (kind == null || link.inherits(kind, slotIndex))) {
            throw new IllegalStateException("Đang kế thừa Cộng Hưởng, không thể thao tác.");
        }
    }

    private static int relicSlotIndex(RelicSlotType type) {
        return OriginalC10Catalog.mapSlotTypeToApkPosition(type) - 1;
    }

    /** Đồ tướng đang dùng (tính cả Kế Thừa Trang Bị) và đồ rảnh trong túi. */
    private OriginalHeroLoadoutDto buildLoadout(long playerId, OriginalHeroInstance hero) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        List<OriginalEquipmentInstance> allEquip = equipRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<SigilInstance> allSigils = sigilRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<TalentItemInstance> allTalents = talentRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<RelicInstance> allRelics = relicRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<OriginalEquipmentInstance> wornEquip = allEquip.stream().filter(i -> Objects.equals(i.getEquippedOriginalHeroInstanceId(), hero.getId())).toList();
        List<SigilInstance> wornSigils = allSigils.stream().filter(i -> Objects.equals(i.getEquippedOriginalHeroInstanceId(), hero.getId())).toList();
        List<TalentItemInstance> wornTalents = allTalents.stream().filter(i -> Objects.equals(i.getEquippedOriginalHeroInstanceId(), hero.getId())).toList();
        List<RelicInstance> wornRelics = allRelics.stream().filter(i -> Objects.equals(i.getEquippedOriginalHeroInstanceId(), hero.getId())).toList();
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        ResonanceService.InheritLink link = null;
        if (rs != null) {
            ResonanceService.EffectiveLoadout eff = rs.resolveEffectiveLoadout(playerId, hero.getId(), wornEquip, wornTalents, wornSigils, wornRelics);
            wornEquip = eff.equipments();
            wornSigils = eff.sigils();
            wornTalents = eff.talents();
            wornRelics = eff.relics();
            link = eff.link();
        }

        List<EquipmentSlotStateDto> equipSlots = new ArrayList<>();
        for (int slot = 0; slot < base.equipmentTypes().size(); slot++) {
            int type = base.equipmentTypes().get(slot);
            final int s = slot;
            OriginalEquipmentItemDto equipped = wornEquip.stream()
                    .filter(i -> Objects.equals(i.getEquippedSlotIndex(), s))
                    .findFirst().map(this::toEquipDto).orElse(null);
            List<OriginalEquipmentItemDto> avail = allEquip.stream()
                    .filter(i -> i.getEquippedOriginalHeroInstanceId() == null)
                    .filter(i -> equipmentCatalog.get(i.getConfigId()).itemType() == type)
                    .sorted(Comparator.comparingInt(this::equipmentScore).reversed())
                    .map(this::toEquipDto)
                    .toList();
            equipSlots.add(new EquipmentSlotStateDto(slot, type, slotLabelForType(type), equipped, avail, link != null));
        }

        List<RuneSlotStateDto> runeSlots = new ArrayList<>();
        for (int idx = 0; idx < base.runeSlots().size(); idx++) {
            OriginalHeroBaseProfile.RuneSlot r = base.runeSlots().get(idx);
            final int s = idx;
            RuneItemBriefDto eq = wornSigils.stream()
                    .filter(sg -> Objects.equals(sg.getEquippedSlotIndex(), s))
                    .findFirst().map(this::toRuneBrief).orElse(null);
            runeSlots.add(new RuneSlotStateDto(idx, r.runeType(), r.requiredHeroLevel(), r.requiredHeroStars(),
                    isRuneSlotUnlocked(hero, r), eq,
                    link != null && link.inherits(ResonanceService.InheritKind.RUNE, idx)));
        }
        List<RuneItemBriefDto> availRunes = allSigils.stream()
                .filter(sg -> sg.getEquippedHeroId() == null && sg.getEquippedOriginalHeroInstanceId() == null)
                .map(this::toRuneBrief).toList();

        PlayerProfile profileSnap = playerRepo.findById(playerId).orElse(null);
        long playerGold = profileSnap != null ? profileSnap.getGold() : 0L;
        long playerSigilShards = profileSnap != null ? profileSnap.getSigilShards() : 0L;
        long playerRefineStones = rewardService != null ? rewardService.stackCount(playerId, REFINE_STONE_ITEM_ID) : 0L;
        Map<TalentService.TalentKey, Integer> unequippedTalentCounts = TalentService.countUnequippedByCodeAndGrade(allTalents);
        List<OriginalHeroBaseProfile.TalentSlot> heroTalentRules = base.talentSlots();
        List<TalentSlotStateDto> talentSlots = new ArrayList<>();
        for (int idx = 0; idx < heroTalentRules.size(); idx++) {
            OriginalHeroBaseProfile.TalentSlot rule = heroTalentRules.get(idx);
            final int s = idx;
            boolean inherited = link != null && link.inherits(ResonanceService.InheritKind.TALENT, idx);
            TalentItemInstance eq = wornTalents.stream()
                    .filter(t -> Objects.equals(t.getEquippedSlotIndex(), s))
                    .findFirst().orElse(null);
            boolean unlocked = hero.getStars() >= rule.requiredHeroStars();
            if (eq == null) {
                talentSlots.add(new TalentSlotStateDto(
                        idx, rule.requiredHeroStars(), unlocked,
                        null, null, null, 0, null,
                        TalentCode.MAX_GRADE, null, 0, TalentService.MERGE_REQUIRED_FODDER, 0L, false, false,
                        rule.talentType(), 0, 0, 0, 0, null, 0L, 0L, false,
                        DEFAULT_FORGET_COST_ITEM_ID, DEFAULT_FORGET_COST_AMOUNT,
                        OriginalRewardService.SIGIL_SHARD, 0L, inherited
                ));
            } else {
                var dto = TalentService.toItemDto(eq, playerGold, unequippedTalentCounts);
                boolean canQuick = dto.canMerge() || canCascadeUpgradeTalent(eq.getTalentCode(), dto.grade(), playerGold, unequippedTalentCounts);
                int chipId = eq.getTalentCode().getOriginalChipId();
                int availBaseChips = unequippedTalentCounts.getOrDefault(new TalentService.TalentKey(eq.getTalentCode(), 1), 0);
                int nextChipNeed = 0;
                int nextMatId = 0;
                String nextMatName = null;
                long nextMatNeed = 0L;
                long nextMatOwned = 0L;
                boolean canLearnUp = false;
                if (dto.grade() < TalentCode.MAX_GRADE) {
                    LearnUpgradeSpec upSpec = resolveLearnUpgradeSpec(chipId, dto.grade() + 1);
                    nextChipNeed = upSpec.chipNeed();
                    nextMatId = upSpec.matItemId();
                    nextMatNeed = upSpec.matNeed();
                    nextMatName = materialLabel(nextMatId);
                    nextMatOwned = nextMatId == OriginalRewardService.SIGIL_SHARD
                            ? playerSigilShards
                            : (nextMatId == REFINE_STONE_ITEM_ID ? playerRefineStones
                            : (rewardService != null ? rewardService.stackCount(playerId, nextMatId) : 0L));
                    canLearnUp = availBaseChips >= nextChipNeed && nextMatOwned >= nextMatNeed;
                }
                LearnForgetSpec fgSpec = resolveLearnForgetSpec(chipId, dto.grade());
                talentSlots.add(new TalentSlotStateDto(
                        idx, rule.requiredHeroStars(), unlocked,
                        eq.getId(), eq.getTalentCode().name(), eq.getTalentCode().getDisplayName(),
                        dto.grade(), dto.description(),
                        dto.maxGrade(), dto.nextGradeDescription(),
                        dto.availableMergeCopies(), dto.requiredMergeCopies(),
                        dto.mergeGoldCost(), dto.canMerge(), canQuick,
                        rule.talentType(), chipId, nextChipNeed, availBaseChips,
                        nextMatId, nextMatName, nextMatNeed, nextMatOwned, canLearnUp && !inherited,
                        fgSpec.costItemId(), fgSpec.costAmount(),
                        fgSpec.refundItemId(), fgSpec.refundAmount(), inherited
                ));
            }
        }
        List<TalentBagBriefDto> availTalents = allTalents.stream()
                .filter(t -> t.getEquippedHeroId() == null && t.getEquippedOriginalHeroInstanceId() == null)
                .map(t -> new TalentBagBriefDto(
                        t.getId(), t.getTalentCode().name(), t.getTalentCode().getDisplayName(),
                        t.getGrade(), t.getTalentCode().getDescription(t.getGrade())))
                .toList();

        List<RelicInstance> eqRelics = wornRelics;
        List<String> inheritedRelicSlots = new ArrayList<>();
        if (link != null) {
            for (RelicSlotType t : RelicSlotType.values()) {
                if (link.inherits(ResonanceService.InheritKind.TREASURE, relicSlotIndex(t))) inheritedRelicSlots.add(t.name());
            }
        }
        List<RelicBriefDto> availRelics = allRelics.stream()
                .filter(r -> r.getEquippedHeroId() == null && r.getEquippedOriginalHeroInstanceId() == null)
                .map(this::toRelicBrief).toList();

        List<String> setBonuses = c10Catalog == null ? List.of() : c10Catalog.activeSuitLines(eqRelics);

        List<EquipmentItem> wornEquipDefs = new ArrayList<>();
        for (EquipmentSlotStateDto sl : equipSlots) {
            if (sl.equipped() != null) {
                wornEquipDefs.add(equipmentCatalog.get(sl.equipped().configId()));
            }
        }
        List<EquipSuiteBonusDto> equipSuiteBonuses = OriginalEquipmentCatalog.computeActiveSuiteLines(wornEquipDefs)
                .stream()
                .map(l -> {
                    String statNm = l.attrId() == 11 ? "Công" : "HP";
                    String pctStr = (l.valueBps() % 100 == 0)
                            ? (l.valueBps() / 100) + "%"
                            : String.format(java.util.Locale.US, "%.1f%%", l.valueBps() / 100.0);
                    String lbl = "Bộ " + OriginalEquipmentCatalog.qualityTierName(l.quality()) + " " + l.star() + "★ ("
                            + l.pieceCount() + " món): +" + pctStr + " " + statNm;
                    return new EquipSuiteBonusDto(l.pieceCount(), l.quality(), l.star(), l.attrId(), l.valueBps(), lbl);
                })
                .toList();

        return new OriginalHeroLoadoutDto(
                hero.getId(),
                hero.getOriginalHeroId(),
                base.name(),
                hero.getLevel(),
                hero.getStars(),
                equipSlots,
                runeSlots,
                availRunes,
                talentSlots,
                availTalents,
                eqRelics.stream().map(this::toRelicBrief).toList(),
                availRelics,
                setBonuses,
                equipSuiteBonuses,
                link == null ? null : link.parentHeroId(),
                inheritedRelicSlots
        );
    }

    private OriginalEquipmentItemDto toEquipDto(OriginalEquipmentInstance inst) {
        EquipmentItem def = equipmentCatalog.get(inst.getConfigId());
        return new OriginalEquipmentItemDto(
                inst.getId(), inst.getConfigId(), def.name(), def.itemType(),
                def.quality(), def.star(), def.icon(), inst.getEnhanceLevel(),
                def.sellPrice(), inst.getEquippedOriginalHeroInstanceId(),
                inst.getEquippedSlotIndex(), def.attributes()
        );
    }

    private RuneItemBriefDto toRuneBrief(SigilInstance sg) {
        var s1 = sg.getSkill1Code();
        var s2 = sg.getSkill2Code();
        int g1 = sg.getSkill1Grade();
        Integer g2 = sg.getSkill2Grade();
        int itemId = sg.getOriginalItemId() != null
                ? sg.getOriginalItemId()
                : OriginalC10Catalog.runeItemIdForGrade(sg.getGrade());
        int refLv = sg.getRefineLevel();
        boolean canRef = (sg.getGrade() == SigilGrade.RED || sg.getGrade() == SigilGrade.GOLD) && refLv < 3;
        String refSum = switch (refLv) {
            case 1, 2, 3 -> SigilRefine.summary(sg);
            default -> (sg.getGrade() == SigilGrade.RED || sg.getGrade() == SigilGrade.GOLD)
                    ? "Có thể Tinh Luyện (TAB_RuneRefine +1..+3)"
                    : "Tinh Luyện mở từ Ấn Ký Đỏ trở lên";
        };
        return new RuneItemBriefDto(
                sg.getId(), sg.getSigilType().name(), sg.getSigilType().getDisplayName(),
                sg.getGrade().name(), sg.getGrade().getDisplayName(),
                s1.name(), s1.getDisplayName(), g1, s1.getDescription(g1),
                s2 == null ? null : s2.name(), s2 == null ? null : s2.getDisplayName(),
                g2, (s2 != null && g2 != null) ? s2.getDescription(g2) : null,
                SigilService.buildStatLines(sg.getSigilType(), sg.getGrade()),
                itemId, refLv, canRef, refSum
        );
    }

    private RelicBriefDto toRelicBrief(RelicInstance r) {
        OriginalC10Catalog.TreasureDef td = c10Catalog != null
                ? c10Catalog.resolveTreasure(r.getSetType(), r.getSlotType(), r.getGrade(), r.getStars(), r.getOriginalConfigId())
                : null;
        int iconId = td != null ? td.icon()
                : (100000 + OriginalC10Catalog.mapSetTypeToApkSet(r.getSetType()) * 1000 + 110 + OriginalC10Catalog.mapSlotTypeToApkPosition(r.getSlotType()));
        String origName = td != null ? td.name() : (r.getSlotType().getDisplayName() + " " + r.getSetType().getDisplayName());
        String origSet = td != null ? td.setName() : r.getSetType().getDisplayName();
        String origSlot = td != null ? td.positionName() : r.getSlotType().getDisplayName();
        String baseStat = td != null && td.baseAttValue() > 0
                ? OriginalC10Catalog.formatAttribute(td.baseAttType(), td.baseAttValue())
                : RelicService.describeRelicStats(r);
        List<OriginalC10Catalog.TreasureProp> props = td == null ? List.of() : c10Catalog.propsOf(r, td);
        List<OriginalC10Catalog.TreasureProp> pending = OriginalC10Catalog.parseProps(r.getPendingProps());
        return new RelicBriefDto(
                r.getId(), r.getSlotType().name(), r.getSlotType().getDisplayName(),
                r.getSetType().name(), r.getSetType().getDisplayName(),
                r.getGrade().name(), td != null ? td.gradeName() : r.getGrade().getDisplayName(),
                td != null ? td.star() : r.getStars(), r.getEnhanceLevel(),
                td != null ? Integer.valueOf(td.configId()) : r.getOriginalConfigId(),
                iconId, origName, origSet, origSlot, baseStat,
                firstType(props), firstValue(props), td == null ? null : c10Catalog.propsText(props),
                firstType(pending), firstValue(pending), td == null ? null : c10Catalog.propsText(pending),
                r.getWashCount()
        );
    }

    private Integer firstType(List<OriginalC10Catalog.TreasureProp> props) {
        return props.isEmpty() ? null : c10Catalog.getRandomAtt(props.get(0).id()).attType();
    }

    private static Integer firstValue(List<OriginalC10Catalog.TreasureProp> props) {
        return props.isEmpty() ? null : props.get(0).value();
    }

    private OriginalHeroInstance ownHeroOr404(long playerId, long instanceId) {
        return heroRepo.findByIdAndPlayerId(instanceId, playerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy bản thể tướng gốc #" + instanceId));
    }

    private boolean isRuneSlotUnlocked(OriginalHeroInstance hero, OriginalHeroBaseProfile.RuneSlot rule) {
        return hero.getLevel() >= rule.requiredHeroLevel() && hero.getStars() >= rule.requiredHeroStars();
    }

    private int equipmentScore(OriginalEquipmentInstance inst) {
        EquipmentItem def = equipmentCatalog.get(inst.getConfigId());
        return def.quality() * 1000 + def.star() * 100 + inst.getEnhanceLevel() * 10;
    }

    /** Phẩm, rồi sao, rồi mức hoàn thiện của các dòng ngẫu nhiên. */
    private int relicScore(RelicInstance r) {
        OriginalC10Catalog.TreasureDef d = c10Catalog == null ? null : c10Catalog.resolveTreasure(r);
        if (d == null) return r.getGrade().ordinal() * 1000 + r.getStars() * 100;
        double ratio = c10Catalog.propsOf(r, d).stream().mapToDouble(c10Catalog::propRatio).sum();
        return d.grade() * 100_000 + d.star() * 10_000 + (int) Math.round(ratio * 1000);
    }

    private static String slotLabelForType(int type) {
        return switch (type) {
            case 4001 -> "Vũ Khí";
            case 4002 -> "Nón / Phụ Kiện";
            case 4003 -> "Áo Giáp";
            case 4004 -> "Giày";
            default -> "Ô #" + type;
        };
    }

    private LearnUpgradeSpec resolveLearnUpgradeSpec(int chipItemId, int targetGrade) {
        if (c10Catalog != null) {
            OriginalC10Catalog.LearnSkillDef def = c10Catalog.getLearnSkill(chipItemId, targetGrade);
            if (def != null && !def.needItems().isEmpty()) {
                int chips = 0;
                int matId = 0;
                long matCount = 0L;
                for (int[] pair : def.needItems()) {
                    if (pair == null || pair.length < 2) continue;
                    if (pair[0] == chipItemId) chips += pair[1];
                    else { matId = pair[0]; matCount += pair[1]; }
                }
                if (chips > 0) {
                    return new LearnUpgradeSpec(chips, matId, matCount);
                }
            }
        }
        return switch (targetGrade) {
            case 2 -> new LearnUpgradeSpec(3, OriginalRewardService.SIGIL_SHARD, 10_000L);
            case 3 -> new LearnUpgradeSpec(5, OriginalRewardService.SIGIL_SHARD, 20_000L);
            case 4 -> new LearnUpgradeSpec(10, REFINE_STONE_ITEM_ID, 100L);
            default -> new LearnUpgradeSpec(1, 0, 0L);
        };
    }

    private LearnForgetSpec resolveLearnForgetSpec(int chipItemId, int currentGrade) {
        if (c10Catalog != null) {
            OriginalC10Catalog.LearnSkillDef def = c10Catalog.getLearnSkill(chipItemId, currentGrade);
            if (def != null) {
                int costId = DEFAULT_FORGET_COST_ITEM_ID;
                long costAmt = DEFAULT_FORGET_COST_AMOUNT;
                if (!def.cost().isEmpty() && def.cost().get(0).length >= 2) {
                    costId = def.cost().get(0)[0];
                    costAmt = def.cost().get(0)[1];
                }
                int refId = OriginalRewardService.SIGIL_SHARD;
                long refAmt = 0L;
                if (!def.forgetRefund().isEmpty() && def.forgetRefund().get(0).length >= 2) {
                    refId = def.forgetRefund().get(0)[0];
                    refAmt = def.forgetRefund().get(0)[1];
                }
                if (refAmt > 0L) {
                    return new LearnForgetSpec(costId, costAmt, refId, refAmt);
                }
            }
        }
        long fallbackRefund = switch (currentGrade) {
            case 1 -> 1_250L;
            case 2 -> 11_000L;
            case 3 -> 32_250L;
            case 4 -> 84_000L;
            default -> 1_250L;
        };
        return new LearnForgetSpec(DEFAULT_FORGET_COST_ITEM_ID, DEFAULT_FORGET_COST_AMOUNT,
                OriginalRewardService.SIGIL_SHARD, fallbackRefund);
    }

    private static String materialLabel(int itemId) {
        return switch (itemId) {
            case OriginalRewardService.SIGIL_SHARD -> "Mảnh Ấn Ký";
            case REFINE_STONE_ITEM_ID -> "Đá Tinh Luyện";
            case OriginalRewardService.DIAMOND -> "Kim Cương";
            default -> "Vật phẩm #" + itemId;
        };
    }

    private static boolean canCascadeUpgradeTalent(TalentCode code,
                                                   int currentGrade,
                                                   long playerGold,
                                                   Map<TalentService.TalentKey, Integer> unequippedCounts) {
        if (code == null || currentGrade < 1 || currentGrade >= TalentCode.MAX_GRADE) {
            return false;
        }
        long directGold = TalentService.getMergeGoldCost(currentGrade);
        if (playerGold < directGold) {
            return false;
        }
        int[] pools = new int[TalentCode.MAX_GRADE + 1];
        for (int g = 1; g <= TalentCode.MAX_GRADE; g++) {
            pools[g] = unequippedCounts.getOrDefault(new TalentService.TalentKey(code, g), 0);
        }
        long[] goldLeft = new long[]{playerGold - directGold};
        return simulateTakeTalentCopy(currentGrade, pools, goldLeft)
                && simulateTakeTalentCopy(currentGrade, pools, goldLeft);
    }

    private static boolean simulateTakeTalentCopy(int grade, int[] pools, long[] goldLeft) {
        if (grade < 1) {
            return false;
        }
        if (pools[grade] > 0) {
            pools[grade] -= 1;
            return true;
        }
        if (grade == 1) {
            return false;
        }
        long synthCost = TalentService.getMergeGoldCost(grade - 1);
        if (goldLeft[0] < synthCost) {
            return false;
        }
        goldLeft[0] -= synthCost;
        for (int i = 0; i < TalentService.MERGE_REQUIRED_TOTAL; i++) {
            if (!simulateTakeTalentCopy(grade - 1, pools, goldLeft)) {
                return false;
            }
        }
        return true;
    }
}
