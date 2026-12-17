package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.dto.ResonanceDtos.CandidateHeroDto;
import com.academy.arena.dto.ResonanceDtos.PillarHeroDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceOverviewDto;
import com.academy.arena.dto.ResonanceDtos.ResonanceSlotDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * GĐ 6.1 — Hệ thống Tháp Cộng Hưởng (UIResonance).
 * 6 tướng gốc cấp cao nhất tự động làm Trụ Cộng Hưởng; Cấp Cộng Hưởng = cấp thấp nhất trong nhóm trụ.
 * Tướng đặt vào ô Cộng Hưởng được đồng bộ cấp theo Cấp Cộng Hưởng (và hoàn trả đúng cấp gốc khi tháo ra).
 */
@Service
public class ResonanceService {

    public static final int PILLAR_COUNT = 6;
    public static final int BASE_UNLOCKED_SLOTS = 6;
    public static final int MAX_SLOTS = 12;
    public static final long UNLOCK_SLOT_GEM_COST = 500L;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final ResonanceSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;

    public ResonanceService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            ResonanceSlotRepository slotRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroProgressionCatalog progressionCatalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
        this.progressionCatalog = progressionCatalog;
    }

    @Transactional
    public ResonanceOverviewDto getOverview() {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        return buildAndSync(player, null);
    }

    @Transactional
    public ResonanceOverviewDto assignSlot(int slotIndex, long instanceId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        int unlockedSlots = resolveUnlockedSlots(player);
        if (slotIndex < 0 || slotIndex >= unlockedSlots) {
            throw new IllegalArgumentException("Ô Cộng Hưởng #" + (slotIndex + 1) + " chưa mở khóa.");
        }
        if (slotRepo.findByPlayerIdAndSlotIndex(player.getId(), slotIndex).isPresent()) {
            throw new IllegalStateException("Ô Cộng Hưởng #" + (slotIndex + 1) + " đã có tướng.");
        }
        OriginalHeroInstance hero = heroRepo.findByIdAndPlayerId(instanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể tướng #" + instanceId));
        if (slotRepo.findByPlayerIdAndOriginalHeroInstanceId(player.getId(), instanceId).isPresent()) {
            throw new IllegalStateException("Tướng này đã ở trong một ô Cộng Hưởng khác.");
        }

        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        Set<Long> slottedIds = new HashSet<>();
        for (ResonanceSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId())) {
            slottedIds.add(s.getOriginalHeroInstanceId());
        }
        List<OriginalHeroInstance> pillars = computePillars(allOwned, slottedIds);
        boolean isPillar = pillars.stream().anyMatch(p -> p.getId().equals(hero.getId()));
        if (isPillar) {
            throw new IllegalStateException("Tướng đang làm Trụ Cộng Hưởng, không thể đặt vào ô đồng bộ.");
        }

        int resonanceLevel = computeResonanceLevel(pillars);
        ResonanceSlot slot = new ResonanceSlot();
        slot.setPlayerId(player.getId());
        slot.setSlotIndex(slotIndex);
        slot.setOriginalHeroInstanceId(hero.getId());
        slot.setSavedBaseLevel(Math.max(1, hero.getLevel()));
        slot.setSavedBaseBreakthrough(Math.max(0, hero.getBreakthrough()));
        slotRepo.save(slot);

        applySyncedLevel(hero, slot, resonanceLevel);
        heroRepo.save(hero);

        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return buildAndSync(player, "Đã đưa " + base.name() + " vào Cộng Hưởng (Cấp " + hero.getLevel() + ")!");
    }

    @Transactional
    public ResonanceOverviewDto removeSlot(int slotIndex) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ResonanceSlot slot = slotRepo.findByPlayerIdAndSlotIndex(player.getId(), slotIndex)
                .orElseThrow(() -> new IllegalArgumentException("Ô Cộng Hưởng #" + (slotIndex + 1) + " đang trống."));

        String heroName = "tướng";
        var heroOpt = heroRepo.findByIdAndPlayerId(slot.getOriginalHeroInstanceId(), player.getId());
        if (heroOpt.isPresent()) {
            OriginalHeroInstance hero = heroOpt.get();
            hero.setLevel(Math.max(1, slot.getSavedBaseLevel()));
            hero.setBreakthrough(Math.max(0, slot.getSavedBaseBreakthrough()));
            heroRepo.save(hero);
            heroName = sourceCatalog.getBaseProfile(hero.getOriginalHeroId()).name();
        }
        slotRepo.delete(slot);
        return buildAndSync(player, "Đã tháo " + heroName + " khỏi ô Cộng Hưởng (trở về cấp gốc).");
    }

    @Transactional
    public ResonanceOverviewDto unlockNextSlot() {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        int unlocked = resolveUnlockedSlots(player);
        if (unlocked >= MAX_SLOTS) {
            throw new IllegalStateException("Đã mở khóa tối đa " + MAX_SLOTS + " ô Cộng Hưởng.");
        }
        if (player.getGems() < UNLOCK_SLOT_GEM_COST) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + UNLOCK_SLOT_GEM_COST + ").");
        }
        player.setGems(player.getGems() - UNLOCK_SLOT_GEM_COST);
        player.setResonanceExtraSlots(player.getResonanceExtraSlots() + 1);
        playerRepo.save(player);
        return buildAndSync(player, "Đã mở khóa ô Cộng Hưởng #" + (unlocked + 1) + "!");
    }

    private ResonanceOverviewDto buildAndSync(PlayerProfile player, String message) {
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        Map<Long, OriginalHeroInstance> byId = new HashMap<>();
        for (OriginalHeroInstance h : allOwned) {
            byId.put(h.getId(), h);
        }

        List<ResonanceSlot> rawSlots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId());
        Map<Integer, ResonanceSlot> activeByIndex = new HashMap<>();
        Set<Long> slottedHeroIds = new HashSet<>();
        for (ResonanceSlot s : rawSlots) {
            if (!byId.containsKey(s.getOriginalHeroInstanceId())) {
                slotRepo.delete(s);
                continue;
            }
            activeByIndex.put(s.getSlotIndex(), s);
            slottedHeroIds.add(s.getOriginalHeroInstanceId());
        }

        List<OriginalHeroInstance> pillars = computePillars(allOwned, slottedHeroIds);
        Set<Long> pillarIds = new HashSet<>();
        for (OriginalHeroInstance p : pillars) {
            pillarIds.add(p.getId());
        }
        int resonanceLevel = computeResonanceLevel(pillars);

        // Đồng bộ lại cấp cho tất cả tướng đang nằm trong ô Cộng Hưởng
        for (ResonanceSlot slot : activeByIndex.values()) {
            OriginalHeroInstance h = byId.get(slot.getOriginalHeroInstanceId());
            if (h != null && applySyncedLevel(h, slot, resonanceLevel)) {
                heroRepo.save(h);
            }
        }

        List<PillarHeroDto> pillarDtos = new ArrayList<>(pillars.size());
        for (OriginalHeroInstance p : pillars) {
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(p.getOriginalHeroId());
            pillarDtos.add(new PillarHeroDto(
                    p.getId(), p.getOriginalHeroId(), base.name(), resolveModelId(p),
                    base.race(), Math.max(1, p.getLevel()), Math.max(1, p.getStars())
            ));
        }

        int unlockedSlots = resolveUnlockedSlots(player);
        List<ResonanceSlotDto> slotDtos = new ArrayList<>(MAX_SLOTS);
        for (int i = 0; i < MAX_SLOTS; i++) {
            boolean unlocked = i < unlockedSlots;
            ResonanceSlot s = activeByIndex.get(i);
            if (s != null) {
                OriginalHeroInstance h = byId.get(s.getOriginalHeroInstanceId());
                OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
                slotDtos.add(new ResonanceSlotDto(
                        i, unlocked, h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                        base.race(), Math.max(1, h.getStars()), s.getSavedBaseLevel(), Math.max(1, h.getLevel())
                ));
            } else {
                slotDtos.add(new ResonanceSlotDto(i, unlocked, null, null, null, null, 0, 0, 0, 0));
            }
        }

        List<CandidateHeroDto> candidates = new ArrayList<>();
        for (OriginalHeroInstance h : allOwned) {
            if (pillarIds.contains(h.getId()) || slottedHeroIds.contains(h.getId())) continue;
            OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(h.getOriginalHeroId());
            candidates.add(new CandidateHeroDto(
                    h.getId(), h.getOriginalHeroId(), base.name(), resolveModelId(h),
                    base.race(), Math.max(1, h.getLevel()), Math.max(1, h.getStars())
            ));
        }
        candidates.sort(Comparator.comparingInt(CandidateHeroDto::stars).reversed()
                .thenComparing(Comparator.comparingInt(CandidateHeroDto::level).reversed()));

        return new ResonanceOverviewDto(
                resonanceLevel,
                pillars.size(),
                unlockedSlots,
                MAX_SLOTS,
                activeByIndex.size(),
                unlockedSlots < MAX_SLOTS ? UNLOCK_SLOT_GEM_COST : 0L,
                player.getGems(),
                List.copyOf(pillarDtos),
                List.copyOf(slotDtos),
                List.copyOf(candidates),
                message
        );
    }

    private List<OriginalHeroInstance> computePillars(
            List<OriginalHeroInstance> allOwned, Set<Long> slottedHeroIds) {
        return allOwned.stream()
                .filter(h -> !slottedHeroIds.contains(h.getId()))
                .sorted(Comparator.comparingInt(OriginalHeroInstance::getLevel).reversed()
                        .thenComparing(Comparator.comparingInt(OriginalHeroInstance::getStars).reversed())
                        .thenComparingLong(OriginalHeroInstance::getId))
                .limit(PILLAR_COUNT)
                .toList();
    }

    private static int computeResonanceLevel(List<OriginalHeroInstance> pillars) {
        if (pillars.isEmpty()) return 1;
        return pillars.stream()
                .mapToInt(h -> Math.max(1, h.getLevel()))
                .min()
                .orElse(1);
    }

    private boolean applySyncedLevel(OriginalHeroInstance hero, ResonanceSlot slot, int resonanceLevel) {
        int starCap = 340;
        try {
            starCap = Math.max(100, progressionCatalog.getStarModel(hero.getOriginalHeroId(), Math.max(1, hero.getStars())).maxLevel());
            if (hero.getStars() >= 14) starCap = Math.max(starCap, 340);
        } catch (IllegalArgumentException ignored) {
            // giữ giới hạn an toàn
        }
        int targetLv = Math.max(Math.max(1, slot.getSavedBaseLevel()), Math.min(starCap, resonanceLevel));
        int targetBreak = Math.max(slot.getSavedBaseBreakthrough(), resolveBreakthroughForLevel(hero.getOriginalHeroId(), targetLv));
        if (hero.getLevel() == targetLv && hero.getBreakthrough() == targetBreak) {
            return false;
        }
        hero.setLevel(targetLv);
        hero.setBreakthrough(targetBreak);
        return true;
    }

    private int resolveBreakthroughForLevel(long originalHeroId, int level) {
        try {
            JsonNode rows = progressionCatalog.getHero(originalHeroId).path("breakthroughs");
            int chosen = 0;
            for (JsonNode row : rows) {
                JsonNode values = row.path("values");
                if (!values.isArray() || values.size() < 3) continue;
                int brkLv = values.get(1).asInt(0);
                int maxLv = values.get(2).asInt(100);
                chosen = brkLv;
                if (maxLv >= level) break;
            }
            return chosen;
        } catch (IllegalArgumentException ex) {
            return 0;
        }
    }

    private String resolveModelId(OriginalHeroInstance h) {
        if (h.getSelectedModelId() != null && !h.getSelectedModelId().isBlank()) {
            return h.getSelectedModelId();
        }
        return heroCatalog.getHero(h.getOriginalHeroId()).path("modelId").asText("");
    }

    private static int resolveUnlockedSlots(PlayerProfile player) {
        return Math.min(MAX_SLOTS, BASE_UNLOCKED_SLOTS + Math.max(0, player.getResonanceExtraSlots()));
    }
}
