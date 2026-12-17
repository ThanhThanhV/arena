package com.academy.arena.service;

import com.academy.arena.util.GameTime;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.DropRowDef;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.ItemPair;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.SoulDef;
import com.academy.arena.domain.catalog.OriginalHeroUploadCatalog.TierDef;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalHeroUploadState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroUploadDtos.AchievementTierDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.ActionResultDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.EligibleHeroDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.ItemPreviewDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.OverviewDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.UploadedSoulDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroUploadStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Objects;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Điện Anh Linh ({@code UIHeroUpload} / {@code herosave_pb}):
 * tải tướng 5★+ lên Điện Anh Linh để tích điểm {@code TAB_HeroSoul}, nhận Anh Linh Chi Lễ hằng ngày
 * ({@code TAB_HeroSoulReward} + {@code TAB_Drop} 58001–58017), mở khóa 17 mốc thành tựu,
 * và gọi Anh Linh Giáng Thế (hồi sinh tướng về đội hình với phí {@code u_RebornCost}).
 */
@Service
public class OriginalHeroUploadService {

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
    private com.academy.arena.repository.ResonanceSlotRepository resonanceSlotRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setResonanceSlotRepo(com.academy.arena.repository.ResonanceSlotRepository resonanceSlotRepo) {
        this.resonanceSlotRepo = resonanceSlotRepo;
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
            throw new IllegalArgumentException("Hãy chọn ít nhất 1 tướng 5★+ để tải lên Điện Anh Linh.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
            if (h.isLocked()) {
                throw new IllegalStateException("Anh hùng đã bị khóa, vui lòng mở khóa trước khi tải lên Điện Anh Linh.");
            }
            if (deployed.contains(h.getId())) {
                throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi tải lên Điện Anh Linh.");
            }
            if (h.getStars() < catalog.minStar()) {
                throw new IllegalStateException("Chỉ có thể tải lên tướng từ " + catalog.minStar() + "★ trở lên.");
            }
            toConsume.add(h);
        }

        String nowStr = Instant.now().toString();
        for (OriginalHeroInstance h : toConsume) {
            int score = catalog.scoreForHero(h.getOriginalHeroId(), h.getStars());
            uploaded.add(new UploadedRecord(h.getOriginalHeroId(), h.getStars(), score, nowStr));
            addedScore += score;
            SoulDef soul = catalog.soulForHero(h.getOriginalHeroId());
            if (soul != null) {
                for (ItemPair pair : soul.sendBack()) {
                    sendBackRewards.add(new ItemStack(pair.itemId(), pair.count()));
                }
            }
            loadoutService.unequipEverythingFromHero(p.getId(), h.getId());
            if (resonanceSlotRepo != null) {
                resonanceSlotRepo.findByPlayerIdAndOriginalHeroInstanceId(p.getId(), h.getId())
                        .ifPresent(resonanceSlotRepo::delete);
            }
            heroRepo.delete(h);
        }

        writeUploaded(st, uploaded);
        stateRepo.save(st);

        GrantResult granted = rewardService.grant(p, sendBackRewards);
        playerRepo.save(p);

        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        return new ActionResultDto(
                "Đã tải lên " + toConsume.size() + " anh linh (+" + addedScore + " điểm Anh Linh)!",
                totalScore,
                granted.items()
        );
    }

