package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalBossCatalog;
import com.academy.arena.domain.catalog.OriginalBossCatalog.BossBracket;
import com.academy.arena.domain.catalog.OriginalBossCatalog.DamageMilestone;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalBossState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalBossDtos.BossBuyResultDto;
import com.academy.arena.dto.OriginalBossDtos.BossChallengeResultDto;
import com.academy.arena.dto.OriginalBossDtos.BossClaimResultDto;
import com.academy.arena.dto.OriginalBossDtos.BossItemDto;
import com.academy.arena.dto.OriginalBossDtos.BossMilestoneDto;
import com.academy.arena.dto.OriginalBossDtos.BossMonsterDto;
import com.academy.arena.dto.OriginalBossDtos.BossOverviewDto;
import com.academy.arena.repository.OriginalBossStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * C2 — Săn Boss gốc (Tấn Công Thứ Nguyên / boss_pb):
 * <ul>
 *   <li>Chọn bậc Boss theo cấp người chơi trong {@code TAB_BossLevel} (6 bậc, Kurumi {@code 56001..56006}).</li>
 *   <li>Lượt miễn phí mỗi ngày: {@code TAB_Vip[10051] = 2}; lượt mua mỗi ngày: {@code TAB_Vip[10052] = 2}
 *       với giá {@code TAB_PurchaseTimes[12] = [100, 200]} Kim Cương.</li>
 *   <li>Mỗi lần khiêu chiến đánh thật qua {@link OriginalMonsterBattleService} (guard 400 {@code "Chưa bày trận"}),
 *       tích sát thương và trao thưởng tham chiến {@code EveryReward = DropID 30010} qua {@link OriginalRewardService}.</li>
 *   <li>11 mốc sát thương ngày theo {@code TAB_BossLevelReward} ({@code 2.000..230.000} ST,
 *       DropID {@code 30011, 30012, 30001..30009}).</li>
 * </ul>
 * QUY ƯỚC: (1) dùng trực tiếp key {@code id} của {@code TAB_BossLevelReward} ({@code 2.000..230.000}) thay vì
 * {@code id * 10000} toàn server để 1 người chơi local có thể chạm đủ 11 mốc; (2) mở tự do không khóa khung giờ/ngày.
 */
@Service
public class OriginalBossService {

