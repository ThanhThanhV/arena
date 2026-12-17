package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.CrystalSpec;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.ExchangeCandidate;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.ExchangeGroup;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.ShopEntry;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.CrystalOptionDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionShopEntryDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonResultDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonStateDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.TransmutableHeroDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ canonical (97 tướng gốc) bám bảng APK:
 * TAB_ProphetCrystal, TAB_ProphetExchange, TAB_ActivityHeroExchange.
 */
@Service
public class OriginalHeroFactionSummonService {

    public static final int CARDS_PER_SUMMON = 10;

    private static final String[] CRYSTAL_NAMES = {
            "",
            "Hệ Khoa Học",
            "Hệ Ma Pháp",
            "Hệ Chiến Đấu",
            "Hệ Thần Minh & Ác Ma"
    };

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository instanceRepo;
    private final FormationSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalFactionSummonCatalog factionCatalog;
    private final QuestService questService;
    private OriginalMissionService missionService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    public OriginalHeroFactionSummonService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository instanceRepo,
            FormationSlotRepository slotRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalFactionSummonCatalog factionCatalog,
            QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.instanceRepo = instanceRepo;
        this.slotRepo = slotRepo;
        this.heroCatalog = heroCatalog;
        this.factionCatalog = factionCatalog;
        this.questService = questService;
    }

    @Transactional
    public OriginalFactionSummonStateDto getState() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        return toState(profile);
    }

    @Transactional
    public OriginalFactionSummonResultDto summon(int crystalId, int count) {
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ triệu hồi x1 hoặc x10.");
        }
        CrystalSpec crystal = factionCatalog.getCrystal(crystalId);

        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
        long currentCount = instanceRepo.countByPlayerId(p.getId());
        if (currentCount + count > OriginalHeroSummonService.MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho tướng gốc đã đầy (" + currentCount + "/" + OriginalHeroSummonService.MAX_HERO_SLOTS + ").");
        }
        int cost = crystal.costCount() * count;
        if (p.getMagicCrystals() < cost) {
            throw new IllegalStateException("Không đủ Bảo Thạch Ma Lực (cần " + cost + ", có " + p.getMagicCrystals() + ").");
        }
        p.setMagicCrystals(p.getMagicCrystals() - cost);
        p.setHeroCards(p.getHeroCards() + CARDS_PER_SUMMON * count);

        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }

        ThreadLocalRandom rng = ThreadLocalRandom.current();
        double fiveStarRate = crystal.id() == 4 ? 0.07 : 0.15;
        boolean gotFiveStar = false;
        List<OriginalSummonPullDto> pulls = new ArrayList<>(count);

        for (int i = 0; i < count; i++) {
            boolean forceFive = (count == 10 && i == count - 1 && !gotFiveStar && crystal.ensurePulls() <= 10);
            boolean isFive = forceFive || rng.nextDouble() < fiveStarRate;
            List<Long> pool = isFive ? crystal.fiveStarHeroIds() : crystal.fourStarHeroIds();
            long heroId = pool.get(rng.nextInt(pool.size()));
            if (isFive) gotFiveStar = true;
            long dropId = forceFive ? crystal.ensureDropId() : crystal.dropId();
            pulls.add(createAndMap(p.getId(), heroId, dropId, ownedBefore, forceFive));
        }

        playerRepo.save(p);
        questService.recordSummon(p.getId(), count);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_FACTION_SUMMON, count);
        }

        String title = crystal.id() >= 1 && crystal.id() < CRYSTAL_NAMES.length
                ? CRYSTAL_NAMES[crystal.id()]
                : "Hệ #" + crystal.id();
        return new OriginalFactionSummonResultDto(
                "Triệu hồi " + title + " ×" + count + " (+" + (CARDS_PER_SUMMON * count) + " Thẻ Anh Hùng)",
                pulls,
                toState(p)
        );
    }

    @Transactional
    public OriginalFactionSummonResultDto transmute(long instanceId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
        OriginalHeroInstance inst = instanceRepo.findByIdAndPlayerId(instanceId, p.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể tướng gốc."));
        if (inst.isLocked()) {
            throw new IllegalStateException("Anh hùng đã bị khóa, vui lòng mở khóa trước khi chuyển đổi.");
        }

        boolean deployed = slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                .anyMatch(s -> Objects.equals(s.getOriginalHeroInstanceId(), inst.getId()));
        if (deployed) {
            throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi chuyển đổi.");
        }

        JsonNode currentHero = heroCatalog.getHero(inst.getOriginalHeroId());
        int race = currentHero.path("race").asInt();
        int star = currentHero.path("initialStar").asInt(inst.getStars());
        ExchangeGroup group = factionCatalog.findExchangeGroup(race, star);
        if (group == null) {
            throw new IllegalStateException("Hệ hoặc phẩm sao này không hỗ trợ Chuyển Đổi theo bảng APK.");
        }
        List<ExchangeCandidate> others = group.candidates().stream()
                .filter(c -> c.originalHeroId() != inst.getOriginalHeroId())
                .toList();
        if (others.isEmpty()) {
            throw new IllegalStateException("Không còn tướng khác cùng hệ/sao để chuyển đổi.");
        }

        if (p.getTransmuteOrders() < group.costCount()) {
            throw new IllegalStateException("Không đủ Lệnh Xuyên Không (cần " + group.costCount() + ", có " + p.getTransmuteOrders() + ").");
        }
        p.setTransmuteOrders(p.getTransmuteOrders() - group.costCount());

        int totalWeight = others.stream().mapToInt(ExchangeCandidate::weight).sum();
        int roll = ThreadLocalRandom.current().nextInt(totalWeight);
        int acc = 0;
        long nextHeroId = others.get(others.size() - 1).originalHeroId();
        for (ExchangeCandidate c : others) {
            acc += c.weight();
            if (roll < acc) {
                nextHeroId = c.originalHeroId();
                break;
            }
        }

        String oldName = displayName(currentHero);
        boolean isNew = !instanceRepo.existsByPlayerIdAndOriginalHeroId(p.getId(), nextHeroId);
        inst.setOriginalHeroId(nextHeroId);
        inst.setSelectedModelId(null);
        instanceRepo.save(inst);
        playerRepo.save(p);

        JsonNode nextHero = heroCatalog.getHero(nextHeroId);
        OriginalSummonPullDto dto = new OriginalSummonPullDto(
                inst.getId(),
                nextHeroId,
                displayName(nextHero),
                nextHero.path("originalName").asText(),
                nextHero.path("race").asInt(),
                nextHero.path("type").asInt(),
                nextHero.path("quality").asInt(),
                inst.getStars(),
                nextHero.path("modelId").asText(""),
                0L,
                isNew,
                false,
                false
        );

        return new OriginalFactionSummonResultDto(
                "Đã chuyển đổi " + oldName + " → " + displayName(nextHero) + "!",
                List.of(dto),
                toState(p)
        );
    }

    @Transactional
    public OriginalFactionSummonResultDto buyShopHero(long originalHeroId) {
        ShopEntry entry = factionCatalog.getShopEntry(originalHeroId);
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
        long currentCount = instanceRepo.countByPlayerId(p.getId());
        if (currentCount + 1 > OriginalHeroSummonService.MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho tướng gốc đã đầy (" + currentCount + "/" + OriginalHeroSummonService.MAX_HERO_SLOTS + ").");
        }
        if (p.getHeroCards() < entry.costCards()) {
            throw new IllegalStateException("Không đủ Thẻ Anh Hùng (cần " + entry.costCards() + ", có " + p.getHeroCards() + ").");
        }
        p.setHeroCards(p.getHeroCards() - entry.costCards());

        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }
        OriginalSummonPullDto pull = createAndMap(p.getId(), originalHeroId, 0L, ownedBefore, false);
        playerRepo.save(p);

        return new OriginalFactionSummonResultDto(
                "Đã đổi " + pull.name() + " (5★) bằng " + entry.costCards() + " Thẻ Anh Hùng!",
                List.of(pull),
                toState(p)
        );
    }

    private OriginalSummonPullDto createAndMap(long playerId, long heroId, long dropId, Set<Long> ownedBefore, boolean pity) {
        JsonNode hero = heroCatalog.getHero(heroId);
        int stars = hero.path("initialStar").asInt(4);
        OriginalHeroInstance inst = new OriginalHeroInstance();
        inst.setPlayerId(playerId);
        inst.setOriginalHeroId(heroId);
        inst.setLevel(1);
        inst.setBreakthrough(0);
        inst.setStars(stars);
        inst.setShards(0);
        inst = instanceRepo.save(inst);
        boolean isNew = ownedBefore.add(heroId);
        return new OriginalSummonPullDto(
                inst.getId(),
                heroId,
                displayName(hero),
                hero.path("originalName").asText(),
                hero.path("race").asInt(),
                hero.path("type").asInt(),
                hero.path("quality").asInt(),
                stars,
                hero.path("modelId").asText(""),
                dropId,
                isNew,
                pity,
                hero.path("race").asInt() >= 4 && stars >= 5
        );
    }

    private OriginalFactionSummonStateDto toState(PlayerProfile p) {
        List<CrystalOptionDto> crystals = factionCatalog.getCrystals().stream()
                .map(c -> new CrystalOptionDto(
                        c.id(),
                        c.id() >= 1 && c.id() < CRYSTAL_NAMES.length ? CRYSTAL_NAMES[c.id()] : "Hệ #" + c.id(),
                        c.races(),
                        c.ensurePulls(),
                        c.fourStarHeroIds().size(),
                        c.fiveStarHeroIds().size()
                ))
                .toList();

        Set<Long> deployedIds = new HashSet<>();
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId())) {
            if (s.getOriginalHeroInstanceId() != null) {
                deployedIds.add(s.getOriginalHeroInstanceId());
            }
        }

        List<TransmutableHeroDto> transmutable = new ArrayList<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            if (deployedIds.contains(inst.getId())) continue;
            JsonNode h = heroCatalog.getHero(inst.getOriginalHeroId());
            ExchangeGroup grp = factionCatalog.findExchangeGroup(h.path("race").asInt(), h.path("initialStar").asInt(inst.getStars()));
            if (grp == null) continue;
            transmutable.add(new TransmutableHeroDto(
                    inst.getId(),
                    inst.getOriginalHeroId(),
                    displayName(h),
                    h.path("race").asInt(),
                    h.path("raceName").asText(),
                    inst.getStars(),
                    inst.getLevel(),
                    h.path("modelId").asText(""),
                    grp.costCount()
            ));
        }

        List<OriginalFactionShopEntryDto> shop = factionCatalog.getShopEntries().stream()
                .map(entry -> {
                    JsonNode h = heroCatalog.getHero(entry.originalHeroId());
                    return new OriginalFactionShopEntryDto(
                            entry.originalHeroId(),
                            displayName(h),
                            h.path("race").asInt(),
                            h.path("raceName").asText(),
                            h.path("initialStar").asInt(5),
                            h.path("modelId").asText(""),
                            entry.costCards()
                    );
                })
                .toList();

        return new OriginalFactionSummonStateDto(
                p.getMagicCrystals(),
                p.getTransmuteOrders(),
                p.getHeroCards(),
                CARDS_PER_SUMMON,
                crystals,
                transmutable,
                shop
        );
    }

    private static String displayName(JsonNode hero) {
        String orig = hero.path("originalName").asText("");
        return !orig.isBlank() ? orig : hero.path("name").asText("");
    }
}
