package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Level;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.StageClear;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.RewardBundleDto;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Chinh chiến gốc HVBV theo giao thức chapter_pb (CHAPTER_CHALLENGE / HANGUP_AWARD / FAST / SET_HANGGUP / EXTRAWARD)
 * và phần thưởng chương TAB_StageClear (Type 1). Số liệu đọc từ TAB_* gốc; phần server không có trong APK
 * được ghi rõ là quy ước (xem docs/BE_ORIGINAL_AUDIT.md):
 * <ul>
 *   <li>Treo máy: phần chắc chắn của HangUpReward tính theo phút (client gốc hiện "x/m"); HangUpReward2 (rơi ngẫu
 *       nhiên) tung 1 lần mỗi {@value #RANDOM_DROP_INTERVAL_MINUTES} phút — QUY ƯỚC.</li>
 *   <li>Giới hạn treo máy = TAB_Vip VIPType 30000 theo cấp VIP (VIP0 = 12 giờ).</li>
 *   <li>Tốc chiến = {@code fastFightMinutes} phút treo máy (TAB_Describe 142/811), miễn phí theo TAB_Vip 10011,
 *       mua thêm theo TAB_Vip 10012, giá TAB_PurchaseTimes[2].</li>
 *   <li>Ải chỉ đánh được ải kế tiếp (levelid + 1) và cần cấp nhân vật ≥ TAB_Level.OpenLevel.</li>
 * </ul>
 */
@Service
public class OriginalCampaignService {

    /** QUY ƯỚC (server gốc không có trong APK): chu kỳ tung HangUpReward2. */
    public static final int RANDOM_DROP_INTERVAL_MINUTES = 5;
    public static final int STAGE_CLEAR_TYPE_CAMPAIGN = 1;

    public record ItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record MonsterDto(long monsterId, String name, int level, int position, long shapeId, int race,
                             int heroType, int quality, int star, long fightValue, boolean boss) { }

    public record LevelDto(int id, String name, String stageName, int chapterId, int stageId, int openLevel,
                           int fightGround, int bossShow, boolean cleared, boolean current, boolean locked,
                           long fightValue, List<MonsterDto> monsters, List<ItemDto> firstClearReward,
                           List<Integer> showDrop) { }

    public record ChapterDto(int id, String name, int mapId, String description, int firstLevelId, int lastLevelId,
                             int cleared, int total, boolean unlocked) { }

    public record RateDto(int itemId, String name, int quality, long icon, long perMinute) { }

    public record HangupDto(int levelId, int chapterId, long elapsedSeconds, long maxSeconds, List<RateDto> rates,
                            List<ItemDto> randomDrops, int randomDropIntervalMinutes) { }

    public record FastDto(int freeLeft, int freeTotal, int buyLeft, int buyTotal, long nextCost, int minutes,
                          List<ItemDto> preview) { }

    public record ExtraAwardDto(int levelId, String levelName, List<ItemDto> items, boolean claimable) { }

    public record ExtraAwardMilestoneDto(int index, int levelId, String levelName, List<ItemDto> items,
                                         boolean claimed, boolean claimable) { }

    public record StageClearDto(int id, int rewardIndex, int param, String description, List<ItemDto> reward,
                                boolean claimed, boolean claimable) { }

    public record StateDto(int levelId, int maxLevelId, int playerLevel, long playerExp, Long playerExpToNext,
                           int vipLevel, LevelDto nextLevel, ChapterDto currentChapter, HangupDto hangup,
                           FastDto fast, ExtraAwardDto extraAward, int extraAwardLevelId,
                           List<ExtraAwardMilestoneDto> extraAwards, List<StageClearDto> stageClear,
                           List<ChapterDto> chapters) { }

    public record ChallengeResultDto(BattleReportDto battle, boolean victory, int levelId, int reqLevel,
                                     List<GrantedItem> award, int playerLevelBefore, int playerLevelAfter) { }

    public record AwardResultDto(List<GrantedItem> award, long seconds, long cost, int playerLevelBefore,
                                 int playerLevelAfter) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalCampaignStateRepository stateRepo;
    private final OriginalCampaignCatalog campaign;
    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final CombatTeamBuilderService teamBuilder;
    private final CombatEngineService combatEngine;
    private final OriginalHeroSkillAdapter skillAdapter;
    private final StatCalculatorService statCalc;
    private final OriginalMonsterBattleService monsterBattle;
    private OriginalMissionService missionService;

    private OriginalPrivilegeService privileges;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setPrivileges(OriginalPrivilegeService privileges) { this.privileges = privileges; }
    private OriginalVideoService videoService;

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }
    private OriginalVipService vipService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setVipService(OriginalVipService vipService) {
        this.vipService = vipService;
    }

    public OriginalCampaignService(PlayerBootstrapService bootstrap,
                                   PlayerProfileRepository playerRepo,
                                   OriginalCampaignStateRepository stateRepo,
                                   OriginalCampaignCatalog campaign,
                                   OriginalItemCatalog items,
                                   OriginalDropService drops,
                                   OriginalRewardService rewards,
                                   CombatTeamBuilderService teamBuilder,
                                   CombatEngineService combatEngine,
                                   OriginalHeroSkillAdapter skillAdapter,
                                   StatCalculatorService statCalc,
                                   OriginalMonsterBattleService monsterBattle) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.campaign = campaign;
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.teamBuilder = teamBuilder;
        this.combatEngine = combatEngine;
        this.skillAdapter = skillAdapter;
        this.statCalc = statCalc;
        this.monsterBattle = monsterBattle;
    }

    // ------------------------------------------------------------------ state

    private PlayerProfile lockedPlayer() {
        return bootstrap.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalCampaignState stateOf(PlayerProfile p) {
        OriginalCampaignState st = stateRepo.findByPlayerId(p.getId()).orElseGet(() -> {
            OriginalCampaignState s = new OriginalCampaignState();
            s.setPlayerId(p.getId());
            s.setLevelId(0);
            s.setHangupChapterId(1);
            s.setBoxAwardAt(Instant.now());
            return stateRepo.save(s);
        });
        LocalDate today = GameTime.today();
        if (!today.equals(st.getFastResetDate())) {
            st.setFastResetDate(today);
            st.setFastFreeUsed(0);
            st.setFastBuyUsed(0);
        }
        return st;
    }

    /** Đọc cấp VIP gốc thật từ TAB_VipPrivilege (mặc định 0 khi chưa có EXP VIP). */
    private int vipLevel(PlayerProfile p) {
        return vipService == null || p == null ? 0 : vipService.getCurrentVipLevel(p.getId());
    }

    private long maxHangupSeconds(int vip) {
        List<Integer> hours = campaign.vip().hangUpHours();
        return hours.get(Math.max(0, Math.min(hours.size() - 1, vip))) * 3600L;
    }

    @Transactional
    public StateDto getState() {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        stateRepo.save(st);
        return buildState(p, st);
    }

    private StateDto buildState(PlayerProfile p, OriginalCampaignState st) {
        int vip = vipLevel(p);
        int levelId = st.getLevelId();
        Level next = campaign.level(levelId + 1);
        Level cur = campaign.level(levelId);
        int chapterId = next != null ? next.chapterId() : (cur != null ? cur.chapterId() : 1);

        long maxSec = maxHangupSeconds(vip);
        long elapsed = Math.min(maxSec, Math.max(0, Duration.between(st.getBoxAwardAt(), Instant.now()).getSeconds()));
        List<RateDto> rates = new ArrayList<>();
        if (cur != null) {
            drops.perMinuteRates(cur.hangUpDrop()).forEach((itemId, perMin) -> {
                OriginalItemCatalog.Item it = items.get(itemId);
                rates.add(new RateDto(itemId, items.name(itemId), it == null ? 0 : it.quality(),
                        it == null ? itemId : it.icon(), perMin));
            });
        }
        HangupDto hangup = new HangupDto(levelId, st.getHangupChapterId(), elapsed, maxSec, rates,
                cur == null ? List.of() : itemDtos(drops.preview(cur.hangUpDrop2())), RANDOM_DROP_INTERVAL_MINUTES);

        int freeTotal = campaign.vip().fastFreeBase().get(0) + (privileges == null ? 0 : privileges.fastFree(p.getId()));
        List<Integer> buyByVip = campaign.vip().fastBuyByVip();
        int buyTotal = (buyByVip.isEmpty() ? 0 : buyByVip.get(Math.max(0, Math.min(buyByVip.size() - 1, vip)))) + (privileges == null ? 0 : privileges.fastBuy(p.getId()));
        int freeLeft = Math.max(0, freeTotal - st.getFastFreeUsed());
        int buyLeft = Math.max(0, buyTotal - st.getFastBuyUsed());
        long nextCost = freeLeft > 0 ? 0 : (buyLeft > 0 ? fastPrice(st.getFastBuyUsed()) : -1);
        int minutes = campaign.vip().fastFightMinutes();
        List<ItemDto> fastPreview = cur == null ? List.of()
                : rates.stream().map(r -> new ItemDto(r.itemId(), r.name(), r.quality(), r.icon(), r.perMinute() * minutes)).toList();
        FastDto fast = new FastDto(freeLeft, freeTotal, buyLeft, buyTotal, nextCost, minutes, fastPreview);

        ExtraAwardDto extra = null;
        Level extraLevel = nextExtraLevel(st);
        if (extraLevel != null) {
            extra = new ExtraAwardDto(extraLevel.id(), extraLevel.name(), itemDtos(drops.preview(extraLevel.extraDrop())),
                    levelId >= extraLevel.id());
        }
        List<ExtraAwardMilestoneDto> extraAwards = buildExtraAwards(st, levelId);

        List<StageClearDto> sc = new ArrayList<>();
        for (StageClear s : campaign.stageClear(STAGE_CLEAR_TYPE_CAMPAIGN)) {
            boolean claimed = s.rewardIndex() <= st.getStageClearIndex();
            boolean claimable = !claimed && s.rewardIndex() == st.getStageClearIndex() + 1 && levelId >= s.param();
            sc.add(new StageClearDto(s.id(), s.rewardIndex(), s.param(), s.description(), pairDtos(s.reward()), claimed, claimable));
        }

        Long toNext = campaign.expToNext(p.getPlayerLevel());
        return new StateDto(levelId, campaign.maxLevelId(), p.getPlayerLevel(),
                rewards.stackCount(p.getId(), OriginalRewardService.PLAYER_EXP), toNext, vip,
                next == null ? null : levelDto(next, levelId, p.getPlayerLevel()),
                chapterDto(chapterId, levelId), hangup, fast, extra, st.getExtraAwardLevelId(), extraAwards, sc, chapters(levelId));
    }

    private long fastPrice(int buyUsed) {
        List<Integer> price = campaign.vip().fastFightPrice();
        return price.get(Math.max(0, Math.min(price.size() - 1, buyUsed)));
    }

    private Level nextExtraLevel(OriginalCampaignState st) {
        for (int id = st.getExtraAwardLevelId() + 1; id <= campaign.maxLevelId(); id++) {
            Level l = campaign.level(id);
            if (l != null && l.extraDrop() != 0) return l;
        }
        return null;
    }

    /** Toàn bộ các mốc Quà Vượt Ải (TAB_Level.ExtraDropid / TAB_LevelPrice — dùng cho UIHookPassReward 2 đợt × 5 mốc). */
    private List<ExtraAwardMilestoneDto> buildExtraAwards(OriginalCampaignState st, int clearedLevelId) {
        List<ExtraAwardMilestoneDto> out = new ArrayList<>();
        int claimedUpTo = st.getExtraAwardLevelId();
        int idx = 0;
        for (int id = 1; id <= campaign.maxLevelId(); id++) {
            Level l = campaign.level(id);
            if (l == null || l.extraDrop() == 0) continue;
            idx++;
            boolean claimed = id <= claimedUpTo;
            boolean claimable = !claimed && clearedLevelId >= id;
            out.add(new ExtraAwardMilestoneDto(idx, l.id(), l.name(),
                    itemDtos(drops.preview(l.extraDrop())), claimed, claimable));
        }
        return List.copyOf(out);
    }

    private List<ChapterDto> chapters(int levelId) {
        return campaign.chapters().stream().map(c -> chapterDto(c.id(), levelId)).toList();
    }

    private ChapterDto chapterDto(int chapterId, int levelId) {
        var c = campaign.chapter(chapterId);
        List<Level> ls = campaign.levelsOfChapter(chapterId);
        if (c == null || ls.isEmpty()) return null;
        int first = ls.get(0).id();
        int last = ls.get(ls.size() - 1).id();
        int cleared = (int) ls.stream().filter(l -> l.id() <= levelId).count();
        return new ChapterDto(c.id(), c.name(), c.mapId(), c.description(), first, last, cleared, ls.size(),
                first <= levelId + 1);
    }

    @Transactional
    public List<LevelDto> chapterLevels(int chapterId) {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        return campaign.levelsOfChapter(chapterId).stream()
                .map(l -> levelDto(l, st.getLevelId(), p.getPlayerLevel())).toList();
    }

    private LevelDto levelDto(Level l, int levelId, int playerLevel) {
        List<MonsterDto> mons = new ArrayList<>();
        long fv = 0;
        for (MonsterSpawn s : l.monsters()) {
            Monster m = campaign.monster(s.monsterId());
            if (m == null) continue;
            fv += m.fightValue();
            mons.add(new MonsterDto(m.id(), m.name(), m.level(), s.position(), m.shapeId(), m.race(), m.heroType(),
                    m.quality(), m.star(), m.fightValue(), m.monsterType() != 0));
        }
        return new LevelDto(l.id(), l.name(), l.stageName(), l.chapterId(), l.stageId(), l.openLevel(), l.fightGround(),
                l.bossShow(), l.id() <= levelId, l.id() == levelId + 1, playerLevel < l.openLevel(), fv, mons,
                itemDtos(drops.preview(l.firstClearDrop())), l.showDrop());
    }

    private List<ItemDto> itemDtos(List<ItemStack> stacks) {
        return stacks.stream().map(s -> {
            OriginalItemCatalog.Item it = items.get(s.itemId());
            return new ItemDto(s.itemId(), items.name(s.itemId()), it == null ? 0 : it.quality(),
                    it == null ? s.itemId() : it.icon(), s.count());
        }).toList();
    }

    private List<ItemDto> pairDtos(List<int[]> pairs) {
        return itemDtos(pairs.stream().map(a -> new ItemStack(a[0], a[1])).toList());
    }

    // ------------------------------------------------------------------ CHAPTER_CHALLENGE

    @Transactional
    public ChallengeResultDto challenge(int requestedLevelId) {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        int target = st.getLevelId() + 1;
        if (requestedLevelId > 0 && requestedLevelId != target) {
            throw new IllegalStateException("Chỉ có thể khiêu chiến ải kế tiếp (" + target + ").");
        }
        Level level = campaign.level(target);
        if (level == null) throw new IllegalStateException("Đã vượt toàn bộ " + campaign.maxLevelId() + " ải.");
        if (p.getPlayerLevel() < level.openLevel()) {
            throw new IllegalStateException("Cần cấp nhân vật " + level.openLevel() + " để khiêu chiến " + level.name() + ".");
        }
        long seed = System.nanoTime() ^ ((long) target * 0x9E3779B97F4A7C15L);
        BattleReportDto sim = simulate(p, level, seed);
        List<GrantedItem> award = List.of();
        int lvBefore = p.getPlayerLevel();
        if (sim.victory()) {
            st.setLevelId(target);
            if (p.getHighestClearedStage() < target) {
                p.setHighestClearedStage(target);
            }
            GrantResult g = rewards.grant(p, drops.roll(level.firstClearDrop(), new Random(seed)));
            award = g.items();
            playerRepo.save(p);
        }
        stateRepo.save(st);
        BattleReportDto report = sim.withRewards(bundle(award, sim.victory()));
        if (videoService != null) {
            videoService.recordBattle(p, "CAMPAIGN", level.name(), level.stageName(), report);
        }
        return new ChallengeResultDto(report, sim.victory(), st.getLevelId(), level.openLevel(), award, lvBefore,
                p.getPlayerLevel());
    }

    private static RewardBundleDto bundle(List<GrantedItem> award, boolean firstClear) {
        long gold = 0, heroExp = 0, stones = 0, gems = 0;
        int tickets = 0;
        for (GrantedItem g : award) {
            switch (g.itemId()) {
                case OriginalRewardService.GOLD -> gold += g.count();
                case OriginalRewardService.HERO_EXP -> heroExp += g.count();
                case OriginalRewardService.BREAK_STONE -> stones += g.count();
                case OriginalRewardService.DIAMOND -> gems += g.count();
                case OriginalRewardService.PREMIUM_TICKET -> tickets += (int) g.count();
                default -> { }
            }
        }
        return new RewardBundleDto(gold, heroExp, stones, gems, tickets, firstClear, null);
    }

    private BattleReportDto simulate(PlayerProfile p, Level level, long seed) {
        return monsterBattle.fight(p, level.monsters(), campaign::monster, campaign::skill, level.id(), "L" + level.id(),
                level.name(), level.fightGround(), level.bossShow() != 0, seed);
    }

    // ------------------------------------------------------------------ CHAPTER_HANGUP_AWARD / BOX_AWARD

    @Transactional
    public AwardResultDto claimHangup() {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        long maxSec = maxHangupSeconds(vipLevel(p));
        Instant now = Instant.now();
        long sec = Math.min(maxSec, Math.max(0, Duration.between(st.getBoxAwardAt(), now).getSeconds()));
        if (sec < 60) throw new IllegalStateException("Chưa tích luỹ đủ 1 phút treo máy.");
        List<ItemStack> loot = clampHangupAdventurePoint(p, hangupLoot(st.getLevelId(), sec / 60, new Random(now.toEpochMilli() ^ p.getId())));
        int lvBefore = p.getPlayerLevel();
        GrantResult g = rewards.grant(p, loot);
        st.setBoxAwardAt(now);
        stateRepo.save(st);
        playerRepo.save(p);
        return new AwardResultDto(g.items(), sec, 0, lvBefore, p.getPlayerLevel());
    }

    /** Chuẩn Luật 14 mục 6 & TAB_RoleExp.RiskValueLimit: treo máy offline không tích lũy Điểm Lịch Luyện (8003) vượt giới hạn theo cấp. */
    private List<ItemStack> clampHangupAdventurePoint(PlayerProfile p, List<ItemStack> rawLoot) {
        if (rawLoot == null || rawLoot.isEmpty()) return List.of();
        long limit = OriginalRisksService.riskValueLimitForLevel(p.getPlayerLevel());
        long owned = rewards.stackCount(p.getId(), OriginalRewardService.ADVENTURE_POINT);
        long headroom = Math.max(0L, limit - owned);
        List<ItemStack> out = new ArrayList<>(rawLoot.size());
        for (ItemStack s : rawLoot) {
            if (s.itemId() == OriginalRewardService.ADVENTURE_POINT) {
                long keep = Math.min(s.count(), headroom);
                if (keep > 0) {
                    out.add(new ItemStack(s.itemId(), keep));
                    headroom -= keep;
                }
            } else {
                out.add(s);
            }
        }
        return out;
    }

    private List<ItemStack> hangupLoot(int levelId, long minutes, Random rng) {
        Level cur = campaign.level(levelId);
        if (cur == null || minutes <= 0) return List.of();
        List<ItemStack> fixed = drops.rollPerMinute(cur.hangUpDrop(), minutes, rng);
        int rolls = (int) Math.min(100_000, minutes / RANDOM_DROP_INTERVAL_MINUTES);
        List<ItemStack> random = drops.roll(cur.hangUpDrop2(), rolls, rng);
        return OriginalDropService.merge(fixed, random);
    }

    // ------------------------------------------------------------------ CHAPTER_FAST

    @Transactional
    public AwardResultDto fast() {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        int vip = vipLevel(p);
        int freeTotal = campaign.vip().fastFreeBase().get(0) + (privileges == null ? 0 : privileges.fastFree(p.getId()));
        List<Integer> buyByVip = campaign.vip().fastBuyByVip();
        int buyTotal = (buyByVip.isEmpty() ? 0 : buyByVip.get(Math.max(0, Math.min(buyByVip.size() - 1, vip)))) + (privileges == null ? 0 : privileges.fastBuy(p.getId()));
        long cost = 0;
        if (st.getFastFreeUsed() < freeTotal) {
            st.setFastFreeUsed(st.getFastFreeUsed() + 1);
        } else if (st.getFastBuyUsed() < buyTotal) {
            cost = fastPrice(st.getFastBuyUsed());
            if (p.getGems() < cost) throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + ").");
            p.setGems(p.getGems() - cost);
            st.setFastBuyUsed(st.getFastBuyUsed() + 1);
        } else {
            throw new IllegalStateException("Đã dùng hết lượt Tốc chiến hôm nay.");
        }
        int minutes = campaign.vip().fastFightMinutes();
        List<ItemStack> loot = hangupLoot(st.getLevelId(), minutes, new Random(System.nanoTime() ^ p.getId()));
        int lvBefore = p.getPlayerLevel();
        GrantResult g = rewards.grant(p, loot);
        stateRepo.save(st);
        playerRepo.save(p);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_FAST_FIGHT, 1);
        }
        return new AwardResultDto(g.items(), minutes * 60L, cost, lvBefore, p.getPlayerLevel());
    }

    // ------------------------------------------------------------------ CHAPTER_SET_HANGGUP

    @Transactional
    public StateDto setHangupChapter(int chapterId) {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        ChapterDto c = chapterDto(chapterId, st.getLevelId());
        if (c == null || !c.unlocked()) throw new IllegalStateException("Chương chưa mở.");
        st.setHangupChapterId(chapterId);
        stateRepo.save(st);
        return buildState(p, st);
    }

    // ------------------------------------------------------------------ CHAPTER_EXTRAWARD

    @Transactional
    public AwardResultDto claimExtraAward() {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        Level l = nextExtraLevel(st);
        if (l == null) throw new IllegalStateException("Đã nhận hết quà vượt ải.");
        if (st.getLevelId() < l.id()) throw new IllegalStateException("Cần vượt " + l.name() + " để nhận quà.");
        int lvBefore = p.getPlayerLevel();
        GrantResult g = rewards.grant(p, drops.roll(l.extraDrop(), new Random(System.nanoTime())));
        st.setExtraAwardLevelId(l.id());
        stateRepo.save(st);
        playerRepo.save(p);
        return new AwardResultDto(g.items(), 0, 0, lvBefore, p.getPlayerLevel());
    }

    // ------------------------------------------------------------------ TAB_StageClear Type 1 (PLAYER_GETREWARD tid=1)

    @Transactional
    public AwardResultDto claimStageClear() {
        PlayerProfile p = lockedPlayer();
        OriginalCampaignState st = stateOf(p);
        StageClear next = campaign.stageClear(STAGE_CLEAR_TYPE_CAMPAIGN).stream()
                .filter(s -> s.rewardIndex() == st.getStageClearIndex() + 1).findFirst()
                .orElseThrow(() -> new IllegalStateException("Đã nhận hết thưởng vượt ải."));
        if (st.getLevelId() < next.param()) throw new IllegalStateException("Cần vượt " + next.param() + " ải.");
        int lvBefore = p.getPlayerLevel();
        GrantResult g = rewards.grant(p, next.reward().stream().map(a -> new ItemStack(a[0], a[1])).toList());
        st.setStageClearIndex(next.rewardIndex());
        stateRepo.save(st);
        playerRepo.save(p);
        return new AwardResultDto(g.items(), 0, 0, lvBefore, p.getPlayerLevel());
    }

    /** Túi đồ gốc (original_item_stacks) kèm thông tin TAB_Item. */
    @Transactional
    public List<ItemDto> bag() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return itemDtos(rewards.bag(p.getId()).stream().filter(s -> s.getCount() > 0)
                .map(s -> new ItemStack(s.getItemId(), s.getCount())).toList());
    }
}
