package com.academy.arena.service;

import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.RelicActionResultDto;
import com.academy.arena.dto.RelicDto;
import com.academy.arena.dto.RelicExploreResultDto;
import com.academy.arena.dto.RelicSetBonusDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class RelicService {

    public static final int MAX_ENHANCE_LEVEL = 20;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final RelicRepository relicRepo;
    private final HeroService heroService;
    private final QuestService questService;

    public RelicService(PlayerBootstrapService bootstrapService,
                        PlayerProfileRepository playerRepo,
                        HeroInstanceRepository heroRepo,
                        RelicRepository relicRepo,
                        HeroService heroService,
                        QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.relicRepo = relicRepo;
        this.heroService = heroService;
        this.questService = questService;
    }

    public static double computeScale(RelicInstance r) {
        if (r == null || r.getGrade() == null) return 1.0;
        double gradeMult = r.getGrade().getStatMultiplier();
        double starMult = 1.0 + Math.max(0, r.getStars() - 1) * 0.24;
        double enhMult = 1.0 + Math.max(0, r.getEnhanceLevel()) * 0.08;
        return gradeMult * starMult * enhMult;
    }

    public static long computePowerScore(RelicInstance r) {
        return Math.round(320.0 * computeScale(r));
    }

    public static long getEnhanceGoldCost(RelicGrade grade, int currentLevel) {
        if (currentLevel >= MAX_ENHANCE_LEVEL) return 0L;
        return 1_200L * grade.getTier() * (currentLevel + 1);
    }

    public static long getStarUpGoldCost(RelicGrade grade, int currentStars) {
        if (currentStars >= grade.getMaxStars()) return 0L;
        return grade.getStarUpBaseGoldCost() * Math.max(1, currentStars);
    }

    public static String describeRelicStats(RelicInstance r) {
        double m = computeScale(r);
        return switch (r.getSlotType()) {
            case CROWN -> String.format("+%.1f%% HP • +%d HP", 3.5 * m, Math.round(420 * m));
            case CHALICE -> String.format("+%.1f%% Công • +%d Công", 3.5 * m, Math.round(92 * m));
            case TOME -> String.format("+%.1f%% Thủ • +%.1f%% Bạo Kích", 4.0 * m, Math.min(28.0, 2.0 * m));
            case PENDANT -> String.format("+%d Tốc Độ • +%.1f%% Miễn Thương", Math.round(6 * m), Math.min(22.0, 1.8 * m));
        };
    }

    public record RelicKey(RelicSlotType slotType, RelicSetType setType, RelicGrade grade) {
    }

    public static boolean isUnequipped(RelicInstance r) {
        return r != null
                && r.getEquippedHeroId() == null
                && r.getEquippedOriginalHeroInstanceId() == null;
    }

    public static Map<RelicKey, Integer> countUnequippedByKey(List<RelicInstance> all) {
        Map<RelicKey, Integer> map = new HashMap<>();
        if (all != null) {
            for (RelicInstance r : all) {
                if (isUnequipped(r)) {
                    map.merge(new RelicKey(r.getSlotType(), r.getSetType(), r.getGrade()), 1, Integer::sum);
                }
            }
        }
        return map;
    }

    public static List<RelicSetBonusDto> computeActiveSetBonuses(List<RelicInstance> equippedRelics) {
        if (equippedRelics == null || equippedRelics.isEmpty()) {
            return List.of();
        }
        Map<RelicSetType, Integer> counts = new EnumMap<>(RelicSetType.class);
        for (RelicInstance r : equippedRelics) {
            if (r.getSetType() != null) {
                counts.merge(r.getSetType(), 1, Integer::sum);
            }
        }
        List<RelicSetBonusDto> out = new ArrayList<>();
        for (Map.Entry<RelicSetType, Integer> e : counts.entrySet()) {
            if (e.getValue() >= 2) {
                RelicSetType st = e.getKey();
                out.add(new RelicSetBonusDto(
                        st,
                        st.getDisplayName(),
                        st.getColorHex(),
                        e.getValue(),
                        st.getTwoPieceDesc(),
                        true,
                        st.getFourPieceDesc(),
                        e.getValue() >= 4
                ));
            }
        }
        out.sort(Comparator.comparingInt(RelicSetBonusDto::equippedCount).reversed());
        return out;
    }

    public static RelicDto toDto(RelicInstance r, long playerGold, Map<RelicKey, Integer> unequippedByKey) {
        return toDto(r, playerGold, unequippedByKey, null);
    }

    public static RelicDto toDto(
            RelicInstance r,
            long playerGold,
            Map<RelicKey, Integer> unequippedByKey,
            com.academy.arena.domain.catalog.OriginalC10Catalog c10Catalog) {
        RelicGrade g = r.getGrade();
        long enhCost = getEnhanceGoldCost(g, r.getEnhanceLevel());
        boolean canEnhance = r.getEnhanceLevel() < MAX_ENHANCE_LEVEL && playerGold >= enhCost;
        long starCost = getStarUpGoldCost(g, r.getStars());
        int totalSameKey = unequippedByKey.getOrDefault(new RelicKey(r.getSlotType(), r.getSetType(), g), 0);
        int fodders = isUnequipped(r) ? Math.max(0, totalSameKey - 1) : totalSameKey;
        boolean canStarUp = r.getStars() < g.getMaxStars() && fodders >= 1 && playerGold >= starCost;

        var td = c10Catalog != null
                ? c10Catalog.resolveTreasure(r.getSetType(), r.getSlotType(), g, r.getStars(), r.getOriginalConfigId())
                : null;
        int origIconId = td != null ? td.icon()
                : (100000 + com.academy.arena.domain.catalog.OriginalC10Catalog.mapSetTypeToApkSet(r.getSetType()) * 1000
                + 110 + com.academy.arena.domain.catalog.OriginalC10Catalog.mapSlotTypeToApkPosition(r.getSlotType()));
        String origName = td != null ? td.name()
                : (r.getSlotType().getDisplayName() + " " + r.getSetType().getDisplayName());
        String origSet = td != null ? td.setName() : r.getSetType().getDisplayName();
        String origSlot = td != null ? td.positionName() : r.getSlotType().getDisplayName();
        String baseStat = td != null && td.baseAttValue() > 0
                ? com.academy.arena.domain.catalog.OriginalC10Catalog.formatAttribute(td.baseAttType(), td.baseAttValue())
                : describeRelicStats(r);
        String subTxt = (r.getSubStatType() != null && r.getSubStatValue() != null && r.getSubStatValue() > 0)
                ? com.academy.arena.domain.catalog.OriginalC10Catalog.formatAttribute(r.getSubStatType(), r.getSubStatValue())
                : null;
        String pendingSubTxt = (r.getPendingSubStatType() != null && r.getPendingSubStatValue() != null && r.getPendingSubStatValue() > 0)
                ? com.academy.arena.domain.catalog.OriginalC10Catalog.formatAttribute(r.getPendingSubStatType(), r.getPendingSubStatValue())
                : null;

        return new RelicDto(
                r.getId(),
                r.getSlotType(),
                r.getSlotType().getDisplayName(),
                r.getSetType(),
                r.getSetType().getDisplayName(),
                r.getSetType().getColorHex(),
                g,
                g.getDisplayName(),
                g.getColorHex(),
                g.getTier(),
                r.getStars(),
                g.getMaxStars(),
                r.getEnhanceLevel(),
                MAX_ENHANCE_LEVEL,
                r.getEquippedHeroId(),
                describeRelicStats(r),
                enhCost,
                canEnhance,
                starCost,
                fodders,
                canStarUp,
                computePowerScore(r),
                r.getEquippedOriginalHeroInstanceId(),
                td != null ? Integer.valueOf(td.configId()) : r.getOriginalConfigId(),
                origIconId,
                origName,
                origSet,
                origSlot,
                baseStat,
                r.getSubStatType(),
                r.getSubStatValue(),
                subTxt,
                r.getPendingSubStatType(),
                r.getPendingSubStatValue(),
                pendingSubTxt,
                r.getWashCount()
        );
    }

    @Transactional
    public HeroDto equipRelic(Long heroId, Long relicId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));
        RelicInstance relic = relicRepo.findByIdAndPlayerId(relicId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Bảo Khí #" + relicId));

        if (relic.getEquippedHeroId() != null && !relic.getEquippedHeroId().equals(heroId)) {
            throw new IllegalStateException("Bảo Khí này đang được trang bị trên tướng khác. Hãy tháo ra trước!");
        }

        List<RelicInstance> current = relicRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), heroId);
        for (RelicInstance existing : current) {
            if (existing.getSlotType() == relic.getSlotType() && !existing.getId().equals(relic.getId())) {
                existing.setEquippedHeroId(null);
                relicRepo.save(existing);
            }
        }
        relic.setEquippedHeroId(heroId);
        relicRepo.save(relic);
        return heroService.toDto(hero, profile);
    }

    @Transactional
    public HeroDto unequipRelic(Long relicId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        RelicInstance relic = relicRepo.findByIdAndPlayerId(relicId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Bảo Khí #" + relicId));
        Long prevHeroId = relic.getEquippedHeroId();
        relic.setEquippedHeroId(null);
        relicRepo.save(relic);
        if (prevHeroId != null) {
            HeroInstance hero = heroRepo.findByIdAndPlayerId(prevHeroId, profile.getId()).orElse(null);
            if (hero != null) {
                return heroService.toDto(hero, profile);
            }
        }
        return null;
    }

    @Transactional
    public HeroDto quickEquipBestSet(Long heroId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        // First collect all relics available to this hero (currently equipped on this hero + unequipped in bag)
        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        List<RelicInstance> pool = all.stream()
                .filter(r -> r.getEquippedHeroId() == null || heroId.equals(r.getEquippedHeroId()))
                .toList();

        // Pick best matching 4-piece or 2-piece set, else highest power per slot
        Map<RelicSlotType, RelicInstance> chosen = new EnumMap<>(RelicSlotType.class);
        long bestTotalScore = -1L;

        // Candidate 1: Try forcing each set (prefers full 4-piece bonus)
        for (RelicSetType st : RelicSetType.values()) {
            Map<RelicSlotType, RelicInstance> trial = new EnumMap<>(RelicSlotType.class);
            int setMatch = 0;
            long score = 0L;
            for (RelicSlotType slot : RelicSlotType.values()) {
                RelicInstance bestInSet = pool.stream()
                        .filter(r -> r.getSlotType() == slot && r.getSetType() == st)
                        .max(Comparator.comparingLong(RelicService::computePowerScore))
                        .orElse(null);
                if (bestInSet != null) {
                    trial.put(slot, bestInSet);
                    setMatch++;
                    score += computePowerScore(bestInSet);
                } else {
                    RelicInstance fallback = pool.stream()
                            .filter(r -> r.getSlotType() == slot)
                            .max(Comparator.comparingLong(RelicService::computePowerScore))
                            .orElse(null);
                    if (fallback != null) {
                        trial.put(slot, fallback);
                        score += computePowerScore(fallback);
                    }
                }
            }
            if (setMatch >= 4) score += 2500L;
            else if (setMatch >= 2) score += 900L;
            if (score > bestTotalScore) {
                bestTotalScore = score;
                chosen = trial;
            }
        }

        // Apply chosen loadout
        final Map<RelicSlotType, RelicInstance> finalChosen = chosen;
        for (RelicInstance r : pool) {
            boolean shouldEquip = finalChosen.values().stream().anyMatch(c -> c.getId().equals(r.getId()));
            Long targetHero = shouldEquip ? heroId : null;
            if ((r.getEquippedHeroId() == null && targetHero != null)
                    || (r.getEquippedHeroId() != null && !r.getEquippedHeroId().equals(targetHero))) {
                r.setEquippedHeroId(targetHero);
                relicRepo.save(r);
            }
        }
        return heroService.toDto(hero, profile);
    }

    @Transactional
    public HeroDto unequipAllForHero(Long heroId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));
        List<RelicInstance> current = relicRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), heroId);
        for (RelicInstance r : current) {
            r.setEquippedHeroId(null);
            relicRepo.save(r);
        }
        return heroService.toDto(hero, profile);
    }

    @Transactional
    public RelicActionResultDto enhanceRelic(Long relicId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        RelicInstance relic = relicRepo.findByIdAndPlayerId(relicId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Bảo Khí #" + relicId));
        if (relic.getEnhanceLevel() >= MAX_ENHANCE_LEVEL) {
            throw new IllegalStateException("Bảo Khí đã đạt cấp cường hóa tối đa (+" + MAX_ENHANCE_LEVEL + ")!");
        }
        long cost = getEnhanceGoldCost(relic.getGrade(), relic.getEnhanceLevel());
        if (profile.getGold() < cost) {
            throw new IllegalStateException("Cần " + cost + " Vàng để cường hóa Bảo Khí.");
        }
        profile.setGold(profile.getGold() - cost);
        relic.setEnhanceLevel(relic.getEnhanceLevel() + 1);
        playerRepo.save(profile);
        relic = relicRepo.save(relic);
        questService.recordHeroUpgrade(profile.getId());

        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        RelicDto dto = toDto(relic, profile.getGold(), countUnequippedByKey(all));
        return new RelicActionResultDto(
                "✨ Cường hóa " + dto.slotName() + " [" + dto.setName() + "] lên +" + dto.enhanceLevel() + "!",
                dto
        );
    }

    @Transactional
    public RelicActionResultDto starUpRelic(Long relicId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        RelicInstance relic = relicRepo.findByIdAndPlayerId(relicId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Bảo Khí #" + relicId));
        if (relic.getStars() >= relic.getGrade().getMaxStars()) {
            throw new IllegalStateException("Bảo Khí đã đạt số sao tối đa (" + relic.getGrade().getMaxStars() + "★)!");
        }
        long cost = getStarUpGoldCost(relic.getGrade(), relic.getStars());
        if (profile.getGold() < cost) {
            throw new IllegalStateException("Cần " + cost + " Vàng để Tăng Sao Bảo Khí.");
        }
        final Long targetId = relic.getId();
        final String slotLabel = relic.getSlotType().getDisplayName();
        final String setLabel = relic.getSetType().getDisplayName();
        final String gradeLabel = relic.getGrade().getDisplayName();
        RelicInstance fodder = relicRepo
                .findByPlayerIdAndSlotTypeAndSetTypeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(
                        profile.getId(), relic.getSlotType(), relic.getSetType(), relic.getGrade())
                .stream()
                .filter(r -> !r.getId().equals(targetId) && r.getEquippedOriginalHeroInstanceId() == null)
                .sorted(Comparator.comparingInt(RelicInstance::getStars).thenComparingInt(RelicInstance::getEnhanceLevel))
                .findFirst()
                .orElseThrow(() -> new IllegalStateException(
                        "Cần 1 Bảo Khí cùng loại [" + slotLabel + " • " + setLabel + " - " + gradeLabel + "] chưa trang bị trong túi làm phôi!"));

        relicRepo.delete(fodder);
        profile.setGold(profile.getGold() - cost);
        relic.setStars(relic.getStars() + 1);
        playerRepo.save(profile);
        relic = relicRepo.save(relic);
        questService.recordHeroUpgrade(profile.getId());

        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        RelicDto dto = toDto(relic, profile.getGold(), countUnequippedByKey(all));
        return new RelicActionResultDto(
                "⭐ Tăng Sao thành công " + dto.slotName() + " lên " + dto.stars() + "★!",
                dto
        );
    }

    @Transactional
    public RelicExploreResultDto exploreRelics(String zone, int count) {
        int safeCount = Math.max(1, Math.min(5, count));
        String safeZone = zone == null ? "RUINS" : zone.trim().toUpperCase();
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));

        String zoneName;
        long goldPerRun;
        long gemsPerRun;
        switch (safeZone) {
            case "SANCTUARY" -> {
                zoneName = "Thánh Điện Hoàng Kim";
                goldPerRun = 20_000L;
                gemsPerRun = 120L;
            }
            case "TEMPLE" -> {
                zoneName = "Đền Cổ Bóng Tối";
                goldPerRun = 15_000L;
                gemsPerRun = 50L;
            }
            default -> {
                safeZone = "RUINS";
                zoneName = "Di Tích Học Viện";
                goldPerRun = 8_000L;
                gemsPerRun = 0L;
            }
        }

        long totalGold = goldPerRun * safeCount;
        long totalGems = gemsPerRun * safeCount;
        if (profile.getGold() < totalGold || profile.getGems() < totalGems) {
            throw new IllegalStateException("Không đủ tài nguyên thám hiểm ("
                    + (totalGold > 0 ? totalGold + " Vàng" : "")
                    + (totalGems > 0 ? (totalGold > 0 ? " + " : "") + totalGems + " Kim Cương" : "") + ").");
        }

        profile.setGold(profile.getGold() - totalGold);
        profile.setGems(profile.getGems() - totalGems);
        playerRepo.save(profile);

        ThreadLocalRandom rng = ThreadLocalRandom.current();
        RelicSlotType[] slots = RelicSlotType.values();
        RelicSetType[] sets = RelicSetType.values();
        List<RelicInstance> created = new ArrayList<>();

        for (int i = 0; i < safeCount; i++) {
            RelicGrade grade = rollExploreGrade(safeZone, rng);
            RelicInstance r = new RelicInstance();
            r.setPlayerId(profile.getId());
            r.setSlotType(slots[rng.nextInt(slots.length)]);
            r.setSetType(sets[rng.nextInt(sets.length)]);
            r.setGrade(grade);
            r.setStars(grade == RelicGrade.PERFECT ? 2 : 1);
            r.setEnhanceLevel(0);
            created.add(relicRepo.save(r));
        }

        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<RelicKey, Integer> counts = countUnequippedByKey(all);
        List<RelicDto> rewardDtos = created.stream()
                .map(r -> toDto(r, profile.getGold(), counts))
                .toList();

        return new RelicExploreResultDto(
                "🧭 Thám hiểm [" + zoneName + "] x" + safeCount + " nhận " + rewardDtos.size() + " Bảo Khí!",
                zoneName,
                rewardDtos
        );
    }

    private RelicGrade rollExploreGrade(String zone, ThreadLocalRandom rng) {
        double p = rng.nextDouble();
        return switch (zone) {
            case "SANCTUARY" -> {
                if (p < 0.28) yield RelicGrade.PERFECT;
                if (p < 0.70) yield RelicGrade.LEGENDARY;
                yield RelicGrade.EPIC;
            }
            case "TEMPLE" -> {
                if (p < 0.08) yield RelicGrade.PERFECT;
                if (p < 0.35) yield RelicGrade.LEGENDARY;
                if (p < 0.78) yield RelicGrade.EPIC;
                yield RelicGrade.RARE;
            }
            default -> {
                if (p < 0.12) yield RelicGrade.EPIC;
                if (p < 0.48) yield RelicGrade.RARE;
                yield RelicGrade.COMMON;
            }
        };
    }

    @Transactional
    public RelicActionResultDto buyRelicFromShop(RelicSetType setType, RelicSlotType slotType, RelicGrade grade) {
        if (setType == null || slotType == null) {
            throw new IllegalArgumentException("Vui lòng chọn Bộ và Vị Trí Bảo Khí.");
        }
        RelicGrade safeGrade = grade == null ? RelicGrade.EPIC : grade;
        if (safeGrade != RelicGrade.EPIC && safeGrade != RelicGrade.LEGENDARY && safeGrade != RelicGrade.PERFECT) {
            throw new IllegalArgumentException("Cửa hàng chỉ bán Bảo Khí phẩm Sử Thi, Truyền Thuyết hoặc Hoàn mỹ.");
        }
        long goldCost = switch (safeGrade) {
            case PERFECT -> 80_000L;
            case LEGENDARY -> 40_000L;
            default -> 18_000L;
        };
        long gemCost = switch (safeGrade) {
            case PERFECT -> 300L;
            case LEGENDARY -> 120L;
            default -> 0L;
        };

        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        if (profile.getGold() < goldCost || profile.getGems() < gemCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng" + (gemCost > 0 ? " + " + gemCost + " Kim Cương" : "") + " để mua Bảo Khí này.");
        }

        profile.setGold(profile.getGold() - goldCost);
        profile.setGems(profile.getGems() - gemCost);
        playerRepo.save(profile);

        RelicInstance r = new RelicInstance();
        r.setPlayerId(profile.getId());
        r.setSetType(setType);
        r.setSlotType(slotType);
        r.setGrade(safeGrade);
        r.setStars(safeGrade == RelicGrade.PERFECT ? 2 : 1);
        r.setEnhanceLevel(0);
        r = relicRepo.save(r);

        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        RelicDto dto = toDto(r, profile.getGold(), countUnequippedByKey(all));
        return new RelicActionResultDto(
                "🛒 Đã mua " + dto.slotName() + " [" + dto.setName() + " - " + dto.gradeName() + "]!",
                dto
        );
    }

    @Transactional
    public List<RelicDto> grantRelicSet(Long playerId, RelicSetType setType, RelicGrade grade) {
        if (setType == null || grade == null) {
            throw new IllegalArgumentException("Bộ Bảo Khí hoặc phẩm chất không hợp lệ.");
        }
        List<RelicInstance> created = new ArrayList<>();
        for (RelicSlotType slot : RelicSlotType.values()) {
            RelicInstance r = new RelicInstance();
            r.setPlayerId(playerId);
            r.setSetType(setType);
            r.setSlotType(slot);
            r.setGrade(grade);
            r.setStars(grade == RelicGrade.PERFECT ? 2 : 1);
            r.setEnhanceLevel(0);
            created.add(relicRepo.save(r));
        }
        PlayerProfile profile = playerRepo.findById(playerId).orElse(null);
        long gold = profile != null ? profile.getGold() : 0L;
        List<RelicInstance> all = relicRepo.findByPlayerIdOrderByIdAsc(playerId);
        Map<RelicKey, Integer> counts = countUnequippedByKey(all);
        return created.stream().map(r -> toDto(r, gold, counts)).toList();
    }
}
