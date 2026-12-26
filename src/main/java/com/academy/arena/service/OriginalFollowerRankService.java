package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.FollowerRankDtos.FollowerRankDto;
import com.academy.arena.dto.FollowerRankDtos.FollowerRankEntryDto;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Xếp hạng Grand: mọi tướng có Tùy Tùng bậc 6, xếp theo lực chiến trong nhóm cùng một tướng
 * (RankCache.lua, UIMyHeroFollowerRank.lua). Phần server tự quyết: QUY ƯỚC Q78.
 */
@Service
public class OriginalFollowerRankService {

    /** TAB_FollowerGrade: bậc cuối "Grand Servant". */
    public static final int GRAND_GRADE = 6;
    /** TAB_GlobleValue[10418]: chỉ hạng 1..10 có nhãn. */
    public static final int LABEL_LIMIT = 10;

    private static final Logger log = LoggerFactory.getLogger(OriginalFollowerRankService.class);

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroExpansionStateRepository stateRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroCombatProfileService combatProfiles;
    private final OriginalHeroInstanceProgressionService progressionService;

    public OriginalFollowerRankService(PlayerBootstrapService bootstrapService, PlayerProfileRepository playerRepo,
                                       OriginalHeroExpansionStateRepository stateRepo,
                                       OriginalHeroInstanceRepository heroRepo, OriginalHeroCatalog heroCatalog,
                                       OriginalHeroCombatProfileService combatProfiles,
                                       OriginalHeroInstanceProgressionService progressionService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.combatProfiles = combatProfiles;
        this.progressionService = progressionService;
    }

    @Transactional
    public FollowerRankDto board() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        return new FollowerRankDto(rank(grandHeroes(), me.getId()));
    }

    /** Tướng đang có tên trên bảng Grand: người khác được xem chi tiết dù tướng không nằm trong đội hình. */
    @Transactional(readOnly = true)
    public boolean isGrand(Long heroInstanceId) {
        return stateRepo.findByHeroInstanceId(heroInstanceId).filter(s -> s.getFollowerGrade() >= GRAND_GRADE).isPresent();
    }

    /** Hạng hiện nhãn "Grand No.x"; 0 = chưa lên Grand hoặc ngoài hạng 10. */
    @Transactional(readOnly = true)
    public int labelRankOf(OriginalHeroInstance hero) {
        if (!isGrand(hero.getId())) return 0;
        List<OriginalHeroInstance> sameHero = grandHeroes().stream()
                .filter(h -> h.getOriginalHeroId().equals(hero.getOriginalHeroId())).toList();
        return rank(sameHero, null).stream().filter(e -> e.heroInstanceId() == hero.getId())
                .mapToInt(FollowerRankEntryDto::rank).filter(r -> r <= LABEL_LIMIT).findFirst().orElse(0);
    }

    private List<OriginalHeroInstance> grandHeroes() {
        return heroRepo.findAllById(stateRepo.findByFollowerGradeGreaterThanEqual(GRAND_GRADE).stream()
                .map(OriginalHeroExpansionState::getHeroInstanceId).toList());
    }

    private List<FollowerRankEntryDto> rank(Collection<OriginalHeroInstance> heroes, Long meId) {
        Map<Long, PlayerProfile> owners = new HashMap<>();
        playerRepo.findAllById(heroes.stream().map(OriginalHeroInstance::getPlayerId).distinct().toList())
                .forEach(p -> owners.put(p.getId(), p));
        Map<Long, Long> powers = new HashMap<>();
        List<OriginalHeroInstance> sorted = new ArrayList<>();
        for (OriginalHeroInstance h : heroes) {
            if (!owners.containsKey(h.getPlayerId())) continue;
            try {
                var stats = progressionService.statsOf(h.getPlayerId(), h, combatProfiles.getOwnedProfile(h.getId(), h.getPlayerId()));
                powers.put(h.getId(), stats == null ? 0L : stats.combatPower());
                sorted.add(h);
            } catch (RuntimeException e) {
                log.warn("Xếp hạng Grand: bỏ qua tướng #{} lỗi dữ liệu: {}", h.getId(), e.getMessage());
            }
        }
        // Bằng lực chiến thì tướng có trước đứng trước, để thứ hạng không nhảy giữa hai lần xem
        sorted.sort(Comparator.<OriginalHeroInstance>comparingLong(h -> powers.get(h.getId())).reversed()
                .thenComparing(OriginalHeroInstance::getId));
        Map<Long, Integer> counters = new HashMap<>();
        return sorted.stream().map(h -> {
            var source = heroCatalog.getHero(h.getOriginalHeroId());
            String modelId = h.getSelectedModelId();
            if (modelId == null || modelId.isBlank()) modelId = source == null ? "" : source.path("modelId").asText("");
            return new FollowerRankEntryDto(counters.merge(h.getOriginalHeroId(), 1, Integer::sum), h.getId(),
                    h.getOriginalHeroId(), source == null ? "#" + h.getOriginalHeroId()
                    : source.path("originalName").asText(source.path("name").asText("")),
                    modelId, source == null ? 0 : source.path("race").asInt(0),
                    source == null ? 0 : source.path("quality").asInt(0), h.getLevel(), h.getStars(),
                    h.getPlayerId(), owners.get(h.getPlayerId()).getUsername(), powers.get(h.getId()),
                    h.getPlayerId().equals(meId));
        }).toList();
    }
}
