package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroBackOffDtos.BackOffActionResultDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.BackOffStateDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ConvertRuleDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ReturnDollDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ReturnPreviewDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/**
 * Hệ thống Cổng Xuyên Không chuẩn APK (UIBackOff.lua, TAB_Return_1.lua, TAB_Exchange_1.lua):
 * <ul>
 *   <li>Tab 1 — Giải Ước Anh Hùng (7★..9★): xóa bản thể, trả SelfNum bản thể 5★ + Búp Bê 5★/6★ + 100% Vàng/EXP/Đá Tiến Bậc, tháo toàn bộ đồ.</li>
 *   <li>Tab 2 — Đổi Khế Ước (10★..15★): tiêu hao HeroNumber bản thể 5★ của tướng đích cùng nhóm hệ + Sách Thần Khế (1021), đổi sang tướng đích giữ nguyên cấp/sao/đột phá/đồ/đội hình và hoàn trả HeroNumber bản thể 5★ của tướng cũ.</li>
 *   <li>Tab 3 — Giải Ước Cao Cấp (10★..15★): hạ tướng về 9★ (Lv ≤ 205), trả SelfNum bản thể 5★ + Búp Bê 5★/6★/9★ + tài nguyên vượt cấp.</li>
 * </ul>
 */
@Service
public class OriginalHeroBackOffService {

    public static final int ITEM_RETURN_SCROLL = 1020; // Thư Giải Ước (7★..9★)
    public static final int ITEM_CONTRACT_BOOK = 1021; // Sách Thần Khế (10★+)
    public static final int PRICE_1020_GEMS = 50;
    public static final int PRICE_1021_GEMS = 100;
    private static final int ITEM_BREAKTHROUGH_STONE = 1001;
    private static final int ITEM_GOLD = 8001;
    private static final int ITEM_DOLL_9_ANY = 10031;
    private static final int ITEM_DOLL_CHAOS_5 = 3616;
    private static final int ITEM_DOLL_CHAOS_6 = 3619;
    private static final int ADVANCED_RETURN_MAX_LEVEL = 205;
    private static final int ADVANCED_RETURN_MAX_BREAKTHROUGH = 9;

    private record ReturnSpec(int returnStar, int selfNum, List<int[]> dolls, int costItemId, int costCount) {
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewardService;
    private final OriginalHeroLoadoutService loadoutService;
    private ResonanceSlotRepository resonanceRepo;

    @Autowired(required = false)
    public void setResonanceRepo(ResonanceSlotRepository resonanceRepo) {
        this.resonanceRepo = resonanceRepo;
    }

    public OriginalHeroBackOffService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            FormationSlotRepository slotRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewardService,
            OriginalHeroLoadoutService loadoutService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.heroCatalog = heroCatalog;
        this.progressionCatalog = progressionCatalog;
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
        this.loadoutService = loadoutService;
    }

