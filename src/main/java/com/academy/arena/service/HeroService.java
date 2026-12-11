package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.dto.DismantleResultDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.EquipmentSetBonusDto;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;

@Service
public class HeroService {

    public static final long BUY_SHARDS_SOUL_COST = 200L;
    public static final int BUY_SHARDS_AMOUNT = 25;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final EquipmentService equipmentService;
    private final GuildTechRepository guildTechRepo;
    private final ArenaProfileRepository arenaRepo;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final QuestService questService;

    public HeroService(PlayerBootstrapService bootstrapService,
                       PlayerProfileRepository playerRepo,
                       HeroInstanceRepository heroRepo,
                       FormationSlotRepository slotRepo,
                       EquipmentInstanceRepository equipmentRepo,
                       EquipmentService equipmentService,
                       GuildTechRepository guildTechRepo,
                       ArenaProfileRepository arenaRepo,
                       GameCatalog catalog,
                       StatCalculatorService statCalc,
                       QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.equipmentService = equipmentService;
        this.guildTechRepo = guildTechRepo;
        this.arenaRepo = arenaRepo;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.questService = questService;
    }

    @Transactional
    public HeroDto levelUp(Long heroId, int times) {
        int steps = Math.max(1, Math.min(20, times));
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        int maxLevel = statCalc.getMaxLevelForTier(hero.getTier());
        if (hero.getLevel() >= maxLevel) {
            throw new IllegalStateException("Tướng đã đạt cấp tối đa của Bậc " + hero.getTier() + " (" + maxLevel + "). Hãy Đột Phá!");
        }

        int upgraded = 0;
        for (int i = 0; i < steps; i++) {
            if (hero.getLevel() >= maxLevel) {
                break;
            }
            long goldCost = statCalc.getLevelUpGoldCost(hero.getLevel());
            long expCost = statCalc.getLevelUpExpCost(hero.getLevel());
            if (profile.getGold() < goldCost || profile.getHeroExp() < expCost) {
                if (upgraded == 0) {
                    throw new IllegalStateException("Không đủ Vàng (" + goldCost + ") hoặc EXP Tướng (" + expCost + ").");
                }
                break;
            }
            profile.setGold(profile.getGold() - goldCost);
            profile.setHeroExp(profile.getHeroExp() - expCost);
            hero.setLevel(hero.getLevel() + 1);
            upgraded++;
        }

        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    @Transactional
    public HeroDto breakthrough(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getTier() >= StatCalculatorService.MAX_TIER) {
            throw new IllegalStateException("Tướng đã đạt Bậc tối đa (" + StatCalculatorService.MAX_TIER + ").");
        }
        int requiredLevel = statCalc.getMaxLevelForTier(hero.getTier());
        if (hero.getLevel() < requiredLevel) {
            throw new IllegalStateException("Cần nâng tướng lên cấp " + requiredLevel + " để Đột Phá.");
        }

        long goldCost = statCalc.getBreakthroughGoldCost(hero.getTier());
        long stoneCost = statCalc.getBreakthroughStoneCost(hero.getTier());
        if (profile.getGold() < goldCost || profile.getBreakthroughStones() < stoneCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng và " + stoneCost + " Đá Tiến Bậc.");
        }

        profile.setGold(profile.getGold() - goldCost);
        profile.setBreakthroughStones(profile.getBreakthroughStones() - stoneCost);
        hero.setTier(hero.getTier() + 1);

        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    @Transactional
    public HeroDto resetHero(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getLevel() <= 1 && hero.getTier() <= 1) {
            throw new IllegalStateException("Tướng đang ở Cấp 1 Bậc 1, không thể Tái Sinh.");
        }

        StatCalculatorService.InvestmentRefund refund = statCalc.calculateTotalInvestment(hero.getLevel(), hero.getTier());
        profile.setGold(profile.getGold() + refund.gold());
        profile.setHeroExp(profile.getHeroExp() + refund.heroExp());
        profile.setBreakthroughStones(profile.getBreakthroughStones() + refund.breakthroughStones());

        hero.setLevel(1);
        hero.setTier(1);

        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    @Transactional
    public HeroDto starUp(Long heroId, Long fodderHeroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getStars() >= StatCalculatorService.MAX_STARS) {
            throw new IllegalStateException("Tướng đã đạt số sao tối đa (" + StatCalculatorService.MAX_STARS + "★).");
        }

        long goldCost = statCalc.getStarUpGoldCost(hero.getStars());
        if (profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng để Tăng Sao.");
        }

        if (fodderHeroId == null) {
            if (hero.getShards() < StatCalculatorService.STAR_UP_SHARD_COST) {
                throw new IllegalStateException("Cần " + StatCalculatorService.STAR_UP_SHARD_COST + " mảnh tướng hoặc chọn 1 tướng phôi cùng hệ.");
            }
            hero.setShards(hero.getShards() - StatCalculatorService.STAR_UP_SHARD_COST);
            profile.setGold(profile.getGold() - goldCost);
        } else {
            if (fodderHeroId.equals(heroId)) {
                throw new IllegalArgumentException("Không thể dùng chính tướng này làm phôi.");
            }
            HeroInstance fodder = heroRepo.findByIdAndPlayerId(fodderHeroId, profile.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng phôi #" + fodderHeroId));

            HeroTemplate targetTpl = catalog.getHero(hero.getTemplateCode());
            HeroTemplate fodderTpl = catalog.getHero(fodder.getTemplateCode());
            if (targetTpl.faction() != fodderTpl.faction()) {
                throw new IllegalStateException("Tướng phôi phải cùng hệ " + targetTpl.faction().getDisplayName() + ".");
            }
            if (isDeployed(profile.getId(), fodder.getId())) {
                throw new IllegalStateException("Không thể dùng tướng đang xếp trong đội hình làm phôi.");
            }

            unequipAllFromHero(profile.getId(), fodder.getId());
            removeHeroFromArenaDefense(profile.getId(), fodder.getId());
            StatCalculatorService.InvestmentRefund refund = statCalc.calculateTotalInvestment(fodder.getLevel(), fodder.getTier());
            long shardSoulRefund = fodder.getShards() * 4L;
            profile.setGold(profile.getGold() - goldCost + refund.gold());
            profile.setHeroExp(profile.getHeroExp() + refund.heroExp());
            profile.setBreakthroughStones(profile.getBreakthroughStones() + refund.breakthroughStones());
            profile.setSoulCoins(profile.getSoulCoins() + shardSoulRefund);
            heroRepo.delete(fodder);
        }

        hero.setStars(hero.getStars() + 1);
        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    @Transactional
    public DismantleResultDto dismantle(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (isDeployed(profile.getId(), hero.getId())) {
            throw new IllegalStateException("Không thể Phân Rã tướng đang ra trận! Hãy gỡ khỏi đội hình trước.");
        }
        List<HeroInstance> all = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        if (all.size() <= 1) {
            throw new IllegalStateException("Không thể Phân Rã tướng cuối cùng trong tài khoản.");
        }

        HeroTemplate t = catalog.getHero(hero.getTemplateCode());
        long baseSoul = switch (t.rarity()) {
            case R -> 100L;
            case SR -> 250L;
            case SSR -> 600L;
        };
        long soulGain = baseSoul + hero.getShards() * 4L;

        unequipAllFromHero(profile.getId(), hero.getId());
        removeHeroFromArenaDefense(profile.getId(), hero.getId());
        StatCalculatorService.InvestmentRefund refund = statCalc.calculateTotalInvestment(hero.getLevel(), hero.getTier());

        profile.setSoulCoins(profile.getSoulCoins() + soulGain);
        profile.setGold(profile.getGold() + refund.gold());
        profile.setHeroExp(profile.getHeroExp() + refund.heroExp());
        profile.setBreakthroughStones(profile.getBreakthroughStones() + refund.breakthroughStones());

        heroRepo.delete(hero);
        playerRepo.save(profile);
        return new DismantleResultDto(soulGain, refund.gold(), refund.heroExp(), refund.breakthroughStones());
    }

    @Transactional
    public HeroDto buyShards(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (profile.getSoulCoins() < BUY_SHARDS_SOUL_COST) {
            throw new IllegalStateException("Cần " + BUY_SHARDS_SOUL_COST + " Xu Linh Hồn để đổi +" + BUY_SHARDS_AMOUNT + " Mảnh.");
        }

        profile.setSoulCoins(profile.getSoulCoins() - BUY_SHARDS_SOUL_COST);
        hero.setShards(hero.getShards() + BUY_SHARDS_AMOUNT);
        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    private void unequipAllFromHero(Long playerId, Long heroId) {
        List<EquipmentInstance> items = equipmentRepo.findByPlayerIdAndEquippedHeroId(playerId, heroId);
        for (EquipmentInstance eq : items) {
            eq.setEquippedHeroId(null);
            equipmentRepo.save(eq);
        }
    }

    private void removeHeroFromArenaDefense(Long playerId, Long deletedHeroId) {
        arenaRepo.findByPlayerId(playerId).ifPresent(arena -> {
            String raw = arena.getDefenseSlotHeroIds();
            if (raw == null || raw.isBlank()) {
                return;
            }
            String[] parts = raw.split(",", -1);
            List<String> updated = new ArrayList<>(parts.length);
            boolean changed = false;
            String target = String.valueOf(deletedHeroId);
            for (String p : parts) {
                if (target.equals(p.trim())) {
                    updated.add("-1");
                    changed = true;
                } else {
                    updated.add(p.trim());
                }
            }
            if (changed) {
                boolean allEmpty = updated.stream().allMatch(s -> s.isEmpty() || "-1".equals(s));
                arena.setDefenseSlotHeroIds(allEmpty ? null : String.join(",", updated));
                arenaRepo.save(arena);
            }
        });
    }

    private Map<HeroRole, Integer> loadTechLevels(Long playerId) {
        Map<HeroRole, Integer> levels = new EnumMap<>(HeroRole.class);
        for (GuildTech tech : guildTechRepo.findByPlayerId(playerId)) {
            levels.put(tech.getHeroRole(), tech.getLevel());
        }
        return levels;
    }

    private boolean isDeployed(Long playerId, Long heroId) {
        return slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId).stream()
                .map(FormationSlot::getHeroInstanceId)
                .anyMatch(id -> heroId.equals(id));
    }

    public HeroDto toDto(HeroInstance hero, PlayerProfile profile) {
        List<EquipmentInstance> equipped = equipmentRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), hero.getId());
        boolean deployed = isDeployed(profile.getId(), hero.getId());
        Map<EquipmentGrade, Long> unequippedCounts = equipmentService.countUnequippedByGrade(profile.getId());
        return toDto(hero, profile, equipped, deployed, unequippedCounts);
    }

