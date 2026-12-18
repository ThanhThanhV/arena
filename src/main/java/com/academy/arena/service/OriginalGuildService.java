package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalGuildCatalog;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.ActiveMissionDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.BossBracketDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.BossRewardDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.BuildTierDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.CopyChapterDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.GuildLevelDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.MemberActiveLevelDef;
import com.academy.arena.domain.catalog.OriginalGuildCatalog.RedEnvelopeDef;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.OriginalGuildExtraState;
import com.academy.arena.domain.entity.OriginalGuildPlayerState;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGuildDtos.ActiveMissionDto;
import com.academy.arena.dto.OriginalGuildDtos.ActiveOverviewDto;
import com.academy.arena.dto.OriginalGuildDtos.BossRewardMilestoneDto;
import com.academy.arena.dto.OriginalGuildDtos.BuildTierDto;
import com.academy.arena.dto.OriginalGuildDtos.CopyChapterDto;
import com.academy.arena.dto.OriginalGuildDtos.GuildActionResultDto;
import com.academy.arena.dto.OriginalGuildDtos.GuildBattleResultDto;
import com.academy.arena.dto.OriginalGuildDtos.GuildBossOverviewDto;
import com.academy.arena.dto.OriginalGuildDtos.GuildLogDto;
import com.academy.arena.dto.OriginalGuildDtos.OriginalGuildOverviewDto;
import com.academy.arena.dto.OriginalGuildDtos.RedEnvelopeEntryDto;
import com.academy.arena.dto.OriginalGuildDtos.RedTypeDto;
import com.academy.arena.dto.OriginalGuildDtos.RewardItemDto;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.OriginalGuildExtraStateRepository;
import com.academy.arena.repository.OriginalGuildPlayerStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

/**
 * C9 — Bang Hội gốc (faction_pb): Xây dựng (TAB_GuildBuild), Sôi Nổi (TAB_GuildActive + TAB_GuildMembersLv),
 * Lì Xì (TAB_GuildRedEnvelope), PB Guild (TAB_GuildLevel 1..150), Thủ Lĩnh Guild (TAB_GuildBossLevel/Reward), Nhật ký.
 */
@Service
public class OriginalGuildService {

    public static final int DAILY_COPY_ATTEMPTS = 3;
    public static final int DAILY_BOSS_ATTEMPTS = 2;
    public static final int MAX_COPY_BUFF_LEVEL = 10;
    public static final int COPY_BUFF_COST_GEMS = 50;
    private static final int MAX_LOGS = 30;
    private static final int MAX_ENVELOPES = 20;
    private static final DateTimeFormatter TS_FMT = DateTimeFormatter.ofPattern("dd/MM HH:mm");

    private static final TypeReference<Map<String, Integer>> INT_MAP = new TypeReference<>() { };
    private static final TypeReference<List<Integer>> INT_LIST = new TypeReference<>() { };
    private static final TypeReference<List<String>> STR_LIST = new TypeReference<>() { };
    private static final TypeReference<List<StoredEnvelope>> ENV_LIST = new TypeReference<>() { };
    private static final TypeReference<List<GuildLogDto>> LOG_LIST = new TypeReference<>() { };

    public static class StoredEnvelope {
        public String id;
        public int typeId;
        public String name;
        public String senderName;
        public int itemId;
        public long totalAmount;
        public long remainingAmount;
        public long minAmount;
        public int totalSlots;
        public int claimedCount;
        public String createdAt;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final GuildRepository guildRepo;
    private final GuildMemberRepository memberRepo;
    private final OriginalGuildPlayerStateRepository playerStateRepo;
    private final OriginalGuildExtraStateRepository extraStateRepo;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalGuildCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final OriginalMonsterBattleService monsterBattle;
    private final ObjectMapper mapper;
    private final Random rng = new SecureRandom();
    private OriginalMissionService missionService;
    private OriginalVideoService videoService;

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }

