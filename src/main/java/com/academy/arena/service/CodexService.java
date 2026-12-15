package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.dto.CodexClaimResultDto;
import com.academy.arena.dto.HeroCodexEntryDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class CodexService {

    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final PlayerBootstrapService bootstrapService;
    private final HeroInstanceRepository heroRepo;
    private final PlayerProfileRepository playerRepo;

    public CodexService(GameCatalog catalog,
                        StatCalculatorService statCalc,
                        PlayerBootstrapService bootstrapService,
                        HeroInstanceRepository heroRepo,
                        PlayerProfileRepository playerRepo) {
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.bootstrapService = bootstrapService;
        this.heroRepo = heroRepo;
        this.playerRepo = playerRepo;
    }

    public long getRewardGems(Rarity rarity) {
        return switch (rarity) {
            case R -> 50L;
            case SR -> 100L;
            case SSR -> 200L;
        };
    }

    public static boolean appendUnlockedCode(PlayerProfile profile, String templateCode) {
        if (profile == null || templateCode == null || templateCode.isBlank()) {
            return false;
        }
        Set<String> unlocked = parseCodeSet(profile.getUnlockedCodexCodes());
        if (unlocked.add(templateCode.trim())) {
            profile.setUnlockedCodexCodes(serializeCodeSet(unlocked));
            return true;
        }
        return false;
    }

    @Transactional
    public List<HeroCodexEntryDto> buildCodexList(PlayerProfile profile, List<HeroInstance> ownedHeroes) {
        PlayerProfile lockedProfile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        Set<String> claimedCodes = parseCodeSet(lockedProfile.getClaimedCodexCodes());
        Set<String> unlockedCodes = parseCodeSet(lockedProfile.getUnlockedCodexCodes());
        boolean changed = unlockedCodes.addAll(claimedCodes);
        for (HeroInstance hero : ownedHeroes) {
            if (unlockedCodes.add(hero.getTemplateCode())) {
                changed = true;
            }
        }
        if (changed) {
            lockedProfile.setUnlockedCodexCodes(serializeCodeSet(unlockedCodes));
            playerRepo.save(lockedProfile);
        }
        Set<String> ownedCodes = unlockedCodes;

        return catalog.getAllHeroes().stream()
                .sorted(Comparator
                        .comparingInt((HeroTemplate t) -> t.rarity().ordinal()).reversed()
                        .thenComparing(t -> t.faction().ordinal())
                        .thenComparing(HeroTemplate::name))
                .map(t -> {
                    boolean owned = ownedCodes.contains(t.code());
                    boolean claimed = claimedCodes.contains(t.code());
                    long rewardGems = getRewardGems(t.rarity());
                    HeroStatsDto baseStats = statCalc.computeHeroStats(t, 1, 1, t.rarity().getBaseStars());
                    HeroStatsDto maxStats = statCalc.computeHeroStats(
                            t,
                            statCalc.getAwakeningMaxLevel(StatCalculatorService.MAX_STARS),
                            StatCalculatorService.MAX_TIER,
                            StatCalculatorService.MAX_STARS
                    );
                    return new HeroCodexEntryDto(
                            t.code(),
                            t.name(),
                            t.title(),
                            t.faction(),
                            t.faction().getDisplayName(),
                            t.faction().getColorHex(),
                            t.role(),
                            t.role().getDisplayName(),
                            t.role().getIcon(),
                            com.academy.arena.domain.catalog.HeroDamageType.code(t),
                            com.academy.arena.domain.catalog.HeroDamageType.label(t),
                            t.rarity(),
                            t.rarity().getColorHex(),
                            t.rarity().getBaseStars(),
                            baseStats,
                            maxStats,
                            t.normalSkillName(),
                            t.activeSkill1(),
                            t.ultimateSkill(),
                            t.passiveName(),
                            t.passiveDesc(),
                            t.passive2Name(),
                            t.passive2Desc(),
                            t.assetKey(),
                            t.primaryColor(),
                            t.accentColor(),
                            owned,
                            rewardGems,
                            claimed,
                            owned && !claimed
                    );
                })
                .toList();
    }

    @Transactional
    public CodexClaimResultDto claimReward(String templateCode) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroTemplate t = catalog.getHero(templateCode);

        boolean hasHero = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .anyMatch(h -> h.getTemplateCode().equals(templateCode));
        Set<String> unlocked = parseCodeSet(profile.getUnlockedCodexCodes());
        Set<String> claimed = parseCodeSet(profile.getClaimedCodexCodes());
        if (!hasHero && !unlocked.contains(templateCode) && !claimed.contains(templateCode)) {
            throw new IllegalStateException("Bạn chưa sở hữu anh hùng này để nhận thưởng Đồ Giám.");
        }
        if (claimed.contains(templateCode)) {
            throw new IllegalStateException("Bạn đã nhận thưởng Đồ Giám của anh hùng này rồi.");
        }

        long reward = getRewardGems(t.rarity());
        unlocked.add(templateCode);
        claimed.add(templateCode);
        profile.setUnlockedCodexCodes(serializeCodeSet(unlocked));
        profile.setClaimedCodexCodes(serializeCodeSet(claimed));
        profile.setGems(profile.getGems() + reward);
        playerRepo.save(profile);

        return new CodexClaimResultDto(t.code(), t.name(), reward, profile.getGems());
    }

    private static Set<String> parseCodeSet(String raw) {
        Set<String> set = new LinkedHashSet<>();
        if (raw == null || raw.isBlank()) {
            return set;
        }
        for (String part : raw.split(",")) {
            String trimmed = part.trim();
            if (!trimmed.isEmpty()) {
                set.add(trimmed);
            }
        }
        return set;
    }

    private static String serializeCodeSet(Set<String> codes) {
        return codes.stream().collect(Collectors.joining(","));
    }
}
