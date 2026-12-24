package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalHeroLease;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroLeaseRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Hỗ trợ bạn bè trong Khiêu Chiến Giới Hạn (UIAdventureTrialHelp): mỗi ngày cho mượn một tướng, và mượn một tướng của bạn
 * có lực chiến không quá 120% tướng mạnh nhất của mình.
 */
@Service
public class OriginalHeroLeaseService {

    /** Luật 10 mục 3. */
    private static final double MAX_POWER_RATIO = 1.2;
    /** TAB_Mail[17] Thưởng viện trợ Khiêu Chiến Giới Hạn. */
    private static final int MAIL_THANKS = 17;
    /** QUY ƯỚC Q51: bằng một lần tặng quà bạn bè (TAB_Drop 3101). */
    private static final int THANKS_ITEM = 8027;
    private static final int THANKS_COUNT = 20;

    public record LeaseHeroDto(Long playerId, String playerName, long heroId, long originalHeroId, String name, String modelId,
                               int quality, int race, int stars, int level, long power, boolean selected, boolean tooStrong) { }

    /** borrow: tướng bạn bè cho mượn; mine: tướng của tôi để chọn cho mượn. */
    public record LeaseDto(long myMaxPower, Long myLeaseHeroId, List<LeaseHeroDto> borrow, List<LeaseHeroDto> mine) { }

    public record Borrowed(PlayerProfile owner, OriginalHeroInstance hero, long power) { }

    private final OriginalHeroLeaseRepository leaseRepo;
    private final FriendshipRepository friendRepo;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMailService mailService;
    private Clock clock = Clock.system(GameTime.zone());

