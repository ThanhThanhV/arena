package com.academy.arena.service;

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
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipmentSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalEquipmentItemDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalHeroLoadoutDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneItemBriefDto;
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

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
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
            if (!Objects.equals(ex.getEquippedSlotIndex(), slotIndex) && ex.getTalentCode() == item.getTalentCode()) {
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
                    eq == null ? 0 : eq.getGrade()
            ));
        }
        List<TalentBagBriefDto> availTalents = allTalents.stream()
                .filter(t -> t.getEquippedHeroId() == null && t.getEquippedOriginalHeroInstanceId() == null)
                .map(t -> new TalentBagBriefDto(t.getId(), t.getTalentCode().name(), t.getTalentCode().getDisplayName(), t.getGrade()))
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
                setBonuses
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
        return new RuneItemBriefDto(
                sg.getId(), sg.getSigilType().name(), sg.getSigilType().getDisplayName(),
                sg.getGrade().name(), sg.getGrade().getDisplayName(),
                sg.getSkill1Code().name(), sg.getSkill1Grade(),
                sg.getSkill2Code() == null ? null : sg.getSkill2Code().name(), sg.getSkill2Grade()
        );
    }

    private RelicBriefDto toRelicBrief(RelicInstance r) {
        return new RelicBriefDto(
                r.getId(), r.getSlotType().name(), r.getSlotType().getDisplayName(),
                r.getSetType().name(), r.getSetType().getDisplayName(),
                r.getGrade().name(), r.getGrade().getDisplayName(),
                r.getStars(), r.getEnhanceLevel()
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
