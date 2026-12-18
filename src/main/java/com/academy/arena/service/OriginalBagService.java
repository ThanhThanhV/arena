package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalBagDtos.BagActionResultDto;
import com.academy.arena.dto.OriginalBagDtos.BagItemDto;
import com.academy.arena.dto.OriginalBagDtos.BagOverviewDto;
import com.academy.arena.dto.OriginalBagDtos.GiftChoiceDto;
import com.academy.arena.dto.OriginalBagDtos.OriginalBagEquipmentDto;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * GĐ 6.0d — Nghiệp vụ Túi Đồ Gốc (`item_pb`) chạy trực tiếp trên `original_item_stacks` + `TAB_Item`:
 * - Mở rương ngẫu nhiên (`ItemType 3001` / `dropId > 0`) qua `OriginalDropService` + `OriginalRewardService`.
 * - Mở hộp tự chọn (`ItemType 3002` / `giftItem`) theo `choiceIndex`.
 * - Ghép mảnh tướng cụ thể (`ItemType 6001`: `heroId = itemId - 1600000`) & mảnh ngẫu nhiên theo sao/hệ (`ItemType 6009`).
 * - Bán vật phẩm có `sellPrice > 0` nhận Vàng (`8001`).
 */
@Service
public class OriginalBagService {

    public static final int TYPE_RANDOM_SHARD = 6009;
    private static final int SHARD_HERO_ID_OFFSET = 1_600_000;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalEquipmentInstanceRepository equipRepo;
    private final OriginalEquipmentCatalog equipmentCatalog;

