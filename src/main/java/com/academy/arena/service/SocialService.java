package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.SocialDtos.FriendSearchDto;
import com.academy.arena.dto.SocialDtos.FriendsOverviewDto;
import com.academy.arena.dto.SocialDtos.GuildMemberDto;
import com.academy.arena.dto.SocialDtos.GuildMembersDto;
import com.academy.arena.dto.SocialDtos.PlayerBriefDto;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Nhóm 3 — Bạn bè (lời mời, tặng/nhận Quà tình bạn → Điểm Tình Bạn cho banner Triệu hồi Tình bạn)
 * và danh sách thành viên Bang hội thật. Số liệu tự đặt: tối đa 30 bạn, mỗi quà 5 điểm, nhận tối đa 20 quà/ngày.
 */
@Service
public class SocialService {

    public static final int MAX_FRIENDS = 100; // TAB_GlobleValue[116]
    public static final int GIFT_POINTS = 20; // TAB_Gift[2] -> DropID 3101 (20x 8027 Quà Bạn Bè)
    public static final long GIFT_GOLD_REWARD = 10_000L; // TAB_Gift[1,2] -> DropID 3101/3102 (10.000 Vàng)
    public static final int DAILY_GIFT_SEND_GOLD_LIMIT = 10; // TAB_Gift[1]
    public static final int DAILY_GIFT_CLAIM_LIMIT = 20; // TAB_Gift[2]
    private static final Duration ONLINE_WINDOW = Duration.ofMinutes(3);

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final FriendshipRepository friendRepo;
    private final HeroInstanceRepository heroRepo;
    private final GameCatalog catalog;
    private final CombatTeamBuilderService teamBuilder;
    private final PlayerExtrasService extras;
    private final GuildMemberRepository guildMemberRepo;
    private final GuildRepository guildRepo;
    private OriginalHeroInstanceRepository originalHeroRepo;
    private OriginalHeroCatalog originalHeroCatalog;
    private CombatEngineService combatEngine;
    private StatCalculatorService statCalc;
    private OriginalVideoService videoService;

    @Autowired(required = false)
    public void setCombatEngine(CombatEngineService combatEngine) {
        this.combatEngine = combatEngine;
    }

