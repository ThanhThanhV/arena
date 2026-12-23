package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.BatchDismantleResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderCandidateDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderItemCandidateDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.HeroLockDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.SkillUpDto;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.StarGateDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderRequirementDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.RefundSummaryDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.ResetOrDismantleResultDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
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
    /** TAB_Item.ItemType 1023 = Búp Bê thay thế tướng làm phôi (UIMyHeroUp.initDatas). */
    private static final int ITEM_TYPE_DOLL = 1023;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalHeroLoadoutService loadoutService;
    private OriginalItemCatalog itemCatalog;
    private OriginalRewardService rewardService;
    private ResonanceSlotRepository resonanceRepo;
    private com.academy.arena.repository.OriginalModeLineupRepository modeLineupRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    void setModeLineupRepo(com.academy.arena.repository.OriginalModeLineupRepository modeLineupRepo) {
        this.modeLineupRepo = modeLineupRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired
    void setOriginalItems(OriginalItemCatalog itemCatalog, OriginalRewardService rewardService,
                          ResonanceSlotRepository resonanceRepo) {
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
        this.resonanceRepo = resonanceRepo;
    }

    /** MSG_HERO_LOCK_REQ (UIMyHero.heroLock). */
    @Transactional
    public HeroLockDto setLocked(long instanceId, boolean locked) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        hero.setLocked(locked);
        heroRepo.save(hero);
        return new HeroLockDto(hero.getId(), hero.isLocked());
    }

    @Transactional(readOnly = true)
    public HeroLockDto getLocked(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        return new HeroLockDto(hero.getId(), hero.isLocked());
    }

    private Set<Long> resonanceIds(long playerId) {
        Set<Long> set = new HashSet<>();
        if (resonanceRepo == null) return set;
        for (ResonanceSlot s : resonanceRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (s.getOriginalHeroInstanceId() != null) set.add(s.getOriginalHeroInstanceId());
        }
        return set;
    }

    /** UIMyHero.getSkillUp: so u_Unlock {skill, level} của sao hiện tại và sao kế. */
    private List<SkillUpDto> skillUps(OriginalHeroBaseProfile base, OriginalHeroStarProgression cur, OriginalHeroStarProgression next) {
        List<SkillUpDto> out = new ArrayList<>();
        if (cur == null || next == null) return out;
        JsonNode nowU = cur.unlock();
        JsonNode nextU = next.unlock();
        if (nowU == null || nextU == null) return out;
        for (JsonNode v : nextU) {
            if (!v.isArray() || v.size() < 2) continue;
            int k = 0;
            for (JsonNode m : nowU) {
                k++;
                if (!m.isArray() || m.size() < 2) continue;
                if (m.get(0).asInt() == v.get(0).asInt() && v.get(1).asInt() > m.get(1).asInt()) {
                    List<Long> groups = base.skillGroupIds();
                    long gid = groups != null && k - 1 < groups.size() ? groups.get(k - 1) : 0L;
                    out.add(new SkillUpDto(k, gid, m.get(1).asInt(), v.get(1).asInt()));
                }
            }
        }
        return out;
    }

    private OriginalMissionService missionService;
    private OriginalHeroExpansionStateRepository expansionRepo;
    private OriginalAidRefundService aidRefundService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setAidRefundService(OriginalAidRefundService aidRefundService) {
        this.aidRefundService = aidRefundService;
    }

    @Autowired(required = false)
    public void setExpansionRepo(OriginalHeroExpansionStateRepository expansionRepo) {
        this.expansionRepo = expansionRepo;
    }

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
        return getAwakenPreviewWithinCap(instanceId, 13);
    }

    /** Dùng chung cho cả Thức Tỉnh (maxStarCap=13) và Giải Phóng 13★→23★ (maxStarCap=23). */
    @Transactional
    public AwakenPreviewDto getAwakenPreviewWithinCap(long instanceId, int maxStarCap) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance target = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(target.getOriginalHeroId());
        int curStars = target.getStars();

        OriginalHeroStarProgression curRow = progressionCatalog.getStarProgression(target.getOriginalHeroId(), curStars);
        OriginalHeroStarProgression nextRow = findStarProgressionOrNull(target.getOriginalHeroId(), curStars + 1, maxStarCap);
        List<FodderRequirementDto> reqs = parseConsume1(curRow.consume1(), base);
        boolean canFurther = nextRow != null && !reqs.isEmpty();

        long stonesCost = itemCost(curRow.consume2(), ITEM_BREAKTHROUGH_STONE);
        long soulCost = itemCost(curRow.consume2(), ITEM_SOUL_ESSENCE);
        StarGateDto gate = starGate(p.getId(), curStars, curRow);
        List<FodderItemCandidateDto> itemCandidates = new ArrayList<>();
        for (OriginalItemStack st : rewardService.bag(p.getId())) {
            if (st.getCount() <= 0 || !itemCatalog.contains(st.getItemId())) continue;
            OriginalItemCatalog.Item it = itemCatalog.get(st.getItemId());
            if (it.itemType() != ITEM_TYPE_DOLL) continue;
            itemCandidates.add(new FodderItemCandidateDto(it.id(), it.name(), it.race(), it.star(), it.icon(), st.getCount()));
        }

        // UIMyHeroUp.initDatas: mọi tướng trừ chính tướng đang thức tỉnh; tướng ra trận/cộng hưởng vẫn hiện (gỡ khi xác nhận)
        Set<Long> deployed = deployedOriginalIds(p.getId());
        Set<Long> resonating = resonanceIds(p.getId());
        List<FodderCandidateDto> candidates = new ArrayList<>();
        for (OriginalHeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (Objects.equals(h.getId(), target.getId())) continue;
            OriginalHeroBaseProfile b = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            JsonNode j = heroCatalog.getHero(h.getOriginalHeroId());
            String model = h.getSelectedModelId() != null && !h.getSelectedModelId().isBlank()
                    ? h.getSelectedModelId() : j.path("modelId").asText("");
            candidates.add(new FodderCandidateDto(
                    h.getId(), h.getOriginalHeroId(), b.heroGroupId(), b.name(),
                    b.race(), h.getStars(), h.getLevel(), model,
                    h.isLocked(), deployed.contains(h.getId()), resonating.contains(h.getId()), b.coreHero(),
                    starQuality(h.getOriginalHeroId(), h.getStars())
            ));
        }

        String rawExplain = curRow.explanation() == null ? "" : curRow.explanation().trim();
        String cleanExplain = ("0".equals(rawExplain) || rawExplain.isEmpty()) ? "" : rawExplain.replace("\\n", "\n");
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
                candidates,
                p.getBreakthroughStones(),
                ITEM_SOUL_ESSENCE,
                soulCost,
                rewardService.stackCount(p.getId(), ITEM_SOUL_ESSENCE),
                itemCandidates,
                gate,
                curRow.maxLevel(),
                cleanExplain,
                skillUps(base, curRow, nextRow),
                curRow.consume2() != null && curRow.consume2().isArray() && curRow.consume2().size() > 0
                        && curRow.consume2().get(0).isArray() && curRow.consume2().get(0).size() > 0
        );
    }

    @Transactional
    public AwakenResultDto awaken(long instanceId, List<Long> fodderIds) {
        return awaken(instanceId, fodderIds, List.of());
    }

    @Transactional
    public AwakenResultDto awaken(long instanceId, List<Long> fodderIds, List<Integer> fodderItemIds) {
        return awakenWithinCap(instanceId, fodderIds, fodderItemIds, 13);
    }

    /**
     * Dùng chung toàn bộ logic kiểm tra phôi / Búp Bê / khóa tướng / cộng hưởng / hoàn tài nguyên phôi
     * cho cả Thức Tỉnh (maxStarCap=13) và Giải Phóng E1 (maxStarCap=23, bước Hồn Hỏa 13→17★ và 18→22★).
     */
    @Transactional
    public AwakenResultDto awakenWithinCap(long instanceId, List<Long> fodderIds, List<Integer> fodderItemIds, int maxStarCap) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance target = ownHeroOr404(p.getId(), instanceId);
        OriginalHeroBaseProfile targetBase = sourceCatalog.getBaseProfile(target.getOriginalHeroId());
        int curStars = target.getStars();

        OriginalHeroStarProgression curRow = progressionCatalog.getStarProgression(target.getOriginalHeroId(), curStars);
        OriginalHeroStarProgression nextRow = findStarProgressionOrNull(target.getOriginalHeroId(), curStars + 1, maxStarCap);
        List<FodderRequirementDto> reqs = parseConsume1(curRow.consume1(), targetBase);
        if (nextRow == null || reqs.isEmpty()) {
            throw new IllegalStateException("Tướng đã đạt giới hạn thức tỉnh cao nhất (" + curStars + "★).");
        }
        StarGateDto gate = starGate(p.getId(), curStars, curRow);
        if (!gate.met()) {
            throw new IllegalStateException(gate.text());
        }

        int totalNeeded = reqs.stream().mapToInt(FodderRequirementDto::count).sum();
        List<Long> ids = fodderIds == null ? List.of() : fodderIds;
        List<Integer> itemIds = fodderItemIds == null ? List.of() : fodderItemIds;
        if (ids.size() + itemIds.size() != totalNeeded || new HashSet<>(ids).size() != ids.size()) {
            throw new IllegalArgumentException("Cần chọn đúng " + totalNeeded + " phôi (tướng/Búp Bê) theo yêu cầu TAB_ElevateStar.");
        }
        Map<Integer, Long> itemUse = new HashMap<>();
        List<OriginalItemCatalog.Item> dolls = new ArrayList<>();
        for (Integer itemId : itemIds) {
            if (itemId == null || !itemCatalog.contains(itemId) || itemCatalog.get(itemId).itemType() != ITEM_TYPE_DOLL) {
                throw new IllegalArgumentException("Vật phẩm #" + itemId + " không phải Búp Bê thức tỉnh.");
            }
            itemUse.merge(itemId, 1L, Long::sum);
            dolls.add(itemCatalog.get(itemId));
        }
        for (Map.Entry<Integer, Long> e : itemUse.entrySet()) {
            if (rewardService.stackCount(p.getId(), e.getKey()) < e.getValue()) {
                throw new IllegalStateException("Không đủ " + itemCatalog.name(e.getKey()) + " (cần " + e.getValue() + ").");
            }
        }

        List<OriginalHeroInstance> fodders = requireFodders(p, target, ids);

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
        if (!matchFodders(expandedSlots, 0, fodders, fodderBases, dolls, targetBase,
                new boolean[fodders.size()], new boolean[dolls.size()])) {
            throw new IllegalStateException("Tướng phôi đã chọn không khớp đủ điều kiện bản thể / hệ / sao của TAB_ElevateStar.");
        }

        long stonesCost = itemCost(curRow.consume2(), ITEM_BREAKTHROUGH_STONE);
        long soulCost = itemCost(curRow.consume2(), ITEM_SOUL_ESSENCE);
        if (p.getBreakthroughStones() < stonesCost) {
            throw new IllegalStateException("Không đủ Đá Tiến Bậc (cần " + stonesCost + ").");
        }
        // u_Consume2 thứ 2 = vật phẩm 1032 trong túi gốc (KHÔNG phải Tình Báo Anh Hùng 8015 / soulCoins)
        if (soulCost > 0 && rewardService.stackCount(p.getId(), ITEM_SOUL_ESSENCE) < soulCost) {
            throw new IllegalStateException("Không đủ " + itemCatalog.name(ITEM_SOUL_ESSENCE) + " (cần " + soulCost + ").");
        }
        p.setBreakthroughStones(p.getBreakthroughStones() - stonesCost);
        if (soulCost > 0) {
            rewardService.addStack(p.getId(), ITEM_SOUL_ESSENCE, -soulCost);
        }
        for (Map.Entry<Integer, Long> e : itemUse.entrySet()) {
            rewardService.addStack(p.getId(), e.getKey(), -e.getValue());
        }

        RefundSummaryDto refund = consumeFodders(p, fodders);

        target.setStars(curStars + 1);
        heroRepo.save(target);

        return new AwakenResultDto(
                target.getId(),
                target.getOriginalHeroId(),
                targetBase.name(),
                target.getStars(),
                nextRow.maxLevel(),
                nextRow.maxBreakLevel(),
                fodders.size() + dolls.size(),
                refund,
                "Thức tỉnh " + targetBase.name() + " lên " + target.getStars() + "★ thành công!"
        );
    }

    private List<OriginalHeroInstance> requireFodders(PlayerProfile p, OriginalHeroInstance target, List<Long> ids) {
        List<OriginalHeroInstance> fodders = new ArrayList<>();
        for (Long fid : ids) {
            if (Objects.equals(fid, target.getId())) {
                throw new IllegalArgumentException("Không thể dùng chính tướng đang thức tỉnh làm phôi.");
            }
            OriginalHeroInstance f = heroRepo.findByIdAndPlayerId(fid, p.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng phôi #" + fid));
            if (f.isLocked()) {
                throw new IllegalStateException("Anh Hùng này đã khóa"); // TAB_Describe 1724
            }
            if (Objects.equals(p.getPendingProphetInstanceId(), f.getId())) {
                throw new IllegalStateException("Anh Hùng này đang chờ Chuyển Đổi, hãy Lưu hoặc Hủy trước.");
            }
            fodders.add(f);
        }
        return fodders;
    }

    /** Tiêu hao phôi: gỡ khỏi đội hình / Cộng Hưởng, tháo đồ, hoàn 100% Vàng, EXP, Đá đã đầu tư rồi xóa. */
    private RefundSummaryDto consumeFodders(PlayerProfile p, List<OriginalHeroInstance> fodders) {
        long refGold = 0L;
        long refExp = 0L;
        long refStones = 0L;
        for (OriginalHeroInstance f : fodders) {
            // UISureAgainUnloads: gỡ phôi khỏi đội hình / ô Cộng Hưởng (trả cấp gốc) trước khi tiêu hao
            unloadFromLineups(p.getId(), f);
            loadoutService.unequipEverythingFromHero(p.getId(), f.getId());
            if (aidRefundService != null) {
                aidRefundService.refund(p, f);
            }
            if (expansionRepo != null) {
                expansionRepo.deleteByHeroInstanceId(f.getId());
            }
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
        return new RefundSummaryDto(refGold, refExp, refStones, 0L);
    }

    /** u_Consume1 {0, sao, n}: tiêu hao đúng bản thể (cùng configid) đủ sao của {@code target} (UIMyHeroUp, needRace = 0). */
    @Transactional
    public RefundSummaryDto consumeOwnCopies(PlayerProfile p, OriginalHeroInstance target, int star, List<Long> ids) {
        if (new HashSet<>(ids).size() != ids.size()) {
            throw new IllegalArgumentException("Bản thể bị chọn trùng.");
        }
        List<OriginalHeroInstance> copies = requireFodders(p, target, ids);
        for (OriginalHeroInstance c : copies) {
            if (!Objects.equals(c.getOriginalHeroId(), target.getOriginalHeroId()) || c.getStars() != star) {
                throw new IllegalStateException("Vật liệu phải là bản thể " + star + " sao của chính Anh Hùng này.");
            }
        }
        return consumeFodders(p, copies);
    }

    @Transactional
    public ResetOrDismantleResultDto resetHero(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance hero = ownHeroOr404(p.getId(), instanceId);
        if (hero.isLocked()) {
            throw new IllegalStateException("Anh Hùng này đã khóa");
        }
        if (Objects.equals(p.getPendingProphetInstanceId(), hero.getId())) {
            throw new IllegalStateException("Anh Hùng này đang chờ Chuyển Đổi, hãy Lưu hoặc Hủy trước.");
        }
        if (hero.getStars() > 6) {
            throw new IllegalStateException("Tướng từ 7★ trở lên không thể Điều Trả, hãy dùng Giải Ước tại Cổng Xuyên Không.");
        }
        if (deployedOriginalIds(p.getId()).contains(hero.getId())) {
            throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi Điều Trả.");
        }

        // Gỡ khỏi Cộng Hưởng (khôi phục level/breakthrough gốc) trước khi tính hoàn trả để chống lặp tài nguyên vô hạn
        unloadFromLineups(p.getId(), hero);

        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        RefundSummaryDto invested = computeInvestedRefund(hero);
        OriginalHeroStarProgression row = findStarProgressionOrNull(hero.getOriginalHeroId(), hero.getStars(), 23);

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
        if (expansionRepo != null) {
            expansionRepo.deleteByHeroInstanceId(hero.getId());
        }
        heroRepo.delete(hero);

        p.setGold(p.getGold() + total.goldRefunded());
        p.setHeroExp(p.getHeroExp() + total.heroExpRefunded());
        p.setBreakthroughStones(p.getBreakthroughStones() + total.breakthroughStonesRefunded());
        p.setSoulCoins(p.getSoulCoins() + total.soulCoinsRefunded());
        playerRepo.save(p);
        rewardService.syncProfileItemStack(p.getId(), ITEM_SOUL_COIN, p.getSoulCoins());
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_DISMANTLE_HERO, 1);
        }

        return new ResetOrDismantleResultDto(
                instanceId, hero.getOriginalHeroId(), base.name(), "DISMANTLE", total,
                "Đã điều trả " + base.name() + ", nhận +" + total.soulCoinsRefunded() + " Tình Báo Anh Hùng và hoàn trả 100% tài nguyên!"
        );
    }

    @Transactional(readOnly = true)
    public BatchDismantleResultDto previewBatchDismantle(List<Long> instanceIds) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        if (instanceIds == null || instanceIds.isEmpty()) {
            return new BatchDismantleResultDto(0, new RefundSummaryDto(0, 0, 0, 0), "Chưa chọn tướng.");
        }
        Set<Long> uniqueIds = new java.util.LinkedHashSet<>(instanceIds);
        Map<Long, ResonanceSlot> resonanceByHero = new HashMap<>();
        if (resonanceRepo != null) {
            for (ResonanceSlot r : resonanceRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId())) {
                if (r.getOriginalHeroInstanceId() != null) {
                    resonanceByHero.put(r.getOriginalHeroInstanceId(), r);
                }
            }
        }
        long gold = 0, exp = 0, stones = 0, soul = 0;
        int count = 0;
        for (Long id : uniqueIds) {
            if (id == null) continue;
            OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(id, p.getId()).orElse(null);
            if (hero == null) continue;
            if (hero.isLocked()) {
                throw new IllegalStateException("Anh Hùng này đã khóa");
            }
            ResonanceSlot rs = resonanceByHero.get(hero.getId());
            int baseLv = rs != null ? Math.max(1, rs.getSavedBaseLevel()) : hero.getLevel();
            int baseBrk = rs != null ? Math.max(0, rs.getSavedBaseBreakthrough()) : hero.getBreakthrough();
            RefundSummaryDto invested = computeInvestedRefund(hero.getOriginalHeroId(), baseLv, baseBrk);
            OriginalHeroStarProgression row = findStarProgressionOrNull(hero.getOriginalHeroId(), hero.getStars(), 23);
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
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        Set<Long> uniqueIds = new java.util.LinkedHashSet<>(instanceIds);
        if (uniqueIds.size() > 60) {
            throw new IllegalArgumentException("Mỗi lần điều trả tối đa 60 tướng.");
        }
        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        if (allOwned.size() - uniqueIds.size() < 1) {
            throw new IllegalStateException("Phải giữ lại ít nhất 1 tướng trong đội!");
        }
        List<OriginalHeroInstance> targets = new ArrayList<>();
        for (Long id : uniqueIds) {
            OriginalHeroInstance h = ownHeroOr404(p.getId(), id);
            if (h.isLocked()) {
                throw new IllegalStateException("Anh Hùng này đã khóa");
            }
            if (Objects.equals(p.getPendingProphetInstanceId(), h.getId())) {
                throw new IllegalStateException("Anh Hùng này đang chờ Chuyển Đổi, hãy Lưu hoặc Hủy trước.");
            }
            if (h.getStars() > 6) {
                throw new IllegalStateException("Tướng từ 7★ trở lên không thể Điều Trả, hãy dùng Giải Ước tại Cổng Xuyên Không.");
            }
            if (deployed.contains(h.getId())) {
                throw new IllegalStateException("Không thể điều trả tướng đang ra trận.");
            }
            targets.add(h);
        }
        long gold = 0, exp = 0, stones = 0, soul = 0;
        for (OriginalHeroInstance hero : targets) {
            unloadFromLineups(p.getId(), hero);
            RefundSummaryDto invested = computeInvestedRefund(hero);
            OriginalHeroStarProgression row = findStarProgressionOrNull(hero.getOriginalHeroId(), hero.getStars(), 23);
            gold += invested.goldRefunded();
            exp += invested.heroExpRefunded() + (row == null ? 0L : itemCost(row.sacrifice(), ITEM_HERO_EXP));
            stones += invested.breakthroughStonesRefunded() + (row == null ? 0L : itemCost(row.sacrifice(), ITEM_BREAKTHROUGH_STONE));
            soul += (row == null ? 0L : itemCost(row.sacrifice(), ITEM_SOUL_COIN));
            loadoutService.unequipEverythingFromHero(p.getId(), hero.getId());
            if (expansionRepo != null) {
                expansionRepo.deleteByHeroInstanceId(hero.getId());
            }
            heroRepo.delete(hero);
        }
        p.setGold(p.getGold() + gold);
        p.setHeroExp(p.getHeroExp() + exp);
        p.setBreakthroughStones(p.getBreakthroughStones() + stones);
        p.setSoulCoins(p.getSoulCoins() + soul);
        playerRepo.save(p);
        rewardService.syncProfileItemStack(p.getId(), ITEM_SOUL_COIN, p.getSoulCoins());
        if (missionService != null && !targets.isEmpty()) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_DISMANTLE_HERO, targets.size());
        }
        RefundSummaryDto total = new RefundSummaryDto(gold, exp, stones, soul);
        return new BatchDismantleResultDto(
                targets.size(), total,
                "Đã điều trả " + targets.size() + " tướng, nhận +" + soul + " Tình Báo Anh Hùng và hoàn trả 100% tài nguyên!"
        );
    }

    // ------------------------------------------------------------------ helpers

    private RefundSummaryDto computeInvestedRefund(OriginalHeroInstance hero) {
        return computeInvestedRefund(hero.getOriginalHeroId(), hero.getLevel(), hero.getBreakthrough());
    }

    private RefundSummaryDto computeInvestedRefund(long originalHeroId, int level, int breakthrough) {
        long gold = 0L;
        long exp = 0L;
        long stones = 0L;
        for (int lv = 1; lv < level; lv++) {
            try {
                var c = progressionCatalog.getHeroLevelCost(lv);
                gold += c.gold();
                exp += c.heroExp();
            } catch (IllegalArgumentException ignored) { }
        }
        for (int brk = 0; brk < breakthrough; brk++) {
            try {
                OriginalHeroBreakthrough row = progressionCatalog.getBreakthrough(originalHeroId, brk);
                gold += itemCost(row.requiredItems(), ITEM_GOLD);
                stones += itemCost(row.requiredItems(), ITEM_BREAKTHROUGH_STONE);
            } catch (IllegalArgumentException ignored) { }
        }
        return new RefundSummaryDto(gold, exp, stones, 0L);
    }

    private boolean matchFodders(
            List<FodderRequirementDto> slots, int idx,
            List<OriginalHeroInstance> fodders, List<OriginalHeroBaseProfile> fodderBases,
            List<OriginalItemCatalog.Item> dolls,
            OriginalHeroBaseProfile targetBase, boolean[] used, boolean[] usedDoll) {
        if (idx >= slots.size()) return true;
        FodderRequirementDto req = slots.get(idx);
        for (int i = 0; i < fodders.size(); i++) {
            if (used[i]) continue;
            if (matchesRequirement(req, fodders.get(i), fodderBases.get(i), targetBase)) {
                used[i] = true;
                if (matchFodders(slots, idx + 1, fodders, fodderBases, dolls, targetBase, used, usedDoll)) return true;
                used[i] = false;
            }
        }
        for (int i = 0; i < dolls.size(); i++) {
            if (usedDoll[i]) continue;
            if (dollMatches(req, dolls.get(i))) {
                usedDoll[i] = true;
                if (matchFodders(slots, idx + 1, fodders, fodderBases, dolls, targetBase, used, usedDoll)) return true;
                usedDoll[i] = false;
            }
        }
        return false;
    }

    /** UIMyHeroUp.initDatas: Búp Bê đúng Star; cùng HeroRace (ô hệ 1..5), Đa hệ (race=0) hoặc ô bất kỳ (-1). Không thay Bản Thể / tướng chỉ định. */
    private static boolean dollMatches(FodderRequirementDto req, OriginalItemCatalog.Item doll) {
        if (doll.star() != req.requiredStars()) return false;
        return switch (req.matchKind()) {
            case "SAME_RACE" -> doll.race() == 0 || doll.race() == req.targetValue();
            case "ANY_RACE" -> true;
            default -> false;
        };
    }

    /**
     * u_NeedStar (UIMyHero.funcstarnums / funcHaveStarnums): chỉ áp cho 10★..12★.
     * Mỗi điều kiện {X, N}: số tướng sở hữu có sao ≥ X phải ≥ N.
     */
    private StarGateDto starGate(long playerId, int curStars, OriginalHeroStarProgression row) {
        JsonNode need = row.requiredStars();
        if (curStars < 10 || curStars >= 13 || need == null || !need.isArray() || need.isEmpty()) {
            return new StarGateDto(true, 0, 0, "");
        }
        List<Integer> stars = heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream().map(OriginalHeroInstance::getStars).toList();
        boolean met = true;
        List<int[]> conds = new ArrayList<>();
        for (JsonNode c : need) {
            if (!c.isArray() || c.size() < 2) continue;
            int x = c.get(0).asInt();
            int n = c.get(1).asInt();
            conds.add(new int[]{x, n});
            if (stars.stream().filter(s -> s >= x).count() < n) met = false;
        }
        if (conds.isEmpty()) return new StarGateDto(true, 0, 0, "");
        // funcHaveStarnums: tiến độ hiển thị (%s/N)
        int have;
        int needTotal;
        int[] c1 = conds.get(0);
        int n1 = (int) Math.min(stars.stream().filter(s -> s >= c1[0]).count(), c1[1]);
        if (conds.size() == 1) {
            have = n1;
            needTotal = c1[1];
        } else {
            int[] c2 = conds.get(1);
            int n2 = (int) stars.stream().filter(s -> s >= c2[0]).count() - n1;
            n2 = Math.max(0, Math.min(n2, c2[1] - c1[1]));
            have = n1 + n2;
            needTotal = c2[1];
        }
        StringBuilder sb = new StringBuilder("Cần sở hữu ");
        for (int i = 0; i < conds.size(); i++) {
            int[] c = conds.get(i);
            int cnt = i == 0 ? c[1] : c[1] - conds.get(0)[1];
            if (i > 0) sb.append(" + ");
            sb.append(cnt).append(" tướng ").append(c[0]).append("★ trở lên");
        }
        sb.append(" (").append(have).append('/').append(needTotal).append(')');
        return new StarGateDto(met, have, needTotal, sb.toString());
    }

    private boolean matchesRequirement(
            FodderRequirementDto req,
            OriginalHeroInstance fodder,
            OriginalHeroBaseProfile fodderBase,
            OriginalHeroBaseProfile targetBase) {
        if (fodder.getStars() != req.requiredStars()) return false;
        return switch (req.matchKind()) {
            // UIMyHeroUp.initDatas: Bản Thể = đúng configid tướng đang thức tỉnh; tướng chỉ định = đúng configid
            case "SELF" -> fodder.getOriginalHeroId() == targetBase.originalHeroId();
            case "SPECIFIC_HERO" -> fodder.getOriginalHeroId() == req.targetValue();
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
            int quality = entry.size() >= 4 ? entry.get(3).asInt() : 0;
            if (count <= 0 || star <= 0) continue;
            // UIMyHero.drawStar: -1 = không giới hạn, 0 = bản thể, 1..5 = hệ, còn lại = configid tướng chỉ định
            if (code == 0) {
                String model = "";
                try { model = heroCatalog.getHero(base.originalHeroId()).path("modelId").asText(""); } catch (IllegalArgumentException ignored) { }
                out.add(new FodderRequirementDto("SELF", 0L, base.name() + " (" + star + "★)", star, count, quality, model));
            } else if (code == -1) {
                out.add(new FodderRequirementDto("ANY_RACE", -1L, "Tướng bất kỳ hệ (" + star + "★)", star, count, quality, ""));
            } else if (code >= 1 && code <= 5) {
                out.add(new FodderRequirementDto("SAME_RACE", code, "Phôi cùng hệ " + raceName((int) code) + " (" + star + "★)", star, count, quality, ""));
            } else {
                String label = "Tướng #" + code;
                String model = "";
                try {
                    JsonNode h = heroCatalog.getHero(code);
                    String orig = h.path("originalName").asText("");
                    label = !orig.isBlank() ? orig : h.path("name").asText(label);
                    model = h.path("modelId").asText("");
                } catch (IllegalArgumentException ignored) { }
                out.add(new FodderRequirementDto("SPECIFIC_HERO", code, label + " (" + star + "★)", star, count, quality, model));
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
        return findStarProgressionOrNull(heroId, starLevel, 13);
    }

    private OriginalHeroStarProgression findStarProgressionOrNull(long heroId, int starLevel, int maxStarCap) {
        if (starLevel > maxStarCap) return null;
        try {
            return progressionCatalog.getStarProgression(heroId, starLevel);
        } catch (IllegalArgumentException ex) {
            return null;
        }
    }

    private int starQuality(long heroId, int star) {
        try {
            return progressionCatalog.getStarModel(heroId, star).quality();
        } catch (RuntimeException ex) {
            return star >= 6 ? 5 : 4;
        }
    }

    private void unloadFromLineups(long playerId, OriginalHeroInstance hero) {
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (Objects.equals(s.getOriginalHeroInstanceId(), hero.getId())) {
                s.setOriginalHeroInstanceId(null);
                slotRepo.save(s);
            }
        }
        if (modeLineupRepo != null) {
            for (var lineup : modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId)) {
                if (lineup.clearHeroInstance(hero.getId())) {
                    lineup.setUpdatedAt(java.time.Instant.now());
                    modeLineupRepo.save(lineup);
                }
            }
        }
        if (resonanceRepo != null) {
            resonanceRepo.findByPlayerIdAndOriginalHeroInstanceId(playerId, hero.getId()).ifPresent(r -> {
                hero.setLevel(Math.max(1, r.getSavedBaseLevel()));
                hero.setBreakthrough(Math.max(0, r.getSavedBaseBreakthrough()));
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