    public OriginalHeroLeaseService(OriginalHeroLeaseRepository leaseRepo, FriendshipRepository friendRepo,
                                    PlayerProfileRepository playerRepo, OriginalHeroInstanceRepository heroRepo,
                                    OriginalHeroCatalog heroCatalog, CombatTeamBuilderService teamBuilder, OriginalMailService mailService) {
        this.leaseRepo = leaseRepo;
        this.friendRepo = friendRepo;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.teamBuilder = teamBuilder;
        this.mailService = mailService;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private LocalDate today() { return GameTime.today(clock); }

    private OriginalHeroLease of(Long playerId) {
        return leaseRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalHeroLease l = new OriginalHeroLease();
            l.setPlayerId(playerId);
            return l;
        });
    }

    long powerOf(PlayerProfile p, long heroId) {
        var team = teamBuilder.buildOriginalPreviewTeam(p, Arrays.asList(null, null, heroId, null, null), FormationPattern.APK_RING_WIND, null);
        return team.units().isEmpty() ? 0L : team.units().get(0).getCombatPower();
    }

    /** Tướng mạnh nhất; chỉ tính 8 tướng cấp và sao cao nhất cho nhẹ. */
    private List<LeaseHeroDto> mineOf(PlayerProfile p, Long leasedId) {
        return heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .filter(h -> heroCatalog.getHero(h.getOriginalHeroId()).path("playable").asBoolean(false))
                .sorted(Comparator.comparingInt((OriginalHeroInstance h) -> h.getLevel() * 100 + h.getStars() * 40).reversed())
                .limit(20).map(h -> dto(p, h, powerOf(p, h.getId()), h.getId().equals(leasedId), false))
                .sorted(Comparator.comparingLong(LeaseHeroDto::power).reversed()).toList();
    }

    private LeaseHeroDto dto(PlayerProfile owner, OriginalHeroInstance h, long power, boolean selected, boolean tooStrong) {
        var json = heroCatalog.getHero(h.getOriginalHeroId());
        return new LeaseHeroDto(owner.getId(), owner.getUsername(), h.getId(), h.getOriginalHeroId(),
                json.path("originalName").asText(json.path("name").asText("")), RunTeamService.modelOf(h, json),
                json.path("quality").asInt(), json.path("race").asInt(),
                h.getStars(), h.getLevel(), power, selected, tooStrong);
    }

    @Transactional
    public LeaseDto view(PlayerProfile me) {
        LocalDate day = today();
        OriginalHeroLease mine = of(me.getId());
        Long myLease = day.equals(mine.getLeaseDate()) ? mine.getHeroId() : null;
        Long from = day.equals(mine.getFromDate()) ? mine.getFromPlayerId() : null;
        List<LeaseHeroDto> own = mineOf(me, myLease);
        long max = own.isEmpty() ? 0L : own.get(0).power();
        List<Long> friends = friendIds(me.getId());
        Map<Long, PlayerProfile> players = playerRepo.findAllById(friends).stream().collect(Collectors.toMap(PlayerProfile::getId, p -> p));
        List<LeaseHeroDto> borrow = new ArrayList<>();
        for (OriginalHeroLease l : leaseRepo.findByPlayerIdIn(friends)) {
            PlayerProfile owner = players.get(l.getPlayerId());
            if (owner == null || !day.equals(l.getLeaseDate()) || l.getHeroId() == null) continue;
            OriginalHeroInstance h = heroRepo.findById(l.getHeroId()).filter(x -> owner.getId().equals(x.getPlayerId())).orElse(null);
            if (h == null) continue;
            long power = powerOf(owner, h.getId());
            borrow.add(dto(owner, h, power, owner.getId().equals(from), power > max * MAX_POWER_RATIO));
        }
        borrow.sort(Comparator.comparing(LeaseHeroDto::selected).reversed().thenComparing(Comparator.comparingLong(LeaseHeroDto::power).reversed()));
        return new LeaseDto(max, myLease, borrow, own);
    }

    private List<Long> friendIds(Long playerId) {
        return friendRepo.findByPlayerId(playerId).stream().filter(f -> Friendship.ACCEPTED.equals(f.getStatus())).map(Friendship::getFriendId).toList();
    }

    @Transactional
    public LeaseDto lend(PlayerProfile me, long heroId) {
        OriginalHeroLease l = of(me.getId());
        if (today().equals(l.getLeaseDate())) throw new IllegalStateException("Ngày mai có thể đổi anh hùng chi viện");
        heroRepo.findById(heroId).filter(h -> me.getId().equals(h.getPlayerId()))
                .orElseThrow(() -> new IllegalArgumentException("Không có tướng này."));
        l.setLease(heroId, today());
        leaseRepo.save(l);
        return view(me);
    }

    /** friendId null: hủy chọn. */
    @Transactional
    public LeaseDto choose(PlayerProfile me, Long friendId) {
        OriginalHeroLease l = of(me.getId());
        if (friendId != null) {
            LeaseHeroDto pick = view(me).borrow().stream().filter(b -> b.playerId().equals(friendId)).findFirst()
                    .orElseThrow(() -> new IllegalArgumentException("Bạn bè chưa cho mượn tướng hôm nay."));
            if (pick.tooStrong()) throw new IllegalStateException("Lực chiến của tướng này vượt quá 120% tướng mạnh nhất của bạn.");
        }
        l.setFrom(friendId, today());
        leaseRepo.save(l);
        return view(me);
    }

    /** Tướng đang chọn mượn, null nếu không có hoặc đã hết ngày. */
    public Borrowed selected(PlayerProfile me) {
        OriginalHeroLease mine = leaseRepo.findByPlayerId(me.getId()).orElse(null);
        if (mine == null || mine.getFromPlayerId() == null || !today().equals(mine.getFromDate())) return null;
        OriginalHeroLease l = leaseRepo.findByPlayerId(mine.getFromPlayerId()).orElse(null);
        PlayerProfile owner = playerRepo.findById(mine.getFromPlayerId()).orElse(null);
        if (l == null || owner == null || l.getHeroId() == null || !today().equals(l.getLeaseDate())) return null;
        return heroRepo.findById(l.getHeroId()).filter(h -> owner.getId().equals(h.getPlayerId()))
                .map(h -> new Borrowed(owner, h, powerOf(owner, h.getId()))).orElse(null);
    }

    public boolean canLend(PlayerProfile me) {
        return leaseRepo.findByPlayerId(me.getId()).map(l -> !today().equals(l.getLeaseDate())).orElse(true);
    }

    public LeaseHeroDto selectedDto(PlayerProfile me) {
        Borrowed b = selected(me);
        return b == null ? null : dto(b.owner(), b.hero(), b.power(), true, false);
    }

    /** Gửi thư cảm ơn cho chủ tướng, mỗi người mượn một lần mỗi ngày. */
    public void thank(PlayerProfile borrower, Borrowed b) {
        OriginalHeroLease l = of(b.owner().getId());
        if (!l.markThanked(borrower.getId(), today())) return;
        leaseRepo.save(l);
        var json = heroCatalog.getHero(b.hero().getOriginalHeroId());
        mailService.sendSystemMail(b.owner().getId(), MAIL_THANKS,
                List.of(json.path("originalName").asText(json.path("name").asText("")), borrower.getUsername()),
                List.of(new ItemStack(THANKS_ITEM, THANKS_COUNT)));
    }
}