    @Transactional
    public ActionResultDto rebornHero(int index) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroUploadState st = getOrCreateState(p.getId());
        List<UploadedRecord> uploaded = readUploaded(st);
        if (index < 0 || index >= uploaded.size()) {
            throw new IllegalArgumentException("Không tìm thấy anh linh tại vị trí #" + index);
        }
        UploadedRecord rec = uploaded.get(index);
        int gemCost = catalog.rebornGemCost(rec.heroId());
        if (p.getGems() < gemCost) {
            throw new IllegalStateException("Cần " + gemCost + " Kim Cương để Anh Linh Giáng Thế.");
        }
        p.setGems(p.getGems() - gemCost);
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
                List.of()
        );
    }

    @Transactional
    public ActionResultDto claimDailyGift() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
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
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        OriginalHeroUploadState st = getOrCreateState(p.getId());
        List<UploadedRecord> uploaded = readUploaded(st);
        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        if (totalScore < tier.minScore()) {
            throw new IllegalStateException("Cần đạt " + tier.minScore() + " điểm Anh Linh (hiện tại " + totalScore + ").");
        }
        Set<Integer> claimed = parseIntCsv(st.getClaimedAchieveIds());
        if (claimed.contains(tierId)) {
            throw new IllegalStateException("Bạn đã nhận mốc thành tựu này rồi.");
        }

        List<ItemStack> stacks = achievementStacksFor(tier);
        GrantResult granted = rewardService.grant(p, stacks);
        claimed.add(tierId);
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

    private OverviewDto buildOverview(PlayerProfile p, OriginalHeroUploadState st) {
        List<UploadedRecord> uploaded = readUploaded(st);
        int totalScore = uploaded.stream().mapToInt(UploadedRecord::score).sum();
        int maxSlots = maxSlotsFor(p);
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
            uploadedDtos.add(new UploadedSoulDto(
                    i, r.heroId(), name, race, r.stars(), r.score(), headIcon, modelId, dialogue,
                    catalog.rebornGemCost(r.heroId())
            ));
        }

        Set<Long> deployed = deployedOriginalIds(p.getId());
        List<OriginalHeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        List<EligibleHeroDto> eligibleDtos = new ArrayList<>();
        if (owned.size() > 1) {
            for (OriginalHeroInstance h : owned) {
                if (h.isLocked() || deployed.contains(h.getId()) || h.getStars() < catalog.minStar()) continue;
                JsonNode hNode = heroCatalog.contains(h.getOriginalHeroId()) ? heroCatalog.getHero(h.getOriginalHeroId()) : null;
                String name = heroNameOf(h.getOriginalHeroId());
                int race = hNode != null ? hNode.path("race").asInt(1) : 1;
                String modelId = hNode != null ? hNode.path("modelId").asText("") : "";
                String headIcon = hNode != null && !hNode.path("head").asText("").isBlank()
                        ? hNode.path("head").asText() : modelId;
                int score = catalog.scoreForHero(h.getOriginalHeroId(), h.getStars());
                eligibleDtos.add(new EligibleHeroDto(
                        h.getId(), h.getOriginalHeroId(), name, race, h.getStars(), h.getLevel(),
                        score, headIcon, catalog.soulForHero(h.getOriginalHeroId()) != null
                ));
            }
        }

        Set<Integer> claimedAchieve = parseIntCsv(st.getClaimedAchieveIds());
        List<AchievementTierDto> achievements = new ArrayList<>();
        for (TierDef t : catalog.tiers()) {
            boolean claimed = claimedAchieve.contains(t.id());
            boolean claimable = !claimed && totalScore >= t.minScore();
            achievements.add(new AchievementTierDto(
                    t.id(), t.minScore(), t.maxScore(), t.picId(), claimed, claimable,
                    toPreviewDtos(achievementStacksFor(t))
            ));
        }

        List<ItemPreviewDto> dailyPreview = tier == null ? List.of() : toPreviewDtos(
                tier.dailyDrops().stream().map(d -> new ItemStack(d.itemId(), d.max())).toList()
        );

        return new OverviewDto(
                totalScore,
                uploaded.size(),
                maxSlots,
                tier == null ? 0 : tier.id(),
                tier == null ? 1 : tier.picId(),
                tier != null && !claimedToday,
                claimedToday,
                dailyPreview,
                uploadedDtos,
                eligibleDtos,
                achievements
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
        // PlayerProfile chưa có cấp VIP gốc (QUY ƯỚC: VIP0) → chỉ dùng số ô cơ bản
        return catalog.baseSlots();
    }

    private String heroNameOf(long heroId) {
        if (!heroCatalog.contains(heroId)) return "Anh Hùng #" + heroId;
        JsonNode h = heroCatalog.getHero(heroId);
        String orig = h.path("originalName").asText("");
        return orig.isBlank() ? h.path("name").asText("Anh Hùng #" + heroId) : orig;
    }

    private Set<Long> deployedOriginalIds(Long playerId) {
        return formationRepo.findByPlayerIdOrderBySlotIndexAsc(playerId).stream()
                .map(FormationSlot::getOriginalHeroInstanceId)
                .filter(Objects::nonNull)
                .collect(Collectors.toSet());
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
