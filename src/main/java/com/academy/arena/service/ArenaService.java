package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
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
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.UserAccountRepository;
import org.springframework.beans.factory.annotation.Autowired;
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

    /** Bản gốc: 3 lượt khiêu chiến miễn phí mỗi ngày, sau đó dùng Vé Khiêu Chiến. */
    public static final int DAILY_ATTEMPTS_LIMIT = 3;
    public static final long CHALLENGE_TICKET_GEMS = 50L;
    /** Bản gốc: được "Bỏ qua chiến đấu" sau 10 lần khiêu chiến. */
    public static final int SKIP_UNLOCK_BATTLES = 10;
    private static final int HISTORY_SIZE = 10;
    /** Rương Mùa Đấu (mùa = 1 tuần, bắt đầu thứ Hai): mốc số trận → thưởng. */
    private static final int[] SEASON_THRESHOLDS = {10, 20, 35, 50, 70, 90, 120};
    private static final long[] SEASON_GEMS = {50, 80, 100, 150, 200, 250, 400};
    private static final long[] SEASON_COINS = {100, 150, 200, 250, 300, 400, 600};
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

    /** Nhóm 3: đối thủ là đội thủ của người chơi thật trên cùng server. */
    private record RealOpponent(PlayerProfile profile, ArenaProfile arena, CombatTeamBuilderService.TeamBuild team) {
    }

    /** Số ô đối thủ (ô 1, 2) có thể thay bằng người chơi thật; ô 0 luôn là NPC dễ. */
    private static final int REAL_OPPONENT_SLOTS = 2;
    private static final int REAL_DEFENDER_LOSS = 10;
    private static final int REAL_DEFENDER_WIN = 5;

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
    private final OriginalHeroInstanceRepository originalHeroRepo;
    private final UserAccountRepository userAccountRepo;
    private final InventoryService inventoryService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final CombatEngineService combatEngine;
    private final CombatTeamBuilderService teamBuilder;
    private final QuestService questService;

    private OriginalMissionService missionService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    public ArenaService(PlayerBootstrapService bootstrapService,
                        PlayerProfileRepository playerRepo,
                        ArenaProfileRepository arenaRepo,
                        FormationSlotRepository slotRepo,
                        HeroInstanceRepository heroRepo,
                        OriginalHeroInstanceRepository originalHeroRepo,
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
        this.originalHeroRepo = originalHeroRepo;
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
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());

        List<Long> defSlots = resolveDefenseSlotHeroIds(profile.getId(), arena);
        long defensePower = resolveDefenseTeam(profile, arena, true)
                .map(CombatTeamBuilderService.TeamBuild::totalPower)
                .orElse(0L);

        long referencePower = Math.max(5000L, resolveActiveAttackPower(profile, defensePower));
        List<ArenaOverviewDto.OpponentDto> opponents = new ArrayList<>();
        List<RealOpponent> reals = pickRealOpponents(profile, arena);
        for (int displayIdx = 0; displayIdx < OPPONENT_TEMPLATES.size(); displayIdx++) {
            RealOpponent real = realAt(reals, displayIdx);
            if (real != null) {
                List<CombatUnit> ru = real.team().units();
                opponents.add(new ArenaOverviewDto.OpponentDto(
                        displayIdx, real.profile().getUsername(), resolveRankTierName(real.arena().getRating()) + " · Người chơi",
                        real.arena().getRating(), real.team().totalPower(),
                        ru.stream().map(u -> u.getTemplate().role().getIcon()).toList(),
                        ru.stream().map(u -> u.getTemplate().name()).toList(),
                        real.team().aura().name(),
                        ru.stream().map(u -> u.getTemplate().assetKey()).toList(),
                        true, real.profile().getId()
                ));
                continue;
            }
            OpponentTemplate tpl = templateAt(arena, displayIdx);
            List<CombatUnit> units = buildOpponentUnits(tpl, referencePower);
            FactionAuraDto aura = statCalc.computeFactionAura(units.stream().map(u -> u.getTemplate().faction()).toList());
            long oppPower = units.stream()
                    .mapToLong(u -> statCalc.computeCombatPower(u.getMaxHp(), u.getBaseAtk(), u.getBaseDef(), u.getSpd(), u.getCritRate()))
                    .sum();
            int oppRating = Math.max(MIN_RATING, arena.getRating() + tpl.ratingOffset());
            List<String> icons = units.stream().map(u -> u.getTemplate().role().getIcon()).toList();
            List<String> names = units.stream().map(u -> u.getTemplate().name()).toList();
            List<String> assetKeys = units.stream().map(u -> u.getTemplate().assetKey()).toList();
            opponents.add(new ArenaOverviewDto.OpponentDto(
                    displayIdx, tpl.name(), tpl.title(), oppRating, oppPower, icons, names, aura.name(), assetKeys, false, null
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
            long otherPower = resolveDefenseTeam(other, otherArena, true)
                    .map(CombatTeamBuilderService.TeamBuild::totalPower)
                    .orElse(0L);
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

        LocalDate today = GameTime.today();
        boolean dailyClaimed = today.equals(arena.getLastDailyRewardDate());
        DailyRewardSpec dailySpec = resolveDailyReward(arena.getRating());

        Set<String> purchased = parsePurchased(arena.getShopPurchasedCodes());
        List<ShopStateDto.ShopOfferDto> offers = ARENA_OFFERS.stream()
                .map(o -> new ShopStateDto.ShopOfferDto(
                        o.code(), o.name(), o.icon(), o.description(),
                        "Xu Đấu Trường", "🏆", o.priceCoins(), purchased.contains(o.code()), 0, 1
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
                offers,
                arena.getChallengeTickets(),
                CHALLENGE_TICKET_GEMS,
                arena.getWins() + arena.getLosses() >= SKIP_UNLOCK_BATTLES,
                parseHistory(arena.getBattleHistory()),
                arena.getSeasonBattles(),
                Math.max(0L, java.time.Duration.between(GameTime.nowDateTime(),
                        arena.getSeasonStart().plusWeeks(1).atStartOfDay()).getSeconds()),
                seasonChests(arena)
        );
    }

    @Transactional
    public ArenaOverviewDto updateDefense(List<Long> slotHeroIds) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());

        if (slotHeroIds == null || slotHeroIds.size() > 9) {
            throw new IllegalArgumentException("Đội hình phòng thủ tối đa 9 ô (và tối đa " + FormationPattern.MAX_TEAM_SIZE + " anh hùng).");
        }

        Set<Long> ownedIds = new HashSet<>();
        originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).forEach(h -> ownedIds.add(h.getId()));
        heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).forEach(h -> ownedIds.add(h.getId()));

        Set<Long> seen = new HashSet<>();
        List<String> normalized = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        int count = 0;
        boolean compactMode = slotHeroIds.size() > FormationPattern.MAX_TEAM_SIZE;
        if (compactMode) {
            for (Long id : slotHeroIds) {
                if (id != null && id > 0) {
                    if (!ownedIds.contains(id)) {
                        throw new IllegalArgumentException("Không tìm thấy anh hùng #" + id);
                    }
                    if (!seen.add(id)) {
                        throw new IllegalArgumentException("Mỗi anh hùng chỉ được xếp vào 1 ô phòng thủ.");
                    }
                    if (count >= FormationPattern.MAX_TEAM_SIZE) {
                        throw new IllegalArgumentException("Đội hình phòng thủ tối đa " + FormationPattern.MAX_TEAM_SIZE + " anh hùng.");
                    }
                    normalized.add(String.valueOf(id));
                    count++;
                }
            }
            while (normalized.size() < FormationPattern.MAX_TEAM_SIZE) {
                normalized.add("-1");
            }
        } else {
            for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
                Long id = i < slotHeroIds.size() ? slotHeroIds.get(i) : null;
                if (id != null && id > 0) {
                    if (!ownedIds.contains(id)) {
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
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());

        boolean useTicket = arena.getDailyAttemptsUsed() >= DAILY_ATTEMPTS_LIMIT;
        if (useTicket && arena.getChallengeTickets() <= 0) {
            throw new IllegalStateException("Đã hết " + DAILY_ATTEMPTS_LIMIT + " lượt khiêu chiến miễn phí hôm nay. Hãy mua Vé Khiêu Chiến ("
                    + CHALLENGE_TICKET_GEMS + "💎).");
        }

        CombatTeamBuilderService.TeamBuild atkTeam = teamBuilder.buildActiveFormationTeam(profile);
        RealOpponent real = realAt(pickRealOpponents(profile, arena), opponentIndex);
        OpponentTemplate tpl = templateAt(arena, opponentIndex);
        long referencePower = Math.max(5000L, atkTeam.totalPower());
        List<CombatUnit> enemyUnits;
        FactionAuraDto enemyAura;
        String oppName;
        if (real != null) {
            enemyUnits = real.team().units();
            enemyAura = real.team().aura();
            oppName = real.profile().getUsername();
        } else {
            enemyUnits = buildOpponentUnits(tpl, referencePower);
            enemyAura = statCalc.computeFactionAura(
                    enemyUnits.stream().map(u -> u.getTemplate().faction()).toList()
            );
            oppName = tpl.name();
        }

        BattleReportDto sim = combatEngine.simulate(
                100 + opponentIndex,
                "PVP-" + (opponentIndex + 1),
                "Đấu Trường vs " + oppName,
                opponentIndex == 2 ? "celestial_ruins" : "academy_courtyard",
                atkTeam.units(),
                enemyUnits,
                atkTeam.aura(),
                enemyAura,
                System.nanoTime() ^ ((long) arena.getDailyAttemptsUsed() * 97L + opponentIndex),
                atkTeam.artifactSpec(),
                atkTeam.duelDiskSpec()
        );

        if (useTicket) {
            arena.setChallengeTickets(arena.getChallengeTickets() - 1);
        } else {
            arena.setDailyAttemptsUsed(arena.getDailyAttemptsUsed() + 1);
        }
        arena.setSeasonBattles(arena.getSeasonBattles() + 1);
        int oldRating = arena.getRating();
        int delta;
        long coinsGained;
        long goldGain;
        if (sim.victory()) {
            int difficulty = real != null ? opponentIndex : tpl.index();
            delta = 25 + (difficulty == 2 ? 5 : 0);
            coinsGained = 50L + difficulty * 10L;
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
        appendHistory(arena, oppName, sim.victory(), actualDelta);
        arenaRepo.save(arena);
        if (real != null) {
            // Người phòng thủ cũng bị cộng/trừ điểm và có dòng lịch sử (đánh bất đồng bộ như bản gốc).
            ArenaProfile def = real.arena();
            int defOld = def.getRating();
            int defNew = Math.max(MIN_RATING, defOld + (sim.victory() ? -REAL_DEFENDER_LOSS : REAL_DEFENDER_WIN));
            def.setRating(defNew);
            def.setPeakRating(Math.max(def.getPeakRating(), defNew));
            appendHistory(def, "(Thủ) " + profile.getUsername(), !sim.victory(), defNew - defOld);
            arenaRepo.save(def);
        }

        profile.setGold(profile.getGold() + goldGain);
        playerRepo.save(profile);
        questService.recordBattle(profile.getId(), sim.victory(), true, false);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_ARENA_BATTLE, 1);
        }

        String note = "🏆 +" + coinsGained + " Xu Đấu Trường (" + (actualDelta >= 0 ? "+" : "") + actualDelta + " Điểm Rank)";
        RewardBundleDto rewards = new RewardBundleDto(goldGain, 0L, 0L, 0L, 0, false, null, note);
        BattleReportDto reportWithRewards = new BattleReportDto(
                sim.stageNumber(), sim.stageCode(), sim.stageTitle(), sim.backgroundKey(),
                sim.victory(), sim.totalRounds(), sim.playerAura(), sim.enemyAura(),
                sim.initialUnits(), sim.events(), rewards
        );
        return new ArenaBattleReportDto(reportWithRewards, oppName, oldRating, newRating, actualDelta, coinsGained);
    }

    @Transactional
    public ShopBuyResultDto claimDailyReward() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());
        LocalDate today = GameTime.today();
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
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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
        LocalDate today = GameTime.today();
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
        // Mùa đấu = 1 tuần (bắt đầu thứ Hai): sang mùa mới thì đếm lại số trận & rương
        LocalDate monday = today.with(java.time.DayOfWeek.MONDAY);
        if (!monday.equals(arena.getSeasonStart())) {
            arena.setSeasonStart(monday);
            arena.setSeasonBattles(0);
            arena.setSeasonChestsClaimed("");
            arena = arenaRepo.save(arena);
        }
        return arena;
    }

    /**
     * Nhóm 3: chọn tối đa {@link #REAL_OPPONENT_SLOTS} người chơi thật có điểm gần nhất (trong 12 người gần nhất),
     * xoay theo opponentShift (nút Làm mới). Cùng dữ liệu → cùng kết quả, để challengeOpponent khớp danh sách đang hiển thị.
     */
    private List<RealOpponent> pickRealOpponents(PlayerProfile me, ArenaProfile mine) {
        List<ArenaProfile> near = arenaRepo.findAll().stream()
                .filter(a -> a.getPlayerId() != null && !a.getPlayerId().equals(me.getId()))
                .sorted(Comparator.comparingInt((ArenaProfile a) -> Math.abs(a.getRating() - mine.getRating()))
                        .thenComparing(ArenaProfile::getPlayerId))
                .limit(12)
                .toList();
        if (near.isEmpty()) {
            return List.of();
        }
        Map<Long, PlayerProfile> profiles = playerRepo.findAllById(near.stream().map(ArenaProfile::getPlayerId).toList())
                .stream().collect(Collectors.toMap(PlayerProfile::getId, Function.identity()));
        Set<String> seenNames = new HashSet<>();
        List<RealOpponent> valid = new ArrayList<>();
        for (ArenaProfile a : near) {
            PlayerProfile p = profiles.get(a.getPlayerId());
            if (p == null) {
                continue;
            }
            String nameKey = p.getUsername() == null ? "" : p.getUsername().trim().toLowerCase();
            if (!nameKey.isEmpty() && !seenNames.add(nameKey)) {
                continue;
            }
            resolveDefenseTeam(p, a, false)
                    .ifPresent(team -> valid.add(new RealOpponent(p, a, team)));
        }
        if (valid.isEmpty()) {
            return List.of();
        }
        int shift = Math.floorMod(mine.getOpponentShift(), valid.size());
        List<RealOpponent> rotated = new ArrayList<>(valid.size());
        for (int i = 0; i < valid.size(); i++) {
            rotated.add(valid.get((i + shift) % valid.size()));
        }
        return rotated.subList(0, Math.min(REAL_OPPONENT_SLOTS, rotated.size()));
    }

    private static RealOpponent realAt(List<RealOpponent> reals, int displayIndex) {
        int i = displayIndex - 1;
        return i >= 0 && i < reals.size() ? reals.get(i) : null;
    }

    private OpponentTemplate templateAt(ArenaProfile arena, int displayIndex) {
        int n = OPPONENT_TEMPLATES.size();
        return OPPONENT_TEMPLATES.get(Math.floorMod(displayIndex + arena.getOpponentShift(), n));
    }

    private static void appendHistory(ArenaProfile arena, String opponentName, boolean victory, int delta) {
        List<String> entries = new ArrayList<>();
        entries.add(java.time.Instant.now().getEpochSecond() + "|" + opponentName.replace("|", " ").replace(";", " ")
                + "|" + (victory ? "W" : "L") + "|" + delta);
        String old = arena.getBattleHistory();
        if (old != null && !old.isBlank()) {
            entries.addAll(Arrays.asList(old.split(";")));
        }
        arena.setBattleHistory(String.join(";", entries.subList(0, Math.min(HISTORY_SIZE, entries.size()))));
    }

    private static List<ArenaOverviewDto.HistoryEntryDto> parseHistory(String raw) {
        List<ArenaOverviewDto.HistoryEntryDto> out = new ArrayList<>();
        if (raw == null || raw.isBlank()) {
            return out;
        }
        for (String e : raw.split(";")) {
            String[] p = e.split("\\|");
            if (p.length < 4) {
                continue;
            }
            try {
                out.add(new ArenaOverviewDto.HistoryEntryDto(Long.parseLong(p[0]), p[1], "W".equals(p[2]), Integer.parseInt(p[3])));
            } catch (NumberFormatException ignored) {
            }
        }
        return out;
    }

    private static Set<String> claimedSeasonChests(ArenaProfile arena) {
        String raw = arena.getSeasonChestsClaimed();
        return raw == null || raw.isBlank() ? new HashSet<>() : new HashSet<>(Arrays.asList(raw.split(",")));
    }

    private static List<ArenaOverviewDto.SeasonChestDto> seasonChests(ArenaProfile arena) {
        Set<String> claimed = claimedSeasonChests(arena);
        List<ArenaOverviewDto.SeasonChestDto> out = new ArrayList<>();
        for (int i = 0; i < SEASON_THRESHOLDS.length; i++) {
            boolean c = claimed.contains(String.valueOf(i));
            out.add(new ArenaOverviewDto.SeasonChestDto(i, SEASON_THRESHOLDS[i], SEASON_GEMS[i], SEASON_COINS[i], c,
                    !c && arena.getSeasonBattles() >= SEASON_THRESHOLDS[i]));
        }
        return out;
    }

    /** "Làm mới" danh sách đối thủ như bản gốc (xoay vòng nhóm đối thủ). */
    @Transactional
    public ArenaOverviewDto refreshOpponents() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());
        arena.setOpponentShift(arena.getOpponentShift() + 1);
        arenaRepo.save(arena);
        return getOverview();
    }

    /** Mua Vé Khiêu Chiến bằng Kim Cương (nút + cạnh số vé). */
    @Transactional
    public ArenaOverviewDto buyChallengeTickets(int count) {
        if (count < 1 || count > 10) {
            throw new IllegalArgumentException("Số vé mua mỗi lần từ 1 đến 10.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        long cost = CHALLENGE_TICKET_GEMS * count;
        if (profile.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + ").");
        }
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());
        profile.setGems(profile.getGems() - cost);
        playerRepo.save(profile);
        arena.setChallengeTickets(arena.getChallengeTickets() + count);
        arenaRepo.save(arena);
        return getOverview();
    }

    /** Nhận Rương Mùa Đấu khi đủ số trận trong mùa. */
    @Transactional
    public ArenaOverviewDto claimSeasonChest(int index) {
        if (index < 0 || index >= SEASON_THRESHOLDS.length) {
            throw new IllegalArgumentException("Rương mùa đấu không hợp lệ.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArenaProfile arena = getOrCreateArenaProfile(profile.getId());
        Set<String> claimed = claimedSeasonChests(arena);
        if (claimed.contains(String.valueOf(index))) {
            throw new IllegalStateException("Bạn đã nhận rương này trong mùa đấu hiện tại.");
        }
        if (arena.getSeasonBattles() < SEASON_THRESHOLDS[index]) {
            throw new IllegalStateException("Cần " + SEASON_THRESHOLDS[index] + " trận trong mùa (hiện có " + arena.getSeasonBattles() + ").");
        }
        claimed.add(String.valueOf(index));
        arena.setSeasonChestsClaimed(String.join(",", claimed));
        arena.setArenaCoins(arena.getArenaCoins() + SEASON_COINS[index]);
        arenaRepo.save(arena);
        profile.setGems(profile.getGems() + SEASON_GEMS[index]);
        playerRepo.save(profile);
        return getOverview();
    }

    private java.util.Optional<CombatTeamBuilderService.TeamBuild> resolveDefenseTeam(
            PlayerProfile target, ArenaProfile targetArena, boolean playerSide) {
        // Ưu tiên đội phòng thủ đã lưu (hỗ trợ tướng gốc canonical) trước khi fallback đội hình chính
        List<Long> savedSlots = resolveDefenseSlotHeroIds(target.getId(), targetArena);
        if (savedSlots.stream().anyMatch(id -> id != null && id > 0)) {
            try {
                CombatTeamBuilderService.TeamBuild savedOrig = teamBuilder.buildOriginalTeamForSlotIds(target, savedSlots);
                if (!savedOrig.units().isEmpty()) {
                    if (playerSide) {
                        return java.util.Optional.of(savedOrig);
                    }
                    List<CombatUnit> enemyUnits = savedOrig.units().stream()
                            .map(CombatUnit::asEnemyCopy)
                            .toList();
                    return java.util.Optional.of(new CombatTeamBuilderService.TeamBuild(
                            enemyUnits, savedOrig.aura(), savedOrig.artifactSpec(), null, savedOrig.totalPower()));
                }
            } catch (RuntimeException ignored) {
            }
        }
        try {
            CombatTeamBuilderService.TeamBuild canonical = teamBuilder.buildActiveFormationTeam(target);
            if (!canonical.units().isEmpty()) {
                if (playerSide) {
                    return java.util.Optional.of(canonical);
                }
                List<CombatUnit> enemyUnits = canonical.units().stream()
                        .map(CombatUnit::asEnemyCopy)
                        .toList();
                return java.util.Optional.of(new CombatTeamBuilderService.TeamBuild(
                        enemyUnits, canonical.aura(), canonical.artifactSpec(), null, canonical.totalPower()));
            }
        } catch (RuntimeException ignored) {
        }
        try {
            CombatTeamBuilderService.TeamBuild legacy = playerSide
                    ? teamBuilder.buildTeamFromSlotHeroIds(target, savedSlots, "")
                    : teamBuilder.buildEnemyTeamFromSlotHeroIds(target, savedSlots, "");
            return legacy.units().isEmpty() ? java.util.Optional.empty() : java.util.Optional.of(legacy);
        } catch (RuntimeException ignored) {
            return java.util.Optional.empty();
        }
    }

    private List<Long> resolveDefenseSlotHeroIds(Long playerId, ArenaProfile arena) {
        Set<Long> ownedIds = new HashSet<>();
        originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId).forEach(h -> ownedIds.add(h.getId()));
        heroRepo.findByPlayerIdOrderByIdAsc(playerId).forEach(h -> ownedIds.add(h.getId()));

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
            Long id = null;
            if (i < active.size()) {
                Long origId = active.get(i).getOriginalHeroInstanceId();
                Long legacyId = active.get(i).getHeroInstanceId();
                id = origId != null ? origId : legacyId;
            }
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
