package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalEquipCompCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog.EquipmentItem;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.C10CatalogSummaryDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipCompRecipeDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSmeltResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSuiteBonusDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSynthesizeResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipmentSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalEquipmentItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalHeroLoadoutDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicWashResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneItemBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneRefineResultDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentBagBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.TalentSlotStateDto;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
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

    private static final int[] TALENT_UNLOCK_STARS = {1, 6, 9};
    private static final int MAX_ENHANCE_LEVEL = 20;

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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        sigilRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(p.getId(), hero.getId(), slotIndex)
                .ifPresent(prev -> {
                    prev.setEquippedOriginalHeroInstanceId(null);
                    prev.setEquippedSlotIndex(null);
                    sigilRepo.save(prev);
                });
        return buildLoadout(p.getId(), hero);
    }

    // ------------------------------------------------------------------ Thiên Phú (3 ô)

    @Transactional
    public OriginalHeroLoadoutDto equipTalent(long instanceId, int slotIndex, long talentItemId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        if (slotIndex < 0 || slotIndex >= TALENT_UNLOCK_STARS.length) {
            throw new IllegalArgumentException("Ô Thiên Phú không hợp lệ: " + slotIndex);
        }
        if (hero.getStars() < TALENT_UNLOCK_STARS[slotIndex]) {
            throw new IllegalStateException("Ô Thiên Phú " + (slotIndex + 1) + " mở ở " + TALENT_UNLOCK_STARS[slotIndex] + "★.");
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

    @Transactional
    public OriginalHeroLoadoutDto unequipTalent(long instanceId, int slotIndex) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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

    /**
     * C10 — Tinh Luyện Ấn Ký Đỏ/Vàng theo TAB_RuneRefine (Lv.1..3):
     * - Dùng Đá Tinh Luyện (1057) & Tinh Thạch (1056) nếu đủ trong túi gốc, ngược lại cho phép bù bằng Kim Cương (200/400/600 KC).
     * - Lv.1: +47.756 HP, +4.746 Công, +708 Thủ, +102 Tốc; Lv.2: +5% HP, +3% Công, +5% Thủ, +5% ST Bạo; Lv.3: nâng cấp kỹ năng Ấn Ký +1 bậc (tối đa IV).
     */
    @Transactional
    public RuneRefineResultDto refineRune(long sigilId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
     * C10 — Tẩy Luyện Bảo Khí theo TAB_TreasureRule.u_WashCost (50 KC thường / 200 KC cao cấp)
     * và roll thuộc tính phụ ngẫu nhiên theo TAB_TreasureRandomAtt.
     */
    @Transactional
    public RelicWashResultDto washRelic(long relicId, boolean highMode) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        rl.setSubStatType(rolled[0]);
        rl.setSubStatValue(rolled[1]);
        rl = relicRepo.save(rl);
        String subTxt = OriginalC10Catalog.formatAttribute(rolled[0], rolled[1]);
        return new RelicWashResultDto(
                "Tẩy Luyện thành công! Thuộc tính mới: " + subTxt,
                toRelicBrief(rl),
                p.getGems()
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        return new EquipSynthesizeResultDto(
                "Ghép thành công " + times + "× " + recipe.targetName() + "!",
                times, goldNeed, created
        );
    }

    @Transactional
    public EquipSynthesizeResultDto synthesizeAllEquipments() {
        if (equipCompCatalog == null) {
            throw new IllegalStateException("Catalog ghép trang bị chưa sẵn sàng.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        int totalCreated = 0;
        long totalGold = 0L;
        List<OriginalEquipmentItemDto> created = new ArrayList<>();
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
        return new EquipSynthesizeResultDto(
                "Ghép nhanh thành công " + totalCreated + " trang bị bậc cao!",
                totalCreated, totalGold, created
        );
    }

    @Transactional
    public EquipSmeltResultDto smeltLowEquipments(int maxQuality) {
        int safeMaxQ = Math.max(0, Math.min(4, maxQuality));
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        p.setGold(p.getGold() + goldGain);
        playerRepo.save(p);
        if (rewardService != null && forgePoints > 0) {
            rewardService.addStack(p.getId(), 8021, forgePoints); // 8021 = Điểm Đúc
        }
        return new EquipSmeltResultDto(
                "Đã nung chảy " + targets.size() + " trang bị → +" + goldGain + " Vàng & +" + forgePoints + " Điểm Đúc!",
                targets.size(), goldGain, forgePoints
        );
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
        List<TalentSlotStateDto> talentSlots = new ArrayList<>();
        for (int idx = 0; idx < TALENT_UNLOCK_STARS.length; idx++) {
            final int s = idx;
            TalentItemInstance eq = allTalents.stream()
                    .filter(t -> Objects.equals(t.getEquippedOriginalHeroInstanceId(), hero.getId()) && Objects.equals(t.getEquippedSlotIndex(), s))
                    .findFirst().orElse(null);
            talentSlots.add(new TalentSlotStateDto(
                    idx, TALENT_UNLOCK_STARS[idx], hero.getStars() >= TALENT_UNLOCK_STARS[idx],
                    eq == null ? null : eq.getId(),
                    eq == null ? null : eq.getTalentCode().name(),
                    eq == null ? null : eq.getTalentCode().getDisplayName(),
                    eq == null ? 0 : eq.getGrade(),
                    eq == null ? null : eq.getTalentCode().getDescription(eq.getGrade())
            ));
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
        return new RelicBriefDto(
                r.getId(), r.getSlotType().name(), r.getSlotType().getDisplayName(),
                r.getSetType().name(), r.getSetType().getDisplayName(),
                r.getGrade().name(), r.getGrade().getDisplayName(),
                r.getStars(), r.getEnhanceLevel(),
                td != null ? td.configId() : r.getOriginalConfigId(),
                iconId, origName, origSet, origSlot, baseStat,
                r.getSubStatType(), r.getSubStatValue(), subTxt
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
}
