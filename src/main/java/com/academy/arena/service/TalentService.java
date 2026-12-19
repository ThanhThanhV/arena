package com.academy.arena.service;

import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.TalentCategory;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.HeroTalentSlotDto;
import com.academy.arena.dto.TalentCatalogEntryDto;
import com.academy.arena.dto.SigilShardDecomposeResultDto;
import com.academy.arena.dto.TalentItemDto;
import com.academy.arena.dto.TalentMergeResultDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.TalentItemRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Deque;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class TalentService {

    public static final int SLOT_COUNT = 3;
    public static final int[] SLOT_REQUIRED_STARS = {5, 7, 10};
    public static final String[] SLOT_LABELS = {"Thiên Phú 1", "Thiên Phú 2", "Thiên Phú 3"};

    public static final int MERGE_REQUIRED_TOTAL = 3;      // 3 item cùng loại cùng cấp -> 1 item cấp +1
    public static final int MERGE_REQUIRED_FODDER = 2;     // 1 item chính + 2 item phôi trong kho

    public static final long CRAFT_GOLD_COST = 2_000L;
    public static final long CRAFT_ESSENCE_COST = 30L;

    // Tách (phân giải) vật phẩm Thiên Phú trong túi -> Mảnh Ấn Ký, theo bảng phân giải chip của game gốc
    // (TalentCode.getDecomposeShards: 1.800–2.400 Mảnh Ấn Ký). Cấp N = 3^(N-1) vật phẩm Cấp I. Vàng đã ghép không hoàn.
    // Tiệm Kỹ Năng: giá chip gốc (TalentCode.getShopShardPrice: 2.000–3.000 Mảnh Ấn Ký), 0 = bản gốc không bán.

    public enum CraftCurrency { ESSENCE, SIGIL_SHARD }
    public static final int DECOMPOSE_MAX_BATCH = 99;

    // Gold cost to merge 3 items of grade -> 1 item of grade+1 (index 1: 1->2, index 2: 2->3, index 3: 3->4)
    private static final long[] MERGE_GOLD_COSTS = {0L, 3_000L, 8_000L, 20_000L};

    public record TalentKey(TalentCode code, int grade) {
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final TalentItemRepository talentItemRepo;
    private final HeroService heroService;
    private final QuestService questService;
    private OriginalRewardService rewardService;

    @Autowired(required = false)
    public void setRewardService(OriginalRewardService rewardService) {
        this.rewardService = rewardService;
    }

    public TalentService(PlayerBootstrapService bootstrapService,
                         PlayerProfileRepository playerRepo,
                         HeroInstanceRepository heroRepo,
                         TalentItemRepository talentItemRepo,
                         HeroService heroService,
                         QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.talentItemRepo = talentItemRepo;
        this.heroService = heroService;
        this.questService = questService;
    }

    public static int getRequiredStarsForSlot(int slotIndex) {
        if (slotIndex < 0 || slotIndex >= SLOT_COUNT) {
            throw new IllegalArgumentException("Ô Thiên Phú không hợp lệ: " + slotIndex);
        }
        return SLOT_REQUIRED_STARS[slotIndex];
    }

    public static long getShardPrice(TalentCode code) {
        return code == null ? 0L : code.getShopShardPrice();
    }

    public static long getDecomposeShards(TalentCode code, int grade) {
        int g = Math.max(1, Math.min(TalentCode.MAX_GRADE, grade));
        long units = 1L;
        for (int i = 1; i < g; i++) {
            units *= MERGE_REQUIRED_TOTAL;
        }
        return code.getDecomposeShards() * units;
    }

    public static long getMergeGoldCost(int currentGrade) {
        if (currentGrade < 1 || currentGrade >= TalentCode.MAX_GRADE) {
            return 0L;
        }
        return MERGE_GOLD_COSTS[currentGrade];
    }

    public static boolean isUnequipped(TalentItemInstance item) {
        return item != null
                && item.getEquippedHeroId() == null
                && item.getEquippedOriginalHeroInstanceId() == null;
    }

    public static Map<TalentKey, Integer> countUnequippedByCodeAndGrade(List<TalentItemInstance> allItems) {
        Map<TalentKey, Integer> counts = new HashMap<>();
        if (allItems != null) {
            for (TalentItemInstance item : allItems) {
                if (isUnequipped(item)) {
                    counts.merge(new TalentKey(item.getTalentCode(), item.getGrade()), 1, Integer::sum);
                }
            }
        }
        return counts;
    }

    public static TalentItemDto toItemDto(TalentItemInstance item,
                                          long playerGold,
                                          Map<TalentKey, Integer> unequippedCounts) {
        TalentCode code = item.getTalentCode();
        int grade = Math.max(1, Math.min(TalentCode.MAX_GRADE, item.getGrade()));
        int unequippedOfSame = unequippedCounts.getOrDefault(new TalentKey(code, grade), 0);
        int availableFodder = isUnequipped(item)
                ? Math.max(0, unequippedOfSame - 1)
                : unequippedOfSame;
        long mergeGold = getMergeGoldCost(grade);
        boolean canMerge = grade < TalentCode.MAX_GRADE
                && availableFodder >= MERGE_REQUIRED_FODDER
                && playerGold >= mergeGold;
        String nextDesc = grade < TalentCode.MAX_GRADE ? code.getDescription(grade + 1) : null;

        return new TalentItemDto(
                item.getId(),
                code,
                code.getDisplayName(),
                code.getIcon(),
                code.getCategory(),
                code.getCategory().getDisplayName(),
                code.getCategory().getColorHex(),
                grade,
                TalentCode.gradeLabel(grade),
                TalentCode.gradeColor(grade),
                TalentCode.MAX_GRADE,
                code.getDescription(grade),
                nextDesc,
                item.getEquippedHeroId(),
                item.getEquippedOriginalHeroInstanceId(),
                item.getEquippedSlotIndex(),
                availableFodder,
                MERGE_REQUIRED_FODDER,
                mergeGold,
                canMerge,
                code.getOriginalChipId()
        );
    }

    public static List<HeroTalentSlotDto> buildSlotDtos(HeroInstance hero,
                                                        PlayerProfile profile,
                                                        List<TalentItemInstance> equippedItems,
                                                        Map<TalentKey, Integer> unequippedCounts) {
        Map<Integer, TalentItemInstance> bySlot = new HashMap<>();
        if (equippedItems != null) {
            for (TalentItemInstance item : equippedItems) {
                if (item.getEquippedSlotIndex() != null) {
                    bySlot.put(item.getEquippedSlotIndex(), item);
                }
            }
        }

        List<HeroTalentSlotDto> slots = new ArrayList<>(SLOT_COUNT);
        for (int i = 0; i < SLOT_COUNT; i++) {
            int reqStars = SLOT_REQUIRED_STARS[i];
            boolean unlocked = hero.getStars() >= reqStars;
            TalentItemInstance eq = bySlot.get(i);
            if (eq == null) {
                slots.add(new HeroTalentSlotDto(
                        i, SLOT_LABELS[i], reqStars, unlocked, false,
                        null, null, null, null, null, null, null,
                        0, null, null, TalentCode.MAX_GRADE,
                        null, null,
                        0, MERGE_REQUIRED_FODDER, 0L, false
                ));
            } else {
                TalentItemDto dto = toItemDto(eq, profile.getGold(), unequippedCounts);
                slots.add(new HeroTalentSlotDto(
                        i, SLOT_LABELS[i], reqStars, unlocked, true,
                        dto.id(),
                        dto.talentCode(), dto.name(), dto.icon(),
                        dto.category(), dto.categoryName(), dto.categoryColor(),
                        dto.grade(), dto.gradeLabel(), dto.gradeColor(), dto.maxGrade(),
                        dto.description(), dto.nextGradeDescription(),
                        dto.availableMergeCopies(), dto.requiredMergeCopies(),
                        dto.mergeGoldCost(), dto.canMerge()
                ));
            }
        }
        return slots;
    }

    public List<TalentCatalogEntryDto> getTalentCatalog() {
        return Arrays.stream(TalentCode.values())
                .map(c -> new TalentCatalogEntryDto(
                        c,
                        c.getDisplayName(),
                        c.getIcon(),
                        c.getCategory(),
                        c.getCategory().getDisplayName(),
                        c.getCategory().getColorHex(),
                        c.getSummary(),
                        c.getGradeDescriptions(),
                        CRAFT_GOLD_COST,
                        CRAFT_ESSENCE_COST,
                        getShardPrice(c),
                        c.isExclusive(),
                        c.isSoldInShop(),
                        c.getDecomposeShards(),
                        c.getOriginalChipId()
                ))
                .toList();
    }

    @Transactional
    public HeroDto equipTalentItem(Long heroId, int slotIndex, Long talentItemId) {
        if (talentItemId == null) {
            throw new IllegalArgumentException("Vui lòng chọn vật phẩm Thiên Phú để trang bị.");
        }
        int requiredStars = getRequiredStarsForSlot(slotIndex);
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getStars() < requiredStars) {
            throw new IllegalStateException("Ô Thiên Phú [" + SLOT_LABELS[slotIndex]
                    + "] cần tướng đạt " + requiredStars + "★ để mở khóa.");
        }

        TalentItemInstance item = talentItemRepo.findByIdAndPlayerId(talentItemId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy vật phẩm Thiên Phú #" + talentItemId));

        if (item.getEquippedOriginalHeroInstanceId() != null
                || (item.getEquippedHeroId() != null && !item.getEquippedHeroId().equals(heroId))) {
            throw new IllegalStateException("Vật phẩm Thiên Phú này đang được trang bị trên tướng khác. Hãy tháo ra trước!");
        }

        List<TalentItemInstance> currentHeroTalents = talentItemRepo
                .findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(profile.getId(), heroId);

        TalentItemInstance existingInSlot = null;
        for (TalentItemInstance t : currentHeroTalents) {
            if (Integer.valueOf(slotIndex).equals(t.getEquippedSlotIndex())) {
                existingInSlot = t;
            } else if (t.getTalentCode() == item.getTalentCode() && !t.getId().equals(item.getId())) {
                throw new IllegalStateException("Tướng đã gắn Thiên Phú [" + item.getTalentCode().getDisplayName()
                        + "] ở ô khác! Không thể gắn trùng loại Thiên Phú.");
            }
        }

        if (existingInSlot != null && existingInSlot.getId().equals(item.getId())) {
            return heroService.toDto(hero, profile);
        }

        if (existingInSlot != null) {
            existingInSlot.setEquippedHeroId(null);
            existingInSlot.setEquippedSlotIndex(null);
            talentItemRepo.save(existingInSlot);
        }

        item.setEquippedHeroId(heroId);
        item.setEquippedSlotIndex(slotIndex);
        talentItemRepo.save(item);

        return heroService.toDto(hero, profile);
    }

    @Transactional
    public HeroDto unequipTalentSlot(Long heroId, int slotIndex) {
        getRequiredStarsForSlot(slotIndex);
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        TalentItemInstance item = talentItemRepo
                .findByPlayerIdAndEquippedHeroIdAndEquippedSlotIndex(profile.getId(), heroId, slotIndex)
                .orElseThrow(() -> new IllegalStateException("Ô Thiên Phú này hiện đang trống."));

        item.setEquippedHeroId(null);
        item.setEquippedSlotIndex(null);
        talentItemRepo.save(item);
        return heroService.toDto(hero, profile);
    }

    /**
     * Nâng cấp 1 vật phẩm Thiên Phú cụ thể (đang trang bị hoặc nằm trong kho) bằng cách gộp thêm
     * 2 vật phẩm cùng loại cùng cấp đang rảnh trong kho (tổng 3 item cấp N -> 1 item cấp N+1).
     */
    @Transactional
    public TalentMergeResultDto mergeTalentItem(Long targetItemId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        TalentItemInstance target = talentItemRepo.findByIdAndPlayerId(targetItemId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy vật phẩm Thiên Phú #" + targetItemId));

        int grade = target.getGrade();
        if (grade >= TalentCode.MAX_GRADE) {
            throw new IllegalStateException("Thiên Phú [" + target.getTalentCode().getDisplayName()
                    + "] đã đạt cấp tối đa (Cấp 4 - Siêu cấp)!");
        }

        long goldCost = getMergeGoldCost(grade);
        if (profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng để ghép nâng cấp Thiên Phú.");
        }

        final Long targetId = target.getId();
        List<TalentItemInstance> fodders = talentItemRepo
                .findByPlayerIdAndTalentCodeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
                        profile.getId(), target.getTalentCode(), grade)
                .stream()
                .filter(i -> isUnequipped(i) && !i.getId().equals(targetId))
                .limit(MERGE_REQUIRED_FODDER)
                .toList();

        if (fodders.size() < MERGE_REQUIRED_FODDER) {
            throw new IllegalStateException("Cần đủ 3 [" + target.getTalentCode().getDisplayName()
                    + " - Cấp " + grade + "] để ghép (thiếu thêm "
                    + (MERGE_REQUIRED_FODDER - fodders.size()) + " vật phẩm chưa trang bị trong kho).");
        }

        talentItemRepo.deleteAll(fodders);
        profile.setGold(profile.getGold() - goldCost);
        target.setGrade(grade + 1);
        playerRepo.save(profile);
        target = talentItemRepo.save(target);
        questService.recordHeroUpgrade(profile.getId());

        List<TalentItemInstance> allAfter = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        TalentItemDto dto = toItemDto(target, profile.getGold(), countUnequippedByCodeAndGrade(allAfter));
        return new TalentMergeResultDto(
                "Ghép thành công 3× [" + dto.name() + " Cấp " + grade + "] → [" + dto.name() + " Cấp " + dto.grade() + " - " + dto.gradeLabel() + "]!",
                1,
                dto
        );
    }

    /**
     * Ghép nhanh dây chuyền cho 1 vật phẩm Thiên Phú cụ thể (đang trang bị hoặc nằm trong túi):
     * Tự động gộp các phôi cùng loại bậc thấp hơn trong túi (3 Cấp I -> 1 Cấp II -> ...) để nâng vật phẩm mục tiêu
     * lên cấp cao nhất có thể trong giới hạn phôi và Vàng hiện có (tối đa Cấp 4).
     */
    @Transactional
    public TalentMergeResultDto quickMergeTalentItem(Long targetItemId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        TalentItemInstance target = talentItemRepo.findByIdAndPlayerId(targetItemId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy vật phẩm Thiên Phú #" + targetItemId));

        int startGrade = target.getGrade();
        if (startGrade >= TalentCode.MAX_GRADE) {
            throw new IllegalStateException("Thiên Phú [" + target.getTalentCode().getDisplayName()
                    + "] đã đạt cấp tối đa (Cấp 4 - Siêu cấp)!");
        }

        final Long targetId = target.getId();
        final TalentCode targetCode = target.getTalentCode();
        List<TalentItemInstance> sameCodeUnequipped = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId())
                .stream()
                .filter(i -> isUnequipped(i)
                        && i.getTalentCode() == targetCode
                        && !i.getId().equals(targetId))
                .toList();

        Map<Integer, Deque<TalentItemInstance>> pools = new HashMap<>();
        for (int g = 1; g <= TalentCode.MAX_GRADE; g++) {
            pools.put(g, new ArrayDeque<>());
        }
        for (TalentItemInstance item : sameCodeUnequipped) {
            int g = Math.max(1, Math.min(TalentCode.MAX_GRADE, item.getGrade()));
            pools.get(g).addLast(item);
        }

        long availableGold = profile.getGold();
        int curGrade = startGrade;
        int totalMerges = 0;
        long totalGoldSpent = 0L;
        List<TalentItemInstance> toDelete = new ArrayList<>();

        while (curGrade < TalentCode.MAX_GRADE) {
            long stepDirectGold = getMergeGoldCost(curGrade);
            if (availableGold < stepDirectGold) {
                break;
            }
            // Work on cloned pools so a failed step never partially consumes lower-grade items
            Map<Integer, Deque<TalentItemInstance>> trialPools = clonePools(pools);
            List<TalentItemInstance> trialConsumed = new ArrayList<>();
            long[] trialGold = new long[]{availableGold - stepDirectGold};
            int[] trialSubMerges = new int[]{0};

            boolean ok1 = takeOrSynthesizeCopy(curGrade, trialPools, trialGold, trialConsumed, trialSubMerges);
            boolean ok2 = ok1 && takeOrSynthesizeCopy(curGrade, trialPools, trialGold, trialConsumed, trialSubMerges);
            if (!ok2) {
                break;
            }

            // Commit this upgrade step
            pools = trialPools;
            long stepSpent = availableGold - trialGold[0];
            availableGold = trialGold[0];
            totalGoldSpent += stepSpent;
            totalMerges += 1 + trialSubMerges[0];
            toDelete.addAll(trialConsumed);
            curGrade++;
        }

        if (curGrade == startGrade) {
            throw new IllegalStateException("Chưa đủ phôi [" + target.getTalentCode().getDisplayName()
                    + "] (tính cả ghép dây chuyền từ cấp thấp) hoặc không đủ Vàng để ghép nhanh.");
        }

        talentItemRepo.deleteAll(toDelete);
        profile.setGold(availableGold);
        target.setGrade(curGrade);
        playerRepo.save(profile);
        target = talentItemRepo.save(target);
        questService.recordHeroUpgrade(profile.getId());

        List<TalentItemInstance> allAfter = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        TalentItemDto dto = toItemDto(target, profile.getGold(), countUnequippedByCodeAndGrade(allAfter));
        return new TalentMergeResultDto(
                "⚡ Ghép nhanh thành công [" + dto.name() + "]: Cấp " + startGrade + " → Cấp " + curGrade
                        + " (" + dto.gradeLabel() + ") • " + totalMerges + " lượt ghép (-" + totalGoldSpent + " Vàng)!",
                totalMerges,
                dto
        );
    }

    private Map<Integer, Deque<TalentItemInstance>> clonePools(Map<Integer, Deque<TalentItemInstance>> src) {
        Map<Integer, Deque<TalentItemInstance>> copy = new HashMap<>();
        for (Map.Entry<Integer, Deque<TalentItemInstance>> e : src.entrySet()) {
            copy.put(e.getKey(), new ArrayDeque<>(e.getValue()));
        }
        return copy;
    }

    private boolean takeOrSynthesizeCopy(int grade,
                                         Map<Integer, Deque<TalentItemInstance>> pools,
                                         long[] goldLeft,
                                         List<TalentItemInstance> consumed,
                                         int[] subMerges) {
        Deque<TalentItemInstance> q = pools.get(grade);
        if (q != null && !q.isEmpty()) {
            consumed.add(q.removeFirst());
            return true;
        }
        if (grade <= 1) {
            return false;
        }
        long synthCost = getMergeGoldCost(grade - 1);
        if (goldLeft[0] < synthCost) {
            return false;
        }
        goldLeft[0] -= synthCost;
        subMerges[0] += 1;
        for (int i = 0; i < MERGE_REQUIRED_TOTAL; i++) {
            if (!takeOrSynthesizeCopy(grade - 1, pools, goldLeft, consumed, subMerges)) {
                return false;
            }
        }
        return true;
    }

    /**
     * Ghép nhanh toàn bộ vật phẩm Thiên Phú chưa trang bị trong kho có đủ bộ 3 cùng loại cùng cấp.
     * Hỗ trợ lọc theo nhóm (category), loại cụ thể (talentCode) và giới hạn cấp mục tiêu tối đa (maxTargetGrade: 2..4).
     */
    @Transactional
    public TalentMergeResultDto mergeAllUnequipped() {
        return mergeAllUnequipped(null, null, TalentCode.MAX_GRADE);
    }

    @Transactional
    public TalentMergeResultDto mergeAllUnequipped(TalentCategory category,
                                                   TalentCode talentCode,
                                                   Integer maxTargetGrade) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        int targetCap = maxTargetGrade == null
                ? TalentCode.MAX_GRADE
                : Math.max(2, Math.min(TalentCode.MAX_GRADE, maxTargetGrade));
        int totalMerged = 0;
        long totalGoldSpent = 0L;

        for (int grade = 1; grade < targetCap; grade++) {
            long goldCost = getMergeGoldCost(grade);
            for (TalentCode code : TalentCode.values()) {
                if (talentCode != null && code != talentCode) {
                    continue;
                }
                if (category != null && code.getCategory() != category) {
                    continue;
                }
                List<TalentItemInstance> pool = talentItemRepo
                        .findByPlayerIdAndTalentCodeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(profile.getId(), code, grade)
                        .stream()
                        .filter(TalentService::isUnequipped)
                        .toList();
                int idx = 0;
                while (idx + MERGE_REQUIRED_TOTAL <= pool.size() && profile.getGold() >= goldCost) {
                    TalentItemInstance keep = pool.get(idx);
                    TalentItemInstance f1 = pool.get(idx + 1);
                    TalentItemInstance f2 = pool.get(idx + 2);
                    keep.setGrade(grade + 1);
                    talentItemRepo.save(keep);
                    talentItemRepo.delete(f1);
                    talentItemRepo.delete(f2);
                    profile.setGold(profile.getGold() - goldCost);
                    totalGoldSpent += goldCost;
                    totalMerged++;
                    idx += MERGE_REQUIRED_TOTAL;
                }
            }
        }

        if (totalMerged == 0) {
            throw new IllegalStateException("Chưa có bộ 3 Thiên Phú cùng loại cùng cấp nào phù hợp (hoặc không đủ Vàng) để ghép nhanh.");
        }
        playerRepo.save(profile);
        questService.recordHeroUpgrade(profile.getId());
        String scopeLabel = talentCode != null
                ? " [" + talentCode.getDisplayName() + "]"
                : (category != null ? " nhóm " + category.getDisplayName() : "");
        return new TalentMergeResultDto(
                "⚡ Đã ghép nhanh thành công " + totalMerged + " lượt Thiên Phú" + scopeLabel
                        + " (tối đa Cấp " + targetCap + " • -" + totalGoldSpent + " Vàng)!",
                totalMerged,
                null
        );
    }

    /**
     * Đúc / Đổi vật phẩm Thiên Phú Cấp 1 bằng Tinh Hoa Thiên Phú + Vàng.
     */
    @Transactional
    public List<TalentItemDto> craftTalentItems(TalentCode talentCode, int count) {
        return craftTalentItems(talentCode, count, CraftCurrency.ESSENCE);
    }

    /**
     * Đổi vật phẩm Thiên Phú Cấp 1: bằng Tinh Hoa Thiên Phú + Vàng, hoặc bằng Mảnh Ấn Ký (giá chip gốc, không tốn Vàng).
     */
    @Transactional
    public List<TalentItemDto> craftTalentItems(TalentCode talentCode, int count, CraftCurrency currency) {
        if (talentCode == null) {
            throw new IllegalArgumentException("Vui lòng chọn loại Thiên Phú cần đổi.");
        }
        if (!talentCode.isSoldInShop()) {
            throw new IllegalStateException("[" + talentCode.getDisplayName()
                    + "] không bán ở Tiệm Kỹ Năng (giống bản gốc) — nhận từ Ấn Ký hoặc sự kiện.");
        }
        int qty = Math.max(1, Math.min(10, count));
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));

        if (currency == CraftCurrency.SIGIL_SHARD) {
            long totalShards = getShardPrice(talentCode) * qty;
            if (profile.getSigilShards() < totalShards) {
                throw new IllegalStateException("Cần " + totalShards + " Mảnh Ấn Ký để đổi x" + qty + " [" + talentCode.getDisplayName() + "].");
            }
            profile.setSigilShards(profile.getSigilShards() - totalShards);
            if (rewardService != null) rewardService.syncSigilShardsStack(profile.getId(), profile.getSigilShards());
        } else {
            long totalGold = CRAFT_GOLD_COST * qty;
            long totalEssence = CRAFT_ESSENCE_COST * qty;
            if (profile.getGold() < totalGold || profile.getTalentEssence() < totalEssence) {
                throw new IllegalStateException("Cần " + totalGold + " Vàng và " + totalEssence + " Tinh Hoa Thiên Phú để đổi x" + qty + " [" + talentCode.getDisplayName() + "].");
            }
            profile.setGold(profile.getGold() - totalGold);
            profile.setTalentEssence(profile.getTalentEssence() - totalEssence);
        }
        playerRepo.save(profile);

        List<TalentItemInstance> created = new ArrayList<>(qty);
        for (int i = 0; i < qty; i++) {
            TalentItemInstance item = new TalentItemInstance();
            item.setPlayerId(profile.getId());
            item.setTalentCode(talentCode);
            item.setGrade(1);
            item.setEquippedHeroId(null);
            item.setEquippedSlotIndex(null);
            created.add(talentItemRepo.save(item));
        }

        List<TalentItemInstance> allItems = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<TalentKey, Integer> unequippedCounts = countUnequippedByCodeAndGrade(allItems);
        return created.stream()
                .map(i -> toItemDto(i, profile.getGold(), unequippedCounts))
                .toList();
    }

    /**
     * Tách (phân giải) vật phẩm Thiên Phú trong túi thành Mảnh Ấn Ký.
     * Phân giải {@code count} vật phẩm cùng loại + cùng cấp với vật phẩm được chọn (ưu tiên chính nó).
     * Chỉ áp dụng cho vật phẩm chưa trang bị — Thiên Phú đang gắn trên tướng phải gỡ ra trước.
     */
    @Transactional
    public SigilShardDecomposeResultDto decomposeTalentItems(Long itemId, int count) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        TalentItemInstance picked = talentItemRepo.findByIdAndPlayerId(itemId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy vật phẩm Thiên Phú #" + itemId));
        if (!isUnequipped(picked)) {
            throw new IllegalStateException("Thiên Phú [" + picked.getTalentCode().getDisplayName()
                    + "] đang gắn trên tướng — hãy gỡ ra túi trước khi tách.");
        }

        int qty = Math.max(1, Math.min(DECOMPOSE_MAX_BATCH, count));
        final Long pickedId = picked.getId();
        List<TalentItemInstance> pool = new ArrayList<>();
        pool.add(picked);
        talentItemRepo.findByPlayerIdAndTalentCodeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
                        profile.getId(), picked.getTalentCode(), picked.getGrade())
                .stream()
                .filter(i -> isUnequipped(i) && !i.getId().equals(pickedId))
                .limit(qty - 1L)
                .forEach(pool::add);

        int grade = picked.getGrade();
        long gained = getDecomposeShards(picked.getTalentCode(), grade) * pool.size();
        talentItemRepo.deleteAll(pool);
        profile.setSigilShards(profile.getSigilShards() + gained);
        if (rewardService != null) rewardService.syncSigilShardsStack(profile.getId(), profile.getSigilShards());
        playerRepo.save(profile);

        return new SigilShardDecomposeResultDto(
                "Đã tách " + pool.size() + "× [" + picked.getTalentCode().getDisplayName() + " Cấp " + grade
                        + "] → +" + gained + " Mảnh Ấn Ký.",
                pool.size(),
                gained,
                profile.getSigilShards()
        );
    }
}