    /** TAB_Mail[26]: Tổng kết Tấn Công Thứ Nguyên (I12). */
    public static final int MAIL_BOSS_DAILY_RANK = 26;

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalBossStateRepository stateRepo;
    private final OriginalBossCatalog catalog;
    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final OriginalMonsterBattleService battles;
    private OriginalVideoService videoService;
    private OriginalMailService mailService;

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }

    @Autowired(required = false)
    public void setMailService(OriginalMailService mailService) {
        this.mailService = mailService;
    }

    public OriginalBossService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalBossStateRepository stateRepo,
            OriginalBossCatalog catalog,
            OriginalItemCatalog items,
            OriginalDropService drops,
            OriginalRewardService rewards,
            OriginalMonsterBattleService battles
    ) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.battles = battles;
    }

    private PlayerProfile lockedPlayer() {
        return playerRepo.findByIdForUpdate(bootstrap.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }

    private OriginalBossState stateOf(PlayerProfile player) {
        Long playerId = player.getId();
        OriginalBossState st = stateRepo.findByPlayerId(playerId).orElseGet(() -> new OriginalBossState(playerId));
        LocalDate today = GameTime.today();
        if (!today.equals(st.getResetDate())) {
            // Tích hợp I12 + Luật 33 #3: sang ngày mới, nếu ngày trước có đánh Boss -> gửi thưởng xếp hạng qua Thư TAB_Mail[26]
            if (st.getResetDate() != null && st.getDailyDamage() > 0L && mailService != null) {
                LocalDate prevDate = st.getResetDate();
                long prevDamage = st.getDailyDamage();
                int prevRank = 1;
                for (OriginalBossState other : stateRepo.findAll()) {
                    if (!playerId.equals(other.getPlayerId())
                            && prevDate.equals(other.getResetDate())
                            && other.getDailyDamage() > prevDamage) {
                        prevRank++;
                    }
                }
                BossBracket bracket = catalog.bracketForLevel(player.getPlayerLevel());
                OriginalBossCatalog.EndRewardRank tier = resolveEndRewardTier(bracket, prevRank);
                if (tier != null) {
                    List<ItemStack> rolled = drops.roll(tier.dropId(), new Random(System.nanoTime() ^ playerId));
                    if (rolled.isEmpty()) rolled = drops.preview(tier.dropId());
                    if (!rolled.isEmpty()) {
                        mailService.sendSystemMail(playerId, MAIL_BOSS_DAILY_RANK,
                                List.of(String.valueOf(prevRank)), rolled);
                    }
                }
            }
            st.setResetDate(today);
            st.setAttemptsLeft(catalog.freeAttempts());
            st.setBuyUsed(0);
            st.setDailyDamage(0L);
            st.setClaimedMilestones("");
        }
        return st;
    }

    private static OriginalBossCatalog.EndRewardRank resolveEndRewardTier(BossBracket bracket, int rank) {
        if (bracket == null || bracket.endRewards() == null || bracket.endRewards().isEmpty()) {
            return null;
        }
        for (OriginalBossCatalog.EndRewardRank r : bracket.endRewards()) {
            if (rank >= r.minRank() && rank <= r.maxRank()) {
                return r;
            }
        }
        return bracket.endRewards().get(bracket.endRewards().size() - 1);
    }

    private static Set<Long> parseClaimed(String csv) {
        Set<Long> out = new LinkedHashSet<>();
        if (csv == null || csv.isBlank()) return out;
        for (String part : csv.split(",")) {
            String trimmed = part.trim();
            if (!trimmed.isEmpty()) {
                try {
                    out.add(Long.parseLong(trimmed));
                } catch (NumberFormatException ignored) {
                    // Bỏ qua giá trị hỏng nếu có
                }
            }
        }
        return out;
    }

    private static String serializeClaimed(Set<Long> claimed) {
        return claimed.stream().sorted().map(String::valueOf).collect(Collectors.joining(","));
    }

    private List<BossItemDto> itemDtos(List<ItemStack> stacks) {
        return stacks.stream().map(s -> {
            var it = items.get(s.itemId());
            return new BossItemDto(
                    s.itemId(),
                    items.name(s.itemId()),
                    it == null ? 0 : it.quality(),
                    it == null ? s.itemId() : it.icon(),
                    s.count()
            );
        }).toList();
    }

    private BossMonsterDto primaryBossDto(BossBracket bracket) {
        if (bracket.monsters().isEmpty()) {
            return new BossMonsterDto(0L, "Boss Thứ Nguyên", 1, 5, bracket.modeId(), 0, 0L, 1_000_000_000L);
        }
        MonsterSpawn spawn = bracket.monsters().get(0);
        Monster m = catalog.monster(spawn.monsterId());
        if (m == null) {
            return new BossMonsterDto(spawn.monsterId(), "Boss Thứ Nguyên", 1, spawn.position(), bracket.modeId(), 0, 0L, 1_000_000_000L);
        }
        long maxHp = Math.max(1L, m.attributes().getOrDefault(2, 1_000_000_000L));
        return new BossMonsterDto(m.id(), m.name(), m.level(), spawn.position(), m.shapeId(), m.race(), m.fightValue(), maxHp);
    }

    private BossOverviewDto buildOverview(PlayerProfile player, OriginalBossState st) {
        BossBracket bracket = catalog.bracketForLevel(player.getPlayerLevel());
        BossMonsterDto boss = primaryBossDto(bracket);
        Set<Long> claimed = parseClaimed(st.getClaimedMilestones());

        List<BossMilestoneDto> msDtos = new ArrayList<>(catalog.milestones().size());
        for (DamageMilestone m : catalog.milestones()) {
            boolean reached = st.getDailyDamage() >= m.damageThreshold();
            boolean isClaimed = claimed.contains(m.damageThreshold());
            msDtos.add(new BossMilestoneDto(
                    m.index(),
                    m.damageThreshold(),
                    m.rewardDropId(),
                    itemDtos(drops.preview(m.rewardDropId())),
                    reached,
                    isClaimed,
                    reached && !isClaimed
            ));
        }

        int buyLeft = Math.max(0, catalog.buyAttempts() - st.getBuyUsed());
        long nextBuyCost = buyLeft > 0 ? catalog.buyPriceForAttempt(st.getBuyUsed()) : -1L;

        return new BossOverviewDto(
                bracket.id(),
                bracket.minLevel(),
                bracket.maxLevel(),
                boss.name(),
                boss.shapeId(),
                bracket.fightGround(),
                bracket.description(),
                boss,
                st.getAttemptsLeft(),
                catalog.freeAttempts(),
                st.getBuyUsed(),
                catalog.buyAttempts(),
                nextBuyCost,
                st.getDailyDamage(),
                st.getBestDamage(),
                catalog.openHour(),
                catalog.closeHour(),
                itemDtos(drops.preview(bracket.everyReward())),
                msDtos
        );
    }

    @Transactional
    public BossOverviewDto getOverview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        OriginalBossState st = stateOf(p);
        stateRepo.save(st);
        return buildOverview(p, st);
    }

    /** MSG_BOSS_CHALLENGE_REQ — Khiêu chiến Boss Thứ Nguyên (Kurumi). */
    @Transactional
    public BossChallengeResultDto challenge() {
        PlayerProfile p = lockedPlayer();
        OriginalBossState st = stateOf(p);
        if (st.getAttemptsLeft() <= 0) {
            throw new IllegalStateException("Đã hết lượt Săn Boss hôm nay. Hãy mua thêm lượt hoặc quay lại ngày mai.");
        }

        BossBracket bracket = catalog.bracketForLevel(p.getPlayerLevel());
        BossMonsterDto boss = primaryBossDto(bracket);
        long seed = System.nanoTime() ^ ((long) bracket.id() << 18) ^ (p.getId() * 31L);
        // Tích hợp I4: dùng loại đội hình riêng DIMAENSIONAL (10) chuẩn lineup_pb, fallback đội Ra Trận nếu chưa tùy chỉnh
        BattleReportDto battle = battles.fightForLineupType(
                p,
                OriginalLineupType.DIMAENSIONAL.getCode(),
                bracket.monsters(),
                catalog::monster,
                catalog::skill,
                bracket.id(),
                "BOSS-" + bracket.id(),
                "Tấn Công Thứ Nguyên • " + boss.name(),
                bracket.fightGround(),
                true,
                seed
        );
        if (videoService != null) {
            videoService.recordBattle(p, "BOSS", "Tấn Công Thứ Nguyên • " + boss.name(), boss.name(), battle);
        }

        long totalDamage = 0L;
        for (BattleEventDto ev : battle.events()) {
            if (CombatEngineService.isPlayerDamageAgainstEnemy(ev)) {
                totalDamage += Math.max(0L, ev.amount());
            }
        }
        totalDamage = Math.min(boss.maxHp(), totalDamage);

        st.setAttemptsLeft(st.getAttemptsLeft() - 1);
        st.setDailyDamage(st.getDailyDamage() + totalDamage);
        if (totalDamage > st.getBestDamage()) {
            st.setBestDamage(totalDamage);
        }

        List<GrantedItem> award = rewards.grant(p, drops.roll(bracket.everyReward(), new Random(seed))).items();
        playerRepo.save(p);
        stateRepo.save(st);

        return new BossChallengeResultDto(
                battle,
                totalDamage,
                st.getDailyDamage(),
                st.getBestDamage(),
                award,
                buildOverview(p, st)
        );
    }

    /** MSG_BOSS_BUY_COUNT_REQ — Mua thêm 1 lượt khiêu chiến (TAB_Vip[10052], TAB_PurchaseTimes[12]). */
    @Transactional
    public BossBuyResultDto buyAttempt() {
        PlayerProfile p = lockedPlayer();
        OriginalBossState st = stateOf(p);
        if (st.getBuyUsed() >= catalog.buyAttempts()) {
            throw new IllegalStateException("Đã hết lượt mua Săn Boss hôm nay.");
        }
        long cost = catalog.buyPriceForAttempt(st.getBuyUsed());
        if (p.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + " KC).");
        }
        p.setGems(p.getGems() - cost);
        st.setBuyUsed(st.getBuyUsed() + 1);
        st.setAttemptsLeft(st.getAttemptsLeft() + 1);
        playerRepo.save(p);
        stateRepo.save(st);

        return new BossBuyResultDto(cost, p.getGems(), buildOverview(p, st));
    }

    /** MSG_BOSS_GET_REWARD_REQ — Nhận thưởng mốc sát thương TAB_BossLevelReward. */
    @Transactional
    public BossClaimResultDto claimMilestone(long damageThreshold) {
        DamageMilestone milestone = catalog.milestone(damageThreshold);
        if (milestone == null) {
            throw new IllegalArgumentException("Mốc thưởng Boss không hợp lệ: " + damageThreshold);
        }
        PlayerProfile p = lockedPlayer();
        OriginalBossState st = stateOf(p);
        if (st.getDailyDamage() < milestone.damageThreshold()) {
            throw new IllegalStateException("Chưa đạt mốc sát thương " + milestone.damageThreshold() + ".");
        }
        Set<Long> claimed = parseClaimed(st.getClaimedMilestones());
        if (claimed.contains(milestone.damageThreshold())) {
            throw new IllegalStateException("Đã nhận mốc thưởng này hôm nay rồi.");
        }

        claimed.add(milestone.damageThreshold());
        st.setClaimedMilestones(serializeClaimed(claimed));
        List<GrantedItem> award = rewards.grant(
                p,
                drops.roll(milestone.rewardDropId(), new Random(System.nanoTime() ^ damageThreshold))
        ).items();
        playerRepo.save(p);
        stateRepo.save(st);

        return new BossClaimResultDto(milestone.damageThreshold(), award, buildOverview(p, st));
    }
}
