package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.BatchDismantleResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderCandidateDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderRequirementDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.RefundSummaryDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.ResetOrDismantleResultDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/**
 * Thức Tỉnh (TAB_ElevateStar), Tái Sinh (hoàn 100% tài nguyên cấp/đột phá) và Điều Trả (sacrifice)
 * cho bản thể tướng gốc OriginalHeroInstance.
 */
@Service
public class OriginalHeroAwakeningService {

    private static final int ITEM_BREAKTHROUGH_STONE = 1001;
    private static final int ITEM_SOUL_ESSENCE = 1032;
    private static final int ITEM_GOLD = 8001;
    private static final int ITEM_HERO_EXP = 8005;
    private static final int ITEM_SOUL_COIN = 8015;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalHeroLoadoutService loadoutService;

    public OriginalHeroAwakeningService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            FormationSlotRepository slotRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalHeroLoadoutService loadoutService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
        this.progressionCatalog = progressionCatalog;
        this.loadoutService = loadoutService;
    }

    @Transactional
    public AwakenPreviewDto getAwakenPreview(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance target = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(target.getOriginalHeroId());
        int curStars = target.getStars();

        OriginalHeroStarProgression curRow = progressionCatalog.getStarProgression(target.getOriginalHeroId(), curStars);
        OriginalHeroStarProgression nextRow = findStarProgressionOrNull(target.getOriginalHeroId(), curStars + 1);
        List<FodderRequirementDto> reqs = parseConsume1(curRow.consume1(), base);
        boolean canFurther = nextRow != null && !reqs.isEmpty();

        long stonesCost = itemCost(curRow.consume2(), ITEM_BREAKTHROUGH_STONE);
        long soulCost = itemCost(curRow.consume2(), ITEM_SOUL_ESSENCE);

        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<FodderCandidateDto> candidates = new ArrayList<>();
        for (OriginalHeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (Objects.equals(h.getId(), target.getId()) || deployed.contains(h.getId())) continue;
            OriginalHeroBaseProfile b = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            JsonNode j = heroCatalog.getHero(h.getOriginalHeroId());
            candidates.add(new FodderCandidateDto(
                    h.getId(), h.getOriginalHeroId(), b.heroGroupId(), b.name(),
                    b.race(), h.getStars(), h.getLevel(), j.path("modelId").asText("")
            ));
        }

        return new AwakenPreviewDto(
                target.getId(),
                target.getOriginalHeroId(),
                base.name(),
                curStars,
                canFurther ? curStars + 1 : curStars,
                canFurther,
                nextRow == null ? curRow.maxLevel() : nextRow.maxLevel(),
                nextRow == null ? curRow.maxBreakLevel() : nextRow.maxBreakLevel(),
                stonesCost,
                soulCost,
                reqs,
                candidates
        );
    }

    @Transactional
    public AwakenResultDto awaken(long instanceId, List<Long> fodderIds) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance target = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile targetBase = sourceCatalog.getBaseProfile(target.getOriginalHeroId());
        int curStars = target.getStars();

        OriginalHeroStarProgression curRow = progressionCatalog.getStarProgression(target.getOriginalHeroId(), curStars);
        OriginalHeroStarProgression nextRow = findStarProgressionOrNull(target.getOriginalHeroId(), curStars + 1);
        List<FodderRequirementDto> reqs = parseConsume1(curRow.consume1(), targetBase);
        if (nextRow == null || reqs.isEmpty()) {
            throw new IllegalStateException("Tướng đã đạt giới hạn thức tỉnh cao nhất (" + curStars + "★).");
        }

        int totalNeeded = reqs.stream().mapToInt(FodderRequirementDto::count).sum();
        List<Long> ids = fodderIds == null ? List.of() : fodderIds;
        if (ids.size() != totalNeeded || new HashSet<>(ids).size() != ids.size()) {
            throw new IllegalArgumentException("Cần chọn đúng " + totalNeeded + " tướng phôi khác nhau theo yêu cầu TAB_ElevateStar.");
        }

        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> fodders = new ArrayList<>();
        for (Long fid : ids) {
            if (Objects.equals(fid, target.getId())) {
                throw new IllegalArgumentException("Không thể dùng chính tướng đang thức tỉnh làm phôi.");
            }
            if (deployed.contains(fid)) {
                throw new IllegalStateException("Không thể dùng tướng đang xếp trong đội hình làm phôi.");
            }
            OriginalHeroInstance f = heroRepo.findByIdAndPlayerId(fid, p.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng phôi #" + fid));
            fodders.add(f);
        }

        // Mở rộng từng slot yêu cầu và khớp exact backtracking (ưu tiên khớp đúng bản thể / tướng chỉ định / cùng hệ / bất kỳ)
        List<FodderRequirementDto> expandedSlots = new ArrayList<>();
        for (FodderRequirementDto req : reqs) {
            for (int i = 0; i < req.count(); i++) {
                expandedSlots.add(req);
            }
        }
        List<OriginalHeroBaseProfile> fodderBases = fodders.stream()
                .map(f -> sourceCatalog.getBaseProfile(f.getOriginalHeroId()))
                .toList();
        if (!matchFodders(expandedSlots, 0, fodders, fodderBases, targetBase, new boolean[fodders.size()])) {
            throw new IllegalStateException("Tướng phôi đã chọn không khớp đủ điều kiện bản thể / hệ / sao của TAB_ElevateStar.");
        }

        long stonesCost = itemCost(curRow.consume2(), ITEM_BREAKTHROUGH_STONE);
        long soulCost = itemCost(curRow.consume2(), ITEM_SOUL_ESSENCE);
        if (p.getBreakthroughStones() < stonesCost) {
            throw new IllegalStateException("Không đủ Đá Tiến Bậc (cần " + stonesCost + ").");
        }
        long currentSoul = p.getSoulCoins();
        if (soulCost > 0 && currentSoul < soulCost) {
            throw new IllegalStateException("Không đủ Xu Linh Hồn (cần " + soulCost + ").");
        }
        p.setBreakthroughStones(p.getBreakthroughStones() - stonesCost);
        if (soulCost > 0) {
            p.setSoulCoins(currentSoul - soulCost);
        }

        long refGold = 0L;
        long refExp = 0L;
        long refStones = 0L;
        for (OriginalHeroInstance f : fodders) {
            loadoutService.unequipEverythingFromHero(p.getId(), f.getId());
            RefundSummaryDto r = computeInvestedRefund(f);
            refGold += r.goldRefunded();
            refExp += r.heroExpRefunded();
            refStones += r.breakthroughStonesRefunded();
            heroRepo.delete(f);
        }

        p.setGold(p.getGold() + refGold);
        p.setHeroExp(p.getHeroExp() + refExp);
        p.setBreakthroughStones(p.getBreakthroughStones() + refStones);
        playerRepo.save(p);

        target.setStars(curStars + 1);
        heroRepo.save(target);

        RefundSummaryDto refund = new RefundSummaryDto(refGold, refExp, refStones, 0L);
        return new AwakenResultDto(
                target.getId(),
                target.getOriginalHeroId(),
                targetBase.name(),
                target.getStars(),
                nextRow.maxLevel(),
                nextRow.maxBreakLevel(),
                fodders.size(),
                refund,
                "Thức tỉnh " + targetBase.name() + " lên " + target.getStars() + "★ thành công!"
        );
    }

    @Transactional
    public ResetOrDismantleResultDto resetHero(long instanceId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        if (hero.getLevel() <= 1 && hero.getBreakthrough() <= 0) {
            throw new IllegalStateException("Tướng đang ở Cấp 1, Bậc 0 — không cần Tái Sinh.");
        }
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        RefundSummaryDto refund = computeInvestedRefund(hero);

        p.setGold(p.getGold() + refund.goldRefunded());
        p.setHeroExp(p.getHeroExp() + refund.heroExpRefunded());
        p.setBreakthroughStones(p.getBreakthroughStones() + refund.breakthroughStonesRefunded());
        playerRepo.save(p);

        hero.setLevel(1);
        hero.setBreakthrough(0);
        heroRepo.save(hero);
        loadoutService.unequipEverythingFromHero(p.getId(), hero.getId());

        return new ResetOrDismantleResultDto(
                hero.getId(), hero.getOriginalHeroId(), base.name(), "RESET", refund,
                "Đã tái sinh " + base.name() + " về Cấp 1, hoàn trả 100% tài nguyên!"
        );
    }

    @Transactional
    public ResetOrDismantleResultDto dismantleHero(long instanceId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        if (deployedOriginalIds(p.getId()).contains(hero.getId())) {
            throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi Điều Trả.");
        }

        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        RefundSummaryDto invested = computeInvestedRefund(hero);
        OriginalHeroStarProgression row = findStarProgressionOrNull(hero.getOriginalHeroId(), hero.getStars());

        long sacExp = row == null ? 0L : itemCost(row.sacrifice(), ITEM_HERO_EXP);
        long sacSoul = row == null ? 0L : itemCost(row.sacrifice(), ITEM_SOUL_COIN);
        long sacStones = row == null ? 0L : itemCost(row.sacrifice(), ITEM_BREAKTHROUGH_STONE);

        RefundSummaryDto total = new RefundSummaryDto(
                invested.goldRefunded(),
                invested.heroExpRefunded() + sacExp,
                invested.breakthroughStonesRefunded() + sacStones,
                sacSoul
        );

        loadoutService.unequipEverythingFromHero(p.getId(), hero.getId());
        heroRepo.delete(hero);

        p.setGold(p.getGold() + total.goldRefunded());
        p.setHeroExp(p.getHeroExp() + total.heroExpRefunded());
        p.setBreakthroughStones(p.getBreakthroughStones() + total.breakthroughStonesRefunded());
        p.setSoulCoins(p.getSoulCoins() + total.soulCoinsRefunded());
        playerRepo.save(p);

        return new ResetOrDismantleResultDto(
                instanceId, hero.getOriginalHeroId(), base.name(), "DISMANTLE", total,
                "Đã điều trả " + base.name() + ", nhận +" + total.soulCoinsRefunded() + " Xu Linh Hồn và hoàn trả 100% tài nguyên!"
        );
    }

    @Transactional(readOnly = true)
    public BatchDismantleResultDto previewBatchDismantle(List<Long> instanceIds) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        if (instanceIds == null || instanceIds.isEmpty()) {
            return new BatchDismantleResultDto(0, new RefundSummaryDto(0, 0, 0, 0), "Chưa chọn tướng.");
        }
        Set<Long> uniqueIds = new java.util.LinkedHashSet<>(instanceIds);
        long gold = 0, exp = 0, stones = 0, soul = 0;
        int count = 0;
        for (Long id : uniqueIds) {
            if (id == null) continue;
            OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(id, p.getId()).orElse(null);
            if (hero == null) continue;
            RefundSummaryDto invested = computeInvestedRefund(hero);
            OriginalHeroStarProgression row = findStarProgressionOrNull(hero.getOriginalHeroId(), hero.getStars());
            gold += invested.goldRefunded();
            exp += invested.heroExpRefunded() + (row == null ? 0L : itemCost(row.sacrifice(), ITEM_HERO_EXP));
            stones += invested.breakthroughStonesRefunded() + (row == null ? 0L : itemCost(row.sacrifice(), ITEM_BREAKTHROUGH_STONE));
            soul += (row == null ? 0L : itemCost(row.sacrifice(), ITEM_SOUL_COIN));
            count++;
        }
        return new BatchDismantleResultDto(count, new RefundSummaryDto(gold, exp, stones, soul),
                "Dự kiến điều trả " + count + " tướng.");
    }

    @Transactional
    public BatchDismantleResultDto batchDismantle(List<Long> instanceIds) {
        if (instanceIds == null || instanceIds.isEmpty()) {
            throw new IllegalArgumentException("Hãy chọn ít nhất 1 tướng để Điều Trả.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        Set<Long> uniqueIds = new java.util.LinkedHashSet<>(instanceIds);
        if (uniqueIds.size() > 20) {
            throw new IllegalArgumentException("Mỗi lần điều trả tối đa 20 tướng.");
        }
        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        if (allOwned.size() - uniqueIds.size() < 1) {
            throw new IllegalStateException("Phải giữ lại ít nhất 1 tướng trong đội!");
        }
        List<OriginalHeroInstance> targets = new ArrayList<>();
        for (Long id : uniqueIds) {
            OriginalHeroInstance h = ownHeroOr404(p.getId(), id);
            if (deployed.contains(h.getId())) {
                throw new IllegalStateException("Không thể điều trả tướng đang ra trận.");
            }
            targets.add(h);
        }
        long gold = 0, exp = 0, stones = 0, soul = 0;
        for (OriginalHeroInstance hero : targets) {
            RefundSummaryDto invested = computeInvestedRefund(hero);
            OriginalHeroStarProgression row = findStarProgressionOrNull(hero.getOriginalHeroId(), hero.getStars());
            gold += invested.goldRefunded();
            exp += invested.heroExpRefunded() + (row == null ? 0L : itemCost(row.sacrifice(), ITEM_HERO_EXP));
            stones += invested.breakthroughStonesRefunded() + (row == null ? 0L : itemCost(row.sacrifice(), ITEM_BREAKTHROUGH_STONE));
            soul += (row == null ? 0L : itemCost(row.sacrifice(), ITEM_SOUL_COIN));
            loadoutService.unequipEverythingFromHero(p.getId(), hero.getId());
            heroRepo.delete(hero);
        }
        p.setGold(p.getGold() + gold);
        p.setHeroExp(p.getHeroExp() + exp);
        p.setBreakthroughStones(p.getBreakthroughStones() + stones);
        p.setSoulCoins(p.getSoulCoins() + soul);
        playerRepo.save(p);
        RefundSummaryDto total = new RefundSummaryDto(gold, exp, stones, soul);
        return new BatchDismantleResultDto(
                targets.size(), total,
                "Đã điều trả " + targets.size() + " tướng, nhận +" + soul + " Xu Linh Hồn và hoàn trả 100% tài nguyên!"
        );
    }

    // ------------------------------------------------------------------ helpers

    private RefundSummaryDto computeInvestedRefund(OriginalHeroInstance hero) {
        long gold = 0L;
        long exp = 0L;
        long stones = 0L;
        for (int lv = 1; lv < hero.getLevel(); lv++) {
            try {
                var c = progressionCatalog.getHeroLevelCost(lv);
                gold += c.gold();
                exp += c.heroExp();
            } catch (IllegalArgumentException ignored) { }
        }
        for (int brk = 0; brk < hero.getBreakthrough(); brk++) {
            try {
                OriginalHeroBreakthrough row = progressionCatalog.getBreakthrough(hero.getOriginalHeroId(), brk);
                gold += itemCost(row.requiredItems(), ITEM_GOLD);
                stones += itemCost(row.requiredItems(), ITEM_BREAKTHROUGH_STONE);
            } catch (IllegalArgumentException ignored) { }
        }
        return new RefundSummaryDto(gold, exp, stones, 0L);
    }

    private boolean matchFodders(
            List<FodderRequirementDto> slots, int idx,
            List<OriginalHeroInstance> fodders, List<OriginalHeroBaseProfile> fodderBases,
            OriginalHeroBaseProfile targetBase, boolean[] used) {
        if (idx >= slots.size()) return true;
        FodderRequirementDto req = slots.get(idx);
        for (int i = 0; i < fodders.size(); i++) {
            if (used[i]) continue;
            if (matchesRequirement(req, fodders.get(i), fodderBases.get(i), targetBase)) {
                used[i] = true;
                if (matchFodders(slots, idx + 1, fodders, fodderBases, targetBase, used)) return true;
                used[i] = false;
            }
        }
        return false;
    }

    private boolean matchesRequirement(
            FodderRequirementDto req,
            OriginalHeroInstance fodder,
            OriginalHeroBaseProfile fodderBase,
            OriginalHeroBaseProfile targetBase) {
        if (fodder.getStars() != req.requiredStars()) return false;
        return switch (req.matchKind()) {
            case "SELF" -> fodder.getOriginalHeroId() == targetBase.originalHeroId()
                    || fodderBase.heroGroupId() == targetBase.heroGroupId();
            case "SPECIFIC_HERO" -> fodder.getOriginalHeroId() == req.targetValue()
                    || fodderBase.heroGroupId() == req.targetValue();
            case "SAME_RACE" -> fodderBase.race() == req.targetValue();
            case "ANY_RACE" -> true;
            default -> false;
        };
    }

    private List<FodderRequirementDto> parseConsume1(JsonNode consume1, OriginalHeroBaseProfile base) {
        List<FodderRequirementDto> out = new ArrayList<>();
        if (consume1 == null || !consume1.isArray()) return out;
        for (JsonNode entry : consume1) {
            if (!entry.isArray() || entry.size() < 3) continue;
            long code = entry.get(0).asLong();
            int star = entry.get(1).asInt();
            int count = entry.get(2).asInt();
            if (count <= 0 || star <= 0) continue;
            if (code == 0) {
                out.add(new FodderRequirementDto("SELF", 0L, base.name() + " (" + star + "★)", star, count));
            } else if (code == -1) {
                out.add(new FodderRequirementDto("ANY_RACE", -1L, "Tướng bất kỳ hệ (" + star + "★)", star, count));
            } else if (code > 100) {
                String label = "Tướng #" + code;
                try {
                    JsonNode h = heroCatalog.getHero(code);
                    String orig = h.path("originalName").asText("");
                    label = !orig.isBlank() ? orig : h.path("name").asText(label);
                } catch (IllegalArgumentException ignored) { }
                out.add(new FodderRequirementDto("SPECIFIC_HERO", code, label + " (" + star + "★)", star, count));
            } else {
                out.add(new FodderRequirementDto("SAME_RACE", code, "Phôi cùng hệ " + raceName((int) code) + " (" + star + "★)", star, count));
            }
        }
        return out;
    }

    private static long itemCost(JsonNode array, int itemId) {
        if (array == null || !array.isArray()) return 0L;
        long total = 0L;
        for (JsonNode entry : array) {
            if (entry.isArray() && entry.size() >= 2 && entry.get(0).asInt() == itemId) {
                total += entry.get(1).asLong(0L);
            }
        }
        return total;
    }

    private OriginalHeroStarProgression findStarProgressionOrNull(long heroId, int starLevel) {
        if (starLevel > 13) return null;
        try {
            return progressionCatalog.getStarProgression(heroId, starLevel);
        } catch (IllegalArgumentException ex) {
            return null;
        }
    }

    private Set<Long> deployedOriginalIds(long playerId) {
        Set<Long> set = new HashSet<>();
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (s.getOriginalHeroInstanceId() != null) set.add(s.getOriginalHeroInstanceId());
        }
        return set;
    }

    private OriginalHeroInstance ownHeroOr404(long playerId, long instanceId) {
        return heroRepo.findByIdAndPlayerId(instanceId, playerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy bản thể tướng gốc #" + instanceId));
    }

    private static String raceName(int race) {
        return switch (race) {
            case 1 -> "Khoa Học";
            case 2 -> "Ma Pháp";
            case 3 -> "Chiến Đấu";
            case 4 -> "Thần Minh";
            case 5 -> "Ác Ma";
            case 7 -> "Hỗn Loạn";
            default -> "#" + race;
        };
    }
}