    public HeroDto toDto(HeroInstance hero, PlayerProfile profile,
                         List<EquipmentInstance> equippedItems,
                         boolean deployed,
                         Map<EquipmentGrade, Long> unequippedCounts) {
        return toDto(hero, profile, equippedItems, deployed, unequippedCounts, loadTechLevels(profile.getId()));
    }

    public HeroDto toDto(HeroInstance hero, PlayerProfile profile,
                         List<EquipmentInstance> equippedItems,
                         boolean deployed,
                         Map<EquipmentGrade, Long> unequippedCounts,
                         Map<HeroRole, Integer> techLevels) {
        HeroTemplate t = catalog.getHero(hero.getTemplateCode());
        HeroStatsDto baseStats = statCalc.computeHeroStatsWithEquipment(t, hero, equippedItems);
        HeroStatsDto stats = statCalc.applyGuildTech(baseStats, t.role(), techLevels.getOrDefault(t.role(), 0));
        int maxLevelForTier = statCalc.getMaxLevelForTier(hero.getTier());
        long nextLvGold = statCalc.getLevelUpGoldCost(hero.getLevel());
        long nextLvExp = statCalc.getLevelUpExpCost(hero.getLevel());
        long btGold = hero.getTier() < StatCalculatorService.MAX_TIER ? statCalc.getBreakthroughGoldCost(hero.getTier()) : 0;
        long btStones = hero.getTier() < StatCalculatorService.MAX_TIER ? statCalc.getBreakthroughStoneCost(hero.getTier()) : 0;

        boolean canLv = hero.getLevel() < maxLevelForTier
                && profile.getGold() >= nextLvGold
                && profile.getHeroExp() >= nextLvExp;
        boolean canBt = hero.getTier() < StatCalculatorService.MAX_TIER
                && hero.getLevel() >= maxLevelForTier
                && profile.getGold() >= btGold
                && profile.getBreakthroughStones() >= btStones;

        long starGold = hero.getStars() < StatCalculatorService.MAX_STARS ? statCalc.getStarUpGoldCost(hero.getStars()) : 0;
        boolean canStarShards = hero.getStars() < StatCalculatorService.MAX_STARS
                && hero.getShards() >= StatCalculatorService.STAR_UP_SHARD_COST
                && profile.getGold() >= starGold;

        List<EquipmentDto> equippedDtos = equippedItems.stream()
                .sorted(Comparator.comparingInt(e -> e.getSlotType().ordinal()))
                .map(eq -> equipmentService.toDto(eq, unequippedCounts))
                .toList();
        List<EquipmentSetBonusDto> setBonuses = statCalc.computeActiveSetBonuses(equippedItems);

        return new HeroDto(
                hero.getId(),
                t.code(),
                t.name(),
                t.title(),
                t.faction(),
                t.faction().getDisplayName(),
                t.faction().getColorHex(),
                t.role(),
                t.role().getDisplayName(),
                t.role().getIcon(),
                t.rarity(),
                t.rarity().getColorHex(),
                hero.getLevel(),
                hero.getTier(),
                maxLevelForTier,
                hero.getStars(),
                hero.getShards(),
                stats,
                t.normalSkillName(),
                t.activeSkill1(),
                t.ultimateSkill(),
                t.passiveName(),
                t.passiveDesc(),
                hero.getTier() >= 2,
                t.passive2Name(),
                t.passive2Desc(),
                hero.getTier() >= 2,
                nextLvGold,
                nextLvExp,
                btGold,
                btStones,
                canLv,
                canBt,
                t.assetKey(),
                t.primaryColor(),
                t.accentColor(),
                equippedDtos,
                setBonuses,
                starGold,
                StatCalculatorService.STAR_UP_SHARD_COST,
                canStarShards,
                deployed
        );
    }
}