    public OriginalBagService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalItemStackRepository stackRepo,
            OriginalItemCatalog itemCatalog,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroInstanceRepository heroRepo,
            OriginalEquipmentInstanceRepository equipRepo,
            OriginalEquipmentCatalog equipmentCatalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stackRepo = stackRepo;
        this.itemCatalog = itemCatalog;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.heroCatalog = heroCatalog;
        this.heroRepo = heroRepo;
        this.equipRepo = equipRepo;
        this.equipmentCatalog = equipmentCatalog;
    }

    @Transactional(readOnly = true)
    public BagOverviewDto getBag() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        List<BagItemDto> items = new ArrayList<>();
        List<BagItemDto> shards = new ArrayList<>();

        for (OriginalItemStack st : stackRepo.findByPlayerIdOrderByItemIdAsc(player.getId())) {
            if (st.getCount() <= 0 || st.getItemId() == OriginalRewardService.PLAYER_EXP) continue;
            OriginalItemCatalog.Item def = itemCatalog.get(st.getItemId());
            if (def == null) continue;
            // C10 + E4: Ấn Ký (7001), Chip Thiên Phú (9001), Bảo Khí (10001), Thẻ Quyết Đấu Duel Disk (12001) hiển thị tại các tab chuyên biệt của UIBag
            if (def.itemType() == 7001 || def.itemType() == 9001 || def.itemType() == 10001 || def.itemType() == 12001) continue;
            BagItemDto dto = toDto(def, st.getCount());
            if (dto.composableShard()) {
                shards.add(dto);
            } else {
                items.add(dto);
            }
        }

        List<OriginalBagEquipmentDto> equips = new ArrayList<>();
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdOrderByIdAsc(player.getId())) {
            if (eq.getEquippedOriginalHeroInstanceId() != null) continue;
            var def = equipmentCatalog.get(eq.getConfigId());
            if (def == null) continue;
            equips.add(new OriginalBagEquipmentDto(
                    eq.getId(), eq.getConfigId(), def.name(), def.itemType(),
                    def.quality(), eq.getEnhanceLevel(), eq.getEquippedOriginalHeroInstanceId()
            ));
        }

        return new BagOverviewDto(List.copyOf(items), List.copyOf(shards), List.copyOf(equips));
    }

    @Transactional
    public BagActionResultDto useItem(int itemId, int requestedCount, Integer choiceIndex) {
        int count = Math.max(1, Math.min(100, requestedCount));
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalItemCatalog.Item def = itemCatalog.get(itemId);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy vật phẩm gốc #" + itemId);
        }
        long owned = rewardService.stackCount(player.getId(), itemId);
        if (owned < count) {
            throw new IllegalStateException("Không đủ " + def.name() + " (có " + owned + ", cần " + count + ").");
        }

        List<ItemStack> toGrant = new ArrayList<>();
        if (!def.giftItems().isEmpty()) {
            int idx = choiceIndex == null ? -1 : choiceIndex;
            if (idx < 0 || idx >= def.giftItems().size()) {
                throw new IllegalArgumentException("Vui lòng chọn phần quà hợp lệ trong hộp " + def.name() + ".");
            }
            int[] chosen = def.giftItems().get(idx);
            toGrant.add(new ItemStack(chosen[0], Math.max(1L, (long) chosen[1]) * count));
        } else if (def.dropId() > 0) {
            Random rng = new Random();
            for (int i = 0; i < count; i++) {
                toGrant.addAll(dropService.roll(def.dropId(), rng));
            }
        } else {
            throw new IllegalStateException(def.name() + " không thể mở trực tiếp trong túi.");
        }

        rewardService.addStack(player.getId(), itemId, -count);
        var granted = rewardService.grant(player, toGrant);
        playerRepo.save(player);

        long rem = rewardService.stackCount(player.getId(), itemId);
        return new BagActionResultDto(
                "USE", itemId, rem, 0L, granted.items(),
                "Đã sử dụng " + def.name() + " ×" + count + "!"
        );
    }

    @Transactional
    public BagActionResultDto composeShard(int itemId, int requestedTimes) {
        int times = Math.max(1, Math.min(20, requestedTimes));
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalItemCatalog.Item def = itemCatalog.get(itemId);
        if (def == null || !isComposableShard(def)) {
            throw new IllegalArgumentException("Vật phẩm #" + itemId + " không phải mảnh anh hùng có thể ghép.");
        }
        int requiredPerHero = shardRequirementForStar(def.star());
        long totalNeeded = (long) requiredPerHero * times;
        long owned = rewardService.stackCount(player.getId(), itemId);
        if (owned < totalNeeded) {
            throw new IllegalStateException("Không đủ mảnh " + def.name() + " (có " + owned + ", cần " + totalNeeded + ").");
        }

        List<GrantedItem> created = new ArrayList<>();
        Random rng = new Random();
        if (def.itemType() == OriginalItemCatalog.TYPE_HERO_SHARD) {
            long heroId = itemId - SHARD_HERO_ID_OFFSET;
            JsonNode heroJson = heroCatalog.contains(heroId) ? heroCatalog.getHero(heroId) : null;
            if (heroJson == null || !heroJson.path("playable").asBoolean(false)) {
                throw new IllegalStateException("Mảnh này không ứng với anh hùng chơi được hợp lệ.");
            }
            rewardService.addStack(player.getId(), itemId, -totalNeeded);
            for (int i = 0; i < times; i++) {
                created.add(spawnHero(player.getId(), heroJson));
            }
        } else {
            // Mảnh ngẫu nhiên theo sao & hệ (ItemType 6009)
            List<JsonNode> pool = new ArrayList<>();
            int targetStar = Math.max(3, def.star());
            int targetRace = def.race();
            for (JsonNode h : heroCatalog.getAllHeroes()) {
                if (!h.path("playable").asBoolean(false)) continue;
                if (h.path("initialStar").asInt(0) != targetStar) continue;
                if (targetRace >= 1 && targetRace <= 7 && targetRace != 6 && h.path("race").asInt(0) != targetRace) {
                    continue;
                }
                pool.add(h);
            }
            if (pool.isEmpty()) {
                for (JsonNode h : heroCatalog.getAllHeroes()) {
                    if (h.path("playable").asBoolean(false) && h.path("initialStar").asInt(0) == targetStar) {
                        pool.add(h);
                    }
                }
            }
            if (pool.isEmpty()) {
                throw new IllegalStateException("Không tìm thấy anh hùng phù hợp để ghép từ " + def.name() + ".");
            }
            rewardService.addStack(player.getId(), itemId, -totalNeeded);
            for (int i = 0; i < times; i++) {
                JsonNode pick = pool.get(rng.nextInt(pool.size()));
                created.add(spawnHero(player.getId(), pick));
            }
        }

        long rem = rewardService.stackCount(player.getId(), itemId);
        return new BagActionResultDto(
                "COMPOSE", itemId, rem, 0L, List.copyOf(created),
                "Đã ghép thành công " + created.size() + " anh hùng từ " + def.name() + "!"
        );
    }

    @Transactional
    public BagActionResultDto sellItem(int itemId, int requestedCount) {
        int count = Math.max(1, Math.min(9999, requestedCount));
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalItemCatalog.Item def = itemCatalog.get(itemId);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy vật phẩm gốc #" + itemId);
        }
        if (def.sellPrice() <= 0) {
            throw new IllegalStateException(def.name() + " không thể bán.");
        }
        long owned = rewardService.stackCount(player.getId(), itemId);
        if (owned < count) {
            throw new IllegalStateException("Không đủ " + def.name() + " để bán (có " + owned + ").");
        }
        long gold = Math.multiplyExact(def.sellPrice(), count);
        rewardService.addStack(player.getId(), itemId, -count);
        player.setGold(player.getGold() + gold);
        playerRepo.save(player);

        long rem = rewardService.stackCount(player.getId(), itemId);
        return new BagActionResultDto(
                "SELL", itemId, rem, gold,
                List.of(new GrantedItem(OriginalRewardService.GOLD, "Vàng", 1, 8001, gold, "gold", null)),
                "Đã bán " + def.name() + " ×" + count + " nhận " + gold + " Vàng!"
        );
    }

    private GrantedItem spawnHero(long playerId, JsonNode heroJson) {
        long heroId = heroJson.path("id").asLong();
        OriginalHeroInstance inst = new OriginalHeroInstance();
        inst.setPlayerId(playerId);
        inst.setOriginalHeroId(heroId);
        inst.setLevel(1);
        inst.setBreakthrough(0);
        inst.setStars(heroJson.path("initialStar").asInt(5));
        inst.setShards(0);
        inst = heroRepo.save(inst);
        return new GrantedItem(
                (int) heroId,
                heroJson.path("originalName").asText(heroJson.path("name").asText("Anh hùng #" + heroId)),
                Math.min(6, Math.max(2, inst.getStars())),
                heroJson.path("modelId").asLong(0),
                1L,
                "hero",
                inst.getId()
        );
    }

    private BagItemDto toDto(OriginalItemCatalog.Item def, long count) {
        boolean isShard = isComposableShard(def);
        boolean isSelector = !def.giftItems().isEmpty();
        boolean isUsable = isSelector || def.dropId() > 0;
        Long composeHeroId = (def.itemType() == OriginalItemCatalog.TYPE_HERO_SHARD)
                ? (long) (def.id() - SHARD_HERO_ID_OFFSET) : null;

        List<GiftChoiceDto> choices = new ArrayList<>();
        for (int i = 0; i < def.giftItems().size(); i++) {
            int[] g = def.giftItems().get(i);
            OriginalItemCatalog.Item gi = itemCatalog.get(g[0]);
            choices.add(new GiftChoiceDto(
                    i, g[0], gi != null ? gi.name() : ("#" + g[0]),
                    gi != null ? gi.quality() : 2, gi != null ? gi.icon() : g[0], Math.max(1, g[1])
            ));
        }

        return new BagItemDto(
                def.id(), def.name(), def.quality(), def.star(), def.race(), def.itemType(),
                def.icon(), count, def.sellPrice(), def.dropId(),
                isUsable, isSelector, isShard,
                isShard ? shardRequirementForStar(def.star()) : 0,
                composeHeroId, def.typeDesc(), def.describe(), List.copyOf(choices)
        );
    }

    private static boolean isComposableShard(OriginalItemCatalog.Item def) {
        return def.itemType() == OriginalItemCatalog.TYPE_HERO_SHARD || def.itemType() == TYPE_RANDOM_SHARD;
    }

    public static int shardRequirementForStar(int star) {
        if (star <= 2) return 15;
        if (star == 3) return 20;
        if (star == 4) return 30;
        return 50;
    }
}