    public OriginalGuildService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            GuildRepository guildRepo,
            GuildMemberRepository memberRepo,
            OriginalGuildPlayerStateRepository playerStateRepo,
            OriginalGuildExtraStateRepository extraStateRepo,
            OriginalItemStackRepository stackRepo,
            OriginalGuildCatalog catalog,
            OriginalItemCatalog itemCatalog,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            OriginalMonsterBattleService monsterBattle,
            ObjectMapper mapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.guildRepo = guildRepo;
        this.memberRepo = memberRepo;
        this.playerStateRepo = playerStateRepo;
        this.extraStateRepo = extraStateRepo;
        this.stackRepo = stackRepo;
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.monsterBattle = monsterBattle;
        this.mapper = mapper;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    /** Hào quang cộng chỉ số toàn đội từ cấp Sôi Nổi Bang Hội (TAB_GuildMembersLv 1..50). */
    public DuelDiskService.DuelDiskFlatAura computeActiveAura(Long playerId) {
        if (playerId == null) return null;
        OriginalGuildPlayerState ps = playerStateRepo.findByPlayerId(playerId).orElse(null);
        if (ps == null || ps.getActivePoints() <= 0) return null;
        int lv = catalog.memberActiveLevelForPoints(ps.getActivePoints());
        MemberActiveLevelDef def = catalog.memberLevel(lv);
        if (def == null) return null;
        long hp = def.bonusHp();
        long atk = def.bonusAtk();
        if (hp <= 0 && atk <= 0) return null;
        long power = Math.round(hp * 0.08 + atk * 1.2);
        return new DuelDiskService.DuelDiskFlatAura(hp, atk, 0L, 0, power);
    }

    @Transactional
    public OriginalGuildOverviewDto getOverview() {
        PlayerProfile me = lockMe();
        Guild guild = findPlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        if (guild == null) {
            return emptyOverview(me, ps);
        }
        OriginalGuildExtraState ex = loadExtraState(guild.getId());
        return buildOverview(me, guild, ps, ex);
    }

