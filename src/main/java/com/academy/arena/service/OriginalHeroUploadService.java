package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.DropRowDef;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.ItemPair;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.SoulDef;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.TierDef;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalHeroUploadState;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.dto.OriginalHeroUploadDtos.AchievementTierDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.ActionResultDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.EligibleHeroDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.ItemPreviewDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.OverviewDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.UploadedSoulDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroUploadStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * F21 — Điện Anh Linh chuẩn APK ({@code UIHeroUpload}, {@code herosave_pb}, Luật 118):
 * <ul>
 *   <li>Sức chứa chuẩn APK ({@code UIHeroUpload.lua:55-63}): {@code 2 (GV[10470]) + floor(max(0, Lv - 110) / 5) + VIP bonus (TAB_Vip[60007]: 0/1/3/5/8/10)}.</li>
 *   <li>Tải lên anh hùng 5★ tư chất ≥ 16 (hoặc thuộc {@code TAB_HeroSoul}), chặn Hỗn Loạn (hệ 7), chặn khóa / đang ra trận (mọi đội hình I13) / đang chờ Triệu Hồi Hệ; trả Búp Bê phe 5★ (10021..10025) & hoàn 100% tài nguyên cấp/đột phá gốc (tách cấp Cộng Hưởng trước khi hoàn).</li>
 *   <li>Quà Anh Linh hằng ngày ({@code TAB_HeroSoulReward} + {@code TAB_Drop} 58001–58017) theo điểm hiện tại; 17 mốc Thành Tựu xét theo {@code peakScore} ({@code maxsouce}).</li>
 *   <li>Anh Linh Giáng Thế ({@code UIHeroUploadFall}): gọi lại anh hùng với phí {@code u_RebornCost} (30 KC), hỗ trợ thêm chế độ đổi Búp Bê cùng phe hoặc tướng 5★ cùng phe (Luật 118 #4).</li>
 * </ul>
 */
@Service
public class OriginalHeroUploadService {

    public static final int APK_OPEN_LEVEL = 110;       // TAB_GlobleValue[10468]
    public static final int APK_REQUIRED_STAR = 5;      // TAB_GlobleValue[10469]
    public static final int APK_BASE_SLOTS = 2;         // TAB_GlobleValue[10470]
    public static final int APK_LEVELS_PER_SLOT = 5;    // TAB_GlobleValue[10471]
    public static final int APK_MIN_QUALITY = 16;       // Luật 118 #2: tư chất >= 16
    public static final int RACE_CHAOS = 7;             // Luật 118 #2: Hỗn Loạn không thể tải lên

    public record UploadedRecord(long heroId, int stars, int score, String uploadedAt) { }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroUploadStateRepository stateRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository formationRepo;
    private final OriginalHeroUploadCatalog catalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewardService;
    private final OriginalHeroLoadoutService loadoutService;
    private final ObjectMapper mapper;
    private final Random random = new Random();

    private ResonanceSlotRepository resonanceSlotRepo;
    private OriginalModeLineupRepository modeLineupRepo;
    private OriginalHeroExpansionStateRepository expansionRepo;
    private OriginalAidRefundService aidRefundService;
    private OriginalHeroProgressionCatalog progressionCatalog;
    private OriginalVipService vipService;
    private OriginalItemStackRepository itemStackRepo;

    @Autowired(required = false)
    public void setResonanceSlotRepo(ResonanceSlotRepository resonanceSlotRepo) {
        this.resonanceSlotRepo = resonanceSlotRepo;
    }

    @Autowired(required = false)
    public void setAidRefundService(OriginalAidRefundService aidRefundService) {
        this.aidRefundService = aidRefundService;
    }

    @Autowired(required = false)
    public void setF21Dependencies(
            OriginalModeLineupRepository modeLineupRepo,
            OriginalHeroExpansionStateRepository expansionRepo,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalVipService vipService,
            OriginalItemStackRepository itemStackRepo) {
        this.modeLineupRepo = modeLineupRepo;
        this.expansionRepo = expansionRepo;
        this.progressionCatalog = progressionCatalog;
        this.vipService = vipService;
        this.itemStackRepo = itemStackRepo;
    }

    public OriginalHeroUploadService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroUploadStateRepository stateRepo,
            OriginalHeroInstanceRepository heroRepo,
            FormationSlotRepository formationRepo,
            OriginalHeroUploadCatalog catalog,
            OriginalHeroCatalog heroCatalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewardService,
            OriginalHeroLoadoutService loadoutService,
            ObjectMapper mapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.heroRepo = heroRepo;
        this.formationRepo = formationRepo;
        this.catalog = catalog;
        this.heroCatalog = heroCatalog;
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
        this.loadoutService = loadoutService;
        this.mapper = mapper;
    }

    @Transactional(readOnly = true)
    public OverviewDto getOverview() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroUploadState st = stateRepo.findByPlayerId(p.getId()).orElseGet(() -> {
            OriginalHeroUploadState s = new OriginalHeroUploadState();
            s.setPlayerId(p.getId());
            return s;
        });
        return buildOverview(p, st);
    }

    @Transactional
    public ActionResultDto uploadHeroes(List<Long> instanceIds) {
        if (instanceIds == null || instanceIds.isEmpty()) {
            throw new IllegalArgumentException("Hãy chọn ít nhất 1 anh hùng 5★ tư chất ≥ 16 để tải lên Điện Anh Linh.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroUploadState st = getOrCreateState(p.getId());
        List<UploadedRecord> uploaded = readUploaded(st);
        int maxSlots = maxSlotsFor(p);

        Set<Long> uniqueIds = new LinkedHashSet<>(instanceIds);
        if (uploaded.size() + uniqueIds.size() > maxSlots) {
            throw new IllegalStateException("Vượt quá sức chứa Điện Anh Linh (" + uploaded.size() + "/" + maxSlots + ").");
        }

        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        if (allOwned.size() - uniqueIds.size() < 1) {
            throw new IllegalStateException("Phải giữ lại ít nhất 1 tướng trong danh sách của bạn.");
        }

        List<ItemStack> sendBackRewards = new ArrayList<>();
        int addedScore = 0;
        List<OriginalHeroInstance> toConsume = new ArrayList<>();
        for (Long id : uniqueIds) {
            OriginalHeroInstance h = heroRepo.findByIdAndPlayerId(id, p.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + id));
            validateUploadEligible(p, h, deployed);
            toConsume.add(h);
        }

        String nowStr = Instant.now().toString();
        for (OriginalHeroInstance h : toConsume) {
            int score = catalog.scoreForHero(h.getOriginalHeroId(), h.getStars());
            uploaded.add(new UploadedRecord(h.getOriginalHeroId(), h.getStars(), score, nowStr));
            addedScore += score;

            // Hoàn trả Búp Bê 5★ phe tương ứng (u_SendBack hoặc 10020 + race)
            SoulDef soul = catalog.soulForHero(h.getOriginalHeroId());
            if (soul != null && !soul.sendBack().isEmpty()) {
                for (ItemPair pair : soul.sendBack()) {
                    sendBackRewards.add(new ItemStack(pair.itemId(), pair.count()));
                }
            } else {
                int race = heroRaceOf(h.getOriginalHeroId());
                if (race >= 1 && race <= 5) {
                    sendBackRewards.add(new ItemStack(10020 + race, 1));
                }
            }

            // I13 + Luật 21 #5: khôi phục cấp/đột phá gốc từ Cộng Hưởng trước khi tính hoàn tài nguyên (không gây hoàn ảo, không CD)
            restoreAndClearResonance(p.getId(), h);
            appendInvestedRefund(sendBackRewards, h);
            if (aidRefundService != null) {
                aidRefundService.refund(p, h);
            }
            loadoutService.unequipEverythingFromHero(p.getId(), h.getId());
            if (expansionRepo != null) {
                expansionRepo.deleteByHeroInstanceId(h.getId());
            }
            heroRepo.delete(h);
        }

        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        st.setPeakScore(Math.max(st.getPeakScore(), totalScore));
        writeUploaded(st, uploaded);
        stateRepo.save(st);

        GrantResult granted = rewardService.grant(p, mergeItemStacks(sendBackRewards));
        playerRepo.save(p);

        return new ActionResultDto(
                "Đã tải lên " + toConsume.size() + " anh linh (+" + addedScore + " điểm Anh Linh)!",
                totalScore,
                granted.items()
        );
    }

    @Transactional
    public ActionResultDto rebornHero(int index) {
        return rebornHero(index, false, null);
    }

    /**
     * Anh Linh Giáng Thế ({@code UIHeroUploadFall}, Luật 118 #4):
     * gọi anh hùng trở về đội hình với phí {@code u_RebornCost} (30 KC);
     * hỗ trợ tùy chọn tiêu hao thêm 1 Búp Bê phe 5★ ({@code 10020 + race}) hoặc 1 anh hùng 5★ cùng phe.
     */
    @Transactional
    public ActionResultDto rebornHero(int index, boolean useSameRaceDoll, Long fodderHeroInstanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroUploadState st = getOrCreateState(p.getId());
        List<UploadedRecord> uploaded = readUploaded(st);
        if (index < 0 || index >= uploaded.size()) {
            throw new IllegalArgumentException("Không tìm thấy anh linh tại vị trí #" + index);
        }
        UploadedRecord rec = uploaded.get(index);
        int race = heroRaceOf(rec.heroId());
        int gemCost = catalog.rebornGemCost(rec.heroId());
        if (p.getGems() < gemCost) {
            throw new IllegalStateException("Cần " + gemCost + " Kim Cương để Anh Linh Giáng Thế.");
        }

        List<ItemStack> refundStacks = new ArrayList<>();
        if (useSameRaceDoll && fodderHeroInstanceId != null) {
            throw new IllegalArgumentException("Chỉ chọn một trong hai: Búp Bê cùng phe hoặc Anh hùng 5★ cùng phe.");
        }
        if (useSameRaceDoll) {
            if (race < 1 || race > 5) {
                throw new IllegalStateException("Anh linh này không có Búp Bê phe tương ứng.");
            }
            int dollId = 10020 + race;
            consumeBagItem(p.getId(), dollId, 1L);
        } else if (fodderHeroInstanceId != null) {
            Set<Long> deployed = deployedOriginalIds(p.getId());
            OriginalHeroInstance fodder = heroRepo.findByIdAndPlayerId(fodderHeroInstanceId, p.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy anh hùng phôi #" + fodderHeroInstanceId));
            if (fodder.isLocked()) {
                throw new IllegalStateException("Anh hùng phôi đang bị khóa, vui lòng mở khóa trước.");
            }
            if (Objects.equals(p.getPendingProphetInstanceId(), fodder.getId())) {
                throw new IllegalStateException("Anh hùng đang chờ xác nhận ở Triệu Hồi Hệ, không thể làm phôi Giáng Thế.");
            }
            if (deployed.contains(fodder.getId())) {
                throw new IllegalStateException("Hãy gỡ anh hùng phôi khỏi đội hình trước khi làm phôi Giáng Thế.");
            }
            if (fodder.getStars() != APK_REQUIRED_STAR) {
                throw new IllegalStateException("Chỉ có thể dùng anh hùng 5 sao cùng phe để Giáng Thế (Luật 118).");
            }
            if (heroRaceOf(fodder.getOriginalHeroId()) != race) {
                throw new IllegalStateException("Anh hùng phôi phải cùng phe với Anh Linh cần Giáng Thế.");
            }
            restoreAndClearResonance(p.getId(), fodder);
            appendInvestedRefund(refundStacks, fodder);
            loadoutService.unequipEverythingFromHero(p.getId(), fodder.getId());
            if (expansionRepo != null) {
                expansionRepo.deleteByHeroInstanceId(fodder.getId());
            }
            heroRepo.delete(fodder);
        }

        p.setGems(p.getGems() - gemCost);
        List<com.academy.arena.service.OriginalRewardService.GrantedItem> refundedItems = refundStacks.isEmpty()
                ? List.of()
                : rewardService.grant(p, mergeItemStacks(refundStacks)).items();
        playerRepo.save(p);

        uploaded.remove(index);
        writeUploaded(st, uploaded);
        stateRepo.save(st);

        OriginalHeroInstance restored = new OriginalHeroInstance();
        restored.setPlayerId(p.getId());
        restored.setOriginalHeroId(rec.heroId());
        restored.setLevel(1);
        restored.setBreakthrough(0);
        restored.setStars(Math.max(5, rec.stars()));
        restored.setShards(0);
        heroRepo.save(restored);

        String heroName = heroNameOf(rec.heroId());
        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        return new ActionResultDto(
                heroName + " (" + restored.getStars() + "★) đã Giáng Thế về đội hình của bạn!",
                totalScore,
                refundedItems
        );
    }

    @Transactional
    public ActionResultDto claimDailyGift() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroUploadState st = getOrCreateState(p.getId());
        List<UploadedRecord> uploaded = readUploaded(st);
        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        TierDef tier = catalog.tierForScore(totalScore);
        if (tier == null) {
            throw new IllegalStateException("Hãy tải lên ít nhất 1 anh linh để nhận Anh Linh Chi Lễ.");
        }
        LocalDate today = GameTime.today();
        if (today.equals(st.getLastDailyGiftDate())) {
            throw new IllegalStateException("Hôm nay bạn đã nhận Anh Linh Chi Lễ rồi.");
        }

        List<ItemStack> rolled = rollDropRows(tier.dailyDrops());
        GrantResult granted = rewardService.grant(p, rolled);
        st.setLastDailyGiftDate(today);
        stateRepo.save(st);
        playerRepo.save(p);

        return new ActionResultDto(
                "Đã nhận Anh Linh Chi Lễ (Cấp " + tier.id() + ")!",
                totalScore,
                granted.items()
        );
    }

    @Transactional
    public ActionResultDto claimAchievement(int tierId) {
        TierDef tier = catalog.tierById(tierId);
        if (tier == null) {
            throw new IllegalArgumentException("Không tìm thấy mốc thành tựu #" + tierId);
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroUploadState st = getOrCreateState(p.getId());
        List<UploadedRecord> uploaded = readUploaded(st);
        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        int peakScore = Math.max(st.getPeakScore(), totalScore);
        if (peakScore < tier.minScore()) {
            throw new IllegalStateException("Cần đạt " + tier.minScore() + " điểm Anh Linh (cao nhất " + peakScore + ").");
        }
        Set<Integer> claimed = parseIntCsv(st.getClaimedAchieveIds());
        if (claimed.contains(tierId)) {
            throw new IllegalStateException("Bạn đã nhận mốc thành tựu này rồi.");
        }

        List<ItemStack> stacks = achievementStacksFor(tier);
        GrantResult granted = rewardService.grant(p, stacks);
        claimed.add(tierId);
        st.setPeakScore(peakScore);
        st.setClaimedAchieveIds(joinIntCsv(claimed));
        stateRepo.save(st);
        playerRepo.save(p);

        return new ActionResultDto(
                "Đã nhận thưởng thành tựu Điện Anh Linh mốc " + tier.minScore() + " điểm!",
                totalScore,
                granted.items()
        );
    }

    // ------------------------------------------------------------------ helpers

    /** Công thức ô cộng thêm theo VIP chuẩn TAB_Vip[60007] (VIPType=60007). */
    public static int vipUploadSlotBonus(int vipLevel) {
        if (vipLevel >= 18) return 10;
        if (vipLevel >= 14) return 8;
        if (vipLevel >= 11) return 5;
        if (vipLevel >= 8) return 3;
        if (vipLevel >= 5) return 1;
        return 0;
    }

    private void validateUploadEligible(PlayerProfile p, OriginalHeroInstance h, Set<Long> deployed) {
        if (h.isLocked()) {
            throw new IllegalStateException("Anh hùng đã bị khóa, vui lòng mở khóa trước khi tải lên Điện Anh Linh.");
        }
        if (Objects.equals(p.getPendingProphetInstanceId(), h.getId())) {
            throw new IllegalStateException("Anh hùng đang chờ xác nhận đổi ở Triệu Hồi Hệ, không thể tải lên Điện Anh Linh.");
        }
        if (deployed.contains(h.getId())) {
            throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi tải lên Điện Anh Linh.");
        }
        int race = heroRaceOf(h.getOriginalHeroId());
        if (race == RACE_CHAOS) {
            throw new IllegalStateException("Anh hùng hệ Hỗn Loạn không thể tải lên Điện Anh Linh (Luật 118).");
        }
        if (h.getStars() != APK_REQUIRED_STAR) {
            throw new IllegalStateException("Chỉ có thể tải lên anh hùng 5 sao (Luật 118).");
        }
        int quality = heroQualityOf(h.getOriginalHeroId());
        if (catalog.soulForHero(h.getOriginalHeroId()) == null && quality < APK_MIN_QUALITY) {
            throw new IllegalStateException("Chỉ có thể tải lên anh hùng 5 sao tư chất ≥ " + APK_MIN_QUALITY + " (Luật 118).");
        }
    }

    private boolean isHeroEligibleForList(PlayerProfile p, OriginalHeroInstance h, Set<Long> deployed) {
        if (h.isLocked()) return false;
        if (Objects.equals(p.getPendingProphetInstanceId(), h.getId())) return false;
        if (deployed.contains(h.getId())) return false;
        if (h.getStars() != APK_REQUIRED_STAR) return false;
        int race = heroRaceOf(h.getOriginalHeroId());
        if (race == RACE_CHAOS || race < 1 || race > 5) return false;
        return catalog.soulForHero(h.getOriginalHeroId()) != null || heroQualityOf(h.getOriginalHeroId()) >= APK_MIN_QUALITY;
    }

    private void restoreAndClearResonance(long playerId, OriginalHeroInstance h) {
        if (resonanceSlotRepo == null) return;
        resonanceSlotRepo.findByPlayerIdAndOriginalHeroInstanceId(playerId, h.getId()).ifPresent((ResonanceSlot r) -> {
            h.setLevel(Math.max(1, r.getSavedBaseLevel()));
            h.setBreakthrough(Math.max(0, r.getSavedBaseBreakthrough()));
            resonanceSlotRepo.delete(r);
        });
    }

    private void appendInvestedRefund(List<ItemStack> out, OriginalHeroInstance h) {
        if (progressionCatalog == null) return;
        long gold = 0L;
        long exp = 0L;
        long stones = 0L;
        int baseLv = Math.max(1, h.getLevel());
        for (int lv = 1; lv < baseLv; lv++) {
            try {
                OriginalHeroProgressionCatalog.HeroLevelCost c = progressionCatalog.getHeroLevelCost(lv);
                gold += c.gold();
                exp += c.heroExp();
            } catch (IllegalArgumentException ignored) { }
        }
        int baseBrk = Math.max(0, h.getBreakthrough());
        for (int b = 0; b < baseBrk; b++) {
            try {
                OriginalHeroBreakthrough br = progressionCatalog.getBreakthrough(h.getOriginalHeroId(), b);
                JsonNode req = br.requiredItems();
                if (req != null && req.isArray()) {
                    for (JsonNode item : req) {
                        if (!item.isArray() || item.size() < 2) continue;
                        int itemId = item.get(0).asInt();
                        long amt = item.get(1).asLong(0L);
                        if (itemId == 1001) stones += amt;
                        else if (itemId == 8001) gold += amt;
                    }
                }
            } catch (IllegalArgumentException ignored) { }
        }
        if (gold > 0L) out.add(new ItemStack(OriginalRewardService.GOLD, gold));
        if (exp > 0L) out.add(new ItemStack(OriginalRewardService.HERO_EXP, exp));
        if (stones > 0L) out.add(new ItemStack(1001, stones));
    }

    private static List<ItemStack> mergeItemStacks(List<ItemStack> raw) {
        Map<Integer, Long> merged = new LinkedHashMap<>();
        for (ItemStack s : raw) {
            if (s == null || s.count() <= 0) continue;
            merged.merge(s.itemId(), s.count(), Long::sum);
        }
        return merged.entrySet().stream().map(e -> new ItemStack(e.getKey(), e.getValue())).toList();
    }

    private void consumeBagItem(long playerId, int itemId, long amount) {
        if (itemStackRepo == null) {
            throw new IllegalStateException("Chưa cấu hình kho vật phẩm gốc.");
        }
        OriginalItemStack stack = itemStackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseThrow(() -> new IllegalStateException("Không đủ " + itemCatalog.name(itemId) + " (cần " + amount + ")."));
        if (stack.getCount() < amount) {
            throw new IllegalStateException("Không đủ " + itemCatalog.name(itemId) + " (cần " + amount + ").");
        }
        long left = stack.getCount() - amount;
        if (left <= 0) itemStackRepo.delete(stack);
        else {
            stack.setCount(left);
            itemStackRepo.save(stack);
        }
    }

    private OverviewDto buildOverview(PlayerProfile p, OriginalHeroUploadState st) {
        List<UploadedRecord> uploaded = readUploaded(st);
        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        int peakScore = Math.max(st.getPeakScore(), totalScore);
        int vipLevel = vipService != null ? vipService.getCurrentVipLevel(p.getId()) : 0;
        int levelBonus = Math.max(0, (p.getPlayerLevel() - APK_OPEN_LEVEL) / APK_LEVELS_PER_SLOT);
        int vipBonus = vipUploadSlotBonus(vipLevel);
        int maxSlots = APK_BASE_SLOTS + levelBonus + vipBonus;

        TierDef tier = catalog.tierForScore(totalScore);
        LocalDate today = GameTime.today();
        boolean claimedToday = today.equals(st.getLastDailyGiftDate());

        List<UploadedSoulDto> uploadedDtos = new ArrayList<>();
        for (int i = 0; i < uploaded.size(); i++) {
            UploadedRecord r = uploaded.get(i);
            JsonNode hNode = heroCatalog.contains(r.heroId()) ? heroCatalog.getHero(r.heroId()) : null;
            SoulDef soul = catalog.soulForHero(r.heroId());
            String name = heroNameOf(r.heroId());
            int race = hNode != null ? hNode.path("race").asInt(1) : 1;
            String modelId = hNode != null ? hNode.path("modelId").asText("") : "";
            String headIcon = hNode != null && !hNode.path("head").asText("").isBlank()
                    ? hNode.path("head").asText() : modelId;
            String dialogue = soul != null && !soul.dialogue().isBlank()
                    ? soul.dialogue() : "Ánh sáng Anh Linh luôn dõi theo đội hình của bạn!";
            int dollId = (race >= 1 && race <= 5) ? (10020 + race) : 0;
            String dollName = dollId > 0 ? itemCatalog.name(dollId) : "";
            uploadedDtos.add(new UploadedSoulDto(
                    i, r.heroId(), name, race, r.stars(), r.score(), headIcon, modelId, dialogue,
                    catalog.rebornGemCost(r.heroId()), dollId, dollName
            ));
        }

        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        List<EligibleHeroDto> eligibleDtos = new ArrayList<>();
        if (owned.size() > 1) {
            for (OriginalHeroInstance h : owned) {
                if (!isHeroEligibleForList(p, h, deployed)) continue;
                JsonNode hNode = heroCatalog.contains(h.getOriginalHeroId()) ? heroCatalog.getHero(h.getOriginalHeroId()) : null;
                String name = heroNameOf(h.getOriginalHeroId());
                int race = hNode != null ? hNode.path("race").asInt(1) : 1;
                String modelId = hNode != null ? hNode.path("modelId").asText("") : "";
                String headIcon = hNode != null && !hNode.path("head").asText("").isBlank()
                        ? hNode.path("head").asText() : modelId;
                int score = catalog.scoreForHero(h.getOriginalHeroId(), h.getStars());
                int dollId = (race >= 1 && race <= 5) ? (10020 + race) : 0;
                String dollName = dollId > 0 ? itemCatalog.name(dollId) : "";
                eligibleDtos.add(new EligibleHeroDto(
                        h.getId(), h.getOriginalHeroId(), name, race, h.getStars(), h.getLevel(),
                        score, headIcon, catalog.soulForHero(h.getOriginalHeroId()) != null,
                        dollId, dollName
                ));
            }
        }

        Set<Integer> claimedAchieve = parseIntCsv(st.getClaimedAchieveIds());
        List<AchievementTierDto> achievements = new ArrayList<>();
        boolean anyClaimableAch = false;
        for (TierDef t : catalog.tiers()) {
            boolean claimed = claimedAchieve.contains(t.id());
            boolean claimable = !claimed && peakScore >= t.minScore();
            if (claimable) anyClaimableAch = true;
            achievements.add(new AchievementTierDto(
                    t.id(), t.minScore(), t.maxScore(), t.picId(), claimed, claimable,
                    toPreviewDtos(achievementStacksFor(t))
            ));
        }

        List<ItemPreviewDto> dailyPreview = tier == null ? List.of() : toPreviewDtos(
                tier.dailyDrops().stream().map(d -> new ItemStack(d.itemId(), d.max())).toList()
        );

        Map<Integer, Long> dollCounts = new LinkedHashMap<>();
        for (int r = 1; r <= 5; r++) {
            long cnt = itemStackRepo == null ? 0L : itemStackRepo.findByPlayerIdAndItemId(p.getId(), 10020 + r)
                    .map(OriginalItemStack::getCount).orElse(0L);
            dollCounts.put(r, cnt);
        }

        boolean dailyAvailable = tier != null && !claimedToday;
        return new OverviewDto(
                totalScore,
                uploaded.size(),
                maxSlots,
                tier == null ? 0 : tier.id(),
                tier == null ? 1 : tier.picId(),
                dailyAvailable,
                claimedToday,
                dailyPreview,
                uploadedDtos,
                eligibleDtos,
                achievements,
                peakScore,
                APK_BASE_SLOTS,
                levelBonus,
                vipBonus,
                vipLevel,
                Map.copyOf(dollCounts),
                dailyAvailable || anyClaimableAch
        );
    }

    private List<ItemStack> achievementStacksFor(TierDef t) {
        if (!t.firstDrop().isEmpty()) {
            return t.firstDrop().stream().map(p -> new ItemStack(p.itemId(), p.count())).toList();
        }
        // Quy ước minh bạch: TAB_HeroSoulReward.u_FirstDrop trong APK để rỗng {{}}, nên dùng gói chắc chắn từ Drop 58001..58017 làm quà thành tựu lần đầu.
        return t.dailyDrops().stream().map(d -> new ItemStack(d.itemId(), d.min())).toList();
    }

    private List<ItemStack> rollDropRows(List<DropRowDef> rows) {
        List<ItemStack> out = new ArrayList<>();
        for (DropRowDef d : rows) {
            if (d.weight() >= 10000 || random.nextInt(10000) < d.weight()) {
                int lo = Math.min(d.min(), d.max());
                int hi = Math.max(d.min(), d.max());
                int qty = lo == hi ? lo : lo + random.nextInt(hi - lo + 1);
                if (qty > 0) out.add(new ItemStack(d.itemId(), qty));
            }
        }
        return out;
    }

    private List<ItemPreviewDto> toPreviewDtos(List<ItemStack> stacks) {
        return stacks.stream().map(s -> {
            OriginalItemCatalog.Item it = itemCatalog.get(s.itemId());
            return new ItemPreviewDto(
                    s.itemId(),
                    itemCatalog.name(s.itemId()),
                    it == null ? 0 : it.quality(),
                    it == null ? s.itemId() : it.icon(),
                    s.count()
            );
        }).toList();
    }

    private int maxSlotsFor(PlayerProfile p) {
        int vipLevel = vipService != null ? vipService.getCurrentVipLevel(p.getId()) : 0;
        int levelBonus = Math.max(0, (p.getPlayerLevel() - APK_OPEN_LEVEL) / APK_LEVELS_PER_SLOT);
        return APK_BASE_SLOTS + levelBonus + vipUploadSlotBonus(vipLevel);
    }

    private int heroRaceOf(long heroId) {
        if (!heroCatalog.contains(heroId)) return 1;
        return heroCatalog.getHero(heroId).path("race").asInt(1);
    }

    private int heroQualityOf(long heroId) {
        if (!heroCatalog.contains(heroId)) return 0;
        return heroCatalog.getHero(heroId).path("quality").asInt(0);
    }

    private String heroNameOf(long heroId) {
        if (!heroCatalog.contains(heroId)) return "Anh Hùng #" + heroId;
        JsonNode h = heroCatalog.getHero(heroId);
        String orig = h.path("originalName").asText("");
        return orig.isBlank() ? h.path("name").asText("Anh Hùng #" + heroId) : orig;
    }

    private Set<Long> deployedOriginalIds(Long playerId) {
        Set<Long> set = formationRepo.findByPlayerIdOrderBySlotIndexAsc(playerId).stream()
                .map(FormationSlot::getOriginalHeroInstanceId)
                .filter(Objects::nonNull)
                .collect(Collectors.toCollection(LinkedHashSet::new));
        if (modeLineupRepo != null) {
            for (OriginalModeLineup ml : modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId)) {
                for (int i = 0; i < 6; i++) {
                    Long id = ml.getSlotInstanceId(i);
                    if (id != null) set.add(id);
                }
            }
        }
        return set;
    }

    private OriginalHeroUploadState getOrCreateState(Long playerId) {
        return stateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalHeroUploadState s = new OriginalHeroUploadState();
            s.setPlayerId(playerId);
            return stateRepo.save(s);
        });
    }

    private List<UploadedRecord> readUploaded(OriginalHeroUploadState st) {
        try {
            if (st.getUploadedJson() == null || st.getUploadedJson().isBlank()) return new ArrayList<>();
            return new ArrayList<>(mapper.readValue(st.getUploadedJson(), new TypeReference<List<UploadedRecord>>() { }));
        } catch (Exception e) {
            return new ArrayList<>();
        }
    }

    private void writeUploaded(OriginalHeroUploadState st, List<UploadedRecord> list) {
        try {
            st.setUploadedJson(mapper.writeValueAsString(list));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private static Set<Integer> parseIntCsv(String csv) {
        Set<Integer> out = new LinkedHashSet<>();
        if (csv == null || csv.isBlank()) return out;
        Arrays.stream(csv.split(",")).map(String::trim).filter(s -> !s.isEmpty()).forEach(s -> {
            try { out.add(Integer.parseInt(s)); } catch (NumberFormatException ignored) { }
        });
        return out;
    }

    private static String joinIntCsv(Set<Integer> set) {
        return set.stream().sorted().map(String::valueOf).collect(Collectors.joining(","));
    }
}
