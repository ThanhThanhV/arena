package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.UserAccount;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.ArenaBattleReportDto;
import com.academy.arena.dto.ArenaOverviewDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.RewardBundleDto;
import com.academy.arena.dto.ShopBuyResultDto;
import com.academy.arena.dto.ShopStateDto;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.UserAccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class ArenaService {

    public static final int DAILY_ATTEMPTS_LIMIT = 5;
    public static final int INITIAL_RATING = 1000;
    public static final int MIN_RATING = 800;

    private record OpponentTemplate(
            int index,
            String name,
            String title,
            double powerFactor,
            int ratingOffset,
            List<String> heroCodes
    ) {
    }

    private record NpcLeaderboardRow(String name, String title, int rating, long power) {
    }

    private record ArenaOfferSpec(
            String code,
            String name,
            String icon,
            String description,
            long priceCoins,
            int tickets,
            long stones,
            InventoryItemCode itemCode,
            int itemQty
    ) {
    }

    private static final List<OpponentTemplate> OPPONENT_TEMPLATES = List.of(
            new OpponentTemplate(
                    0,
                    "Kỷ Luật Đội",
                    "Học Viện Tân Binh",
                    0.82,
                    -45,
                    List.of("SCI_AEGIS", "CMB_BRAM", "MAG_LYRA", "SCI_KAEL")
            ),
            new OpponentTemplate(
                    1,
                    "Biệt Đội Sao Băng",
                    "Tinh Anh Học Viện",
                    1.00,
                    25,
                    List.of("DIV_AURORA", "MAG_ORION", "CMB_KIRA", "MAG_SYLVIE", "SCI_NOVA")
            ),
            new OpponentTemplate(
                    2,
                    "Hắc Huyết Tông Sư",
                    "Top Đấu Trường",
                    1.20,
                    95,
                    List.of("DEM_MORVUS", "DIV_SOLARION", "DEM_VEX", "DIV_SERAPHINA", "DEM_NYX")
            )
    );

    private static final List<NpcLeaderboardRow> NPC_RANKERS = List.of(
            new NpcLeaderboardRow("Thiên Đế Solarion", "Quán Quân Mùa Trước", 1580, 48000),
            new NpcLeaderboardRow("Nữ Hoàng Seraphina", "Đại Pháp Sư", 1420, 39500),
            new NpcLeaderboardRow("Ma Vương Vex", "Hội Thích Khách", 1290, 31000),
            new NpcLeaderboardRow("Chỉ Huy Aegis", "Học Viện Khoa Học", 1160, 22500),
            new NpcLeaderboardRow("Kỵ Sĩ Bram", "Tân Tinh Đấu Trường", 1040, 14800),
            new NpcLeaderboardRow("Học Viên Kael", "Hạng Thử Thách", 920, 8600)
    );

    private static final List<ArenaOfferSpec> ARENA_OFFERS = List.of(
            new ArenaOfferSpec("ARENA_SHARD_CHEST", "Rương Chọn 25 Mảnh", "📦", "Chọn 1 tướng đang có để nhận +25 Mảnh", 120L, 0, 0L, InventoryItemCode.SHARD_SELECTOR_25, 1),
            new ArenaOfferSpec("ARENA_TICKET_2", "2 Vé Chiêu Mộ", "🎫", "Đổi Xu Đấu Trường lấy lượt quay", 150L, 2, 0L, null, 0),
            new ArenaOfferSpec("ARENA_STONES_120", "120 Đá Tiến Bậc", "🔮", "Nguyên liệu Đột Phá anh hùng", 90L, 0, 120L, null, 0),
            new ArenaOfferSpec("ARENA_GEAR_CHEST", "Rương Trang Bị Lam/Tím", "🎁", "Mở trong Túi Đồ nhận đồ Lam hoặc Tím", 180L, 0, 0L, InventoryItemCode.GEAR_CHEST_BLUE, 1)
    );

    private static final Map<String, ArenaOfferSpec> ARENA_OFFER_MAP = ARENA_OFFERS.stream()
            .collect(Collectors.toMap(ArenaOfferSpec::code, Function.identity()));

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final ArenaProfileRepository arenaRepo;
    private final FormationSlotRepository slotRepo;
    private final HeroInstanceRepository heroRepo;
    private final UserAccountRepository userAccountRepo;
    private final InventoryService inventoryService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final CombatEngineService combatEngine;
    private final CombatTeamBuilderService teamBuilder;
    private final QuestService questService;

    public ArenaService(PlayerBootstrapService bootstrapService,
                        PlayerProfileRepository playerRepo,
                        ArenaProfileRepository arenaRepo,
                        FormationSlotRepository slotRepo,
                        HeroInstanceRepository heroRepo,
                        UserAccountRepository userAccountRepo,
                        InventoryService inventoryService,
                        GameCatalog catalog,
                        StatCalculatorService statCalc,
                        CombatEngineService combatEngine,
                        CombatTeamBuilderService teamBuilder,
                        QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.arenaRepo = arenaRepo;
        this.slotRepo = slotRepo;
        this.heroRepo = heroRepo;
        this.userAccountRepo = userAccountRepo;
        this.inventoryService = inventoryService;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.combatEngine = combatEngine;
        this.teamBuilder = teamBuilder;
        this.questService = questService;
    }

    @Transactional
    public ArenaOverviewDto getOverview() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());

        List<Long> defSlots = resolveDefenseSlotHeroIds(profile.getId(), arena);
        long defensePower;
        try {
            defensePower = teamBuilder.buildTeamFromSlotHeroIds(profile, defSlots, "Chưa có đội hình thủ!").totalPower();
        } catch (IllegalStateException ex) {
            defensePower = 0L;
        }

        long referencePower = Math.max(5000L, resolveActiveAttackPower(profile, defensePower));
        List<ArenaOverviewDto.OpponentDto> opponents = new ArrayList<>();
        for (OpponentTemplate tpl : OPPONENT_TEMPLATES) {
            List<CombatUnit> units = buildOpponentUnits(tpl, referencePower);
            FactionAuraDto aura = statCalc.computeFactionAura(units.stream().map(u -> u.getTemplate().faction()).toList());
            long oppPower = units.stream()
                    .mapToLong(u -> statCalc.computeCombatPower(u.getMaxHp(), u.getBaseAtk(), u.getBaseDef(), u.getSpd(), u.getCritRate()))
                    .sum();
            int oppRating = Math.max(MIN_RATING, arena.getRating() + tpl.ratingOffset());
            List<String> icons = units.stream().map(u -> u.getTemplate().role().getIcon()).toList();
            List<String> names = units.stream().map(u -> u.getTemplate().name()).toList();
            opponents.add(new ArenaOverviewDto.OpponentDto(
                    tpl.index(), tpl.name(), tpl.title(), oppRating, oppPower, icons, names, aura.name()
            ));
        }

        record RankCandidate(String name, String title, int rating, long power, boolean isPlayer) {
        }
        List<RankCandidate> candidates = new ArrayList<>();
        NPC_RANKERS.forEach(n -> candidates.add(new RankCandidate(n.name(), n.title(), n.rating(), n.power(), false)));

        Set<Long> registeredOtherIds = userAccountRepo.findAll().stream()
                .map(UserAccount::getPlayerId)
                .filter(id -> !id.equals(profile.getId()))
                .collect(Collectors.toSet());
        List<ArenaProfile> otherArenas = registeredOtherIds.isEmpty()
                ? List.of()
                : arenaRepo.findByPlayerIdIn(registeredOtherIds);
        Set<Long> otherIds = otherArenas.stream()
                .map(ArenaProfile::getPlayerId)
                .collect(Collectors.toSet());
        Map<Long, PlayerProfile> otherProfiles = otherIds.isEmpty()
                ? Map.of()
                : playerRepo.findAllById(otherIds).stream().collect(Collectors.toMap(PlayerProfile::getId, Function.identity()));
        for (ArenaProfile otherArena : otherArenas) {
            PlayerProfile other = otherProfiles.get(otherArena.getPlayerId());
            if (other == null) {
                continue;
            }
            long otherPower = 0L;
            try {
                List<Long> otherDefSlots = resolveDefenseSlotHeroIds(other.getId(), otherArena);
                otherPower = teamBuilder.buildTeamFromSlotHeroIds(other, otherDefSlots, "").totalPower();
            } catch (IllegalStateException ignored) {
            }
            candidates.add(new RankCandidate(
                    other.getUsername(),
                    resolveRankTierName(otherArena.getRating()),
                    otherArena.getRating(),
                    otherPower,
                    false
            ));
        }

        String playerTier = resolveRankTierName(arena.getRating());
        candidates.add(new RankCandidate(profile.getUsername() + " (Bạn)", playerTier, arena.getRating(), defensePower, true));
        candidates.sort(Comparator.comparingInt(RankCandidate::rating).reversed()
                .thenComparing(Comparator.comparingLong(RankCandidate::power).reversed()));

        List<ArenaOverviewDto.LeaderboardEntryDto> leaderboard = new ArrayList<>();
        int playerRank = 1;
        for (int i = 0; i < candidates.size(); i++) {
            RankCandidate c = candidates.get(i);
            int rank = i + 1;
            if (c.isPlayer()) {
                playerRank = rank;
            }
            leaderboard.add(new ArenaOverviewDto.LeaderboardEntryDto(rank, c.name(), c.title(), c.rating(), c.power(), c.isPlayer()));
        }

        LocalDate today = LocalDate.now();
        boolean dailyClaimed = today.equals(arena.getLastDailyRewardDate());
        DailyRewardSpec dailySpec = resolveDailyReward(arena.getRating());

        Set<String> purchased = parsePurchased(arena.getShopPurchasedCodes());
        List<ShopStateDto.ShopOfferDto> offers = ARENA_OFFERS.stream()
                .map(o -> new ShopStateDto.ShopOfferDto(
                        o.code(), o.name(), o.icon(), o.description(),
                        "Xu Đấu Trường", "🏆", o.priceCoins(), purchased.contains(o.code())
                ))
                .toList();

        return new ArenaOverviewDto(
                arena.getRating(),
                arena.getPeakRating(),
                playerTier,
                playerRank,
                arena.getWins(),
                arena.getLosses(),
                arena.getArenaCoins(),
                arena.getDailyAttemptsUsed(),
                DAILY_ATTEMPTS_LIMIT,
                dailyClaimed,
                dailySpec.coins(),
                dailySpec.gems(),
                defensePower,
                defSlots,
                opponents,
                leaderboard,
                offers
        );
    }

    @Transactional
    public ArenaOverviewDto updateDefense(List<Long> slotHeroIds) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());

        if (slotHeroIds == null || slotHeroIds.size() > FormationPattern.MAX_TEAM_SIZE) {
            throw new IllegalArgumentException("Đội hình phòng thủ tối đa " + FormationPattern.MAX_TEAM_SIZE + " vị trí.");
        }

        Map<Long, HeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .collect(Collectors.toMap(HeroInstance::getId, h -> h));

        Set<Long> seen = new HashSet<>();
        List<String> normalized = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        int count = 0;
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            Long id = i < slotHeroIds.size() ? slotHeroIds.get(i) : null;
            if (id != null && id > 0) {
                if (!owned.containsKey(id)) {
                    throw new IllegalArgumentException("Không tìm thấy anh hùng #" + id);
                }
                if (!seen.add(id)) {
                    throw new IllegalArgumentException("Mỗi anh hùng chỉ được xếp vào 1 ô phòng thủ.");
                }
                normalized.add(String.valueOf(id));
                count++;
            } else {
                normalized.add("-1");
            }
        }
        if (count == 0) {
            throw new IllegalStateException("Đội hình phòng thủ phải có ít nhất 1 anh hùng!");
        }

        arena.setDefenseSlotHeroIds(String.join(",", normalized));
        arenaRepo.save(arena);
        return getOverview();
    }

    @Transactional
    public ArenaBattleReportDto challengeOpponent(int opponentIndex) {
        if (opponentIndex < 0 || opponentIndex >= OPPONENT_TEMPLATES.size()) {
            throw new IllegalArgumentException("Đối thủ Đấu Trường không hợp lệ (chỉ số 0..2).");
        }
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());

        if (arena.getDailyAttemptsUsed() >= DAILY_ATTEMPTS_LIMIT) {
            throw new IllegalStateException("Bạn đã hết lượt khiêu chiến Đấu Trường hôm nay (" + DAILY_ATTEMPTS_LIMIT + "/" + DAILY_ATTEMPTS_LIMIT + ").");
        }

        CombatTeamBuilderService.TeamBuild atkTeam = teamBuilder.buildActiveFormationTeam(profile);
        OpponentTemplate tpl = OPPONENT_TEMPLATES.get(opponentIndex);
        long referencePower = Math.max(5000L, atkTeam.totalPower());
        List<CombatUnit> enemyUnits = buildOpponentUnits(tpl, referencePower);
        FactionAuraDto enemyAura = statCalc.computeFactionAura(
                enemyUnits.stream().map(u -> u.getTemplate().faction()).toList()
        );

        BattleReportDto sim = combatEngine.simulate(
                100 + opponentIndex,
                "PVP-" + (opponentIndex + 1),
                "Đấu Trường vs " + tpl.name(),
                opponentIndex == 2 ? "celestial_ruins" : "academy_courtyard",
                atkTeam.units(),
                enemyUnits,
                atkTeam.aura(),
                enemyAura,
                System.nanoTime() ^ ((long) arena.getDailyAttemptsUsed() * 97L + opponentIndex),
                atkTeam.artifactSpec(),
                atkTeam.duelDiskSpec()
        );

        arena.setDailyAttemptsUsed(arena.getDailyAttemptsUsed() + 1);
        int oldRating = arena.getRating();
        int delta;
        long coinsGained;
        long goldGain;
        if (sim.victory()) {
            delta = 25 + (opponentIndex == 2 ? 5 : 0);
            coinsGained = 50L + opponentIndex * 10L;
            goldGain = 1500L;
            arena.setWins(arena.getWins() + 1);
        } else {
            delta = -12;
            coinsGained = 20L;
            goldGain = 600L;
            arena.setLosses(arena.getLosses() + 1);
        }

        int newRating = Math.max(MIN_RATING, oldRating + delta);
        int actualDelta = newRating - oldRating;
        arena.setRating(newRating);
        arena.setPeakRating(Math.max(arena.getPeakRating(), newRating));
        arena.setArenaCoins(arena.getArenaCoins() + coinsGained);
        arenaRepo.save(arena);

        profile.setGold(profile.getGold() + goldGain);
        playerRepo.save(profile);
        questService.recordBattle(profile.getId(), sim.victory(), true, false);

        String note = "🏆 +" + coinsGained + " Xu Đấu Trường (" + (actualDelta >= 0 ? "+" : "") + actualDelta + " Điểm Rank)";
        RewardBundleDto rewards = new RewardBundleDto(goldGain, 0L, 0L, 0L, 0, false, null, note);
        BattleReportDto reportWithRewards = new BattleReportDto(
                sim.stageNumber(), sim.stageCode(), sim.stageTitle(), sim.backgroundKey(),
                sim.victory(), sim.totalRounds(), sim.playerAura(), sim.enemyAura(),
                sim.initialUnits(), sim.events(), rewards
        );
        return new ArenaBattleReportDto(reportWithRewards, tpl.name(), oldRating, newRating, actualDelta, coinsGained);
    }

    @Transactional
    public ShopBuyResultDto claimDailyReward() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());
        LocalDate today = LocalDate.now();
        if (today.equals(arena.getLastDailyRewardDate())) {
            throw new IllegalStateException("Bạn đã nhận thưởng hạng Đấu Trường hôm nay rồi.");
        }

        DailyRewardSpec spec = resolveDailyReward(arena.getRating());
        arena.setLastDailyRewardDate(today);
        arena.setArenaCoins(arena.getArenaCoins() + spec.coins());
        arenaRepo.save(arena);

        profile.setGems(profile.getGems() + spec.gems());
        playerRepo.save(profile);

        return new ShopBuyResultDto(
                "Đã nhận thưởng hạng " + resolveRankTierName(arena.getRating())
                        + ": +" + spec.coins() + " Xu Đấu Trường & +" + spec.gems() + " Kim Cương!",
                "DAILY_RANK_REWARD"
        );
    }

    @Transactional
    public ShopBuyResultDto buyShopOffer(String offerCode) {
        ArenaOfferSpec offer = ARENA_OFFER_MAP.get(offerCode);
        if (offer == null) {
            throw new IllegalArgumentException("Gói Shop Đấu Trường không tồn tại: " + offerCode);
        }
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());
        Set<String> purchased = parsePurchased(arena.getShopPurchasedCodes());
        if (purchased.contains(offer.code())) {
            throw new IllegalStateException("Bạn đã mua gói này trong ngày hôm nay rồi.");
        }
        if (arena.getArenaCoins() < offer.priceCoins()) {
            throw new IllegalStateException("Không đủ Xu Đấu Trường (cần " + offer.priceCoins() + " 🏆).");
        }

        arena.setArenaCoins(arena.getArenaCoins() - offer.priceCoins());
        purchased.add(offer.code());
        arena.setShopPurchasedCodes(String.join(",", purchased));
        arenaRepo.save(arena);

        if (offer.tickets() > 0) {
            profile.setSummonTickets(profile.getSummonTickets() + offer.tickets());
            playerRepo.save(profile);
        }
        if (offer.stones() > 0) {
            profile.setBreakthroughStones(profile.getBreakthroughStones() + offer.stones());
            playerRepo.save(profile);
        }
        if (offer.itemCode() != null && offer.itemQty() > 0) {
            inventoryService.addItem(profile.getId(), offer.itemCode(), offer.itemQty());
        }
        questService.recordShopBuy(profile.getId());

        return new ShopBuyResultDto("Đã đổi thành công: " + offer.name(), offer.code());
    }

    private ArenaProfile getOrCreateArenaProfile(Long playerId) {
        LocalDate today = LocalDate.now();
        ArenaProfile arena = arenaRepo.findByPlayerId(playerId).orElseGet(() -> {
            ArenaProfile created = new ArenaProfile();
            created.setPlayerId(playerId);
            created.setRating(INITIAL_RATING);
            created.setPeakRating(INITIAL_RATING);
            created.setWins(0);
            created.setLosses(0);
            created.setArenaCoins(bootstrapService.getStarterArenaCoins());
            created.setDailyAttemptsUsed(0);
            created.setDailyResetDate(today);
            created.setShopPurchasedCodes("");
            return arenaRepo.save(created);
        });
        if (!today.equals(arena.getDailyResetDate())) {
            arena.setDailyResetDate(today);
            arena.setDailyAttemptsUsed(0);
            arena.setShopPurchasedCodes("");
            arena = arenaRepo.save(arena);
        }
        return arena;
    }

    private List<Long> resolveDefenseSlotHeroIds(Long playerId, ArenaProfile arena) {
        Set<Long> ownedIds = heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream()
                .map(HeroInstance::getId)
                .collect(Collectors.toSet());

        List<Long> result = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        String raw = arena.getDefenseSlotHeroIds();
        if (raw != null && !raw.isBlank()) {
            String[] parts = raw.split(",", -1);
            for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
                Long id = null;
                if (i < parts.length) {
                    String token = parts[i].trim();
                    if (!token.isEmpty() && !"-1".equals(token)) {
                        try {
                            long parsed = Long.parseLong(token);
                            if (ownedIds.contains(parsed)) {
                                id = parsed;
                            }
                        } catch (NumberFormatException ignored) {
                        }
                    }
                }
                result.add(id);
            }
        }
        boolean hasAny = result.stream().anyMatch(id -> id != null && id > 0);
        if (hasAny) {
            return result;
        }

        List<FormationSlot> active = slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId);
        List<Long> fallback = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            Long id = i < active.size() ? active.get(i).getHeroInstanceId() : null;
            fallback.add(id != null && ownedIds.contains(id) ? id : null);
        }
        return fallback;
    }

    private long resolveActiveAttackPower(PlayerProfile profile, long fallbackDefensePower) {
        try {
            return teamBuilder.buildActiveFormationTeam(profile).totalPower();
        } catch (IllegalStateException ex) {
            return fallbackDefensePower;
        }
    }

    private List<CombatUnit> buildOpponentUnits(OpponentTemplate tpl, long referencePower) {
        int count = Math.min(FormationPattern.MAX_TEAM_SIZE, tpl.heroCodes().size());
        FormationPattern oppPattern = switch (tpl.index()) {
            case 0 -> FormationPattern.BALANCED;
            case 1 -> FormationPattern.VANGUARD;
            default -> FormationPattern.PROTECT;
        };
        double targetTotalPower = referencePower * tpl.powerFactor();

        List<HeroTemplate> templates = tpl.heroCodes().stream().limit(count).map(catalog::getHero).toList();
        long baseSumPower = 0L;
        List<HeroStatsDto> baseStatsList = new ArrayList<>(count);
        for (HeroTemplate ht : templates) {
            HeroStatsDto bs = statCalc.computeHeroStats(ht, 20, 2, ht.rarity().getBaseStars());
            baseStatsList.add(bs);
            baseSumPower += bs.combatPower();
        }
        double scale = Math.max(0.45, targetTotalPower / Math.max(1L, baseSumPower));
        int lv = Math.max(5, Math.min(80, (int) Math.round(14 * scale)));

        List<CombatUnit> units = new ArrayList<>(count);
        for (int i = 0; i < count; i++) {
            HeroTemplate ht = templates.get(i);
            HeroStatsDto b = baseStatsList.get(i);
            int gridCell = oppPattern.getGridCellForSlot(i);
            long hp = Math.round(b.hp() * scale);
            long atk = Math.round(b.atk() * scale);
            long def = Math.round(b.def() * scale);
            int spd = Math.max(85, b.spd() + tpl.index() * 4);
            long pwr = statCalc.computeCombatPower(hp, atk, def, spd, b.critRate());
            HeroStatsDto tuned = new HeroStatsDto(hp, atk, def, spd, b.critRate(), pwr);
            int tier = Math.min(6, 1 + lv / 20);
            units.add(new CombatUnit("E_" + gridCell, false, gridCell, ht, lv, tier, false, tuned));
        }
        return units;
    }

    private String resolveRankTierName(int rating) {
        if (rating >= 1400) return "Huyền Thoại Học Viện";
        if (rating >= 1200) return "Tinh Anh Chiến Đấu";
        if (rating >= 1050) return "Học Viên Ưu Tú";
        return "Tân Binh Đấu Trường";
    }

    private record DailyRewardSpec(long coins, long gems) {
    }

    private DailyRewardSpec resolveDailyReward(int rating) {
        if (rating >= 1400) return new DailyRewardSpec(200L, 250L);
        if (rating >= 1200) return new DailyRewardSpec(150L, 180L);
        if (rating >= 1050) return new DailyRewardSpec(110L, 130L);
        return new DailyRewardSpec(80L, 90L);
    }

    private Set<String> parsePurchased(String raw) {
        if (raw == null || raw.isBlank()) {
            return new HashSet<>();
        }
        return Arrays.stream(raw.split(","))
                .filter(s -> !s.isBlank())
                .collect(Collectors.toCollection(HashSet::new));
    }
}