    @Transactional
    public GuildActionResultDto build(int tierId) {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        if (ps.isBuildUsedToday()) {
            throw new IllegalStateException("Bạn đã xây dựng Bang Hội hôm nay rồi.");
        }
        BuildTierDef tier = catalog.buildTier(tierId);
        if (tier == null) {
            throw new IllegalArgumentException("Không tìm thấy gói xây dựng #" + tierId);
        }

        if (tier.costItemId() == OriginalRewardService.GOLD) {
            if (me.getGold() < tier.costAmount()) throw new IllegalStateException("Không đủ Vàng để xây dựng Bang.");
            me.setGold(me.getGold() - tier.costAmount());
        } else if (tier.costItemId() == OriginalRewardService.DIAMOND) {
            if (me.getGems() < tier.costAmount()) throw new IllegalStateException("Không đủ Kim Cương để xây dựng Bang.");
            me.setGems(me.getGems() - tier.costAmount());
        } else {
            throw new IllegalStateException("Loại tiền xây dựng không hợp lệ.");
        }

        long contribGain = 0L;
        long expGain = 0L;
        List<ItemStack> toGrant = new ArrayList<>();
        for (int[] rw : tier.rewards()) {
            if (rw[0] == catalog.contributionItemId()) {
                contribGain += rw[1];
                toGrant.add(new ItemStack(rw[0], rw[1]));
            } else if (rw[0] == catalog.expItemId()) {
                expGain += rw[1];
            } else {
                toGrant.add(new ItemStack(rw[0], rw[1]));
            }
        }
        GrantResult grant = rewardService.grant(me, toGrant);
        // Đồng bộ Xu Bang & tổng cống hiến trên GuildMember để tương thích Kỹ năng & Tiệm Bang
        addMemberContribution(me.getId(), contribGain);
        applyGuildExp(guild, expGain);

        ps.setBuildUsedToday(true);
        // TAB_GuildActive: 5 = Xây Vàng (tier 1), 6 = Xây KC (tier 2), 7 = Xây KC Chí Tôn (tier 3)
        int missionId = tierId == 1 ? 5 : tierId == 2 ? 6 : 7;
        incrementActiveMission(ps, missionId, 1);

        appendLog(ex, displayName(me) + " xây dựng [" + tier.description() + "] (+" + expGain + " EXP Bang, +" + contribGain + " Cống Hiến)");

        playerRepo.save(me);
        guildRepo.save(guild);
        playerStateRepo.save(ps);
        extraStateRepo.save(ex);

        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_GUILD_BUILD, 1);
        }
        return new GuildActionResultDto(
                "Xây dựng [" + tier.description() + "] thành công! +" + contribGain + " Cống Hiến, +" + expGain + " EXP Bang.",
                toRewardDtos(grant.items()),
                buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildActionResultDto claimActiveMission(int missionId) {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        ActiveMissionDef def = catalog.activeMissions().stream()
                .filter(m -> m.id() == missionId)
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy nhiệm vụ Sôi nổi #" + missionId));
        Map<String, Integer> prog = parseIntMap(ps.getMissionProgressJson());
        List<Integer> claimed = parseIntList(ps.getMissionClaimedJson());
        if (claimed.contains(missionId)) {
            throw new IllegalStateException("Bạn đã nhận điểm Sôi nổi của nhiệm vụ này hôm nay.");
        }
        int cur = prog.getOrDefault(String.valueOf(missionId), 0);
        if (cur < def.targetTimes()) {
            throw new IllegalStateException("Chưa hoàn thành nhiệm vụ [" + def.name() + "] (" + cur + "/" + def.targetTimes() + ").");
        }
        claimed.add(missionId);
        ps.setMissionClaimedJson(writeJson(claimed));
        ps.setActivePoints(ps.getActivePoints() + def.activeReward());
        playerStateRepo.save(ps);

        return new GuildActionResultDto(
                "Nhận +" + def.activeReward() + " điểm Sôi Nổi từ [" + def.name() + "]!",
                List.of(),
                buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildActionResultDto claimActiveLevelReward() {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        int currentLv = catalog.memberActiveLevelForPoints(ps.getActivePoints());
        int nextClaim = ps.getClaimedActiveLevel() + 1;
        if (nextClaim > currentLv) {
            throw new IllegalStateException("Chưa đủ điểm Sôi Nổi để nhận rương cấp " + nextClaim + ".");
        }
        MemberActiveLevelDef def = catalog.memberLevel(nextClaim);
        if (def == null) {
            throw new IllegalStateException("Bạn đã nhận hết 50 mốc cấp Sôi Nổi!");
        }
        List<ItemStack> stacks = new ArrayList<>();
        for (int[] r : def.rewards()) {
            stacks.add(new ItemStack(r[0], r[1]));
            if (r[0] == catalog.contributionItemId()) {
                addMemberContribution(me.getId(), r[1]);
            }
        }
        GrantResult grant = rewardService.grant(me, stacks);
        ps.setClaimedActiveLevel(nextClaim);
        playerRepo.save(me);
        playerStateRepo.save(ps);

        return new GuildActionResultDto(
                "Đã nhận Rương Sôi Nổi Lv." + nextClaim + "!",
                toRewardDtos(grant.items()),
                buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildActionResultDto sendRedEnvelope(int typeId) {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        RedEnvelopeDef def = catalog.redEnvelope(typeId);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy loại Lì xì #" + typeId);
        }
        if (me.getGems() < def.sendCostGems()) {
            throw new IllegalStateException("Không đủ Kim Cương để phát [" + def.name() + "] (cần " + def.sendCostGems() + " KC).");
        }
        me.setGems(me.getGems() - def.sendCostGems());

        // Người phát nhận quà cố định (fixedItemId, fixedItemCount)
        GrantResult grant = rewardService.grant(me, List.of(new ItemStack(def.fixedItemId(), def.fixedItemCount())));

        List<StoredEnvelope> envs = parseEnvelopes(ex.getRedEnvelopesJson());
        StoredEnvelope env = new StoredEnvelope();
        env.id = "RED_" + System.currentTimeMillis() + "_" + rng.nextInt(1000);
        env.typeId = def.typeId();
        env.name = def.name();
        env.senderName = displayName(me);
        env.itemId = def.itemId();
        env.totalAmount = def.itemCount();
        env.remainingAmount = def.itemCount();
        env.minAmount = def.minAmount();
        env.totalSlots = def.issued();
        env.claimedCount = 0;
        env.createdAt = GameTime.nowDateTime().format(TS_FMT);
        envs.add(0, env);
        if (envs.size() > MAX_ENVELOPES) envs = new ArrayList<>(envs.subList(0, MAX_ENVELOPES));
        ex.setRedEnvelopesJson(writeJson(envs));

        ps.setRedSentToday(ps.getRedSentToday() + 1);
        incrementActiveMission(ps, 8, 1); // TAB_GuildActive #8: Phát Lì Xì bất kỳ
        appendLog(ex, displayName(me) + " đã phát [" + def.name() + "] cho toàn Bang!");

        playerRepo.save(me);
        playerStateRepo.save(ps);
        extraStateRepo.save(ex);

        return new GuildActionResultDto(
                "Đã phát [" + def.name() + "] cho Bang Hội!",
                toRewardDtos(grant.items()),
                buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildActionResultDto claimRedEnvelope(String envelopeId) {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        List<StoredEnvelope> envs = parseEnvelopes(ex.getRedEnvelopesJson());
        StoredEnvelope target = envs.stream().filter(e -> e.id.equals(envelopeId)).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bao Lì xì này."));
        List<String> myClaimed = parseStrList(ps.getRedClaimedIdsJson());
        if (myClaimed.contains(envelopeId)) {
            throw new IllegalStateException("Bạn đã nhận bao Lì xì này rồi.");
        }
        if (target.claimedCount >= target.totalSlots || target.remainingAmount <= 0) {
            throw new IllegalStateException("Bao Lì xì này đã hết lượt nhận.");
        }

        int slotsLeft = target.totalSlots - target.claimedCount;
        long amount;
        if (slotsLeft <= 1) {
            amount = target.remainingAmount;
        } else {
            long min = Math.max(1L, Math.min(target.minAmount, target.remainingAmount / slotsLeft));
            long max = Math.max(min, (target.remainingAmount / slotsLeft) * 2);
            long reserve = (long) (slotsLeft - 1) * min;
            max = Math.min(max, Math.max(min, target.remainingAmount - reserve));
            amount = max <= min ? min : min + Math.abs(rng.nextLong()) % (max - min + 1);
        }
        target.claimedCount += 1;
        target.remainingAmount = Math.max(0L, target.remainingAmount - amount);
        myClaimed.add(envelopeId);
        ps.setRedClaimedIdsJson(writeJson(myClaimed));
        ex.setRedEnvelopesJson(writeJson(envs));

        GrantResult grant = rewardService.grant(me, List.of(new ItemStack(target.itemId, amount)));
        playerRepo.save(me);
        playerStateRepo.save(ps);
        extraStateRepo.save(ex);

        return new GuildActionResultDto(
                "Mở [" + target.name + "] nhận " + amount + " " + itemCatalog.name(target.itemId) + "!",
                toRewardDtos(grant.items()),
                buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildActionResultDto boostCopyBuff() {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        if (ex.getCopyBuffLevel() >= MAX_COPY_BUFF_LEVEL) {
            throw new IllegalStateException("Buff PB Guild đã đạt cấp tối đa (" + MAX_COPY_BUFF_LEVEL + ").");
        }
        if (me.getGems() < COPY_BUFF_COST_GEMS) {
            throw new IllegalStateException("Không đủ Kim Cương để tăng Buff PB Guild (cần " + COPY_BUFF_COST_GEMS + " KC).");
        }
        me.setGems(me.getGems() - COPY_BUFF_COST_GEMS);
        ex.setCopyBuffLevel(ex.getCopyBuffLevel() + 1);
        incrementActiveMission(ps, 1, 1); // TAB_GuildActive #1: Tăng buff PB Guild
        appendLog(ex, displayName(me) + " nâng Buff PB Guild lên Lv." + ex.getCopyBuffLevel());

        playerRepo.save(me);
        playerStateRepo.save(ps);
        extraStateRepo.save(ex);

        return new GuildActionResultDto(
                "Tăng Buff PB Guild lên Lv." + ex.getCopyBuffLevel() + " (+5% sát thương/cấp)!",
                List.of(),
                buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildBattleResultDto challengeCopy() {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        if (ps.getCopyAttemptsUsedToday() >= DAILY_COPY_ATTEMPTS) {
            throw new IllegalStateException("Đã hết " + DAILY_COPY_ATTEMPTS + " lượt khiêu chiến PB Guild hôm nay.");
        }
        CopyChapterDef ch = catalog.copyChapter(ex.getCopyChapter());
        ensureCopyBossHp(ex, ch);

        BattleReportDto report = monsterBattle.fight(
                me, ch.spawns(), catalog::monster, catalog::skill,
                ch.chapter(), "GUILD_COPY_" + ch.chapter(),
                "PB Guild • " + ch.name(), ch.fightGround(), true, rng.nextLong()
        );
        if (videoService != null) {
            videoService.recordBattle(me, "GUILD", "PB Guild • " + ch.name(), ch.name(), report);
        }

        long rawDmg = Math.max(1000L, sumPlayerDamage(report));
        long boostedDmg = Math.round(rawDmg * (1.0 + ex.getCopyBuffLevel() * 0.05));
        long remHp = Math.max(0L, ex.getCopyBossRemainingHp() - boostedDmg);
        boolean killed = remHp <= 0 || report.victory();

        ps.setCopyAttemptsUsedToday(ps.getCopyAttemptsUsedToday() + 1);
        ps.setCopyDamageToday(ps.getCopyDamageToday() + boostedDmg);
        incrementActiveMission(ps, 3, 1); // TAB_GuildActive #3: Khiêu chiến PB Guild

        List<ItemStack> stacks = new ArrayList<>();
        if (ch.hitDropId() > 0) stacks.addAll(dropService.roll(ch.hitDropId(), rng));
        if (killed) {
            if (ch.killDropId() > 0) stacks.addAll(dropService.roll(ch.killDropId(), rng));
            int nextCh = Math.min(catalog.maxCopyChapter(), ex.getCopyChapter() + 1);
            appendLog(ex, displayName(me) + " đã hạ gục PB Guild [" + ch.name() + "]! Mở khóa Chương " + nextCh);
            ex.setCopyChapter(nextCh);
            ex.setCopyBossRemainingHp(0L);
            ensureCopyBossHp(ex, catalog.copyChapter(nextCh));
            if (missionService != null) {
                missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_GUILD_BOSS_KILL, 1);
            }
        } else {
            ex.setCopyBossRemainingHp(remHp);
        }

        GrantResult grant = rewardService.grant(me, stacks);
        for (GrantedItem g : grant.items()) {
            if (g.itemId() == catalog.contributionItemId()) {
                addMemberContribution(me.getId(), g.count());
            }
        }
        playerRepo.save(me);
        playerStateRepo.save(ps);
        extraStateRepo.save(ex);

        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_GUILD_BOSS, 1);
        }

        String msg = killed
                ? ("Hạ gục Boss PB Guild " + ch.name() + "! Gây " + boostedDmg + " sát thương.")
                : ("Gây " + boostedDmg + " sát thương lên Boss PB Guild " + ch.name() + ".");
        return new GuildBattleResultDto(msg, boostedDmg, killed, toRewardDtos(grant.items()), report, buildOverview(me, guild, ps, ex));
    }

    @Transactional
    public GuildBattleResultDto challengeGuildBoss() {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        if (ps.getBossAttemptsUsedToday() >= DAILY_BOSS_ATTEMPTS) {
            throw new IllegalStateException("Đã hết " + DAILY_BOSS_ATTEMPTS + " lượt đánh Thủ Lĩnh Guild hôm nay.");
        }
        BossBracketDef bracket = catalog.bossForLevel(me.getPlayerLevel());
        BattleReportDto report = monsterBattle.fight(
                me, bracket.spawns(), catalog::monster, catalog::skill,
                bracket.id(), "GUILD_BOSS_" + bracket.id(),
                "Thủ Lĩnh Guild Bậc " + bracket.id(), bracket.fightGround(), true, rng.nextLong()
        );
        if (videoService != null) {
            videoService.recordBattle(me, "GUILD", "Thủ Lĩnh Guild Bậc " + bracket.id(), "Thủ Lĩnh Guild Bậc " + bracket.id(), report);
        }

        long dmg = Math.max(20000L, sumPlayerDamage(report));
        ps.setBossAttemptsUsedToday(ps.getBossAttemptsUsedToday() + 1);
        ps.setBossDamageToday(ps.getBossDamageToday() + dmg);

        // Thưởng tham chiến Thủ Lĩnh Guild (8007 Cống Hiến + 8028 Mảnh Ấn Ký)
        GrantResult grant = rewardService.grant(me, List.of(
                new ItemStack(catalog.contributionItemId(), 150),
                new ItemStack(8028, 30)
        ));
        addMemberContribution(me.getId(), 150);
        appendLog(ex, displayName(me) + " khiêu chiến Thủ Lĩnh Guild gây " + dmg + " sát thương!");

        playerRepo.save(me);
        playerStateRepo.save(ps);
        extraStateRepo.save(ex);

        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_GUILD_BOSS, 1);
        }
        return new GuildBattleResultDto(
                "Gây " + dmg + " sát thương lên Thủ Lĩnh Guild (Tổng hôm nay: " + ps.getBossDamageToday() + ")!",
                dmg, report.victory(), toRewardDtos(grant.items()), report, buildOverview(me, guild, ps, ex)
        );
    }

    @Transactional
    public GuildActionResultDto claimBossReward(int index) {
        PlayerProfile me = lockMe();
        Guild guild = requirePlayerGuild(me.getId());
        OriginalGuildPlayerState ps = loadPlayerState(me.getId());
        OriginalGuildExtraState ex = loadExtraState(guild.getId());

        BossRewardDef def = catalog.bossReward(index);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy mốc thưởng Thủ Lĩnh #" + index);
        }
        if (ps.getBossDamageToday() < def.damage()) {
            throw new IllegalStateException("Chưa đạt mốc sát thương " + def.damage() + " (hiện " + ps.getBossDamageToday() + ").");
        }
        List<Integer> claimed = parseIntList(ps.getBossRewardClaimedJson());
        if (claimed.contains(index)) {
            throw new IllegalStateException("Bạn đã nhận rương mốc #" + index + " hôm nay rồi.");
        }
        claimed.add(index);
        ps.setBossRewardClaimedJson(writeJson(claimed));

        List<ItemStack> rolled = dropService.roll(def.dropId(), rng);
        if (rolled.isEmpty()) rolled = dropService.preview(def.dropId());
        GrantResult grant = rewardService.grant(me, rolled);

        playerRepo.save(me);
        playerStateRepo.save(ps);

        return new GuildActionResultDto(
                "Đã nhận Rương Thủ Lĩnh mốc #" + index + "!",
                toRewardDtos(grant.items()),
                buildOverview(me, guild, ps, ex)
        );
    }

    /** Cho phép GuildService gọi khi người chơi nâng Kỹ năng Guild hoặc mua ở Tiệm Bang để ghi tiến độ Sôi nổi. */
    public void recordActiveProgress(Long playerId, int missionId, int delta) {
        if (playerId == null || delta <= 0) return;
        OriginalGuildPlayerState ps = loadPlayerState(playerId);
        incrementActiveMission(ps, missionId, delta);
        playerStateRepo.save(ps);
    }

    // ------------------------------------------------------------------ Helpers

    private long sumPlayerDamage(BattleReportDto report) {
        long sum = 0L;
        if (report != null && report.events() != null) {
            for (BattleEventDto ev : report.events()) {
                if (CombatEngineService.isPlayerDamageAgainstEnemy(ev)) {
                    sum += Math.max(0L, ev.amount());
                }
            }
        }
        return sum;
    }

    private PlayerProfile lockMe() {
        Long id = bootstrapService.getOrCreateDefaultPlayer().getId();
        return playerRepo.findByIdForUpdate(id)
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }

    private Guild findPlayerGuild(Long playerId) {
        GuildMember m = memberRepo.findByPlayerId(playerId).orElse(null);
        if (m == null) return null;
        return guildRepo.findById(m.getGuildId()).orElse(null);
    }

    private Guild requirePlayerGuild(Long playerId) {
        Guild g = findPlayerGuild(playerId);
        if (g == null) throw new IllegalStateException("Bạn chưa gia nhập Bang Hội nào.");
        return g;
    }

    private OriginalGuildPlayerState loadPlayerState(Long playerId) {
        LocalDate today = GameTime.today();
        OriginalGuildPlayerState ps = playerStateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalGuildPlayerState created = new OriginalGuildPlayerState();
            created.setPlayerId(playerId);
            created.setDailyDate(today);
            return playerStateRepo.save(created);
        });
        if (!today.equals(ps.getDailyDate())) {
            ps.setDailyDate(today);
            ps.setBuildUsedToday(false);
            ps.setMissionProgressJson("{}");
            ps.setMissionClaimedJson("[]");
            ps.setCopyAttemptsUsedToday(0);
            ps.setCopyDamageToday(0L);
            ps.setBossAttemptsUsedToday(0);
            ps.setBossDamageToday(0L);
            ps.setBossRewardClaimedJson("[]");
            ps.setRedSentToday(0);
            ps.setRedClaimedIdsJson("[]");
            ps = playerStateRepo.save(ps);
        }
        return ps;
    }

    private OriginalGuildExtraState loadExtraState(Long guildId) {
        OriginalGuildExtraState ex = extraStateRepo.findByGuildId(guildId).orElseGet(() -> {
            OriginalGuildExtraState created = new OriginalGuildExtraState();
            created.setGuildId(guildId);
            created.setCopyChapter(1);
            ensureCopyBossHp(created, catalog.copyChapter(1));
            appendLog(created, "Thành lập Bang Hội — chào mừng các thành viên!");
            return extraStateRepo.save(created);
        });
        ensureCopyBossHp(ex, catalog.copyChapter(ex.getCopyChapter()));
        return ex;
    }

    private void ensureCopyBossHp(OriginalGuildExtraState ex, CopyChapterDef ch) {
        if (ch == null) return;
        if (ex.getCopyBossRemainingHp() > 0 && ex.getCopyBossMaxHp() > 0) return;
        long totalHp = 0L;
        for (var sp : ch.spawns()) {
            Monster m = catalog.monster(sp.monsterId());
            if (m != null) totalHp += Math.max(1000L, m.attributes().getOrDefault(2, 50000L));
        }
        if (totalHp <= 0) totalHp = 100000L;
        ex.setCopyBossMaxHp(totalHp);
        ex.setCopyBossRemainingHp(totalHp);
    }

    private void applyGuildExp(Guild guild, long gain) {
        if (gain <= 0) return;
        long total = guild.getExp() + gain;
        int lv = Math.max(1, guild.getLevel());
        while (lv < catalog.guildLevels().size()) {
            GuildLevelDef def = catalog.guildLevel(lv);
            if (def.exp() <= 0 || total < def.exp()) break;
            total -= def.exp();
            lv++;
        }
        guild.setLevel(lv);
        guild.setExp(total);
    }

    private void addMemberContribution(Long playerId, long delta) {
        if (playerId == null || delta <= 0) return;
        memberRepo.findByPlayerId(playerId).ifPresent(m -> {
            m.setGuildCoins(m.getGuildCoins() + delta);
            m.setTotalContribution(m.getTotalContribution() + delta);
            memberRepo.save(m);
        });
    }

    private void incrementActiveMission(OriginalGuildPlayerState ps, int missionId, int delta) {
        Map<String, Integer> prog = parseIntMap(ps.getMissionProgressJson());
        String key = String.valueOf(missionId);
        prog.put(key, prog.getOrDefault(key, 0) + delta);
        ps.setMissionProgressJson(writeJson(prog));
    }

    private void appendLog(OriginalGuildExtraState ex, String text) {
        List<GuildLogDto> logs = parseLogs(ex.getLogsJson());
        logs.add(0, new GuildLogDto(String.valueOf(System.nanoTime()), GameTime.nowDateTime().format(TS_FMT), text));
        if (logs.size() > MAX_LOGS) logs = new ArrayList<>(logs.subList(0, MAX_LOGS));
        ex.setLogsJson(writeJson(logs));
    }

    private OriginalGuildOverviewDto emptyOverview(PlayerProfile me, OriginalGuildPlayerState ps) {
        return new OriginalGuildOverviewDto(
                false, null, "", 0, 0L, 0L, 0,
                getStackCount(me.getId(), catalog.contributionItemId()),
                ps.isBuildUsedToday(), List.of(), null, List.of(), List.of(), null, null, List.of()
        );
    }

    private OriginalGuildOverviewDto buildOverview(
            PlayerProfile me, Guild guild, OriginalGuildPlayerState ps, OriginalGuildExtraState ex) {
        GuildLevelDef gLvDef = catalog.guildLevel(guild.getLevel());
        long contribOwned = getStackCount(me.getId(), catalog.contributionItemId());

        // 3 Build tiers
        List<BuildTierDto> buildDtos = new ArrayList<>();
        for (BuildTierDef b : catalog.builds()) {
            long cGain = 0, eGain = 0;
            for (int[] rw : b.rewards()) {
                if (rw[0] == catalog.contributionItemId()) cGain += rw[1];
                if (rw[0] == catalog.expItemId()) eGain += rw[1];
            }
            buildDtos.add(new BuildTierDto(b.id(), b.description(), b.costItemId(), b.costAmount(), cGain, eGain, ps.isBuildUsedToday()));
        }

        // Active missions & 50 member active levels
        Map<String, Integer> prog = parseIntMap(ps.getMissionProgressJson());
        Set<Integer> claimedM = new HashSet<>(parseIntList(ps.getMissionClaimedJson()));
        List<ActiveMissionDto> missionDtos = new ArrayList<>();
        for (ActiveMissionDef m : catalog.activeMissions()) {
            int p = prog.getOrDefault(String.valueOf(m.id()), 0);
            missionDtos.add(new ActiveMissionDto(
                    m.id(), m.name(), Math.min(p, m.targetTimes()), m.targetTimes(), m.activeReward(),
                    p >= m.targetTimes(), claimedM.contains(m.id())));
        }
        int memLv = catalog.memberActiveLevelForPoints(ps.getActivePoints());
        MemberActiveLevelDef curDef = catalog.memberLevel(memLv);
        MemberActiveLevelDef nextDef = catalog.memberLevel(memLv + 1);
        MemberActiveLevelDef claimDef = catalog.memberLevel(ps.getClaimedActiveLevel() + 1);
        List<RewardItemDto> nextLvRewards = new ArrayList<>();
        if (claimDef != null) {
            for (int[] r : claimDef.rewards()) {
                nextLvRewards.add(toItemDto(r[0], r[1]));
            }
        }
        ActiveOverviewDto activeDto = new ActiveOverviewDto(
                ps.getActivePoints(), memLv, ps.getClaimedActiveLevel(), catalog.memberLevels().size(),
                nextDef != null ? nextDef.lvActive() : ps.getActivePoints(),
                curDef != null ? curDef.bonusAtk() : 0L,
                curDef != null ? curDef.bonusHp() : 0L,
                memLv > ps.getClaimedActiveLevel(),
                nextLvRewards,
                missionDtos
        );

        // Red envelopes
        List<RedTypeDto> redTypes = catalog.redEnvelopes().stream()
                .map(r -> new RedTypeDto(r.typeId(), r.name(), r.issued(), r.itemId(), r.itemCount(),
                        r.sendCostGems(), r.fixedItemId(), r.fixedItemCount()))
                .toList();
        Set<String> myRedClaimed = new HashSet<>(parseStrList(ps.getRedClaimedIdsJson()));
        List<RedEnvelopeEntryDto> envDtos = parseEnvelopes(ex.getRedEnvelopesJson()).stream()
                .map(e -> new RedEnvelopeEntryDto(e.id, e.typeId, e.name, e.senderName, e.itemId,
                        e.totalAmount, e.remainingAmount, e.totalSlots, e.claimedCount,
                        myRedClaimed.contains(e.id), e.createdAt))
                .toList();

        // PB Guild chapter
        CopyChapterDef ch = catalog.copyChapter(ex.getCopyChapter());
        Monster copyMon = ch != null && !ch.spawns().isEmpty() ? catalog.monster(ch.spawns().get(0).monsterId()) : null;
        CopyChapterDto copyDto = ch == null ? null : new CopyChapterDto(
                ch.chapter(), catalog.maxCopyChapter(), ch.name(),
                copyMon != null ? copyMon.name() : ("Boss " + ch.name()),
                copyMon != null ? copyMon.shapeId() : 120001L,
                ex.getCopyBossMaxHp(), ex.getCopyBossRemainingHp(),
                ex.getCopyBuffLevel(), COPY_BUFF_COST_GEMS,
                Math.max(0, DAILY_COPY_ATTEMPTS - ps.getCopyAttemptsUsedToday()), DAILY_COPY_ATTEMPTS,
                ps.getCopyDamageToday(),
                previewDrop(ch.hitDropId()), previewDrop(ch.killDropId())
        );

        // Thủ Lĩnh Guild (10 brackets + first 15 relevant damage milestones around player's damage)
        BossBracketDef bracket = catalog.bossForLevel(me.getPlayerLevel());
        Monster bossMon = !bracket.spawns().isEmpty() ? catalog.monster(bracket.spawns().get(0).monsterId()) : null;
        Set<Integer> bossClaimed = new HashSet<>(parseIntList(ps.getBossRewardClaimedJson()));
        List<BossRewardMilestoneDto> msDtos = new ArrayList<>();
        for (BossRewardDef r : catalog.bossRewards()) {
            msDtos.add(new BossRewardMilestoneDto(
                    r.index(), r.damage(), r.boxType(),
                    ps.getBossDamageToday() >= r.damage(), bossClaimed.contains(r.index()),
                    previewDrop(r.dropId())));
        }
        GuildBossOverviewDto bossDto = new GuildBossOverviewDto(
                bracket.id(),
                bossMon != null ? bossMon.name() : ("Thủ Lĩnh Guild #" + bracket.id()),
                bracket.shapeId(),
                Math.max(0, DAILY_BOSS_ATTEMPTS - ps.getBossAttemptsUsedToday()), DAILY_BOSS_ATTEMPTS,
                ps.getBossDamageToday(),
                msDtos
        );

        return new OriginalGuildOverviewDto(
                true, guild.getId(), guild.getName(), guild.getLevel(), guild.getExp(), gLvDef.exp(),
                gLvDef.memberLimit(), contribOwned, ps.isBuildUsedToday(),
                buildDtos, activeDto, redTypes, envDtos, copyDto, bossDto, parseLogs(ex.getLogsJson())
        );
    }

    private List<RewardItemDto> previewDrop(int dropId) {
        if (dropId <= 0) return List.of();
        List<ItemStack> stacks = dropService.preview(dropId);
        List<RewardItemDto> out = new ArrayList<>(stacks.size());
        for (ItemStack s : stacks) out.add(toItemDto(s.itemId(), s.count()));
        return out;
    }

    private RewardItemDto toItemDto(int itemId, long count) {
        OriginalItemCatalog.Item it = itemCatalog.get(itemId);
        return new RewardItemDto(itemId, it != null ? it.name() : ("#" + itemId),
                it != null ? it.quality() : 1, it != null ? it.icon() : itemId, count);
    }

    private List<RewardItemDto> toRewardDtos(List<GrantedItem> items) {
        List<RewardItemDto> out = new ArrayList<>(items.size());
        for (GrantedItem g : items) out.add(new RewardItemDto(g.itemId(), g.name(), g.quality(), g.icon(), g.count()));
        return out;
    }

    private long getStackCount(Long playerId, int itemId) {
        return stackRepo.findByPlayerIdAndItemId(playerId, itemId).map(OriginalItemStack::getCount).orElse(0L);
    }

    private String displayName(PlayerProfile p) {
        return p.getUsername() != null && !p.getUsername().isBlank() ? p.getUsername() : ("Học Viên #" + p.getId());
    }

    private Map<String, Integer> parseIntMap(String json) {
        if (json == null || json.isBlank()) return new HashMap<>();
        try { return new HashMap<>(mapper.readValue(json, INT_MAP)); } catch (Exception e) { return new HashMap<>(); }
    }

    private List<Integer> parseIntList(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, INT_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private List<String> parseStrList(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, STR_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private List<StoredEnvelope> parseEnvelopes(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, ENV_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private List<GuildLogDto> parseLogs(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, LOG_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private String writeJson(Object obj) {
        try { return mapper.writeValueAsString(obj); } catch (Exception e) { return "[]"; }
    }
}