    @Transactional(readOnly = true)
    public BackOffStateDto getState() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        return toState(p);
    }

    /** Mua nhanh Thư Giải Ước (1020) hoặc Sách Thần Khế (1021) bằng Kim Cương (nút + trên UIBackOff). */
    @Transactional
    public BackOffStateDto buyStone(int itemId, int requestedCount) {
        int count = Math.max(1, Math.min(50, requestedCount));
        int unitPrice = switch (itemId) {
            case ITEM_RETURN_SCROLL -> PRICE_1020_GEMS;
            case ITEM_CONTRACT_BOOK -> PRICE_1021_GEMS;
            default -> throw new IllegalArgumentException("Chỉ hỗ trợ mua Thư Giải Ước (1020) hoặc Sách Thần Khế (1021).");
        };
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        long totalGems = (long) unitPrice * count;
        if (p.getGems() < totalGems) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + totalGems + ", có " + p.getGems() + ").");
        }
        p.setGems(p.getGems() - totalGems);
        rewardService.addStack(p.getId(), itemId, count);
        playerRepo.save(p);
        return toState(p);
    }

    /** Xem trước hoàn trả cho Giải Ước Anh Hùng (7★..9★) hoặc Giải Ước Cao Cấp (10★+). */
    @Transactional(readOnly = true)
    public ReturnPreviewDto previewReturn(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        JsonNode meta = heroCatalog.getHero(hero.getOriginalHeroId());
        int race = meta.path("race").asInt(1);
        ReturnSpec spec = resolveReturnSpec(race, hero.getStars());
        boolean advanced = spec.returnStar() > 0;
        int targetLevel = advanced ? Math.min(hero.getLevel(), ADVANCED_RETURN_MAX_LEVEL) : 1;
        int targetBrk = advanced ? Math.min(hero.getBreakthrough(), ADVANCED_RETURN_MAX_BREAKTHROUGH) : 0;

        long[] invested = computeInvestedBetween(hero, targetLevel, targetBrk);
        List<ReturnDollDto> dolls = mapDolls(spec.dolls());
        String modelId = hero.getSelectedModelId() != null && !hero.getSelectedModelId().isBlank()
                ? hero.getSelectedModelId() : meta.path("modelId").asText("");
        return new ReturnPreviewDto(
                hero.getId(),
                hero.getOriginalHeroId(),
                displayName(meta),
                race,
                hero.getStars(),
                hero.getLevel(),
                spec.returnStar(),
                targetLevel,
                advanced,
                spec.costItemId(),
                itemCatalog.name(spec.costItemId()),
                spec.costCount(),
                rewardService.stackCount(p.getId(), spec.costItemId()),
                spec.selfNum(),
                modelId,
                dolls,
                invested[0],
                invested[1],
                invested[2]
        );
    }

    /** Thực thi Giải Ước Anh Hùng (7★..9★, ReturnStar=0) hoặc Giải Ước Cao Cấp (10★+, ReturnStar=9). */
    @Transactional
    public BackOffActionResultDto executeReturn(long instanceId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        if (hero.isLocked()) {
            throw new IllegalStateException("Anh Hùng đã bị khóa, hãy mở khóa trước khi Giải Ước.");
        }
        JsonNode meta = heroCatalog.getHero(hero.getOriginalHeroId());
        int race = meta.path("race").asInt(1);
        ReturnSpec spec = resolveReturnSpec(race, hero.getStars());
        boolean advanced = spec.returnStar() > 0;

        long ownedCost = rewardService.stackCount(p.getId(), spec.costItemId());
        if (ownedCost < spec.costCount()) {
            throw new IllegalStateException("Không đủ " + itemCatalog.name(spec.costItemId())
                    + " (cần " + spec.costCount() + ", có " + ownedCost + ").");
        }

        long currentHeroCount = heroRepo.countByPlayerId(p.getId());
        int deltaHeroCount = advanced ? spec.selfNum() : (spec.selfNum() - 1);
        if (currentHeroCount + deltaHeroCount > OriginalHeroSummonService.MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho Anh Hùng không đủ chỗ để nhận " + spec.selfNum() + " bản thể 5★.");
        }

        // Trừ đạo cụ Giải Ước (1020 / 1021)
        rewardService.addStack(p.getId(), spec.costItemId(), -spec.costCount());

        int targetLevel = advanced ? Math.min(hero.getLevel(), ADVANCED_RETURN_MAX_LEVEL) : 1;
        int targetBrk = advanced ? Math.min(hero.getBreakthrough(), ADVANCED_RETURN_MAX_BREAKTHROUGH) : 0;
        long[] invested = computeInvestedBetween(hero, targetLevel, targetBrk);

        int resultStars;
        int resultLevel;
        if (advanced) {
            hero.setStars(spec.returnStar());
            hero.setLevel(targetLevel);
            hero.setBreakthrough(targetBrk);
            hero.setLiberationFireMask(0);
            heroRepo.save(hero);
            resultStars = hero.getStars();
            resultLevel = hero.getLevel();
        } else {
            unloadFromLineups(p.getId(), hero);
            loadoutService.unequipEverythingFromHero(p.getId(), hero.getId());
            heroRepo.delete(hero);
            resultStars = 0;
            resultLevel = 0;
        }

        // Hoàn trả SelfNum bản thể 5★ vào kho Anh Hùng
        for (int i = 0; i < spec.selfNum(); i++) {
            OriginalHeroInstance copy = new OriginalHeroInstance();
            copy.setPlayerId(p.getId());
            copy.setOriginalHeroId(hero.getOriginalHeroId());
            copy.setLevel(1);
            copy.setBreakthrough(0);
            copy.setStars(5);
            copy.setShards(0);
            heroRepo.save(copy);
        }

        // Hoàn trả các Búp Bê phôi 5★/6★/9★ vào túi gốc
        for (int[] d : spec.dolls()) {
            rewardService.addStack(p.getId(), d[0], d[1]);
        }

        // Hoàn trả Vàng, EXP, Đá Tiến Bậc
        p.setGold(p.getGold() + invested[0]);
        p.setHeroExp(p.getHeroExp() + invested[1]);
        p.setBreakthroughStones(p.getBreakthroughStones() + invested[2]);
        playerRepo.save(p);

        String heroName = displayName(meta);
        String msg = advanced
                ? "Giải Ước Cao Cấp thành công! " + heroName + " hạ về 9★ (Lv." + resultLevel + "), hoàn " + spec.selfNum() + " bản thể 5★ và toàn bộ Búp Bê phôi!"
                : "Giải Ước thành công " + heroName + "! Nhận " + spec.selfNum() + " bản thể 5★, Búp Bê phôi và 100% tài nguyên dưỡng!";

        return new BackOffActionResultDto(
                msg,
                hero.getId(),
                resultStars,
                resultLevel,
                spec.selfNum(),
                mapDolls(spec.dolls()),
                invested[0],
                invested[1],
                invested[2],
                toState(p)
        );
    }

    /** Thực thi Đổi Khế Ước (Tab 2 — TAB_Exchange_1.lua): đổi Anh Hùng 10★..15★ sang Anh Hùng đích cùng nhóm hệ. */
    @Transactional
    public BackOffActionResultDto convertHero(long sourceInstanceId, List<Long> costInstanceIds) {
        if (costInstanceIds == null || costInstanceIds.isEmpty()) {
            throw new IllegalArgumentException("Hãy chọn đủ bản thể 5★ của Anh Hùng muốn chuyển đổi.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroInstance source = ownHeroOr404(p.getId(), sourceInstanceId);
        if (source.isLocked()) {
            throw new IllegalStateException("Anh Hùng cần Đổi Khế Ước đang bị khóa.");
        }
        JsonNode sourceMeta = heroCatalog.getHero(source.getOriginalHeroId());
        int sourceRace = sourceMeta.path("race").asInt(1);
        ConvertRuleDto rule = resolveExchangeRule(sourceRace, source.getStars());

        Set<Long> uniqueIds = new LinkedHashSet<>(costInstanceIds);
        if (uniqueIds.size() != rule.heroNumber() || uniqueIds.size() != costInstanceIds.size()) {
            throw new IllegalArgumentException("Cần chọn đúng " + rule.heroNumber() + " bản thể 5★ cùng loại của Anh Hùng đích.");
        }
        if (uniqueIds.contains(source.getId())) {
            throw new IllegalArgumentException("Không thể dùng chính Anh Hùng đang đổi làm bản thể.");
        }

        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> costCopies = new ArrayList<>();
        Long targetHeroId = null;
        for (Long cid : uniqueIds) {
            OriginalHeroInstance c = ownHeroOr404(p.getId(), cid);
            if (c.isLocked()) {
                throw new IllegalStateException("Bản thể 5★ đã chọn đang bị khóa.");
            }
            if (deployed.contains(c.getId())) {
                throw new IllegalStateException("Không thể dùng bản thể 5★ đang ra trận.");
            }
            if (c.getStars() != 5) {
                throw new IllegalArgumentException("Tất cả bản thể nguyên liệu phải là 5★.");
            }
            if (c.getOriginalHeroId() == source.getOriginalHeroId()) {
                throw new IllegalArgumentException("Hãy chọn bản thể của Anh Hùng KHÁC để Đổi Khế Ước.");
            }
            if (targetHeroId == null) {
                targetHeroId = c.getOriginalHeroId();
            } else if (!targetHeroId.equals(c.getOriginalHeroId())) {
                throw new IllegalArgumentException("Tất cả " + rule.heroNumber() + " bản thể 5★ phải là cùng 1 Anh Hùng.");
            }
            costCopies.add(c);
        }

        JsonNode targetMeta = heroCatalog.getHero(targetHeroId);
        int targetRace = targetMeta.path("race").asInt(1);
        if (!rule.targetRaces().contains(targetRace)) {
            throw new IllegalArgumentException("Anh Hùng đích không thuộc nhóm hệ hợp lệ để Đổi Khế Ước.");
        }

        long ownedBooks = rewardService.stackCount(p.getId(), rule.costItemId());
        if (ownedBooks < rule.costCount()) {
            throw new IllegalStateException("Không đủ " + itemCatalog.name(rule.costItemId())
                    + " (cần " + rule.costCount() + ", có " + ownedBooks + ").");
        }
        rewardService.addStack(p.getId(), rule.costItemId(), -rule.costCount());

        // Hoàn tài nguyên cấp đã đầu tư trên các bản thể 5★ nguyên liệu + tháo đồ rồi xóa chúng
        long gold = 0L, exp = 0L, stones = 0L;
        for (OriginalHeroInstance c : costCopies) {
            long[] inv = computeInvestedBetween(c, 1, 0);
            gold += inv[0];
            exp += inv[1];
            stones += inv[2];
            loadoutService.unequipEverythingFromHero(p.getId(), c.getId());
            heroRepo.delete(c);
        }

        // Chuyển đổi tướng gốc 10★+ sang tướng đích (giữ nguyên cấp, sao, đột phá, trang bị, ấn ký, đội hình!)
        long oldHeroId = source.getOriginalHeroId();
        String oldName = displayName(sourceMeta);
        source.setOriginalHeroId(targetHeroId);
        source.setSelectedModelId(null);
        heroRepo.save(source);

        // Hoàn trả đúng HeroNumber bản thể 5★ của tướng cũ vào kho (chuẩn UIBackOff.lua)
        for (int i = 0; i < rule.heroNumber(); i++) {
            OriginalHeroInstance oldCopy = new OriginalHeroInstance();
            oldCopy.setPlayerId(p.getId());
            oldCopy.setOriginalHeroId(oldHeroId);
            oldCopy.setLevel(1);
            oldCopy.setBreakthrough(0);
            oldCopy.setStars(5);
            oldCopy.setShards(0);
            heroRepo.save(oldCopy);
        }

        p.setGold(p.getGold() + gold);
        p.setHeroExp(p.getHeroExp() + exp);
        p.setBreakthroughStones(p.getBreakthroughStones() + stones);
        playerRepo.save(p);

        String newName = displayName(targetMeta);
        return new BackOffActionResultDto(
                "Đổi Khế Ước thành công! " + oldName + " (" + source.getStars() + "★) → " + newName
                        + " (" + source.getStars() + "★), hoàn trả " + rule.heroNumber() + " bản thể 5★ " + oldName + "!",
                source.getId(),
                source.getStars(),
                source.getLevel(),
                rule.heroNumber(),
                List.of(),
                gold,
                exp,
                stones,
                toState(p)
        );
    }

    /** Tra bảng TAB_Exchange_1.lua chuẩn APK cho Đổi Khế Ước (10★..15★). */
    public static ConvertRuleDto resolveExchangeRule(int race, int stars) {
        if (stars < 10) {
            throw new IllegalArgumentException("Đổi Khế Ước chỉ hỗ trợ Anh Hùng từ 10★ trở lên.");
        }
        List<Integer> targetRaces = switch (race) {
            case 1, 2, 3 -> List.of(1, 2, 3);
            case 4, 5 -> List.of(4, 5);
            case 7 -> List.of(7);
            default -> throw new IllegalArgumentException("Hệ #" + race + " không hỗ trợ Đổi Khế Ước.");
        };
        int heroNum = switch (stars) {
            case 10 -> 5;
            case 11 -> 7;
            case 12 -> 9;
            case 13 -> 11;
            default -> 13;
        };
        int cost = switch (stars) {
            case 10 -> 10;
            case 11 -> 20;
            case 12 -> 30;
            case 13 -> 40;
            default -> 50;
        };
        return new ConvertRuleDto(stars, heroNum, targetRaces, ITEM_CONTRACT_BOOK, cost);
    }

    /** Tra bảng TAB_Return_1.lua chuẩn APK cho Giải Ước Anh Hùng (7★..9★) & Giải Ước Cao Cấp (10★..15★). */
    private static ReturnSpec resolveReturnSpec(int race, int stars) {
        if (stars < 7) {
            throw new IllegalArgumentException("Giải Ước chỉ áp dụng cho Anh Hùng từ 7★ trở lên (tướng ≤6★ dùng Điều Trả).");
        }
        boolean chaos = (race == 7);
        int doll5 = chaos ? ITEM_DOLL_CHAOS_5 : (10020 + Math.max(1, Math.min(5, race)));
        int doll6 = chaos ? ITEM_DOLL_CHAOS_6 : (10025 + Math.max(1, Math.min(5, race)));
        int doll9 = chaos ? ITEM_DOLL_9_ANY : (10031 + Math.max(1, Math.min(5, race)));

        return switch (stars) {
            case 7 -> new ReturnSpec(0, 2, List.of(new int[]{doll5, 8}), ITEM_RETURN_SCROLL, 10);
            case 8 -> new ReturnSpec(0, 2, List.of(new int[]{doll5, 11}, new int[]{doll6, 1}), ITEM_RETURN_SCROLL, 20);
            case 9 -> new ReturnSpec(0, 3, List.of(new int[]{doll5, 13}, new int[]{doll6, 2}), ITEM_RETURN_SCROLL, 30);
            case 10 -> new ReturnSpec(9, 2, List.of(new int[]{doll6, 1}, new int[]{ITEM_DOLL_9_ANY, 1}), ITEM_CONTRACT_BOOK, 10);
            case 11 -> new ReturnSpec(9, 4, List.of(new int[]{doll5, 4}, new int[]{doll6, 1}, new int[]{ITEM_DOLL_9_ANY, 2}), ITEM_CONTRACT_BOOK, 20);
            case 12 -> new ReturnSpec(9, 6, List.of(new int[]{doll5, 10}, new int[]{doll6, 2}, new int[]{ITEM_DOLL_9_ANY, 4}), ITEM_CONTRACT_BOOK, 30);
            case 13 -> {
                List<int[]> dolls = chaos
                        ? List.of(new int[]{doll5, 16}, new int[]{doll6, 3}, new int[]{ITEM_DOLL_9_ANY, 7})
                        : List.of(new int[]{doll5, 16}, new int[]{doll6, 3}, new int[]{doll9, 1}, new int[]{ITEM_DOLL_9_ANY, 6});
                yield new ReturnSpec(9, 8, dolls, ITEM_CONTRACT_BOOK, 40);
            }
            default -> {
                List<int[]> dolls = chaos
                        ? List.of(new int[]{doll5, 20}, new int[]{doll6, 3}, new int[]{ITEM_DOLL_9_ANY, 7})
                        : List.of(new int[]{doll5, 20}, new int[]{doll6, 3}, new int[]{doll9, 1}, new int[]{ITEM_DOLL_9_ANY, 6});
                yield new ReturnSpec(9, 10, dolls, ITEM_CONTRACT_BOOK, 40);
            }
        };
    }

    private long[] computeInvestedBetween(OriginalHeroInstance hero, int keepLevel, int keepBreakthrough) {
        long gold = 0L;
        long exp = 0L;
        long stones = 0L;
        for (int lv = Math.max(1, keepLevel); lv < hero.getLevel(); lv++) {
            try {
                var c = progressionCatalog.getHeroLevelCost(lv);
                gold += c.gold();
                exp += c.heroExp();
            } catch (IllegalArgumentException ignored) { }
        }
        for (int brk = Math.max(0, keepBreakthrough); brk < hero.getBreakthrough(); brk++) {
            try {
                OriginalHeroBreakthrough row = progressionCatalog.getBreakthrough(hero.getOriginalHeroId(), brk);
                gold += itemCost(row.requiredItems(), ITEM_GOLD);
                stones += itemCost(row.requiredItems(), ITEM_BREAKTHROUGH_STONE);
            } catch (IllegalArgumentException ignored) { }
        }
        return new long[]{gold, exp, stones};
    }

    private List<ReturnDollDto> mapDolls(List<int[]> raw) {
        List<ReturnDollDto> out = new ArrayList<>(raw.size());
        for (int[] pair : raw) {
            int itemId = pair[0];
            int count = pair[1];
            OriginalItemCatalog.Item it = itemCatalog.get(itemId);
            out.add(new ReturnDollDto(
                    itemId,
                    it == null ? ("Vật phẩm #" + itemId) : it.name(),
                    it == null ? 5 : it.star(),
                    it == null ? 0 : it.race(),
                    it == null ? itemId : it.icon(),
                    count
            ));
        }
        return out;
    }

    private BackOffStateDto toState(PlayerProfile p) {
        return new BackOffStateDto(
                rewardService.stackCount(p.getId(), ITEM_RETURN_SCROLL),
                rewardService.stackCount(p.getId(), ITEM_CONTRACT_BOOK),
                p.getGems(),
                PRICE_1020_GEMS,
                PRICE_1021_GEMS
        );
    }

    private void unloadFromLineups(long playerId, OriginalHeroInstance hero) {
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (Objects.equals(s.getOriginalHeroInstanceId(), hero.getId())) {
                s.setOriginalHeroInstanceId(null);
                slotRepo.save(s);
            }
        }
        if (resonanceRepo != null) {
            resonanceRepo.findByPlayerIdAndOriginalHeroInstanceId(playerId, hero.getId()).ifPresent(r -> {
                resonanceRepo.delete(r);
            });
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
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy Anh Hùng #" + instanceId));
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

    private static String displayName(JsonNode hero) {
        String orig = hero.path("originalName").asText("");
        return !orig.isBlank() ? orig : hero.path("name").asText("");
    }
}
