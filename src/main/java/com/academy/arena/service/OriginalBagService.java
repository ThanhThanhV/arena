package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalBagDtos.BagActionResultDto;
import com.academy.arena.dto.OriginalBagDtos.BagItemDto;
import com.academy.arena.dto.OriginalBagDtos.BagOverviewDto;
import com.academy.arena.dto.OriginalBagDtos.EquipmentAttrDto;
import com.academy.arena.dto.OriginalBagDtos.GiftChoiceDto;
import com.academy.arena.dto.OriginalBagDtos.OriginalBagEquipmentDto;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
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
    public static final int TYPE_RANDOM_CHEST = 3001;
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
    private OriginalHeroProgressionCatalog progressionCatalog;

    @Autowired(required = false)
    public void setProgressionCatalog(OriginalHeroProgressionCatalog progressionCatalog) {
        this.progressionCatalog = progressionCatalog;
    }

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

        int openableChests = 0;
        int composableShards = 0;
        for (OriginalItemStack st : stackRepo.findByPlayerIdOrderByItemIdAsc(player.getId())) {
            if (st.getCount() <= 0 || st.getItemId() == OriginalRewardService.PLAYER_EXP) continue;
            OriginalItemCatalog.Item def = itemCatalog.get(st.getItemId());
            if (def == null) continue;
            // C10 + E4: Ấn Ký (7001), Chip Thiên Phú (9001), Bảo Khí (10001), Thẻ Quyết Đấu Duel Disk (12001) hiển thị tại các tab chuyên biệt của UIBag
            if (def.itemType() == 7001 || def.itemType() == 9001 || def.itemType() == 10001 || def.itemType() == 12001) continue;
            BagItemDto dto = toDto(def, st.getCount());
            if (dto.composableShard()) {
                shards.add(dto);
                if (dto.count() >= dto.shardRequired()) composableShards++;
            } else {
                items.add(dto);
                if (def.itemType() == TYPE_RANDOM_CHEST && def.dropId() > 0) openableChests++;
            }
        }

        // Sắp xếp chuẩn UIBag.lua: đạo cụ mở được + phẩm chất cao lên đầu; mảnh đủ ghép (sort=100) lên đầu
        items.sort(Comparator.comparingInt((BagItemDto i) -> i.usable() ? 1 : 0).reversed()
                .thenComparing(Comparator.comparingInt(BagItemDto::quality).reversed())
                .thenComparingInt(BagItemDto::itemId));
        shards.sort(Comparator.comparingInt((BagItemDto s) -> s.count() >= s.shardRequired() ? 1 : 0).reversed()
                .thenComparing(Comparator.comparingInt(BagItemDto::quality).reversed())
                .thenComparingInt(BagItemDto::itemId));

        List<OriginalBagEquipmentDto> equips = new ArrayList<>();
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdOrderByIdAsc(player.getId())) {
            if (eq.getEquippedOriginalHeroInstanceId() != null) continue;
            var def = equipmentCatalog.get(eq.getConfigId());
            if (def == null) continue;
            double scale = 1.0 + Math.max(0, eq.getEnhanceLevel()) * 0.05;
            List<EquipmentAttrDto> stats = new ArrayList<>();
            int score = def.quality() * 220 + def.star() * 90 + eq.getEnhanceLevel() * 60;
            for (var attr : def.attributes()) {
                int val = (int) Math.round(attr.value() * scale);
                String name = formatAttrName(attr.attributeId());
                String valText = isPercentAttr(attr.attributeId()) ? ("+" + (val / 100.0) + "%") : ("+" + val);
                stats.add(new EquipmentAttrDto(attr.attributeId(), name, valText));
                score += Math.max(1, val / 10);
            }
            equips.add(new OriginalBagEquipmentDto(
                    eq.getId(), eq.getConfigId(), def.name(), def.itemType(),
                    def.quality(), def.star(), def.icon(), def.sellPrice(),
                    eq.getEnhanceLevel(), eq.getEquippedOriginalHeroInstanceId(),
                    score, List.copyOf(stats)
            ));
        }
        equips.sort(Comparator.comparingInt(OriginalBagEquipmentDto::quality).reversed()
                .thenComparing(Comparator.comparingInt(OriginalBagEquipmentDto::star).reversed())
                .thenComparing(Comparator.comparingInt(OriginalBagEquipmentDto::enhanceLevel).reversed())
                .thenComparing(Comparator.comparingInt(OriginalBagEquipmentDto::configId).reversed()));

        return new BagOverviewDto(List.copyOf(items), List.copyOf(shards), List.copyOf(equips), composableShards, openableChests);
    }

    /** Tra cứu chi tiết 1 vật phẩm gốc (TAB_Item hoặc Hero) kèm số lượng đang sở hữu — dùng cho popup UITipsItem khi bấm vào ô thưởng. */
    @Transactional(readOnly = true)
    public BagItemDto getItemDetail(int itemId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalItemCatalog.Item def = itemCatalog.get(itemId);
        if (def != null) {
            return toDto(def, resolveOwnedCount(player, def));
        }
        for (JsonNode h : heroCatalog.getAllHeroes()) {
            if (h.path("id").asInt(-1) == itemId) {
                int stars = Math.max(1, h.path("initialStar").asInt(5));
                int race = h.path("race").asInt(1);
                int modelId = h.path("modelId").asInt(itemId);
                String heroName = h.path("originalName").asText(h.path("name").asText("Anh hùng #" + itemId));
                long ownedHeroes = heroRepo.findByPlayerIdOrderByIdAsc(player.getId()).stream()
                        .filter(inst -> inst.getOriginalHeroId() != null && inst.getOriginalHeroId() == (long) itemId)
                        .count();
                String job = h.path("jobName").asText("");
                String desc = "Anh hùng " + stars + "★"
                        + (job.isBlank() ? "" : (" · " + job))
                        + ". Có thể bồi dưỡng, trang bị, thức tỉnh và xuất trận trong mục Anh Hùng.";
                return new BagItemDto(
                        itemId, heroName, Math.min(6, Math.max(2, stars)), stars, race, 5001,
                        modelId, ownedHeroes, 0, 0,
                        false, false, false, 0, (long) itemId,
                        "Anh Hùng", desc, List.of()
                );
            }
        }
        return null;
    }

    private long resolveOwnedCount(PlayerProfile player, OriginalItemCatalog.Item def) {
        int id = def.id();
        return switch (id) {
            case OriginalRewardService.GOLD -> player.getGold();
            case OriginalRewardService.DIAMOND -> player.getGems();
            case OriginalRewardService.HERO_EXP -> player.getHeroExp();
            case OriginalRewardService.SUMMON_POINT -> player.getSummonPoints();
            case OriginalRewardService.BREAK_STONE -> player.getBreakthroughStones();
            case OriginalRewardService.NORMAL_TICKET -> player.getNormalSummonTickets();
            case OriginalRewardService.PREMIUM_TICKET -> player.getSummonTickets();
            case OriginalRewardService.MAGIC_CRYSTAL -> player.getMagicCrystals();
            case OriginalRewardService.TRANSMUTE_ORDER -> player.getTransmuteOrders();
            case OriginalRewardService.SOUL_COIN -> player.getSoulCoins();
            case OriginalRewardService.HERO_CARD -> player.getHeroCards();
            case OriginalRewardService.FRIENDSHIP_GIFT -> player.getFriendshipPoints();
            case OriginalRewardService.SIGIL_SHARD -> player.getSigilShards();
            default -> {
                int t = def.itemType();
                if (t >= 4001 && t <= 4004) {
                    yield equipRepo.findByPlayerIdOrderByIdAsc(player.getId()).stream()
                            .filter(eq -> eq.getConfigId() == id)
                            .count();
                }
                yield stackRepo.findByPlayerIdAndItemId(player.getId(), id)
                        .map(OriginalItemStack::getCount)
                        .orElse(0L);
            }
        };
    }

    @Transactional
    public BagActionResultDto useItem(int itemId, int requestedCount, Integer choiceIndex) {
        int count = Math.max(1, Math.min(100, requestedCount));
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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

    /** MSGID_ITEM_OPEN_BACKPACK_REQ — Mở nhanh toàn bộ rương ngẫu nhiên ItemType 3001 trong túi gốc (UIBag:oneKeyOpen). */
    @Transactional
    public BagActionResultDto openAllRandomChests() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        List<ItemStack> toGrant = new ArrayList<>();
        Random rng = new Random();
        int chestsOpened = 0;
        for (OriginalItemStack st : stackRepo.findByPlayerIdOrderByItemIdAsc(player.getId())) {
            if (st.getCount() <= 0) continue;
            OriginalItemCatalog.Item def = itemCatalog.get(st.getItemId());
            if (def == null || def.itemType() != TYPE_RANDOM_CHEST || def.dropId() <= 0) continue;
            int openCount = (int) Math.min(200L, st.getCount());
            for (int i = 0; i < openCount; i++) {
                toGrant.addAll(dropService.roll(def.dropId(), rng));
            }
            rewardService.addStack(player.getId(), def.id(), -openCount);
            chestsOpened += openCount;
        }
        if (chestsOpened <= 0) {
            throw new IllegalStateException("Không có rương ngẫu nhiên nào có thể mở nhanh.");
        }
        var granted = rewardService.grant(player, toGrant);
        playerRepo.save(player);
        return new BagActionResultDto(
                "OPEN_ALL", 0, 0L, 0L, granted.items(),
                "Đã mở nhanh " + chestsOpened + " rương trong túi!"
        );
    }

    /** MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_REQ — Ghép nhanh toàn bộ mảnh anh hùng đủ điều kiện (UIBagHeroPiece / I13). */
    @Transactional
    public BagActionResultDto composeAllShards() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        List<GrantedItem> created = new ArrayList<>();
        Random rng = new Random();
        int cap = 20;
        for (OriginalItemStack st : stackRepo.findByPlayerIdOrderByItemIdAsc(player.getId())) {
            if (created.size() >= cap || st.getCount() <= 0) continue;
            OriginalItemCatalog.Item def = itemCatalog.get(st.getItemId());
            if (def == null || !isComposableShard(def)) continue;
            int req = shardRequirementForStar(def.star());
            int possible = (int) Math.min(cap - created.size(), st.getCount() / req);
            if (possible <= 0) continue;

            if (def.itemType() == OriginalItemCatalog.TYPE_HERO_SHARD) {
                long heroId = def.id() - SHARD_HERO_ID_OFFSET;
                JsonNode heroJson = heroCatalog.contains(heroId) ? heroCatalog.getHero(heroId) : null;
                if (heroJson == null || !heroJson.path("playable").asBoolean(false)) continue;
                rewardService.addStack(player.getId(), def.id(), -(long) possible * req);
                for (int i = 0; i < possible; i++) {
                    created.add(spawnHero(player.getId(), heroJson));
                }
            } else {
                List<JsonNode> pool = buildRandomShardPool(def);
                if (pool.isEmpty()) continue;
                rewardService.addStack(player.getId(), def.id(), -(long) possible * req);
                for (int i = 0; i < possible; i++) {
                    created.add(spawnHero(player.getId(), pool.get(rng.nextInt(pool.size()))));
                }
            }
        }
        if (created.isEmpty()) {
            throw new IllegalStateException("Chưa có mảnh anh hùng nào đủ số lượng để ghép nhanh.");
        }
        return new BagActionResultDto(
                "COMPOSE_ALL", 0, 0L, 0L, List.copyOf(created),
                "Đã ghép nhanh thành công " + created.size() + " anh hùng gốc!"
        );
    }

    /** MSGID_ITEM_SINGLE_SELL_REQ — Bán 1 trang bị gốc chưa mặc nhận Vàng theo TAB_Item.SellPrice. */
    @Transactional
    public BagActionResultDto sellEquipment(long equipmentId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalEquipmentInstance eq = equipRepo.findByIdAndPlayerId(equipmentId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy trang bị gốc #" + equipmentId));
        if (eq.getEquippedOriginalHeroInstanceId() != null) {
            throw new IllegalStateException("Không thể bán trang bị đang mặc trên anh hùng.");
        }
        var def = equipmentCatalog.get(eq.getConfigId());
        long gold = Math.max(0L, def.sellPrice());
        if (gold <= 0L) {
            throw new IllegalStateException(def.name() + " không thể bán.");
        }
        equipRepo.delete(eq);
        player.setGold(player.getGold() + gold);
        playerRepo.save(player);
        return new BagActionResultDto(
                "SELL_EQUIP", def.configId(), 0L, gold,
                List.of(new GrantedItem(OriginalRewardService.GOLD, "Vàng", 1, 8001, gold, "gold", null)),
                "Đã bán " + def.name() + " nhận " + gold + " Vàng!"
        );
    }

    /** MSGID_ITEM_SELL_REQ — Bán nhanh trang bị gốc chưa mặc theo phẩm chất <= maxQuality (UIBagSellEquip). */
    @Transactional
    public BagActionResultDto sellEquipmentsByQuality(int maxQuality) {
        if (maxQuality < 1 || maxQuality > 5) {
            throw new IllegalArgumentException("Phẩm chất bán nhanh không hợp lệ (1–5).");
        }
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        List<OriginalEquipmentInstance> toDelete = new ArrayList<>();
        long totalGold = 0L;
        for (OriginalEquipmentInstance eq : equipRepo.findByPlayerIdOrderByIdAsc(player.getId())) {
            if (eq.getEquippedOriginalHeroInstanceId() != null) continue;
            var def = equipmentCatalog.get(eq.getConfigId());
            if (def.quality() <= maxQuality && def.sellPrice() > 0) {
                toDelete.add(eq);
                totalGold += def.sellPrice();
            }
        }
        if (toDelete.isEmpty()) {
            throw new IllegalStateException("Không có trang bị chưa mặc phẩm chất ≤ " + maxQuality + " để bán.");
        }
        equipRepo.deleteAll(toDelete);
        player.setGold(player.getGold() + totalGold);
        playerRepo.save(player);
        return new BagActionResultDto(
                "SELL_EQUIP_BULK", 0, 0L, totalGold,
                List.of(new GrantedItem(OriginalRewardService.GOLD, "Vàng", 1, 8001, totalGold, "gold", null)),
                "Đã bán nhanh " + toDelete.size() + " trang bị nhận " + totalGold + " Vàng!"
        );
    }

    private List<JsonNode> buildRandomShardPool(OriginalItemCatalog.Item def) {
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
        return pool;
    }

    private String formatAttrName(int attributeId) {
        if (progressionCatalog != null) {
            String name = progressionCatalog.getAttributeName(attributeId);
            if (name != null && !name.isBlank()) return name;
        }
        return switch (attributeId) {
            case 2, 6, 18 -> "HP";
            case 3, 7, 19 -> "Công";
            case 4, 8, 20 -> "Thủ";
            case 5, 9, 21 -> "Tốc Độ";
            case 102 -> "Bạo Kích";
            case 103 -> "Sát Thương Bạo";
            case 104 -> "Chính Xác";
            case 105 -> "Né Tránh";
            case 106 -> "Kháng Bạo";
            case 107 -> "Phá Giáp";
            case 108 -> "Miễn Thương";
            default -> "Chỉ số #" + attributeId;
        };
    }

    private static boolean isPercentAttr(int attributeId) {
        return attributeId >= 100;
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
