package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.InventoryItem;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.InventoryDto;
import com.academy.arena.dto.InventoryOpenResultDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Comparator;
import java.util.List;

@Service
public class InventoryService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final InventoryItemRepository inventoryRepo;
    private final HeroInstanceRepository heroRepo;
    private final EquipmentService equipmentService;
    private final GameCatalog catalog;

    public InventoryService(PlayerBootstrapService bootstrapService,
                            PlayerProfileRepository playerRepo,
                            InventoryItemRepository inventoryRepo,
                            HeroInstanceRepository heroRepo,
                            EquipmentService equipmentService,
                            GameCatalog catalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.inventoryRepo = inventoryRepo;
        this.heroRepo = heroRepo;
        this.equipmentService = equipmentService;
        this.catalog = catalog;
    }

    @Transactional
    public void addItem(Long playerId, InventoryItemCode code, int delta) {
        if (delta <= 0) return;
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

    @Transactional(readOnly = true)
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
                        i.getItemCode().isRequiresHeroSelection()
                ))
                .toList();

        List<InventoryDto.HeroShardEntryDto> shardEntries = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .map(h -> {
                    HeroTemplate t = catalog.getHero(h.getTemplateCode());
                    return new InventoryDto.HeroShardEntryDto(
                            h.getId(),
                            t.name(),
                            t.faction().getDisplayName(),
                            t.faction().getColorHex(),
                            t.rarity().getColorHex(),
                            h.getStars(),
                            h.getShards()
                    );
                })
                .sorted(Comparator.comparingInt(InventoryDto.HeroShardEntryDto::shards).reversed())
                .toList();

        return new InventoryDto(itemDtos, shardEntries);
    }

    @Transactional
    public InventoryOpenResultDto openItem(InventoryItemCode code, Long heroId) {
        if (code == null) {
            throw new IllegalArgumentException("Mã vật phẩm không hợp lệ.");
        }
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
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
            default -> throw new IllegalArgumentException("Vật phẩm không hỗ trợ mở.");
        }

        item.setQuantity(item.getQuantity() - 1);
        inventoryRepo.save(item);

        return new InventoryOpenResultDto(msg, goldGained, expGained, shardsGained, targetHeroName, dropped);
    }
}
