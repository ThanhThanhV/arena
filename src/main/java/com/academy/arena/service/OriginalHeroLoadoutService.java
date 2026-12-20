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
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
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
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicExchangeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicSellResultDto;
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
import java.util.EnumMap;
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
        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(p.getId());
        for (RelicSlotType slotType : RelicSlotType.values()) {
            RelicInstance current = all.stream()
                    .filter(r -> Objects.equals(r.getEquippedOriginalHeroInstanceId(), hero.getId()) && r.getSlotType() == slotType)
                    .findFirst().orElse(null);
            RelicInstance best = all.stream()
                    .filter(r -> r.getEquippedHeroId() == null && r.getEquippedOriginalHeroInstanceId() == null && r.getSlotType() == slotType)
                    .max(Comparator.comparingInt(OriginalHeroLoadoutService::relicScore))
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
        for (RelicInstance r : relicRepo.findByPlayerIdAndEquippedOriginalHeroInstanceId(p.getId(), hero.getId())) {
            r.setEquippedOriginalHeroInstanceId(null);
            relicRepo.save(r);
        }
        return buildLoadout(p.getId(), hero);
    }

    /** Gỡ toàn bộ Trang bị / Rune / Thiên Phú / Bảo Khí của 1 bản thể (dùng khi Tái sinh / Điều trả / làm phôi). */
    public void unequipEverythingFromHero(long playerId, long originalHeroInstanceId) {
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

        String nextBonusDesc = switch (nextLv) {
            case 1 -> "Tinh luyện +1: +47.756 HP • +4.746 Công • +708 Thủ • +102 Tốc";
            case 2 -> "Tinh luyện +2: +5% HP • +3% Công • +5% Thủ • +5% ST Bạo";
            case 3 -> "Tinh luyện +3 (Tối đa): Nâng cấp toàn bộ kỹ năng Ấn Ký +1 bậc (tối đa IV)";
            default -> "Ấn Ký không thể Tinh Luyện thêm.";
        };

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
     * - Lv.1: +47.756 HP, +4.746 Công, +708 Thủ, +102 Tốc; Lv.2: +5% HP, +3% Công, +5% Thủ, +5% ST Bạo; Lv.3: nâng cấp kỹ năng Ấn Ký +1 bậc (tối đa IV).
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

    /**
     * C10 / F11 — Tẩy Luyện Bảo Khí (TREASURE_WASH) theo TAB_TreasureRule.u_WashCost (50 KC thường / 200 KC cao cấp)
     * và roll thuộc tính phụ ngẫu nhiên theo TAB_TreasureRandomAtt.
     * - previewOnly=false (tương thích ngược): áp dụng thẳng thuộc tính phụ.
     * - previewOnly=true (chuẩn UITreasureWash.lua): lưu bản xem trước vào pendingSubStat, người chơi bấm Lưu (replaceRelicWash) để áp dụng.
     */
    @Transactional
    public RelicWashResultDto washRelic(long relicId, boolean highMode) {
        return washRelic(relicId, highMode, false);
    }

    @Transactional
    public RelicWashResultDto washRelic(long relicId, boolean highMode, boolean previewOnly) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance rl = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        int gemCost = c10Catalog != null
                ? (highMode ? c10Catalog.getHighWashGemCost() : c10Catalog.getNormalWashGemCost())
                : (highMode ? 200 : 50);
        if (p.getGems() < gemCost) {
            throw new IllegalStateException("Cần " + gemCost + " Kim Cương để Tẩy Luyện Bảo Khí.");
        }
        p.setGems(p.getGems() - gemCost);
        playerRepo.save(p);

        int[] rolled = c10Catalog != null
                ? c10Catalog.rollTreasureSubStat(rl.getGrade(), highMode, java.util.concurrent.ThreadLocalRandom.current())
                : new int[]{7, highMode ? 280 : 180};
        rl.setWashCount(rl.getWashCount() + 1);
        if (previewOnly) {
            rl.setPendingSubStatType(rolled[0]);
            rl.setPendingSubStatValue(rolled[1]);
        } else {
            rl.setSubStatType(rolled[0]);
            rl.setSubStatValue(rolled[1]);
            rl.setPendingSubStatType(null);
            rl.setPendingSubStatValue(null);
        }
        rl = relicRepo.save(rl);
        String subTxt = OriginalC10Catalog.formatAttribute(rolled[0], rolled[1]);
        String msg = previewOnly
                ? "Đã tẩy ra thuộc tính mới: " + subTxt + " (bấm Lưu để thay thế)."
                : "Tẩy Luyện thành công! Thuộc tính mới: " + subTxt;
        return new RelicWashResultDto(msg, toRelicBrief(rl), p.getGems());
    }

    /** F11 — TREASURE_REPLACE: Lưu thuộc tính Tẩy Luyện đang xem trước vào Bảo Khí. */
    @Transactional
    public RelicWashResultDto replaceRelicWash(long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance rl = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        if (rl.getPendingSubStatType() == null || rl.getPendingSubStatValue() == null || rl.getPendingSubStatValue() <= 0) {
            throw new IllegalStateException("Chưa có kết quả Tẩy Luyện mới để lưu.");
        }
        rl.setSubStatType(rl.getPendingSubStatType());
        rl.setSubStatValue(rl.getPendingSubStatValue());
        rl.setPendingSubStatType(null);
        rl.setPendingSubStatValue(null);
        rl = relicRepo.save(rl);
        String subTxt = OriginalC10Catalog.formatAttribute(rl.getSubStatType(), rl.getSubStatValue());
        return new RelicWashResultDto("Đã lưu thuộc tính Tẩy Luyện: " + subTxt + "!", toRelicBrief(rl), p.getGems());
    }

    /**
     * F11 — TREASURE_SYNTHESIS (UITreasureMixChoose.lua / TAB_Treasure.u_Synthesis):
     * Hợp thành 3→1 Bảo Khí cùng bộ, cùng vị trí, cùng phẩm & cùng sao (1 chính + 2 phôi chưa mặc) để tăng +1★ (tối đa 4★).
     * Tiêu hao Vàng tăng sao theo bậc (50.000 × sao hiện tại) và cập nhật originalConfigId chuẩn TAB_Treasure.
     */
    @Transactional
    public RelicSynthesizeResultDto synthesizeRelic(long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance target = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        int maxStars = Math.min(4, target.getGrade().getMaxStars());
        if (target.getStars() >= maxStars) {
            throw new IllegalStateException("Bảo Khí đã đạt tối đa " + maxStars + "★, không thể hợp thành tiếp.");
        }
        List<RelicInstance> fodders = relicRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .filter(r -> !Objects.equals(r.getId(), target.getId())
                        && RelicService.isUnequipped(r)
                        && r.getSlotType() == target.getSlotType()
                        && r.getSetType() == target.getSetType()
                        && r.getGrade() == target.getGrade()
                        && r.getStars() == target.getStars())
                .toList();
        if (fodders.size() < 2) {
            throw new IllegalStateException("Cần thêm 2 Bảo Khí chưa mặc cùng bộ, cùng ô, cùng phẩm "
                    + target.getStars() + "★ để hợp thành 3→1 (hiện có " + fodders.size() + "/2).");
        }
        long goldCost = 50_000L * Math.max(1, target.getStars());
        if (p.getGold() < goldCost) {
            throw new IllegalStateException("Không đủ Vàng để hợp thành Bảo Khí (cần " + goldCost + " Vàng).");
        }
        p.setGold(p.getGold() - goldCost);
        playerRepo.save(p);

        relicRepo.deleteAll(fodders.subList(0, 2));
        int nextStars = target.getStars() + 1;
        target.setStars(nextStars);
        if (c10Catalog != null) {
            OriginalC10Catalog.TreasureDef nextDef = c10Catalog.resolveTreasure(
                    target.getSetType(), target.getSlotType(), target.getGrade(), nextStars, null);
            if (nextDef != null) {
                target.setOriginalConfigId(nextDef.configId());
            }
        }
        RelicInstance saved = relicRepo.save(target);
        RelicBriefDto brief = toRelicBrief(saved);
        return new RelicSynthesizeResultDto(
                "Hợp thành thành công! " + brief.originalName() + " đạt " + nextStars + "★!",
                brief, 2, goldCost, p.getGold()
        );
    }

    /**
     * F11 — TREASURE_EXCHANGE (UITreasureChange.lua / TAB_TreasureRule.ExchangeGrade=3 / TAB_Treasure.u_Exchange={{8002,100}}):
     * Hoán đổi Bảo Khí bậc 3 (Truyền Thuyết / Hoàn Mỹ) sang bộ Bảo Khí khác cùng ô & cùng sao, tốn 100 Kim Cương.
     */
    @Transactional
    public RelicExchangeResultDto exchangeRelic(long relicId, String targetSetName) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance rl = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        if (rl.getGrade() != RelicGrade.LEGENDARY && rl.getGrade() != RelicGrade.PERFECT) {
            throw new IllegalStateException("Chỉ Bảo Khí phẩm Truyền Thuyết / Hoàn Mỹ (bậc 3) mới có thể Hoán Đổi Bộ.");
        }
        RelicSetType targetSet;
        try {
            targetSet = RelicSetType.valueOf(targetSetName == null ? "" : targetSetName.trim().toUpperCase(java.util.Locale.ROOT));
        } catch (IllegalArgumentException ex) {
            throw new IllegalArgumentException("Bộ Bảo Khí đích không hợp lệ: " + targetSetName);
        }
        if (targetSet == rl.getSetType()) {
            throw new IllegalStateException("Bảo Khí đã thuộc bộ " + targetSet.getDisplayName() + " rồi.");
        }
        long gemCost = 100L; // TAB_Treasure.u_Exchange = {{8002, 100}}
        if (p.getGems() < gemCost) {
            throw new IllegalStateException("Không đủ Kim Cương để Hoán Đổi Bảo Khí (cần " + gemCost + " KC).");
        }
        p.setGems(p.getGems() - gemCost);
        playerRepo.save(p);

        rl.setSetType(targetSet);
        if (c10Catalog != null) {
            OriginalC10Catalog.TreasureDef td = c10Catalog.resolveTreasure(
                    targetSet, rl.getSlotType(), rl.getGrade(), rl.getStars(), null);
            if (td != null) {
                rl.setOriginalConfigId(td.configId());
            }
        }
        rl = relicRepo.save(rl);
        RelicBriefDto brief = toRelicBrief(rl);
        return new RelicExchangeResultDto(
                "Đã hoán đổi thành " + brief.originalName() + "!",
                brief, gemCost, p.getGems()
        );
    }

    /**
     * F11 — UIBagSellTreasure (TAB_Treasure.u_Sell):
     * Bán / phân giải Bảo Khí chưa mặc, nhận Tinh Hoa Bảo Khí (1059) & Vàng (8001) qua OriginalRewardService (I1).
     */
    @Transactional
    public RelicSellResultDto sellRelic(long relicId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        RelicInstance rl = relicRepo.findByIdAndPlayerId(relicId, p.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Bảo Khí."));
        if (!RelicService.isUnequipped(rl)) {
            throw new IllegalStateException("Không thể bán Bảo Khí đang được trang bị! Hãy tháo ra trước.");
        }
        int gradeTier = rl.getGrade() != null ? rl.getGrade().getTier() : 1;
        int stars = Math.max(1, rl.getStars());
        // TAB_Treasure.u_Sell: 1059 (Tinh Hoa Bảo Khí) = 4..28 theo phẩm & sao + Vàng hoàn trả
        long essence = switch (gradeTier) {
            case 1 -> 4L + (stars - 1) * 6L;
            case 2 -> 7L + (stars - 1) * 7L;
            case 3 -> 10L + (stars - 1) * 8L;
            default -> 14L + (stars - 1) * 10L;
        };
        long goldGain = 5_000L * gradeTier * stars + rl.getEnhanceLevel() * 1_000L;
        relicRepo.delete(rl);
        if (rewardService != null) {
            rewardService.grant(p, List.of(
                    new OriginalDropService.ItemStack(OriginalRewardService.GOLD, goldGain),
                    new OriginalDropService.ItemStack(1059, essence)
            ));
        } else {
            p.setGold(p.getGold() + goldGain);
        }
        playerRepo.save(p);
        return new RelicSellResultDto(
                "Đã phân giải Bảo Khí → +" + goldGain + " Vàng & +" + essence + " Tinh Hoa Bảo Khí!",
                goldGain, essence, p.getGold()
        );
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

    private OriginalHeroLoadoutDto buildLoadout(long playerId, OriginalHeroInstance hero) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        List<OriginalEquipmentInstance> allEquip = equipRepo.findByPlayerIdOrderByIdAsc(playerId);

        List<EquipmentSlotStateDto> equipSlots = new ArrayList<>();
        for (int slot = 0; slot < base.equipmentTypes().size(); slot++) {
            int type = base.equipmentTypes().get(slot);
            final int s = slot;
            OriginalEquipmentItemDto equipped = allEquip.stream()
                    .filter(i -> Objects.equals(i.getEquippedOriginalHeroInstanceId(), hero.getId()) && Objects.equals(i.getEquippedSlotIndex(), s))
                    .findFirst().map(this::toEquipDto).orElse(null);
            List<OriginalEquipmentItemDto> avail = allEquip.stream()
                    .filter(i -> i.getEquippedOriginalHeroInstanceId() == null)
                    .filter(i -> equipmentCatalog.get(i.getConfigId()).itemType() == type)
                    .sorted(Comparator.comparingInt(this::equipmentScore).reversed())
                    .map(this::toEquipDto)
                    .toList();
            equipSlots.add(new EquipmentSlotStateDto(slot, type, slotLabelForType(type), equipped, avail));
        }

        List<SigilInstance> allSigils = sigilRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<RuneSlotStateDto> runeSlots = new ArrayList<>();
        for (int idx = 0; idx < base.runeSlots().size(); idx++) {
            OriginalHeroBaseProfile.RuneSlot r = base.runeSlots().get(idx);
            final int s = idx;
            RuneItemBriefDto eq = allSigils.stream()
                    .filter(sg -> Objects.equals(sg.getEquippedOriginalHeroInstanceId(), hero.getId()) && Objects.equals(sg.getEquippedSlotIndex(), s))
                    .findFirst().map(this::toRuneBrief).orElse(null);
            runeSlots.add(new RuneSlotStateDto(idx, r.runeType(), r.requiredHeroLevel(), r.requiredHeroStars(),
                    isRuneSlotUnlocked(hero, r), eq));
        }
        List<RuneItemBriefDto> availRunes = allSigils.stream()
                .filter(sg -> sg.getEquippedHeroId() == null && sg.getEquippedOriginalHeroInstanceId() == null)
                .map(this::toRuneBrief).toList();

        List<TalentItemInstance> allTalents = talentRepo.findByPlayerIdOrderByIdAsc(playerId);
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
            TalentItemInstance eq = allTalents.stream()
                    .filter(t -> Objects.equals(t.getEquippedOriginalHeroInstanceId(), hero.getId()) && Objects.equals(t.getEquippedSlotIndex(), s))
                    .findFirst().orElse(null);
            boolean unlocked = hero.getStars() >= rule.requiredHeroStars();
            if (eq == null) {
                talentSlots.add(new TalentSlotStateDto(
                        idx, rule.requiredHeroStars(), unlocked,
                        null, null, null, 0, null,
                        TalentCode.MAX_GRADE, null, 0, TalentService.MERGE_REQUIRED_FODDER, 0L, false, false,
                        rule.talentType(), 0, 0, 0, 0, null, 0L, 0L, false,
                        DEFAULT_FORGET_COST_ITEM_ID, DEFAULT_FORGET_COST_AMOUNT,
                        OriginalRewardService.SIGIL_SHARD, 0L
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
                        nextMatId, nextMatName, nextMatNeed, nextMatOwned, canLearnUp,
                        fgSpec.costItemId(), fgSpec.costAmount(),
                        fgSpec.refundItemId(), fgSpec.refundAmount()
                ));
            }
        }
        List<TalentBagBriefDto> availTalents = allTalents.stream()
                .filter(t -> t.getEquippedHeroId() == null && t.getEquippedOriginalHeroInstanceId() == null)
                .map(t -> new TalentBagBriefDto(
                        t.getId(), t.getTalentCode().name(), t.getTalentCode().getDisplayName(),
                        t.getGrade(), t.getTalentCode().getDescription(t.getGrade())))
                .toList();

        List<RelicInstance> allRelics = relicRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<RelicInstance> eqRelics = allRelics.stream()
                .filter(r -> Objects.equals(r.getEquippedOriginalHeroInstanceId(), hero.getId()))
                .toList();
        List<RelicBriefDto> availRelics = allRelics.stream()
                .filter(r -> r.getEquippedHeroId() == null && r.getEquippedOriginalHeroInstanceId() == null)
                .map(this::toRelicBrief).toList();

        Map<RelicSetType, Integer> setCounts = new EnumMap<>(RelicSetType.class);
        for (RelicInstance r : eqRelics) {
            setCounts.merge(r.getSetType(), 1, Integer::sum);
        }
        List<String> setBonuses = new ArrayList<>();
        for (Map.Entry<RelicSetType, Integer> e : setCounts.entrySet()) {
            if (e.getValue() >= 2) setBonuses.add(e.getKey().getDisplayName() + " (2 món): " + e.getKey().getTwoPieceDesc());
            if (e.getValue() >= 4) setBonuses.add(e.getKey().getDisplayName() + " (4 món): " + e.getKey().getFourPieceDesc());
        }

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
                equipSuiteBonuses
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
            case 1 -> "Tinh luyện +1: +47.756 HP • +4.746 Công • +708 Thủ • +102 Tốc";
            case 2 -> "Tinh luyện +2: +47.756 HP, +5% HP • +4.746 Công, +3% Công • +5% Thủ • +5% ST Bạo";
            case 3 -> "Tinh luyện +3 (Tối đa): Toàn bộ chỉ số + kỹ năng Ấn Ký +1 bậc";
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
        String subTxt = (r.getSubStatType() != null && r.getSubStatValue() != null && r.getSubStatValue() > 0)
                ? OriginalC10Catalog.formatAttribute(r.getSubStatType(), r.getSubStatValue())
                : null;
        String pendingSubTxt = (r.getPendingSubStatType() != null && r.getPendingSubStatValue() != null && r.getPendingSubStatValue() > 0)
                ? OriginalC10Catalog.formatAttribute(r.getPendingSubStatType(), r.getPendingSubStatValue())
                : null;
        return new RelicBriefDto(
                r.getId(), r.getSlotType().name(), r.getSlotType().getDisplayName(),
                r.getSetType().name(), r.getSetType().getDisplayName(),
                r.getGrade().name(), r.getGrade().getDisplayName(),
                r.getStars(), r.getEnhanceLevel(),
                td != null ? Integer.valueOf(td.configId()) : r.getOriginalConfigId(),
                iconId, origName, origSet, origSlot, baseStat,
                r.getSubStatType(), r.getSubStatValue(), subTxt,
                r.getPendingSubStatType(), r.getPendingSubStatValue(), pendingSubTxt,
                r.getWashCount()
        );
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

    private static int relicScore(RelicInstance r) {
        return r.getGrade().ordinal() * 1000 + r.getStars() * 100 + r.getEnhanceLevel() * 10;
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
