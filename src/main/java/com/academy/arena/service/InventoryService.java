package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.HeroShardStash;
import com.academy.arena.domain.entity.InventoryItem;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.InventoryDto;
import com.academy.arena.dto.InventoryOpenResultDto;
import com.academy.arena.dto.RelicDto;
import com.academy.arena.dto.SigilDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.HeroShardStashRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class InventoryService {

    public static final int HERO_5STAR_FUSE_SHARD_COST = 50;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final InventoryItemRepository inventoryRepo;
    private final HeroInstanceRepository heroRepo;
    private final HeroShardStashRepository shardStashRepo;
    private final EquipmentService equipmentService;
    private final SigilService sigilService;
    private final RelicService relicService;
    private final GameCatalog catalog;
    private final OriginalHeroCatalog originalHeroCatalog;
    private final OriginalHeroInstanceRepository originalHeroRepo;

    public InventoryService(PlayerBootstrapService bootstrapService,
                            PlayerProfileRepository playerRepo,
                            InventoryItemRepository inventoryRepo,
                            HeroInstanceRepository heroRepo,
                            HeroShardStashRepository shardStashRepo,
                            EquipmentService equipmentService,
                            @Lazy SigilService sigilService,
                            @Lazy RelicService relicService,
                            GameCatalog catalog,
                            OriginalHeroCatalog originalHeroCatalog,
                            OriginalHeroInstanceRepository originalHeroRepo) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.inventoryRepo = inventoryRepo;
        this.heroRepo = heroRepo;
        this.shardStashRepo = shardStashRepo;
        this.equipmentService = equipmentService;
        this.sigilService = sigilService;
        this.relicService = relicService;
        this.catalog = catalog;
        this.originalHeroCatalog = originalHeroCatalog;
        this.originalHeroRepo = originalHeroRepo;
    }

    @Transactional
    public void addItem(Long playerId, InventoryItemCode code, int delta) {
        if (delta <= 0) return;
        playerRepo.findByIdForUpdate(playerId)
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        InventoryItem item = inventoryRepo.findByPlayerIdAndItemCode(playerId, code)
                .orElseGet(() -> {
                    InventoryItem created = new InventoryItem();
                    created.setPlayerId(playerId);
                    created.setItemCode(code);
                    created.setQuantity(0);
                    return created;
                });
        item.setQuantity(item.getQuantity() + delta);
        inventoryRepo.save(item);
    }

    @Transactional
    public InventoryDto getInventory() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();

        List<InventoryDto.InventoryItemDto> itemDtos = inventoryRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .filter(i -> i.getQuantity() > 0)
                .map(i -> new InventoryDto.InventoryItemDto(
                        i.getItemCode(),
                        i.getItemCode().getDisplayName(),
                        i.getItemCode().getIcon(),
                        i.getItemCode().getDescription(),
                        i.getQuantity(),
                        i.getItemCode().isRequiresHeroSelection(),
                        i.getItemCode().getSelectionKind()
                ))
                .toList();

        List<HeroInstance> ownedHeroes = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<String, Integer> ownedShardTotals = new HashMap<>();
        List<InventoryDto.HeroShardEntryDto> shardEntries = new ArrayList<>();
        for (HeroInstance h : ownedHeroes) {
            HeroTemplate t = catalog.getHero(h.getTemplateCode());
            ownedShardTotals.merge(h.getTemplateCode(), h.getShards(), Integer::sum);
            shardEntries.add(new InventoryDto.HeroShardEntryDto(
                    h.getId(),
                    h.getTemplateCode(),
                    t.assetKey(),
                    t.name(),
                    t.faction().getDisplayName(),
                    t.faction().getColorHex(),
                    t.rarity().getColorHex(),
                    h.getStars(),
                    h.getShards()
            ));
        }

        List<HeroShardStash> stashes = shardStashRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<String, Integer> stashByCode = new HashMap<>();
        for (HeroShardStash st : stashes) {
            if (st.getShards() <= 0) continue;
            HeroTemplate t = catalog.getHero(st.getTemplateCode());
            if (t == null) continue;
            stashByCode.merge(st.getTemplateCode(), st.getShards(), Integer::sum);
            shardEntries.add(new InventoryDto.HeroShardEntryDto(
                    null,
                    t.code(),
                    t.assetKey(),
                    t.name(),
                    t.faction().getDisplayName(),
                    t.faction().getColorHex(),
                    t.rarity().getColorHex(),
                    t.rarity().getBaseStars(),
                    st.getShards()
            ));
        }
        shardEntries.sort(Comparator.comparingInt(InventoryDto.HeroShardEntryDto::shards).reversed());

        List<InventoryDto.FiveStarHeroChoiceDto> fiveStarHeroes = catalog.getHeroesByRarity(Rarity.SSR).stream()
                .map(t -> {
                    boolean owned = ownedShardTotals.containsKey(t.code());
                    int curShards = ownedShardTotals.getOrDefault(t.code(), 0) + stashByCode.getOrDefault(t.code(), 0);
                    return new InventoryDto.FiveStarHeroChoiceDto(
                            t.code(),
                            t.assetKey(),
                            t.name(),
                            t.title(),
                            t.faction().name(),
                            t.faction().getDisplayName(),
                            t.faction().getColorHex(),
                            t.role().getDisplayName(),
                            owned,
                            curShards
                    );
                })
                .toList();

        return new InventoryDto(itemDtos, shardEntries, fiveStarHeroes);
    }

    @Transactional
    public InventoryOpenResultDto openItem(InventoryItemCode code, Long heroId, String choiceCode) {
        if (code == null) {
            throw new IllegalArgumentException("Mã vật phẩm không hợp lệ.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        InventoryItem item = inventoryRepo.findByPlayerIdAndItemCode(profile.getId(), code)
                .filter(i -> i.getQuantity() > 0)
                .orElseThrow(() -> new IllegalStateException("Bạn không còn vật phẩm " + code.getDisplayName() + " trong túi."));

        EquipmentDto dropped = null;
        long goldGained = 0L;
        long expGained = 0L;
        int shardsGained = 0;
        String targetHeroName = null;
        String msg;

        switch (code) {
            case GEAR_CHEST_BLUE -> {
                dropped = equipmentService.grantChestEquipment(profile.getId(), EquipmentGrade.BLUE, 0.25);
                msg = "Mở Rương nhận được: " + dropped.slotName() + " [" + dropped.gradeName() + "] (" + dropped.setName() + ")!";
            }
            case SHARD_SELECTOR_25 -> {
                if (heroId == null) {
                    throw new IllegalArgumentException("Vui lòng chọn một anh hùng để nhận 25 mảnh.");
                }
                HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                        .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));
                hero.setShards(hero.getShards() + 25);
                heroRepo.save(hero);
                shardsGained = 25;
                targetHeroName = catalog.getHero(hero.getTemplateCode()).name();
                msg = "Đã nhận +25 Mảnh cho tướng " + targetHeroName + "!";
            }
            case GOLD_POUCH -> {
                goldGained = 5000L;
                profile.setGold(profile.getGold() + goldGained);
                playerRepo.save(profile);
                msg = "Mở Túi Vàng nhận +5.000 Vàng!";
            }
            case EXP_POUCH -> {
                expGained = 4000L;
                profile.setHeroExp(profile.getHeroExp() + expGained);
                playerRepo.save(profile);
                msg = "Đọc Sách EXP nhận +4.000 EXP Tướng!";
            }
            case RED_EQUIP_SET_BOX -> {
                EquipmentSetType setType = parseEnumChoice(EquipmentSetType.class, choiceCode, "Vui lòng chọn 1 bộ Trang Bị phẩm Đỏ.");
                List<EquipmentDto> grantedSet = equipmentService.grantEquipmentSet(profile.getId(), setType, EquipmentGrade.RED);
                dropped = grantedSet.isEmpty() ? null : grantedSet.get(0);
                msg = "🎁 Đã nhận trọn bộ 4 món [" + setType.getDisplayName() + " - Phẩm Đỏ] vào Túi Trang Bị!";
            }
            case RED_SIGIL_BOX -> {
                SigilType sigilType = parseEnumChoice(SigilType.class, choiceCode, "Vui lòng chọn 1 loại Ấn Ký phẩm Đỏ.");
                SigilDto grantedSigil = sigilService.grantSelectedSigil(profile.getId(), sigilType, SigilGrade.RED);
                String skillSummary = grantedSigil.skill1Name() + " C." + grantedSigil.skill1Grade()
                        + (grantedSigil.skill2Name() != null ? " + " + grantedSigil.skill2Name() + " C." + grantedSigil.skill2Grade() : "");
                msg = "🔮 Đã nhận [" + grantedSigil.typeName() + " - Phẩm Đỏ] (" + skillSummary + ") vào Túi Ấn Ký!";
            }
            case RED_RELIC_SET_BOX -> {
                RelicSetType setType = parseEnumChoice(RelicSetType.class, choiceCode, "Vui lòng chọn 1 bộ Bảo Khí phẩm Đỏ.");
                List<RelicDto> grantedSet = relicService.grantRelicSet(profile.getId(), setType, RelicGrade.LEGENDARY);
                msg = "👑 Đã nhận trọn bộ " + grantedSet.size() + " món Bảo Khí [" + setType.getDisplayName() + " - Phẩm Đỏ] vào Túi Bảo Khí!";
            }
            case HERO_5STAR_SHARD_BOX -> {
                if (choiceCode == null || choiceCode.isBlank()) {
                    throw new IllegalArgumentException("Vui lòng chọn 1 anh hùng 5★ để nhận 50 mảnh.");
                }
                HeroTemplate template = catalog.getHero(choiceCode.trim().toUpperCase());
                if (template == null || template.rarity() != Rarity.SSR) {
                    throw new IllegalArgumentException("Chỉ có thể chọn anh hùng 5★ (SSR) hợp lệ.");
                }
                shardsGained = HERO_5STAR_FUSE_SHARD_COST;
                targetHeroName = template.name();

                List<HeroInstance> ownedCopies = heroRepo.findByPlayerIdAndTemplateCodeOrderByIdAsc(profile.getId(), template.code());
                if (!ownedCopies.isEmpty()) {
                    HeroInstance mainCopy = ownedCopies.stream()
                            .max(Comparator.comparingInt(HeroInstance::getStars)
                                    .thenComparingInt(HeroInstance::getLevel)
                                    .thenComparingInt(HeroInstance::getShards))
                            .orElse(ownedCopies.get(0));
                    mainCopy.setShards(mainCopy.getShards() + HERO_5STAR_FUSE_SHARD_COST);
                    heroRepo.save(mainCopy);
                    msg = "⭐ Đã nhận +50 Mảnh tướng 5★ [" + template.name() + "]!";
                } else {
                    HeroShardStash stash = shardStashRepo.findByPlayerIdAndTemplateCode(profile.getId(), template.code())
                            .orElseGet(() -> {
                                HeroShardStash s = new HeroShardStash();
                                s.setPlayerId(profile.getId());
                                s.setTemplateCode(template.code());
                                s.setShards(0);
                                return s;
                            });
                    stash.setShards(stash.getShards() + HERO_5STAR_FUSE_SHARD_COST);
                    shardStashRepo.save(stash);
                    msg = "⭐ Đã nhận +50 Mảnh tướng 5★ [" + template.name() + "] vào Túi Mảnh (đủ 50 mảnh để ghép triệu hồi)!";
                }
            }
            case ORIGINAL_HERO_SELECTOR_BOX -> {
                if (choiceCode == null || choiceCode.isBlank()) {
                    throw new IllegalArgumentException("Vui lòng chọn 1 Anh Hùng gốc muốn nhận.");
                }
                long originalHeroId;
                try {
                    originalHeroId = Long.parseLong(choiceCode.trim());
                } catch (NumberFormatException ex) {
                    throw new IllegalArgumentException("Mã Anh Hùng gốc không hợp lệ: " + choiceCode);
                }
                JsonNode heroNode = originalHeroCatalog.getHero(originalHeroId);
                if (!heroNode.path("playable").asBoolean(false)) {
                    throw new IllegalArgumentException("Không thể chọn NPC hoặc placeholder từ Hòm Anh Hùng Tự Chọn.");
                }
                long ownedCount = originalHeroRepo.countByPlayerId(profile.getId());
                if (ownedCount >= OriginalHeroSummonService.MAX_HERO_SLOTS) {
                    throw new IllegalStateException("Kho Anh Hùng gốc đã đầy (" + ownedCount + "/"
                            + OriginalHeroSummonService.MAX_HERO_SLOTS + "). Hãy điều trả bớt trước khi mở hòm.");
                }
                int stars = Math.max(1, heroNode.path("initialStar").asInt(5));
                OriginalHeroInstance inst = new OriginalHeroInstance();
                inst.setPlayerId(profile.getId());
                inst.setOriginalHeroId(originalHeroId);
                inst.setLevel(1);
                inst.setBreakthrough(0);
                inst.setStars(stars);
                inst.setShards(0);
                originalHeroRepo.save(inst);

                String origName = heroNode.path("originalName").asText("");
                targetHeroName = !origName.isBlank() ? origName : heroNode.path("name").asText("Hero #" + originalHeroId);
                msg = "🎁 Đã nhận Anh Hùng [" + targetHeroName + " " + stars + "★] vào Kho Anh Hùng!";
            }
            default -> throw new IllegalArgumentException("Vật phẩm không hỗ trợ mở.");
        }

        item.setQuantity(item.getQuantity() - 1);
        inventoryRepo.save(item);

        return new InventoryOpenResultDto(msg, goldGained, expGained, shardsGained, targetHeroName, dropped);
    }

    @Transactional
    public InventoryOpenResultDto fuseHeroShards(String templateCode) {
        if (templateCode == null || templateCode.isBlank()) {
            throw new IllegalArgumentException("Mã anh hùng không hợp lệ.");
        }
        String cleanCode = templateCode.trim().toUpperCase();
        HeroTemplate template = catalog.getHero(cleanCode);
        if (template == null) {
            throw new IllegalArgumentException("Không tìm thấy mẫu anh hùng: " + cleanCode);
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        long currentHeroes = heroRepo.countByPlayerId(profile.getId());
        if (currentHeroes >= SummonService.MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho tướng đã đầy (" + currentHeroes + "/" + SummonService.MAX_HERO_SLOTS + "). Hãy dọn bớt trước khi ghép mảnh!");
        }

        HeroShardStash stash = shardStashRepo.findByPlayerIdAndTemplateCode(profile.getId(), cleanCode)
                .filter(s -> s.getShards() >= HERO_5STAR_FUSE_SHARD_COST)
                .orElseThrow(() -> new IllegalStateException("Cần đủ " + HERO_5STAR_FUSE_SHARD_COST + " mảnh " + template.name() + " để ghép triệu hồi."));

        int remain = stash.getShards() - HERO_5STAR_FUSE_SHARD_COST;
        if (remain <= 0) {
            shardStashRepo.delete(stash);
        } else {
            stash.setShards(remain);
            shardStashRepo.save(stash);
        }

        HeroInstance h = new HeroInstance();
        h.setPlayerId(profile.getId());
        h.setTemplateCode(template.code());
        h.setLevel(1);
        h.setTier(1);
        h.setStars(template.rarity().getBaseStars());
        h.setShards(0);
        heroRepo.save(h);
        CodexService.appendUnlockedCode(profile, template.code());
        playerRepo.save(profile);

        return new InventoryOpenResultDto(
                "✨ Ghép thành công 50 mảnh → Nhận anh hùng 5★ [" + template.name() + "] vào Kho Anh Hùng!",
                0L, 0L, 0, template.name(), null
        );
    }

    private <E extends Enum<E>> E parseEnumChoice(Class<E> enumType, String raw, String emptyMsg) {
        if (raw == null || raw.isBlank()) {
            throw new IllegalArgumentException(emptyMsg);
        }
        try {
            return Enum.valueOf(enumType, raw.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            throw new IllegalArgumentException("Lựa chọn không hợp lệ: " + raw);
        }
    }
}
