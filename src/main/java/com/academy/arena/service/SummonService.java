package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.dto.SummonPullDto;
import com.academy.arena.dto.SummonResultDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class SummonService {

    public static final int PITY_THRESHOLD = 30;
    public static final long GEM_COST_SINGLE = 250L;
    public static final long GEM_COST_TEN = 2200L;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final GameCatalog catalog;
    private final QuestService questService;

    public SummonService(PlayerBootstrapService bootstrapService,
                         PlayerProfileRepository playerRepo,
                         HeroInstanceRepository heroRepo,
                         GameCatalog catalog,
                         QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
        this.questService = questService;
    }

    @Transactional
    public SummonResultDto summon(int count) {
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ quay x1 hoặc x10.");
        }

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();

        // Consume tickets first, or gems if not enough tickets
        if (profile.getSummonTickets() >= count) {
            profile.setSummonTickets(profile.getSummonTickets() - count);
        } else {
            long gemCost = count == 10 ? GEM_COST_TEN : GEM_COST_SINGLE;
            if (profile.getGems() < gemCost) {
                throw new IllegalStateException("Không đủ Vé Chiêu Mộ (" + count + ") hoặc Kim Cương (" + gemCost + ").");
            }
            profile.setGems(profile.getGems() - gemCost);
        }

        List<SummonPullDto> pulls = new ArrayList<>();
        ThreadLocalRandom rng = ThreadLocalRandom.current();

        for (int i = 0; i < count; i++) {
            int nextPity = profile.getPityCounter() + 1;
            Rarity rolledRarity;
            if (nextPity >= PITY_THRESHOLD) {
                rolledRarity = Rarity.SSR;
            } else {
                double roll = rng.nextDouble();
                if (roll < 0.08) {
                    rolledRarity = Rarity.SSR;
                } else if (roll < 0.40) {
                    rolledRarity = Rarity.SR;
                } else {
                    rolledRarity = Rarity.R;
                }
            }

            if (rolledRarity == Rarity.SSR) {
                profile.setPityCounter(0);
            } else {
                profile.setPityCounter(nextPity);
            }

            List<HeroTemplate> pool = catalog.getHeroesByRarity(rolledRarity);
            HeroTemplate chosen = pool.get(rng.nextInt(pool.size()));

            Optional<HeroInstance> existingOpt = heroRepo.findByPlayerIdAndTemplateCode(profile.getId(), chosen.code());
            boolean isNew = existingOpt.isEmpty();
            int shardsGained = 0;

            if (isNew) {
                HeroInstance h = new HeroInstance();
                h.setPlayerId(profile.getId());
                h.setTemplateCode(chosen.code());
                h.setLevel(1);
                h.setTier(1);
                h.setStars(chosen.rarity().getBaseStars());
                h.setShards(0);
                heroRepo.save(h);
            } else {
                shardsGained = switch (chosen.rarity()) {
                    case SSR -> 30;
                    case SR -> 20;
                    case R -> 10;
                };
                HeroInstance existing = existingOpt.get();
                existing.setShards(existing.getShards() + shardsGained);
                heroRepo.save(existing);
            }

            pulls.add(new SummonPullDto(
                    chosen.code(),
                    chosen.name(),
                    chosen.title(),
                    chosen.faction(),
                    chosen.faction().getDisplayName(),
                    chosen.faction().getColorHex(),
                    chosen.role(),
                    chosen.rarity(),
                    chosen.rarity().getColorHex(),
                    isNew,
                    shardsGained,
                    chosen.assetKey(),
                    chosen.primaryColor(),
                    chosen.accentColor()
            ));
        }

        profile = playerRepo.save(profile);
        questService.recordSummon(profile.getId(), count);
        return new SummonResultDto(pulls, profile.getPityCounter(), profile.getSummonTickets(), profile.getGems());
    }
}