    @Autowired(required = false)
    public void setStatCalc(StatCalculatorService statCalc) {
        this.statCalc = statCalc;
    }

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }

    private com.academy.arena.repository.ChatBlockRepository blockRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setBlockRepo(com.academy.arena.repository.ChatBlockRepository blockRepo) { this.blockRepo = blockRepo; }

    public SocialService(PlayerBootstrapService bootstrapService,
                         PlayerProfileRepository playerRepo,
                         FriendshipRepository friendRepo,
                         HeroInstanceRepository heroRepo,
                         GameCatalog catalog,
                         CombatTeamBuilderService teamBuilder,
                         PlayerExtrasService extras,
                         GuildMemberRepository guildMemberRepo,
                         GuildRepository guildRepo) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.friendRepo = friendRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
        this.teamBuilder = teamBuilder;
        this.extras = extras;
        this.guildMemberRepo = guildMemberRepo;
        this.guildRepo = guildRepo;
    }

    @Autowired(required = false)
    public void setOriginalHeroRepo(OriginalHeroInstanceRepository originalHeroRepo) {
        this.originalHeroRepo = originalHeroRepo;
    }

    @Autowired(required = false)
    public void setOriginalHeroCatalog(OriginalHeroCatalog originalHeroCatalog) {
        this.originalHeroCatalog = originalHeroCatalog;
    }

    // ---------------------------------------------------------------- Bạn bè

    @Transactional
    public FriendsOverviewDto getFriends() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        return overview(me);
    }

    @Transactional
    public FriendSearchDto search(String query) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        Map<Long, Friendship> mine = friendRepo.findByPlayerId(me.getId()).stream()
                .collect(Collectors.toMap(Friendship::getFriendId, Function.identity(), (a, b) -> a));
        Set<Long> incoming = friendRepo.findByFriendIdAndStatus(me.getId(), Friendship.PENDING).stream()
                .map(Friendship::getPlayerId).collect(Collectors.toSet());

        String q = query == null ? "" : query.trim();
        List<PlayerProfile> found = new ArrayList<>();
        if (q.isEmpty()) {
            found.addAll(playerRepo.findTop20ByLastActiveAtAfterOrderByLastActiveAtDesc(Instant.now().minus(Duration.ofDays(3))));
        } else {
            String digits = q.startsWith("#") ? q.substring(1) : q;
            if (digits.matches("\\d{1,12}")) {
                playerRepo.findById(Long.parseLong(digits)).ifPresent(found::add);
            }
            found.addAll(playerRepo.findTop10ByUsernameContainingIgnoreCaseOrderByIdAsc(q));
        }
        Map<Long, PlayerProfile> unique = new LinkedHashMap<>();
        for (PlayerProfile p : found) {
            if (!p.getId().equals(me.getId())) {
                unique.putIfAbsent(p.getId(), p);
            }
        }
        List<PlayerBriefDto> results = unique.values().stream()
                .filter(p -> !q.isEmpty() || !mine.containsKey(p.getId()))
                .limit(10)
                .map(p -> {
                    Friendship f = mine.get(p.getId());
                    String relation = f == null ? (incoming.contains(p.getId()) ? "INCOMING" : "NONE")
                            : Friendship.ACCEPTED.equals(f.getStatus()) ? "FRIEND" : "OUTGOING";
                    return brief(p, relation, false, false, true);
                })
                .toList();
        return new FriendSearchDto(results);
    }

    @Transactional
    public FriendsOverviewDto sendRequest(Long targetId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        if (targetId == null || targetId.equals(me.getId())) {
            throw new IllegalArgumentException("Không thể tự kết bạn với chính mình.");
        }
        lockProfiles(me.getId(), targetId);
        me = playerRepo.findById(me.getId()).orElseThrow();
        PlayerProfile target = playerRepo.findById(targetId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
        if (blockRepo != null) {
            if (blockRepo.existsByPlayerIdAndBlockedId(me.getId(), targetId)) throw new IllegalStateException("Hãy xóa " + target.getUsername() + " khỏi danh sách đen trước.");
            if (blockRepo.existsByPlayerIdAndBlockedId(targetId, me.getId())) throw new IllegalStateException("Không gửi được lời mời cho người này.");
        }
        var existing = friendRepo.findByPlayerIdAndFriendId(me.getId(), targetId);
        if (existing.isPresent()) {
            throw new IllegalStateException(Friendship.ACCEPTED.equals(existing.get().getStatus())
                    ? "Hai bạn đã là bạn bè." : "Đã gửi lời mời, hãy chờ đối phương đồng ý.");
        }
        var reverse = friendRepo.findByPlayerIdAndFriendId(targetId, me.getId());
        if (reverse.isPresent() && Friendship.PENDING.equals(reverse.get().getStatus())) {
            makeFriends(me.getId(), targetId, reverse.get());
            return overview(me);
        }
        ensureCapacity(me.getId(), "Danh sách bạn của bạn đã đầy (" + MAX_FRIENDS + ").");
        ensureCapacity(target.getId(), target.getUsername() + " đã đủ " + MAX_FRIENDS + " bạn.");
        friendRepo.save(new Friendship(me.getId(), targetId, Friendship.PENDING));
        return overview(me);
    }

    @Transactional
    public FriendsOverviewDto accept(Long fromId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        lockProfiles(me.getId(), fromId);
        me = playerRepo.findById(me.getId()).orElseThrow();
        Friendship req = friendRepo.findByPlayerIdAndFriendId(fromId, me.getId())
                .filter(f -> Friendship.PENDING.equals(f.getStatus()))
                .orElseThrow(() -> new IllegalArgumentException("Lời mời không còn tồn tại."));
        if (playerRepo.findById(fromId).isEmpty()) {
            friendRepo.delete(req);
            throw new IllegalArgumentException("Người chơi này không còn tồn tại.");
        }
        ensureCapacity(me.getId(), "Danh sách bạn của bạn đã đầy (" + MAX_FRIENDS + ").");
        ensureCapacity(fromId, "Đối phương đã đủ " + MAX_FRIENDS + " bạn.");
        makeFriends(me.getId(), fromId, req);
        return overview(me);
    }

    @Transactional
    public FriendsOverviewDto decline(Long fromId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        lockProfiles(me.getId(), fromId);
        me = playerRepo.findById(me.getId()).orElseThrow();
        friendRepo.findByPlayerIdAndFriendId(fromId, me.getId())
                .filter(f -> Friendship.PENDING.equals(f.getStatus()))
                .ifPresent(friendRepo::delete);
        return overview(me);
    }

    /** Xóa bạn hoặc hủy lời mời đã gửi. */
    @Transactional
    public FriendsOverviewDto remove(Long otherId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        lockProfiles(me.getId(), otherId);
        me = playerRepo.findById(me.getId()).orElseThrow();
        friendRepo.findByPlayerIdAndFriendId(me.getId(), otherId).ifPresent(friendRepo::delete);
        friendRepo.findByPlayerIdAndFriendId(otherId, me.getId())
                .filter(f -> Friendship.ACCEPTED.equals(f.getStatus()))
                .ifPresent(friendRepo::delete);
        return overview(me);
    }

    private OriginalMissionService missionService;
    private OriginalRewardService rewardService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setRewardService(OriginalRewardService rewardService) {
        this.rewardService = rewardService;
    }

    /** Tặng quà cho 1 bạn (friendId) hoặc tất cả bạn (friendId = null). Mỗi bạn 1 lần/ngày; 10 lượt đầu/ngày nhận 10.000 Vàng (TAB_Gift[1]). */
    @Transactional
    public FriendsOverviewDto sendGift(Long friendId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        resetGiftCounter(me);
        LocalDate today = GameTime.today();
        int sent = 0;
        for (Friendship f : friendRepo.findByPlayerIdForUpdate(me.getId())) {
            if (!Friendship.ACCEPTED.equals(f.getStatus()) || (friendId != null && !friendId.equals(f.getFriendId()))) {
                continue;
            }
            if (today.equals(f.getGiftSentDate())) {
                continue;
            }
            f.setGiftSentDate(today);
            f.setGiftUnclaimed(true);
            friendRepo.save(f);
            sent++;
        }
        if (sent == 0) {
            throw new IllegalStateException(friendId == null ? "Hôm nay bạn đã tặng quà cho tất cả bạn bè." : "Hôm nay đã tặng quà cho bạn này rồi.");
        }
        int goldSlots = Math.max(0, Math.min(sent, DAILY_GIFT_SEND_GOLD_LIMIT - me.getFriendGiftSendCount()));
        if (goldSlots > 0) {
            me.setFriendGiftSendCount(me.getFriendGiftSendCount() + goldSlots);
            long goldGain = goldSlots * GIFT_GOLD_REWARD;
            if (rewardService != null) {
                rewardService.grant(me, List.of(new OriginalDropService.ItemStack(OriginalRewardService.GOLD, goldGain)));
            } else {
                me.setGold(me.getGold() + goldGain);
            }
            playerRepo.save(me);
        }
        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_FRIEND_GIFT, sent);
        }
        return overview(me);
    }

    @Transactional
    public FriendsOverviewDto claimGiftFrom(Long friendId) {
        if (friendId == null) {
            return claimGifts();
        }
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        resetGiftCounter(me);
        int room = DAILY_GIFT_CLAIM_LIMIT - me.getFriendGiftClaims();
        if (room <= 0) {
            throw new IllegalStateException("Hôm nay đã nhận đủ " + DAILY_GIFT_CLAIM_LIMIT + " quà tình bạn.");
        }
        Friendship waiting = friendRepo.findByPlayerIdAndFriendId(friendId, me.getId())
                .filter(f -> Friendship.ACCEPTED.equals(f.getStatus()) && f.isGiftUnclaimed())
                .orElseThrow(() -> new IllegalStateException("Không có quà tình bạn nào từ người chơi này."));
        waiting.setGiftUnclaimed(false);
        friendRepo.save(waiting);
        me.setFriendGiftClaims(me.getFriendGiftClaims() + 1);
        grantFriendGiftClaimRewards(me, 1);
        playerRepo.save(me);
        return overview(me);
    }

    /** So tài giao hữu (0 tốn vé, không đổi điểm Đấu Trường) với bạn bè hoặc người chơi bất kỳ. */
    @Transactional
    public BattleReportDto sparWithPlayer(Long targetId) {
        if (combatEngine == null || statCalc == null) {
            throw new IllegalStateException("Hệ thống chiến đấu chưa sẵn sàng.");
        }
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        if (targetId == null || targetId.equals(me.getId())) {
            throw new IllegalArgumentException("Không thể tự so tài với chính mình.");
        }
        PlayerProfile target = playerRepo.findById(targetId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi #" + targetId));

        CombatTeamBuilderService.TeamBuild atkTeam = teamBuilder.buildActiveFormationTeam(me);
        if (atkTeam.units().isEmpty()) {
            throw new IllegalStateException("Chưa bày trận");
        }
        CombatTeamBuilderService.TeamBuild defTeam = null;
        try {
            defTeam = teamBuilder.buildActiveFormationTeam(target);
        } catch (RuntimeException ignored) {
        }
        if (defTeam == null || defTeam.units().isEmpty()) {
            // Nếu bạn chưa bày trận, dựng đội hình bóng chiếu tương đương để vẫn so tài được
            defTeam = atkTeam;
        }

        long seed = System.nanoTime() ^ (me.getId() * 31L + target.getId());
        BattleReportDto report = combatEngine.simulateVersus(
                900,
                "SPAR",
                "So tài vs " + target.getUsername(),
                "fightground_1",
                atkTeam.units(),
                defTeam.units().stream().map(CombatUnit::asEnemyCopy).toList(),
                atkTeam.aura(),
                defTeam.aura(),
                seed,
                CombatEngineService.SideLoadout.of(atkTeam),
                CombatEngineService.SideLoadout.of(defTeam).asEnemy()
        );
        if (videoService != null) {
            videoService.recordBattle(me, "SPAR", "So tài vs " + target.getUsername(), target.getUsername(), report);
        }
        return report;
    }

    /** Nhận toàn bộ quà tình bạn đang chờ (giới hạn {@value #DAILY_GIFT_CLAIM_LIMIT} quà/ngày). */
    @Transactional
    public FriendsOverviewDto claimGifts() {
        // Serialize claims per recipient: a second request must see gifts consumed by the first.
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        resetGiftCounter(me);
        int room = DAILY_GIFT_CLAIM_LIMIT - me.getFriendGiftClaims();
        if (room <= 0) {
            throw new IllegalStateException("Hôm nay đã nhận đủ " + DAILY_GIFT_CLAIM_LIMIT + " quà tình bạn.");
        }
        List<Friendship> waiting = friendRepo.findByFriendIdAndGiftUnclaimedTrueForUpdate(me.getId()).stream()
                .filter(f -> Friendship.ACCEPTED.equals(f.getStatus()))
                .sorted(Comparator.comparing(Friendship::getId))
                .toList();
        if (waiting.isEmpty()) {
            throw new IllegalStateException("Chưa có quà tình bạn nào để nhận.");
        }
        int taken = 0;
        for (Friendship f : waiting) {
            if (taken >= room) {
                break;
            }
            f.setGiftUnclaimed(false);
            friendRepo.save(f);
            taken++;
        }
        me.setFriendGiftClaims(me.getFriendGiftClaims() + taken);
        grantFriendGiftClaimRewards(me, taken);
        playerRepo.save(me);
        return overview(me);
    }

    /** Trao quà nhận từ bạn bè theo TAB_Gift[2] / DropID 3101 (20x 8027 Quà Bạn Bè + 10.000 Vàng mỗi quà) qua OriginalRewardService I1. */
    private void grantFriendGiftClaimRewards(PlayerProfile me, int count) {
        if (count <= 0) return;
        if (rewardService != null) {
            rewardService.grant(me, List.of(
                    new OriginalDropService.ItemStack(OriginalRewardService.FRIENDSHIP_GIFT, (long) count * GIFT_POINTS),
                    new OriginalDropService.ItemStack(OriginalRewardService.GOLD, (long) count * GIFT_GOLD_REWARD)
            ));
        } else {
            me.setFriendshipPoints(me.getFriendshipPoints() + count * GIFT_POINTS);
            me.setGold(me.getGold() + (long) count * GIFT_GOLD_REWARD);
        }
    }

    // ---------------------------------------------------------------- Bang hội

    @Transactional
    public GuildMembersDto guildMembers() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        GuildMember mine = guildMemberRepo.findByPlayerId(me.getId()).orElse(null);
        if (mine == null || mine.getGuildId() == null) {
            return new GuildMembersDto(false, null, false, List.of());
        }
        Guild guild = guildRepo.findById(mine.getGuildId()).orElse(null);
        if (guild == null) {
            return new GuildMembersDto(false, null, false, List.of());
        }
        List<GuildMember> members = guildMemberRepo.findByGuildId(guild.getId());
        Map<Long, PlayerProfile> profiles = playerRepo.findAllById(members.stream().map(GuildMember::getPlayerId).toList())
                .stream().collect(Collectors.toMap(PlayerProfile::getId, Function.identity()));
        List<GuildMemberDto> out = members.stream()
                .filter(m -> profiles.containsKey(m.getPlayerId()))
                .map(m -> new GuildMemberDto(brief(profiles.get(m.getPlayerId()), "MEMBER", false, false),
                        m.getRoleTitle(), m.getTotalContribution(), m.getPlayerId().equals(me.getId())))
                .sorted(Comparator.comparingInt((GuildMemberDto d) -> roleRank(d.roleTitle()))
                        .thenComparing(Comparator.comparingLong(GuildMemberDto::contribution).reversed()))
                .toList();
        return new GuildMembersDto(true, guild.getName(), guild.isNpc(), out);
    }

    // ---------------------------------------------------------------- nội bộ

    private static int roleRank(String role) {
        if ("Hội Trưởng".equals(role)) return 0;
        if ("Hội Phó".equals(role)) return 1;
        return 2;
    }

    private void makeFriends(Long a, Long b, Friendship pendingRow) {
        pendingRow.setStatus(Friendship.ACCEPTED);
        friendRepo.save(pendingRow);
        Long other = pendingRow.getPlayerId().equals(a) ? b : a;
        Long self = pendingRow.getPlayerId().equals(a) ? a : b;
        Friendship back = friendRepo.findByPlayerIdAndFriendId(other, self).orElseGet(() -> new Friendship(other, self, Friendship.ACCEPTED));
        back.setStatus(Friendship.ACCEPTED);
        friendRepo.save(back);
        if (missionService != null) {
            missionService.recordProgress(self, OriginalMissionService.TYPE_ADD_FRIEND, 1);
            missionService.recordProgress(other, OriginalMissionService.TYPE_ADD_FRIEND, 1);
        }
    }

    /**
     * Khóa hồ sơ theo thứ tự ID cố định để tránh hai request kết bạn đồng thời
     * cùng vượt giới hạn bạn bè và giảm nguy cơ deadlock khi A↔B gửi lời mời.
     */
    private void lockProfiles(Long firstId, Long secondId) {
        Long low = Math.min(firstId, secondId);
        Long high = Math.max(firstId, secondId);
        playerRepo.findByIdForUpdate(low)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
        if (!low.equals(high)) {
            playerRepo.findByIdForUpdate(high)
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
        }
    }

    private void ensureCapacity(Long playerId, String message) {
        if (friendRepo.countByPlayerIdAndStatus(playerId, Friendship.ACCEPTED) >= MAX_FRIENDS) {
            throw new IllegalStateException(message);
        }
    }

    private void resetGiftCounter(PlayerProfile me) {
        LocalDate today = GameTime.today();
        if (!today.equals(me.getFriendGiftDate())) {
            me.setFriendGiftDate(today);
            me.setFriendGiftClaims(0);
            me.setFriendGiftSendCount(0);
        }
    }

    private FriendsOverviewDto overview(PlayerProfile me) {
        resetGiftCounter(me);
        LocalDate today = GameTime.today();
        List<Friendship> mine = friendRepo.findByPlayerId(me.getId());
        List<Friendship> incomingRows = friendRepo.findByFriendIdAndStatus(me.getId(), Friendship.PENDING);
        Map<Long, Friendship> giftsToMe = friendRepo.findByFriendIdAndGiftUnclaimedTrue(me.getId()).stream()
                .filter(f -> Friendship.ACCEPTED.equals(f.getStatus()))
                .collect(Collectors.toMap(Friendship::getPlayerId, Function.identity(), (a, b) -> a));

        Set<Long> ids = new HashSet<>();
        mine.forEach(f -> ids.add(f.getFriendId()));
        incomingRows.forEach(f -> ids.add(f.getPlayerId()));
        Map<Long, PlayerProfile> profiles = playerRepo.findAllById(ids).stream()
                .collect(Collectors.toMap(PlayerProfile::getId, Function.identity()));

        // Dọn dòng trỏ tới người chơi đã bị xóa (Guest hết hạn).
        mine.stream().filter(f -> !profiles.containsKey(f.getFriendId())).forEach(friendRepo::delete);
        incomingRows.stream().filter(f -> !profiles.containsKey(f.getPlayerId())).forEach(friendRepo::delete);

        List<PlayerBriefDto> friends = mine.stream()
                .filter(f -> Friendship.ACCEPTED.equals(f.getStatus()) && profiles.containsKey(f.getFriendId()))
                .map(f -> brief(profiles.get(f.getFriendId()), "FRIEND", today.equals(f.getGiftSentDate()), giftsToMe.containsKey(f.getFriendId()), true))
                .sorted(Comparator.comparing(PlayerBriefDto::online).reversed()
                        .thenComparing(Comparator.comparingLong(PlayerBriefDto::power).reversed()))
                .toList();
        List<PlayerBriefDto> outgoing = mine.stream()
                .filter(f -> Friendship.PENDING.equals(f.getStatus()) && profiles.containsKey(f.getFriendId()))
                .map(f -> brief(profiles.get(f.getFriendId()), "OUTGOING", false, false, true))
                .toList();
        List<PlayerBriefDto> incoming = incomingRows.stream()
                .filter(f -> profiles.containsKey(f.getPlayerId()))
                .map(f -> brief(profiles.get(f.getPlayerId()), "INCOMING", false, false, true))
                .toList();
        int waiting = (int) friends.stream().filter(PlayerBriefDto::giftWaiting).count();
        boolean hasRedDot = !incoming.isEmpty() || (waiting > 0 && me.getFriendGiftClaims() < DAILY_GIFT_CLAIM_LIMIT);
        return new FriendsOverviewDto(friends, incoming, outgoing, MAX_FRIENDS, waiting, GIFT_POINTS,
                me.getFriendGiftClaims(), DAILY_GIFT_CLAIM_LIMIT, me.getFriendshipPoints(), hasRedDot);
    }

    PlayerBriefDto briefEmpty(PlayerProfile p) {
        Instant last = p.getLastActiveAt();
        boolean online = last != null && last.isAfter(Instant.now().minus(ONLINE_WINDOW));
        return new PlayerBriefDto(p.getId(), p.getUsername(), p.getPlayerLevel(), 0L, extras.titleNameOf(p),
                null, online, lastSeen(last, online), false, false, "NONE");
    }

    PlayerBriefDto brief(PlayerProfile p, String relation, boolean giftSentToday, boolean giftWaiting) {
        return brief(p, relation, giftSentToday, giftWaiting, false);
    }

    /** PERF-3: lực chiến người chơi KHÁC (tìm bạn, danh sách bạn bè) được giữ 30 s thay vì dựng lại đội hình mỗi lần. */
    private final Cache<Long, Long> otherPlayerPowerCache = Caffeine.newBuilder()
            .expireAfterWrite(Duration.ofSeconds(30))
            .maximumSize(10_000)
            .build();

    private long computeTeamPower(PlayerProfile p) {
        try {
            return teamBuilder.buildActiveFormationTeam(p).totalPower();
        } catch (RuntimeException ex) {
            return 0L;
        }
    }

    private PlayerBriefDto brief(PlayerProfile p, String relation, boolean giftSentToday, boolean giftWaiting,
                                 boolean otherPlayerCachedPower) {
        long power = otherPlayerCachedPower
                ? otherPlayerPowerCache.get(p.getId(), id -> computeTeamPower(p))
                : computeTeamPower(p);
        String avatar = null;
        if (p.getAvatarModelId() != null && !p.getAvatarModelId().isBlank()) {
            avatar = p.getAvatarModelId().startsWith("herohead_")
                    ? p.getAvatarModelId()
                    : ("herohead_" + p.getAvatarModelId());
        }
        if (avatar == null && originalHeroRepo != null) {
            avatar = originalHeroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                    .max(Comparator.comparingInt(OriginalHeroInstance::getStars)
                            .thenComparingInt(OriginalHeroInstance::getLevel))
                    .map(h -> {
                        if (h.getSelectedModelId() != null && !h.getSelectedModelId().isBlank()) {
                            return "herohead_" + h.getSelectedModelId();
                        }
                        if (originalHeroCatalog != null) {
                            try {
                                String mid = originalHeroCatalog.getHero(h.getOriginalHeroId()).path("modelId").asText("");
                                if (!mid.isBlank()) return "herohead_" + mid;
                            } catch (RuntimeException ignored) { }
                        }
                        return "herohead_" + h.getOriginalHeroId() + "1";
                    })
                    .orElse(null);
        }
        if (avatar == null) {
            avatar = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                    .max(Comparator.comparingInt(HeroInstance::getStars).thenComparingInt(HeroInstance::getLevel))
                    .map(h -> {
                        try {
                            return catalog.getHero(h.getTemplateCode()).assetKey();
                        } catch (RuntimeException ex) {
                            return null;
                        }
                    })
                    .orElse(null);
        }
        Instant last = p.getLastActiveAt();
        boolean online = last != null && last.isAfter(Instant.now().minus(ONLINE_WINDOW));
        return new PlayerBriefDto(p.getId(), p.getUsername(), p.getPlayerLevel(), power, extras.titleNameOf(p),
                avatar, online, lastSeen(last, online), giftSentToday, giftWaiting, relation);
    }

    private static String lastSeen(Instant last, boolean online) {
        if (online) return "Trực tuyến";
        if (last == null) return "Lâu rồi";
        long mins = Duration.between(last, Instant.now()).toMinutes();
        if (mins < 60) return mins + " phút trước";
        if (mins < 60 * 24) return (mins / 60) + " giờ trước";
        return (mins / (60 * 24)) + " ngày trước";
    }
}
