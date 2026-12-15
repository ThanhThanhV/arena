package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.dto.AwakeningPreviewDto;
import com.academy.arena.dto.AwakeningRequest;
import com.academy.arena.dto.BatchHeroReturnRequest;
import com.academy.arena.dto.BatchHeroReturnResultDto;
import com.academy.arena.dto.DismantleResultDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.EquipmentSetBonusDto;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.HeroSigilSlotDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.HeroTalentSlotDto;
import com.academy.arena.dto.RelicDto;
import com.academy.arena.dto.RelicSetBonusDto;
import com.academy.arena.dto.SplitToShardsResultDto;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;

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
    private final TalentItemRepository talentItemRepo;
    private final SigilRepository sigilRepo;
    private final RelicRepository relicRepo;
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
                       TalentItemRepository talentItemRepo,
                       SigilRepository sigilRepo,
                       RelicRepository relicRepo,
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
        this.talentItemRepo = talentItemRepo;
        this.sigilRepo = sigilRepo;
        this.relicRepo = relicRepo;
        this.arenaRepo = arenaRepo;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.questService = questService;
    }

    @Transactional
    public HeroDto levelUp(Long heroId, int times) {
        int steps = Math.max(1, Math.min(20, times));
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        int maxLevel = statCalc.getMaxLevelForHero(hero.getTier(), hero.getStars());
        if (hero.getLevel() >= maxLevel) {
            if (hero.getTier() < StatCalculatorService.MAX_TIER) {
                throw new IllegalStateException("Tướng đã đạt cấp tối đa của Bậc " + hero.getTier() + " (" + maxLevel + "). Hãy Đột Phá!");
            }
            throw new IllegalStateException("Tướng đã đạt cấp tối đa (" + maxLevel + "). Hãy Thức Tỉnh thêm sao để mở giới hạn cấp!");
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
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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
        return toDto(hero, profile);
    }

    @Transactional
    public HeroDto starUp(Long heroId, Long fodderHeroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getStars() >= StatCalculatorService.MAX_STARS) {
            throw new IllegalStateException("Tướng đã đạt bậc sao tối đa (" + StatCalculatorService.formatStarLabel(StatCalculatorService.MAX_STARS) + ").");
        }

        long goldCost = statCalc.getStarUpGoldCost(hero.getStars());
        long stoneCost = statCalc.getAwakeningStoneCost(hero.getStars());
        if (profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng để Tăng Sao.");
        }
        if (stoneCost > 0 && profile.getBreakthroughStones() < stoneCost) {
            throw new IllegalStateException("Cần " + stoneCost + " Đá Tiến Bậc để đột phá lên "
                    + StatCalculatorService.formatStarLabel(hero.getStars() + 1) + ".");
        }

        if (fodderHeroId == null) {
            if (hero.getShards() < StatCalculatorService.STAR_UP_SHARD_COST) {
                throw new IllegalStateException("Cần " + StatCalculatorService.STAR_UP_SHARD_COST + " mảnh tướng hoặc chọn 1 tướng phôi cùng hệ.");
            }
            hero.setShards(hero.getShards() - StatCalculatorService.STAR_UP_SHARD_COST);
            profile.setGold(profile.getGold() - goldCost);
            if (stoneCost > 0) {
                profile.setBreakthroughStones(profile.getBreakthroughStones() - stoneCost);
            }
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

            CodexService.appendUnlockedCode(profile, fodder.getTemplateCode());
            unequipAllFromHero(profile.getId(), fodder.getId());
            unequipAllTalentsFromHero(profile.getId(), fodder.getId());
            removeHeroFromArenaDefense(profile.getId(), fodder.getId());
            StatCalculatorService.InvestmentRefund refund = statCalc.calculateTotalInvestment(fodder.getLevel(), fodder.getTier());
            long shardSoulRefund = fodder.getShards() * 4L;
            profile.setGold(profile.getGold() - goldCost + refund.gold());
            profile.setHeroExp(profile.getHeroExp() + refund.heroExp());
            profile.setBreakthroughStones(profile.getBreakthroughStones() - stoneCost + refund.breakthroughStones());
            profile.setSoulCoins(profile.getSoulCoins() + shardSoulRefund);
            heroRepo.delete(fodder);
        }

        hero.setStars(hero.getStars() + 1);
        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    /**
     * Cơ chế Thức Tỉnh chuẩn Học Viện Bá Vương:
     * Tiêu hao 3 nhóm nguyên liệu: Bản thể chính + Tướng chỉ định cùng hệ (phôi hoặc mảnh) + Phôi cùng hệ bất kỳ.
     * Hoàn trả 100% Vàng, EXP, Đá Tiến Bậc và tháo sạch Trang bị / Thiên Phú từ tướng phôi bị tiêu hao.
     */
    @Transactional
    public HeroDto awaken(Long heroId, AwakeningRequest req) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getStars() >= StatCalculatorService.MAX_STARS) {
            throw new IllegalStateException("Tướng đã đạt Thức Tỉnh tối đa (" + StatCalculatorService.formatStarLabel(StatCalculatorService.MAX_STARS) + ").");
        }

        long goldCost = statCalc.getStarUpGoldCost(hero.getStars());
        long stoneCost = statCalc.getAwakeningStoneCost(hero.getStars());
        if (profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng để Thức Tỉnh.");
        }
        if (stoneCost > 0 && profile.getBreakthroughStones() < stoneCost) {
            throw new IllegalStateException("Cần " + stoneCost + " Đá Tiến Bậc để Thức Tỉnh lên "
                    + StatCalculatorService.formatStarLabel(hero.getStars() + 1) + ".");
        }

        HeroTemplate targetTpl = catalog.getHero(hero.getTemplateCode());
        int selfCopiesNeeded = statCalc.getAwakeningSelfCopiesNeeded(hero.getStars());
        HeroTemplate partnerTpl = findAwakeningPartnerTemplate(targetTpl);
        int factionFoddersNeeded = statCalc.getAwakeningFactionFoddersNeeded(hero.getStars());

        List<Long> selfFodderHeroIds = req != null && req.selfFodderHeroIds() != null
                ? req.selfFodderHeroIds() : List.of();
        Long partnerFodderHeroId = req != null ? req.partnerFodderHeroId() : null;
        boolean usePartnerHero = req != null && (req.usePartnerHeroAsFodder() || partnerFodderHeroId != null);
        List<Long> fodderHeroIds = req != null && req.factionFodderHeroIds() != null
                ? req.factionFodderHeroIds() : List.of();
        List<Long> shardHeroIds = req != null && req.factionShardHeroIds() != null
                ? req.factionShardHeroIds() : List.of();

        if (selfFodderHeroIds.size() > selfCopiesNeeded) {
            throw new IllegalArgumentException("Số bản thể chính chọn vượt quá yêu cầu (" + selfCopiesNeeded + ").");
        }
        if (fodderHeroIds.size() + shardHeroIds.size() != factionFoddersNeeded) {
            throw new IllegalStateException("Cần chọn đủ " + factionFoddersNeeded + " phôi cùng hệ "
                    + targetTpl.faction().getDisplayName() + " để Thức Tỉnh.");
        }

        Map<Long, HeroInstance> heroById = new HashMap<>();
        List<HeroInstance> partnerCopies = new ArrayList<>();
        for (HeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(profile.getId())) {
            heroById.put(h.getId(), h);
            if (partnerTpl != null && partnerTpl.code().equals(h.getTemplateCode())) {
                partnerCopies.add(h);
            }
        }
        Set<Long> deployedIds = new HashSet<>();
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId())) {
            if (s.getHeroInstanceId() != null) {
                deployedIds.add(s.getHeroInstanceId());
            }
        }

        // Track remaining shards per hero in memory before applying mutations
        Map<Long, Integer> remainingShards = new HashMap<>();
        for (HeroInstance h : heroById.values()) {
            remainingShards.put(h.getId(), h.getShards());
        }

        Set<Long> heroesToConsume = new HashSet<>();

        // Validate Slot 1: Self copies (real duplicate HeroInstances first, remaining via 50 shards each)
        for (Long selfCopyId : selfFodderHeroIds) {
            if (selfCopyId == null || selfCopyId.equals(heroId)) {
                throw new IllegalArgumentException("Không thể dùng chính tướng đang thức tỉnh làm bản thể tiêu hao.");
            }
            if (!heroesToConsume.add(selfCopyId)) {
                throw new IllegalStateException("Không thể chọn trùng cùng một bản thể chính.");
            }
            HeroInstance dup = heroById.get(selfCopyId);
            if (dup == null) {
                throw new IllegalArgumentException("Không tìm thấy bản thể #" + selfCopyId);
            }
            if (!dup.getTemplateCode().equals(hero.getTemplateCode())) {
                throw new IllegalStateException("Ô 1 phải chọn bản thể của [" + targetTpl.name() + "].");
            }
            if (deployedIds.contains(selfCopyId)) {
                throw new IllegalStateException("Không thể dùng bản thể [" + targetTpl.name() + "] đang ra trận làm phôi.");
            }
        }
        int remainingSelfCopiesByShards = selfCopiesNeeded - selfFodderHeroIds.size();
        if (remainingSelfCopiesByShards > 0) {
            int selfShardsNeeded = remainingSelfCopiesByShards * StatCalculatorService.STAR_UP_SHARD_COST;
            int availSelfShards = remainingShards.getOrDefault(hero.getId(), 0);
            if (availSelfShards < selfShardsNeeded) {
                throw new IllegalStateException("Cần thêm " + remainingSelfCopiesByShards + " bản thể [" + targetTpl.name()
                        + "] (hoặc " + selfShardsNeeded + " mảnh) để Thức Tỉnh.");
            }
            remainingShards.put(hero.getId(), availSelfShards - selfShardsNeeded);
        }

        // Validate Slot 2: Designated partner hero (specific un-deployed copy OR 50 shards of any surviving partner copy)
        if (partnerTpl != null) {
            if (partnerCopies.isEmpty()) {
                throw new IllegalStateException("Cần sở hữu tướng chỉ định [" + partnerTpl.name() + "] để Thức Tỉnh.");
            }
            if (usePartnerHero) {
                HeroInstance chosenPartner;
                if (partnerFodderHeroId != null) {
                    chosenPartner = heroById.get(partnerFodderHeroId);
                    if (chosenPartner == null || !partnerTpl.code().equals(chosenPartner.getTemplateCode())) {
                        throw new IllegalArgumentException("Tướng chỉ định chọn không khớp [" + partnerTpl.name() + "].");
                    }
                } else {
                    chosenPartner = partnerCopies.stream()
                            .filter(p -> !p.getId().equals(heroId) && !deployedIds.contains(p.getId()) && !heroesToConsume.contains(p.getId()))
                            .min(Comparator.comparingInt(HeroInstance::getStars).thenComparingInt(HeroInstance::getLevel))
                            .orElse(null);
                }
                if (chosenPartner == null) {
                    throw new IllegalStateException("Không có bản thể [" + partnerTpl.name() + "] nào rảnh (không ra trận) để làm phôi.");
                }
                if (chosenPartner.getId().equals(heroId)) {
                    throw new IllegalArgumentException("Không thể dùng chính tướng này làm phôi.");
                }
                if (deployedIds.contains(chosenPartner.getId())) {
                    throw new IllegalStateException("Không thể hiến tế [" + partnerTpl.name() + "] khi đang xếp trong đội hình.");
                }
                if (!heroesToConsume.add(chosenPartner.getId())) {
                    throw new IllegalStateException("Bản thể [" + partnerTpl.name() + "] đã được chọn ở ô khác.");
                }
            } else {
                HeroInstance shardHolder = partnerCopies.stream()
                        .filter(p -> !heroesToConsume.contains(p.getId())
                                && remainingShards.getOrDefault(p.getId(), 0) >= StatCalculatorService.STAR_UP_SHARD_COST)
                        .findFirst()
                        .orElse(null);
                if (shardHolder == null) {
                    throw new IllegalStateException("Cần 1 bản thể [" + partnerTpl.name() + "] không ra trận hoặc "
                            + StatCalculatorService.STAR_UP_SHARD_COST + " mảnh của [" + partnerTpl.name() + "].");
                }
                remainingShards.put(shardHolder.getId(),
                        remainingShards.get(shardHolder.getId()) - StatCalculatorService.STAR_UP_SHARD_COST);
            }
        }

        // Validate Slot 3: Same-faction fodder heroes
        for (Long fid : fodderHeroIds) {
            if (fid == null || fid.equals(heroId)) {
                throw new IllegalArgumentException("Tướng phôi cùng hệ không hợp lệ.");
            }
            if (heroesToConsume.contains(fid)) {
                throw new IllegalStateException("Không thể chọn trùng 1 tướng phôi cho nhiều ô tiêu hao.");
            }
            HeroInstance fodder = heroById.get(fid);
            if (fodder == null) {
                throw new IllegalArgumentException("Không tìm thấy tướng phôi #" + fid);
            }
            HeroTemplate fTpl = catalog.getHero(fodder.getTemplateCode());
            if (fTpl.faction() != targetTpl.faction()) {
                throw new IllegalStateException("Tướng phôi [" + fTpl.name() + "] phải cùng hệ " + targetTpl.faction().getDisplayName() + ".");
            }
            if (deployedIds.contains(fid)) {
                throw new IllegalStateException("Không thể dùng tướng đang ra trận [" + fTpl.name() + "] làm phôi.");
            }
            heroesToConsume.add(fid);
        }

        // Validate Slot 3: Same-faction shard fodder entries (30 shards each)
        for (Long sid : shardHeroIds) {
            HeroInstance shardHero = heroById.get(sid);
            if (shardHero == null) {
                throw new IllegalArgumentException("Không tìm thấy nguồn mảnh phôi #" + sid);
            }
            if (heroesToConsume.contains(sid)) {
                throw new IllegalStateException("Không thể vừa dùng mảnh vừa hiến tế cùng một tướng.");
            }
            HeroTemplate sTpl = catalog.getHero(shardHero.getTemplateCode());
            if (sTpl.faction() != targetTpl.faction()) {
                throw new IllegalStateException("Nguồn mảnh [" + sTpl.name() + "] phải cùng hệ " + targetTpl.faction().getDisplayName() + ".");
            }
            int avail = remainingShards.getOrDefault(sid, 0);
            if (avail < StatCalculatorService.AWAKEN_FACTION_SHARD_COST) {
                throw new IllegalStateException("Không đủ " + StatCalculatorService.AWAKEN_FACTION_SHARD_COST
                        + " mảnh của [" + sTpl.name() + "] để làm phôi cùng hệ.");
            }
            remainingShards.put(sid, avail - StatCalculatorService.AWAKEN_FACTION_SHARD_COST);
        }

        // Commit consumption + 100% resource refunds for consumed fodder heroes
        long totalRefundGold = 0L;
        long totalRefundExp = 0L;
        long totalRefundStones = 0L;
        long totalRefundSoul = 0L;

        for (Long cid : heroesToConsume) {
            HeroInstance consumed = heroById.get(cid);
            CodexService.appendUnlockedCode(profile, consumed.getTemplateCode());
            unequipAllFromHero(profile.getId(), cid);
            unequipAllTalentsFromHero(profile.getId(), cid);
            removeHeroFromArenaDefense(profile.getId(), cid);
            StatCalculatorService.InvestmentRefund refund = statCalc.calculateTotalInvestment(consumed.getLevel(), consumed.getTier());
            totalRefundGold += refund.gold();
            totalRefundExp += refund.heroExp();
            totalRefundStones += refund.breakthroughStones();
            totalRefundSoul += consumed.getShards() * 4L;
            heroRepo.delete(consumed);
        }

        // Save updated shards on surviving heroes
        for (Map.Entry<Long, Integer> entry : remainingShards.entrySet()) {
            Long hid = entry.getKey();
            if (heroesToConsume.contains(hid)) {
                continue;
            }
            HeroInstance h = heroById.get(hid);
            if (h != null && h.getShards() != entry.getValue()) {
                h.setShards(entry.getValue());
                heroRepo.save(h);
            }
        }

        profile.setGold(profile.getGold() - goldCost + totalRefundGold);
        profile.setHeroExp(profile.getHeroExp() + totalRefundExp);
        profile.setBreakthroughStones(profile.getBreakthroughStones() - stoneCost + totalRefundStones);
        profile.setSoulCoins(profile.getSoulCoins() + totalRefundSoul);
        hero.setStars(hero.getStars() + 1);

        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        questService.recordHeroUpgrade(profile.getId());
        return toDto(hero, profile);
    }

    public HeroTemplate findAwakeningPartnerTemplate(HeroTemplate targetTpl) {
        return catalog.getAllHeroes().stream()
                .filter(o -> o.faction() == targetTpl.faction() && !o.code().equals(targetTpl.code()))
                .sorted(Comparator
                        .comparingInt((HeroTemplate o) -> o.rarity().ordinal())
                        .thenComparing(HeroTemplate::code))
                .findFirst()
                .orElse(null);
    }

    private AwakeningPreviewDto buildAwakeningPreview(HeroInstance hero,
                                                      HeroTemplate t,
                                                      PlayerProfile profile,
                                                      List<HeroInstance> allPlayerHeroes,
                                                      Set<Long> deployedIds) {
        boolean canFurther = hero.getStars() < StatCalculatorService.MAX_STARS;
        int curStars = hero.getStars();
        int nextStars = Math.min(StatCalculatorService.MAX_STARS, curStars + 1);
        int curMaxLv = statCalc.getAwakeningMaxLevel(curStars);
        int nextMaxLv = statCalc.getAwakeningMaxLevel(nextStars);
        int curSkillLv = statCalc.getSkillLevelForStars(curStars);
        int nextSkillLv = statCalc.getSkillLevelForStars(nextStars);
        int atkPct = canFurther ? statCalc.getAwakeningAtkBonusPct(curStars) : 0;
        int hpPct = canFurther ? statCalc.getAwakeningHpBonusPct(curStars) : 0;
        int selfCopiesNeeded = canFurther ? statCalc.getAwakeningSelfCopiesNeeded(curStars) : 0;
        int selfShardsNeeded = selfCopiesNeeded * StatCalculatorService.STAR_UP_SHARD_COST;
        int selfDuplicateCopiesHave = 0;
        if (allPlayerHeroes != null) {
            for (HeroInstance oh : allPlayerHeroes) {
                if (!oh.getId().equals(hero.getId())
                        && oh.getTemplateCode().equals(hero.getTemplateCode())
                        && !deployedIds.contains(oh.getId())) {
                    selfDuplicateCopiesHave++;
                }
            }
        }
        int selfCopiesHave = selfDuplicateCopiesHave + (hero.getShards() / StatCalculatorService.STAR_UP_SHARD_COST);

        HeroTemplate partnerTpl = findAwakeningPartnerTemplate(t);
        List<HeroInstance> partnerHeroes = new ArrayList<>();
        if (partnerTpl != null && allPlayerHeroes != null) {
            for (HeroInstance oh : allPlayerHeroes) {
                if (partnerTpl.code().equals(oh.getTemplateCode())) {
                    partnerHeroes.add(oh);
                }
            }
        }
        HeroInstance partnerHero = partnerHeroes.stream()
                .filter(p -> !deployedIds.contains(p.getId()))
                .min(Comparator.comparingInt(HeroInstance::getStars).thenComparingInt(HeroInstance::getLevel))
                .orElse(partnerHeroes.isEmpty() ? null : partnerHeroes.get(0));
        int partnerCopyCount = (int) partnerHeroes.stream().filter(p -> !deployedIds.contains(p.getId())).count();
        int partnerShardsHave = partnerHeroes.stream().mapToInt(HeroInstance::getShards).max().orElse(0);
        boolean partnerCanUseHero = partnerCopyCount > 0;
        int factionFoddersNeeded = canFurther ? statCalc.getAwakeningFactionFoddersNeeded(curStars) : 0;
        long goldCost = canFurther ? statCalc.getStarUpGoldCost(curStars) : 0L;
        long stoneCost = canFurther ? statCalc.getAwakeningStoneCost(curStars) : 0L;

        // Compute whether player currently holds enough materials for a quick awaken check
        boolean selfOk = canFurther && selfCopiesHave >= selfCopiesNeeded;
        boolean partnerOk = partnerTpl == null
                || partnerShardsHave >= StatCalculatorService.STAR_UP_SHARD_COST
                || partnerCanUseHero;
        int availableFactionFodderUnits = 0;
        if (allPlayerHeroes != null && canFurther) {
            int reservedSelfCopies = Math.min(selfDuplicateCopiesHave, selfCopiesNeeded);
            int reservedSelfShards = Math.max(0, selfCopiesNeeded - reservedSelfCopies) * StatCalculatorService.STAR_UP_SHARD_COST;
            boolean reserveOnePartnerCopy = partnerTpl != null && partnerCanUseHero;
            for (HeroInstance oh : allPlayerHeroes) {
                HeroTemplate ot = catalog.getHero(oh.getTemplateCode());
                if (ot.faction() != t.faction()) continue;
                boolean isReservedCopy = false;
                if (!oh.getId().equals(hero.getId()) && oh.getTemplateCode().equals(hero.getTemplateCode())
                        && !deployedIds.contains(oh.getId()) && reservedSelfCopies > 0) {
                    reservedSelfCopies--;
                    isReservedCopy = true;
                } else if (partnerTpl != null && partnerTpl.code().equals(oh.getTemplateCode())
                        && !deployedIds.contains(oh.getId()) && reserveOnePartnerCopy) {
                    reserveOnePartnerCopy = false;
                    isReservedCopy = true;
                }
                if (isReservedCopy) continue;

                int spareShards = oh.getShards();
                if (oh.getId().equals(hero.getId())) {
                    spareShards = Math.max(0, spareShards - reservedSelfShards);
                }
                availableFactionFodderUnits += spareShards / StatCalculatorService.AWAKEN_FACTION_SHARD_COST;
                if (!oh.getId().equals(hero.getId()) && !deployedIds.contains(oh.getId())) {
                    availableFactionFodderUnits += 1;
                }
            }
        }
        boolean quickReady = selfOk && partnerOk && availableFactionFodderUnits >= factionFoddersNeeded
                && profile.getGold() >= goldCost
                && profile.getBreakthroughStones() >= stoneCost;

        return new AwakeningPreviewDto(
                canFurther,
                curStars,
                nextStars,
                curMaxLv,
                nextMaxLv,
                curSkillLv,
                nextSkillLv,
                atkPct,
                hpPct,
                t.code(),
                t.name(),
                t.assetKey(),
                selfDuplicateCopiesHave,
                selfCopiesHave,
                selfCopiesNeeded,
                hero.getShards(),
                selfShardsNeeded,
                partnerTpl != null ? partnerTpl.code() : null,
                partnerTpl != null ? partnerTpl.name() : null,
                partnerTpl != null ? partnerTpl.assetKey() : null,
                partnerHero != null ? partnerHero.getId() : null,
                partnerCopyCount,
                partnerShardsHave,
                StatCalculatorService.STAR_UP_SHARD_COST,
                partnerCanUseHero,
                factionFoddersNeeded,
                StatCalculatorService.AWAKEN_FACTION_SHARD_COST,
                goldCost,
                stoneCost,
                StatCalculatorService.formatStarLabel(curStars),
                StatCalculatorService.formatStarLabel(nextStars),
                quickReady
        );
    }

    /**
     * Tách 1 bản thể tướng thành Mảnh tướng (+50 mảnh + mảnh đang giữ) chuyển vào bản thể chính cùng loại.
     * Yêu cầu nghiêm ngặt: Cấp 1 (Bậc 1), không đeo Trang bị, không gắn Thiên Phú, không nằm trong đội hình xuất trận,
     * và phải còn ít nhất 1 bản thể khác cùng tướng để nhận mảnh.
     */
    @Transactional
    public SplitToShardsResultDto splitHeroToShards(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        String blockReason = getSplitToShardsBlockReason(
                hero,
                isDeployed(profile.getId(), heroId),
                equipmentRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), heroId),
                talentItemRepo.findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(profile.getId(), heroId),
                sigilRepo.findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(profile.getId(), heroId),
                relicRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), heroId),
                heroRepo.findByPlayerIdAndTemplateCodeOrderByIdAsc(profile.getId(), hero.getTemplateCode())
        );
        if (blockReason != null) {
            throw new IllegalStateException(blockReason);
        }

        List<HeroInstance> others = heroRepo.findByPlayerIdAndTemplateCodeOrderByIdAsc(profile.getId(), hero.getTemplateCode())
                .stream()
                .filter(h -> !h.getId().equals(heroId))
                .sorted(Comparator
                        .comparingInt(HeroInstance::getStars).reversed()
                        .thenComparing(Comparator.comparingInt(HeroInstance::getLevel).reversed())
                        .thenComparingLong(HeroInstance::getId))
                .toList();
        HeroInstance recipient = others.get(0);

        int shardsGained = StatCalculatorService.STAR_UP_SHARD_COST + Math.max(0, hero.getShards());
        recipient.setShards(recipient.getShards() + shardsGained);
        heroRepo.save(recipient);

        CodexService.appendUnlockedCode(profile, hero.getTemplateCode());
        removeHeroFromArenaDefense(profile.getId(), hero.getId());
        heroRepo.delete(hero);
        playerRepo.save(profile);

        String heroName = catalog.getHero(hero.getTemplateCode()).name();
        return new SplitToShardsResultDto(
                heroName,
                recipient.getId(),
                shardsGained,
                recipient.getShards(),
                "Đã tách 1 bản thể [" + heroName + "] thành +" + shardsGained + " Mảnh (tổng " + recipient.getShards() + " mảnh)!"
        );
    }

    private String getSplitToShardsBlockReason(HeroInstance hero,
                                               boolean deployed,
                                               List<EquipmentInstance> equippedGear,
                                               List<TalentItemInstance> equippedTalents,
                                               List<SigilInstance> equippedSigils,
                                               List<RelicInstance> equippedRelics,
                                               List<HeroInstance> sameTemplateCopies) {
        if (hero.getLevel() > 1 || hero.getTier() > 1) {
            return "Chỉ có thể tách tướng Cấp 1 (Bậc 1). Hãy Tái Sinh tướng về Lv.1 trước.";
        }
        if (deployed) {
            return "Không thể tách tướng đang trong đội hình xuất trận! Hãy gỡ khỏi đội hình trước.";
        }
        if (equippedGear != null && !equippedGear.isEmpty()) {
            return "Không thể tách tướng đang đeo Trang bị! Hãy tháo toàn bộ trang bị trước.";
        }
        if (equippedTalents != null && !equippedTalents.isEmpty()) {
            return "Không thể tách tướng đang gắn Thiên Phú! Hãy tháo toàn bộ Thiên Phú trước.";
        }
        if (equippedSigils != null && !equippedSigils.isEmpty()) {
            return "Không thể tách tướng đang gắn Ấn Ký! Hãy tháo toàn bộ Ấn Ký trước.";
        }
        if (equippedRelics != null && !equippedRelics.isEmpty()) {
            return "Không thể tách tướng đang đeo Bảo Khí! Hãy tháo toàn bộ Bảo Khí trước.";
        }
        long otherCount = sameTemplateCopies == null ? 0L
                : sameTemplateCopies.stream().filter(h -> !h.getId().equals(hero.getId())).count();
        if (otherCount <= 0L) {
            return "Cần sở hữu ít nhất 2 bản thể cùng tướng để tách thành Mảnh (bản chính sẽ nhận +50 Mảnh).";
        }
        return null;
    }

    @Transactional
    public DismantleResultDto dismantle(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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

        CodexService.appendUnlockedCode(profile, hero.getTemplateCode());
        unequipAllFromHero(profile.getId(), hero.getId());
        unequipAllTalentsFromHero(profile.getId(), hero.getId());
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

    /**
     * Điều trả nhanh (hàng loạt): hỗ trợ 2 chế độ
     * - DISMANTLE: Phân rã nhanh toàn bộ tướng đã chọn (bỏ qua tướng đang ra trận, luôn giữ lại ít nhất 1 tướng) -> nhận Xu Linh Hồn + hoàn 100% tài nguyên + tự tháo đồ/Thiên Phú.
     * - SPLIT: Tách nhanh toàn bộ bản thể Lv.1 trùng hợp lệ -> cộng +50 Mảnh (+ mảnh đang giữ) vào bản chính cùng tướng.
     */
    @Transactional
    public BatchHeroReturnResultDto batchReturnHeroes(BatchHeroReturnRequest req) {
        if (req == null || req.heroIds() == null || req.heroIds().isEmpty()) {
            throw new IllegalArgumentException("Vui lòng chọn ít nhất 1 anh hùng để Điều Trả Nhanh.");
        }
        String mode = req.mode() == null ? "DISMANTLE" : req.mode().trim().toUpperCase();
        if (!"DISMANTLE".equals(mode) && !"SPLIT".equals(mode)) {
            throw new IllegalArgumentException("Chế độ Điều Trả Nhanh không hợp lệ: " + mode);
        }

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        List<HeroInstance> all = new ArrayList<>(heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()));
        Map<Long, HeroInstance> byId = new HashMap<>();
        for (HeroInstance h : all) {
            byId.put(h.getId(), h);
        }
        Set<Long> deployedIds = new HashSet<>();
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId())) {
            if (s.getHeroInstanceId() != null) deployedIds.add(s.getHeroInstanceId());
        }

        List<Long> uniqueIds = req.heroIds().stream().filter(Objects::nonNull).distinct().toList();
        int remainingTotal = all.size();
        int processed = 0;
        long totalSoul = 0L;
        long totalGold = 0L;
        long totalExp = 0L;
        long totalStones = 0L;
        int totalShards = 0;

        if ("DISMANTLE".equals(mode)) {
            for (Long hid : uniqueIds) {
                if (remainingTotal <= 1) {
                    break;
                }
                HeroInstance hero = byId.get(hid);
                if (hero == null || deployedIds.contains(hid)) {
                    continue;
                }
                HeroTemplate t = catalog.getHero(hero.getTemplateCode());
                long baseSoul = switch (t.rarity()) {
                    case R -> 100L;
                    case SR -> 250L;
                    case SSR -> 600L;
                };
                long soulGain = baseSoul + hero.getShards() * 4L;

                CodexService.appendUnlockedCode(profile, hero.getTemplateCode());
                unequipAllFromHero(profile.getId(), hero.getId());
                unequipAllTalentsFromHero(profile.getId(), hero.getId());
                removeHeroFromArenaDefense(profile.getId(), hero.getId());
                StatCalculatorService.InvestmentRefund refund = statCalc.calculateTotalInvestment(hero.getLevel(), hero.getTier());

                totalSoul += soulGain;
                totalGold += refund.gold();
                totalExp += refund.heroExp();
                totalStones += refund.breakthroughStones();

                heroRepo.delete(hero);
                byId.remove(hid);
                remainingTotal--;
                processed++;
            }
            if (processed == 0) {
                throw new IllegalStateException("Không có anh hùng nào đủ điều kiện Phân Rã Nhanh (tướng đang ra trận hoặc là tướng cuối cùng).");
            }
            profile.setSoulCoins(profile.getSoulCoins() + totalSoul);
            profile.setGold(profile.getGold() + totalGold);
            profile.setHeroExp(profile.getHeroExp() + totalExp);
            profile.setBreakthroughStones(profile.getBreakthroughStones() + totalStones);
            playerRepo.save(profile);

            String msg = "⚡ Điều trả nhanh " + processed + " anh hùng: +" + totalSoul + " 👻 Xu Linh Hồn"
                    + (totalGold > 0 ? ", +" + totalGold + " 🪙 Vàng" : "")
                    + (totalExp > 0 ? ", +" + totalExp + " 📘 EXP" : "")
                    + (totalStones > 0 ? ", +" + totalStones + " 🔮 Đá" : "") + "!";
            return new BatchHeroReturnResultDto(mode, processed, totalSoul, totalGold, totalExp, totalStones, 0, msg);
        }

        // SPLIT mode: split eligible Lv.1 duplicate copies into +50 shards onto each hero's primary copy
        Map<String, List<HeroInstance>> byTemplate = new HashMap<>();
        for (HeroInstance h : all) {
            byTemplate.computeIfAbsent(h.getTemplateCode(), k -> new ArrayList<>()).add(h);
        }

        for (Long hid : uniqueIds) {
            HeroInstance hero = byId.get(hid);
            if (hero == null) {
                continue;
            }
            List<HeroInstance> sameList = byTemplate.getOrDefault(hero.getTemplateCode(), List.of());
            String blockReason = getSplitToShardsBlockReason(
                    hero,
                    deployedIds.contains(hid),
                    equipmentRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), hid),
                    talentItemRepo.findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(profile.getId(), hid),
                    sigilRepo.findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(profile.getId(), hid),
                    relicRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), hid),
                    sameList
            );
            if (blockReason != null) {
                continue;
            }
            HeroInstance recipient = sameList.stream()
                    .filter(oh -> !oh.getId().equals(hid))
                    .sorted(Comparator
                            .comparingInt(HeroInstance::getStars).reversed()
                            .thenComparing(Comparator.comparingInt(HeroInstance::getLevel).reversed())
                            .thenComparingLong(HeroInstance::getId))
                    .findFirst()
                    .orElse(null);
            if (recipient == null) {
                continue;
            }
            int shardsGained = StatCalculatorService.STAR_UP_SHARD_COST + Math.max(0, hero.getShards());
            recipient.setShards(recipient.getShards() + shardsGained);
            heroRepo.save(recipient);

            CodexService.appendUnlockedCode(profile, hero.getTemplateCode());
            removeHeroFromArenaDefense(profile.getId(), hid);
            heroRepo.delete(hero);
            byId.remove(hid);
            sameList.removeIf(oh -> oh.getId().equals(hid));
            totalShards += shardsGained;
            processed++;
        }

        if (processed == 0) {
            throw new IllegalStateException("Không có bản thể Lv.1 trùng hợp lệ nào để Tách Nhanh (cần Lv.1, không đeo đồ/Thiên Phú, không ra trận và còn bản chính).");
        }
        playerRepo.save(profile);
        String msg = "🧩 Tách nhanh " + processed + " bản thể thành công: nhận tổng +" + totalShards + " Mảnh tướng!";
        return new BatchHeroReturnResultDto(mode, processed, 0L, 0L, 0L, 0L, totalShards, msg);
    }

    @Transactional
    public HeroDto buyShards(Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (profile.getSoulCoins() < BUY_SHARDS_SOUL_COST) {
            throw new IllegalStateException("Cần " + BUY_SHARDS_SOUL_COST + " Xu Linh Hồn để đổi +" + BUY_SHARDS_AMOUNT + " Mảnh.");
        }

        profile.setSoulCoins(profile.getSoulCoins() - BUY_SHARDS_SOUL_COST);
        hero.setShards(hero.getShards() + BUY_SHARDS_AMOUNT);
        playerRepo.save(profile);
        hero = heroRepo.save(hero);
        return toDto(hero, profile);
    }

    private void unequipAllFromHero(Long playerId, Long heroId) {
        List<EquipmentInstance> items = equipmentRepo.findByPlayerIdAndEquippedHeroId(playerId, heroId);
        for (EquipmentInstance eq : items) {
            eq.setEquippedHeroId(null);
            equipmentRepo.save(eq);
        }
    }

    private void unequipAllTalentsFromHero(Long playerId, Long heroId) {
        List<TalentItemInstance> talents = talentItemRepo
                .findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(playerId, heroId);
        for (TalentItemInstance t : talents) {
            t.setEquippedHeroId(null);
            t.setEquippedSlotIndex(null);
            talentItemRepo.save(t);
        }
        List<SigilInstance> sigils = sigilRepo
                .findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(playerId, heroId);
        for (SigilInstance s : sigils) {
            s.setEquippedHeroId(null);
            s.setEquippedSlotIndex(null);
            sigilRepo.save(s);
        }
        List<RelicInstance> relics = relicRepo.findByPlayerIdAndEquippedHeroId(playerId, heroId);
        for (RelicInstance r : relics) {
            r.setEquippedHeroId(null);
            relicRepo.save(r);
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
        List<TalentItemInstance> allPlayerTalents = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        List<TalentItemInstance> heroTalents = allPlayerTalents.stream()
                .filter(t -> hero.getId().equals(t.getEquippedHeroId()))
                .toList();
        Map<TalentService.TalentKey, Integer> unequippedTalentCounts = TalentService.countUnequippedByCodeAndGrade(allPlayerTalents);
        List<SigilInstance> allPlayerSigils = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        List<SigilInstance> heroSigils = allPlayerSigils.stream()
                .filter(s -> hero.getId().equals(s.getEquippedHeroId()))
                .toList();
        Map<SigilService.SigilKey, Integer> unequippedSigilCounts = SigilService.countUnequippedByTypeAndGrade(allPlayerSigils);
        List<RelicInstance> allPlayerRelics = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        List<RelicInstance> heroRelics = allPlayerRelics.stream()
                .filter(r -> hero.getId().equals(r.getEquippedHeroId()))
                .toList();
        Map<RelicService.RelicKey, Integer> unequippedRelicCounts = RelicService.countUnequippedByKey(allPlayerRelics);
        List<HeroInstance> allPlayerHeroes = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Set<Long> deployedIds = new HashSet<>();
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId())) {
            if (s.getHeroInstanceId() != null) deployedIds.add(s.getHeroInstanceId());
        }
        return toDto(hero, profile, equippedItems, deployed, unequippedCounts, techLevels,
                heroTalents, unequippedTalentCounts, heroSigils, unequippedSigilCounts,
                heroRelics, unequippedRelicCounts, allPlayerHeroes, deployedIds);
    }

    public HeroDto toDto(HeroInstance hero, PlayerProfile profile,
                         List<EquipmentInstance> equippedItems,
                         boolean deployed,
                         Map<EquipmentGrade, Long> unequippedCounts,
                         Map<HeroRole, Integer> techLevels,
                         List<TalentItemInstance> heroTalents,
                         Map<TalentService.TalentKey, Integer> unequippedTalentCounts,
                         List<SigilInstance> heroSigils,
                         Map<SigilService.SigilKey, Integer> unequippedSigilCounts,
                         List<RelicInstance> heroRelics,
                         Map<RelicService.RelicKey, Integer> unequippedRelicCounts,
                         List<HeroInstance> allPlayerHeroes,
                         Set<Long> deployedIds) {
        HeroTemplate t = catalog.getHero(hero.getTemplateCode());
        HeroStatsDto baseStats = statCalc.computeHeroStatsWithEquipment(t, hero, equippedItems);
        HeroStatsDto withTech = statCalc.applyGuildTech(baseStats, t.role(), techLevels.getOrDefault(t.role(), 0));
        HeroStatsDto withTS = statCalc.applyTalentsAndSigils(withTech, heroTalents, heroSigils);
        HeroStatsDto stats = statCalc.applyRelics(withTS, heroRelics);
        List<HeroTalentSlotDto> talentSlots = TalentService.buildSlotDtos(hero, profile, heroTalents, unequippedTalentCounts);
        List<HeroSigilSlotDto> sigilSlots = SigilService.buildSlotDtos(hero, profile, heroSigils, unequippedSigilCounts);
        List<RelicDto> equippedRelicDtos = (heroRelics == null ? List.<RelicInstance>of() : heroRelics).stream()
                .sorted(Comparator.comparingInt(r -> r.getSlotType().ordinal()))
                .map(r -> RelicService.toDto(r, profile.getGold(), unequippedRelicCounts == null ? Map.of() : unequippedRelicCounts))
                .toList();
        List<RelicSetBonusDto> relicSetBonuses = RelicService.computeActiveSetBonuses(heroRelics);
        int maxLevelForTier = statCalc.getMaxLevelForHero(hero.getTier(), hero.getStars());
        int skillLevel = statCalc.getSkillLevelForStars(hero.getStars());
        AwakeningPreviewDto awakening = buildAwakeningPreview(hero, t, profile, allPlayerHeroes, deployedIds);
        List<HeroInstance> sameTemplateCopies = allPlayerHeroes == null ? List.of(hero)
                : allPlayerHeroes.stream().filter(oh -> oh.getTemplateCode().equals(hero.getTemplateCode())).toList();
        String splitBlockReason = getSplitToShardsBlockReason(hero, deployed, equippedItems, heroTalents, heroSigils, heroRelics, sameTemplateCopies);
        boolean canSplitToShards = splitBlockReason == null;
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
                com.academy.arena.domain.catalog.HeroDamageType.code(t),
                com.academy.arena.domain.catalog.HeroDamageType.label(t),
                t.rarity(),
                t.rarity().getColorHex(),
                hero.getLevel(),
                hero.getTier(),
                maxLevelForTier,
                hero.getStars(),
                hero.getShards(),
                skillLevel,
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
                SkinService.assetKeyFor(hero.getSkinCode(), t.assetKey()),
                t.primaryColor(),
                t.accentColor(),
                equippedDtos,
                setBonuses,
                talentSlots,
                sigilSlots,
                equippedRelicDtos,
                relicSetBonuses,
                starGold,
                StatCalculatorService.STAR_UP_SHARD_COST,
                canStarShards,
                awakening,
                canSplitToShards,
                splitBlockReason,
                deployed,
                hero.getSkinCode(),
                SkinService.nameOf(hero.getSkinCode()),
                SkinService.filterOf(hero.getSkinCode())
        );
    }
}
