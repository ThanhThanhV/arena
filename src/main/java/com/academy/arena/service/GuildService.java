package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.GuildBossBattleReportDto;
import com.academy.arena.dto.GuildOverviewDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.RewardBundleDto;
import com.academy.arena.dto.ShopBuyResultDto;
import com.academy.arena.dto.ShopStateDto;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class GuildService {

    public static final long CREATE_GUILD_GOLD_COST = 3000L;
    public static final long RENAME_GUILD_GEM_COST = 200L;
    public static final int MAX_GUILD_LEVEL = 20;
    public static final int MAX_GUILD_MEMBERS = 30;
    public static final int DAILY_DONATE_LIMIT = 3;
    public static final long GOLD_DONATE_COST = 1000L;
    public static final long GEM_DONATE_COST = 100L;
    public static final int DAILY_BOSS_LIMIT = 2;
    public static final int MAX_TECH_LEVEL = 20;

    private record GuildOfferSpec(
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

    private static final List<GuildOfferSpec> GUILD_OFFERS = List.of(
            new GuildOfferSpec("GUILD_SHARD_CHEST", "Rương Chọn 25 Mảnh", "📦", "Chọn 1 tướng đang có để nhận +25 Mảnh", 120L, 0, 0L, InventoryItemCode.SHARD_SELECTOR_25, 1),
            new GuildOfferSpec("GUILD_GEAR_CHEST", "Rương Trang Bị Lam/Tím", "🎁", "Mở trong Túi Đồ nhận đồ Lam hoặc Tím", 160L, 0, 0L, InventoryItemCode.GEAR_CHEST_BLUE, 1),
            new GuildOfferSpec("GUILD_STONES_150", "150 Đá Tiến Bậc", "🔮", "Nguyên liệu Đột Phá anh hùng", 100L, 0, 150L, null, 0),
            new GuildOfferSpec("GUILD_TICKET_2", "2 Vé Chiêu Mộ", "🎫", "Đổi Xu Bang Hội lấy lượt quay", 180L, 2, 0L, null, 0)
    );

    private static final Map<String, GuildOfferSpec> GUILD_OFFER_MAP = GUILD_OFFERS.stream()
            .collect(Collectors.toMap(GuildOfferSpec::code, Function.identity()));

    private static final List<String> BOSS_TEMPLATE_CODES = List.of("DEM_MORVUS", "DEM_VEX", "DEM_NYX");

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final GuildRepository guildRepo;
    private final GuildMemberRepository memberRepo;
    private final GuildTechRepository techRepo;
    private final InventoryService inventoryService;
    private final GameCatalog catalog;
    private final CombatEngineService combatEngine;
    private final CombatTeamBuilderService teamBuilder;
    private final QuestService questService;

    private OriginalMissionService missionService;
    private OriginalMailService mailService;
    private OriginalGuildService originalGuildService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setMailService(OriginalMailService mailService) {
        this.mailService = mailService;
    }

    @Autowired(required = false)
    public void setOriginalGuildService(@org.springframework.context.annotation.Lazy OriginalGuildService originalGuildService) {
        this.originalGuildService = originalGuildService;
    }

    public GuildService(PlayerBootstrapService bootstrapService,
                        PlayerProfileRepository playerRepo,
                        GuildRepository guildRepo,
                        GuildMemberRepository memberRepo,
                        GuildTechRepository techRepo,
                        InventoryService inventoryService,
                        GameCatalog catalog,
                        CombatEngineService combatEngine,
                        CombatTeamBuilderService teamBuilder,
                        QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.guildRepo = guildRepo;
        this.memberRepo = memberRepo;
        this.techRepo = techRepo;
        this.inventoryService = inventoryService;
        this.catalog = catalog;
        this.combatEngine = combatEngine;
        this.teamBuilder = teamBuilder;
        this.questService = questService;
    }

    @Transactional
    public GuildOverviewDto getOverview() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        seedNpcGuildsIfEmpty();
        GuildMember member = getOrCreateMember(profile.getId());

        Guild currentGuild = member.getGuildId() == null ? null : guildRepo.findById(member.getGuildId()).orElse(null);
        if (member.getGuildId() != null && currentGuild == null) {
            member.setGuildId(null);
            member.setRoleTitle("Tự Do");
            memberRepo.save(member);
        }

        List<GuildOverviewDto.GuildInfoDto> directory = guildRepo.findAllByOrderByLevelDescExpDescIdAsc().stream()
                .map(g -> toGuildInfoDto(g, currentGuild != null && g.getId().equals(currentGuild.getId())))
                .toList();

        GuildOverviewDto.GuildInfoDto currentDto = currentGuild == null ? null : toGuildInfoDto(currentGuild, true);
        GuildOverviewDto.MemberStatusDto memberDto = new GuildOverviewDto.MemberStatusDto(
                member.getRoleTitle(),
                member.getTotalContribution(),
                member.isCheckedInToday(),
                member.getDonationsUsedToday(),
                DAILY_DONATE_LIMIT,
                GOLD_DONATE_COST,
                GEM_DONATE_COST,
                member.getBossAttemptsUsedToday(),
                DAILY_BOSS_LIMIT
        );

        Map<HeroRole, Integer> techLevels = teamBuilder.loadGuildTechLevels(profile.getId());
        List<GuildOverviewDto.TechStatusDto> techs = new ArrayList<>();
        for (HeroRole role : HeroRole.values()) {
            int lv = techLevels.getOrDefault(role, 0);
            long cost = lv >= MAX_TECH_LEVEL ? 0L : getTechUpgradeCost(lv);
            techs.add(new GuildOverviewDto.TechStatusDto(
                    role,
                    role.getDisplayName(),
                    role.getIcon(),
                    lv,
                    MAX_TECH_LEVEL,
                    cost,
                    describeTechBonus(role, lv),
                    lv < MAX_TECH_LEVEL && member.getGuildCoins() >= cost
            ));
        }

        Set<String> purchased = parsePurchased(member.getShopPurchasedCodes());
        List<ShopStateDto.ShopOfferDto> offers = GUILD_OFFERS.stream()
                .map(o -> new ShopStateDto.ShopOfferDto(
                        o.code(), o.name(), o.icon(), o.description(),
                        "Xu Bang Hội", "🏅", o.priceCoins(), purchased.contains(o.code()), 0, 1
                ))
                .toList();

        return new GuildOverviewDto(
                currentGuild != null,
                CREATE_GUILD_GOLD_COST,
                member.getGuildCoins(),
                currentDto,
                memberDto,
                directory,
                techs,
                offers,
                shopExtras == null ? 0 : shopExtras.guildRefreshes(member.getPlayerId()),
                OriginalShopExtrasService.REFRESH_LIMIT,
                OriginalShopExtrasService.REFRESH_COST
        );
    }

    @Transactional
    public GuildOverviewDto createGuild(String name, String bannerIcon, String notice) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        seedNpcGuildsIfEmpty();
        GuildMember member = getOrCreateMember(profile.getId());
        if (member.getGuildId() != null) {
            throw new IllegalStateException("Bạn đang ở trong một Bang Hội. Hãy rời Bang trước khi lập Bang mới.");
        }

        String trimmedName = name == null ? "" : name.trim();
        if (trimmedName.length() < 2 || trimmedName.length() > 30) {
            throw new IllegalArgumentException("Tên Bang Hội phải từ 2 đến 30 ký tự.");
        }
        if (guildRepo.findByNameIgnoreCase(trimmedName).isPresent()) {
            throw new IllegalStateException("Tên Bang Hội \"" + trimmedName + "\" đã tồn tại.");
        }
        if (profile.getGold() < CREATE_GUILD_GOLD_COST) {
            throw new IllegalStateException("Cần " + CREATE_GUILD_GOLD_COST + " Vàng để thành lập Bang Hội.");
        }

        profile.setGold(profile.getGold() - CREATE_GUILD_GOLD_COST);
        playerRepo.save(profile);

        String safeIcon = truncateCodePoints((bannerIcon == null || bannerIcon.isBlank()) ? "⚔️" : bannerIcon.trim(), 4);
        String safeNotice = truncateCodePoints(
                (notice == null || notice.isBlank())
                        ? "Đoàn kết là sức mạnh — Cùng chinh phục Học Viện!"
                        : notice.trim(),
                180
        );

        Guild guild = new Guild();
        guild.setName(trimmedName);
        guild.setBannerIcon(safeIcon);
        guild.setNotice(safeNotice);
        guild.setLevel(1);
        guild.setExp(0L);
        guild.setMemberCount(1);
        guild.setBossStage(1);
        long maxHp = getGuildBossMaxHp(1);
        guild.setBossMaxHp(maxHp);
        guild.setBossCurrentHp(maxHp);
        guild.setNpc(false);
        guild = guildRepo.save(guild);

        member.setGuildId(guild.getId());
        member.setRoleTitle("Hội Trưởng");
        memberRepo.save(member);
        if (mailService != null) {
            mailService.sendSystemMail(profile.getId(), 1, List.of(guild.getName()), List.of());
        }

        return getOverview();
    }

    @Transactional
    public GuildOverviewDto joinGuild(Long guildId) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        seedNpcGuildsIfEmpty();
        GuildMember member = getOrCreateMember(profile.getId());
        if (member.getGuildId() != null) {
            throw new IllegalStateException("Bạn đã gia nhập một Bang Hội rồi.");
        }

        Guild guild = guildRepo.findByIdForUpdate(guildId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Bang Hội #" + guildId));
        if (guild.getMemberCount() >= MAX_GUILD_MEMBERS) {
            throw new IllegalStateException("Bang Hội đã đủ thành viên (" + MAX_GUILD_MEMBERS + "/" + MAX_GUILD_MEMBERS + ").");
        }

        guild.setMemberCount(guild.getMemberCount() + 1);
        guildRepo.save(guild);

        member.setGuildId(guild.getId());
        member.setRoleTitle("Thành Viên");
        memberRepo.save(member);
        if (mailService != null) {
            mailService.sendSystemMail(profile.getId(), 1, List.of(guild.getName()), List.of());
        }

        return getOverview();
    }

    @Transactional
    public GuildOverviewDto leaveGuild() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        if (member.getGuildId() == null) {
            throw new IllegalStateException("Bạn chưa gia nhập Bang Hội nào.");
        }

        Guild guild = guildRepo.findByIdForUpdate(member.getGuildId()).orElse(null);
        boolean wasLeader = "Hội Trưởng".equals(member.getRoleTitle());
        if (guild != null) {
            int remaining = Math.max(0, guild.getMemberCount() - 1);
            if (!guild.isNpc() && remaining <= 0) {
                guildRepo.delete(guild);
            } else {
                guild.setMemberCount(remaining);
                guildRepo.save(guild);
                if (!guild.isNpc() && wasLeader) {
                    memberRepo.findFirstByGuildIdAndPlayerIdNotOrderByIdAsc(guild.getId(), profile.getId())
                            .ifPresent(successor -> {
                                successor.setRoleTitle("Hội Trưởng");
                                memberRepo.save(successor);
                            });
                }
            }
        }

        member.setGuildId(null);
        member.setRoleTitle("Tự Do");
        memberRepo.save(member);
        return getOverview();
    }

    @Transactional
    public ShopBuyResultDto checkIn() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        Guild guild = requirePlayerGuildForUpdate(member);
        if (member.isCheckedInToday()) {
            throw new IllegalStateException("Bạn đã Điểm Danh Bang Hội hôm nay rồi.");
        }

        long coinsGain = 60L;
        long contribGain = 80L;
        long expGain = 100L;

        member.setCheckedInToday(true);
        member.setGuildCoins(member.getGuildCoins() + coinsGain);
        member.setTotalContribution(member.getTotalContribution() + contribGain);
        memberRepo.save(member);

        addGuildExp(guild, expGain);
        guildRepo.save(guild);
        questService.recordGuildAction(profile.getId(), false);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_GUILD_BUILD, 1);
        }

        return new ShopBuyResultDto(
                "Điểm danh Bang thành công! +" + coinsGain + " Xu Bang, +" + expGain + " EXP Bang.",
                "GUILD_CHECKIN"
        );
    }

    @Transactional
    public ShopBuyResultDto donate(String type) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        Guild guild = requirePlayerGuildForUpdate(member);
        if (member.getDonationsUsedToday() >= DAILY_DONATE_LIMIT) {
            throw new IllegalStateException("Bạn đã hết lượt Cống Hiến hôm nay (" + DAILY_DONATE_LIMIT + "/" + DAILY_DONATE_LIMIT + ").");
        }

        String normalized = type == null ? "" : type.trim().toUpperCase();
        long coinsGain;
        long contribGain;
        long expGain;
        if ("GOLD".equals(normalized)) {
            if (profile.getGold() < GOLD_DONATE_COST) {
                throw new IllegalStateException("Không đủ Vàng để cống hiến (cần " + GOLD_DONATE_COST + ").");
            }
            profile.setGold(profile.getGold() - GOLD_DONATE_COST);
            coinsGain = 80L;
            contribGain = 100L;
            expGain = 120L;
        } else if ("GEMS".equals(normalized)) {
            if (profile.getGems() < GEM_DONATE_COST) {
                throw new IllegalStateException("Không đủ Kim Cương để cống hiến (cần " + GEM_DONATE_COST + ").");
            }
            profile.setGems(profile.getGems() - GEM_DONATE_COST);
            coinsGain = 150L;
            contribGain = 200L;
            expGain = 250L;
        } else {
            throw new IllegalArgumentException("Loại cống hiến không hợp lệ (GOLD hoặc GEMS).");
        }

        playerRepo.save(profile);
        member.setDonationsUsedToday(member.getDonationsUsedToday() + 1);
        member.setGuildCoins(member.getGuildCoins() + coinsGain);
        member.setTotalContribution(member.getTotalContribution() + contribGain);
        memberRepo.save(member);

        addGuildExp(guild, expGain);
        guildRepo.save(guild);
        questService.recordGuildAction(profile.getId(), false);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_GUILD_BUILD, 1);
        }

        return new ShopBuyResultDto(
                "Cống hiến thành công! +" + coinsGain + " Xu Bang, +" + expGain + " EXP Bang.",
                "GUILD_DONATE_" + normalized
        );
    }

    @Transactional
    public GuildBossBattleReportDto battleGuildBoss() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        Guild guild = requirePlayerGuildForUpdate(member);

        if (member.getBossAttemptsUsedToday() >= DAILY_BOSS_LIMIT) {
            throw new IllegalStateException("Bạn đã hết lượt đánh Boss Bang hôm nay (" + DAILY_BOSS_LIMIT + "/" + DAILY_BOSS_LIMIT + ").");
        }

        CombatTeamBuilderService.TeamBuild playerTeam = teamBuilder.buildActiveFormationTeam(profile);
        int stage = guild.getBossStage();
        String bossCode = BOSS_TEMPLATE_CODES.get((stage - 1) % BOSS_TEMPLATE_CODES.size());
        HeroTemplate bossTpl = catalog.getHero(bossCode);

        long currentHpLong = Math.max(1L, guild.getBossCurrentHp());
        long bossAtk = 460L + (stage - 1L) * 90L;
        long bossDef = 220L + (stage - 1L) * 45L;
        HeroStatsDto bossStats = new HeroStatsDto(currentHpLong, bossAtk, bossDef, 105 + stage * 2, 0.10, currentHpLong / 10L);
        CombatUnit bossUnit = new CombatUnit("E_1", false, 1, bossTpl, 25 + stage * 5, 6, true, bossStats);

        FactionAuraDto bossAura = new FactionAuraDto("Boss Bang Hội Cấp " + stage, "Thủ Lĩnh Liên Minh", 0, 0, 0);
        BattleReportDto sim = combatEngine.simulate(
                200 + stage,
                "GB-" + stage,
                "Boss Bang Cấp " + stage + ": " + bossTpl.name(),
                "celestial_ruins",
                playerTeam.units(),
                List.of(bossUnit),
                playerTeam.aura(),
                bossAura,
                System.nanoTime() ^ ((long) stage * 313L),
                playerTeam.artifactSpec(),
                playerTeam.duelDiskSpec(),
                playerTeam.supportSpec()
        );

        long rawDamage = 0L;
        for (BattleEventDto ev : sim.events()) {
            if (CombatEngineService.isPlayerDamageAgainstEnemy(ev)) {
                rawDamage += ev.amount();
            }
        }
        long damageDealt = Math.min(currentHpLong, rawDamage);
        long hpRemaining = Math.max(0L, currentHpLong - damageDealt);
        boolean defeated = hpRemaining <= 0L;

        long coinsGain = 80L + Math.min(60L, damageDealt / 2000L);
        long gemsGain = 0L;
        long guildExpGain = 50L;

        if (defeated) {
            coinsGain += 150L;
            gemsGain = 150L;
            guildExpGain += 300L;
            int nextStage = stage + 1;
            long nextMaxHp = getGuildBossMaxHp(nextStage);
            guild.setBossStage(nextStage);
            guild.setBossMaxHp(nextMaxHp);
            guild.setBossCurrentHp(nextMaxHp);
            hpRemaining = nextMaxHp;
        } else {
            guild.setBossCurrentHp(hpRemaining);
        }

        addGuildExp(guild, guildExpGain);
        guildRepo.save(guild);

        member.setBossAttemptsUsedToday(member.getBossAttemptsUsedToday() + 1);
        member.setGuildCoins(member.getGuildCoins() + coinsGain);
        member.setTotalContribution(member.getTotalContribution() + damageDealt / 100L + 50L);
        memberRepo.save(member);

        long goldGain = 2000L;
        long expGain = 1200L;
        profile.setGold(profile.getGold() + goldGain);
        profile.setHeroExp(profile.getHeroExp() + expGain);
        if (gemsGain > 0L) {
            profile.setGems(profile.getGems() + gemsGain);
        }
        playerRepo.save(profile);
        questService.recordGuildAction(profile.getId(), true);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_GUILD_BOSS, 1);
            if (defeated) {
                missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_GUILD_BOSS_KILL, 1);
            }
        }

        String note = defeated
                ? "💥 HẠ GỤC BOSS BANG! +150 Xu Bang thưởng kết liễu & +150 💎!"
                : "🏅 +" + coinsGain + " Xu Bang Hội (" + String.format("%,d", damageDealt) + " ST)";
        RewardBundleDto rewards = new RewardBundleDto(goldGain, expGain, 0L, gemsGain, 0, defeated, null, note);
        BattleReportDto reportWithRewards = sim.withRewards(rewards);

        return new GuildBossBattleReportDto(
                reportWithRewards,
                stage,
                damageDealt,
                defeated,
                hpRemaining,
                guild.getBossMaxHp(),
                coinsGain
        );
    }

    @Transactional
    public GuildOverviewDto upgradeTech(HeroRole role) {
        if (role == null) {
            throw new IllegalArgumentException("Vai trò anh hùng không hợp lệ.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        requirePlayerGuild(member);
        GuildTech tech = techRepo.findByPlayerIdAndHeroRole(profile.getId(), role)
                .orElseGet(() -> new GuildTech(profile.getId(), role, 0));

        if (tech.getLevel() >= MAX_TECH_LEVEL) {
            throw new IllegalStateException("Kỹ năng Bang " + role.getDisplayName() + " đã đạt cấp tối đa (" + MAX_TECH_LEVEL + ").");
        }

        long cost = getTechUpgradeCost(tech.getLevel());
        if (member.getGuildCoins() < cost) {
            throw new IllegalStateException("Không đủ Xu Bang Hội (cần " + cost + " 🏅).");
        }

        member.setGuildCoins(member.getGuildCoins() - cost);
        memberRepo.save(member);

        tech.setLevel(tech.getLevel() + 1);
        techRepo.save(tech);
        if (originalGuildService != null) {
            originalGuildService.recordActiveProgress(profile.getId(), 2, 1);
        }

        return getOverview();
    }

    @Transactional
    public GuildOverviewDto updateNotice(String notice) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        Guild guild = requirePlayerGuildForUpdate(member);
        if (!"Hội Trưởng".equals(member.getRoleTitle()) && !"Phó Hội Trưởng".equals(member.getRoleTitle())) {
            throw new IllegalStateException("Chỉ Hội Trưởng hoặc Phó Hội Trưởng mới được sửa thông báo Bang.");
        }
        String trimmed = notice == null ? "" : notice.trim();
        if (trimmed.isEmpty()) {
            throw new IllegalArgumentException("Thông báo Bang Hội không được để trống.");
        }
        guild.setNotice(truncateCodePoints(trimmed, 180));
        guildRepo.save(guild);
        return getOverview();
    }

    @Transactional
    public GuildOverviewDto renameGuild(String newName) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        Guild guild = requirePlayerGuildForUpdate(member);
        if (!"Hội Trưởng".equals(member.getRoleTitle())) {
            throw new IllegalStateException("Chỉ Hội Trưởng mới được đổi tên Bang Hội.");
        }
        String trimmed = newName == null ? "" : newName.trim();
        if (trimmed.length() < 2 || trimmed.length() > 30) {
            throw new IllegalArgumentException("Tên Bang Hội phải từ 2 đến 30 ký tự.");
        }
        if (trimmed.equalsIgnoreCase(guild.getName())) {
            throw new IllegalArgumentException("Tên Bang Hội mới phải khác tên hiện tại.");
        }
        if (guildRepo.findByNameIgnoreCase(trimmed).isPresent()) {
            throw new IllegalStateException("Tên Bang Hội \"" + trimmed + "\" đã tồn tại.");
        }
        if (profile.getGems() < RENAME_GUILD_GEM_COST) {
            throw new IllegalStateException("Cần " + RENAME_GUILD_GEM_COST + " Kim Cương để đổi tên Bang Hội.");
        }
        profile.setGems(profile.getGems() - RENAME_GUILD_GEM_COST);
        playerRepo.save(profile);
        guild.setName(trimmed);
        guildRepo.save(guild);
        return getOverview();
    }

    @Transactional
    public GuildOverviewDto resetTech() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        requirePlayerGuild(member);
        List<GuildTech> list = techRepo.findByPlayerId(profile.getId());
        long refund = 0L;
        for (GuildTech tech : list) {
            int lv = Math.max(0, tech.getLevel());
            for (int i = 0; i < lv; i++) {
                refund += getTechUpgradeCost(i);
            }
            if (lv > 0) {
                tech.setLevel(0);
                techRepo.save(tech);
            }
        }
        if (refund <= 0L) {
            throw new IllegalStateException("Chưa có cấp kỹ năng Bang nào để đặt lại.");
        }
        member.setGuildCoins(member.getGuildCoins() + refund);
        memberRepo.save(member);
        return getOverview();
    }

    private OriginalShopExtrasService shopExtras;

    @Autowired(required = false)
    public void setShopExtras(OriginalShopExtrasService shopExtras) { this.shopExtras = shopExtras; }

    /** Làm mới Tiệm Xu Bang: các gói đã đổi trong ngày đổi lại được. */
    @Transactional
    public GuildOverviewDto refreshShop() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        requirePlayerGuild(member);
        shopExtras.payGuildRefresh(profile);
        member.setShopPurchasedCodes("");
        memberRepo.save(member);
        return getOverview();
    }

    @Transactional
    public ShopBuyResultDto buyShopOffer(String offerCode) {
        GuildOfferSpec offer = GUILD_OFFER_MAP.get(offerCode);
        if (offer == null) {
            throw new IllegalArgumentException("Gói Shop Bang Hội không tồn tại: " + offerCode);
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GuildMember member = getOrCreateMember(profile.getId());
        requirePlayerGuild(member);
        Set<String> purchased = parsePurchased(member.getShopPurchasedCodes());
        if (purchased.contains(offer.code())) {
            throw new IllegalStateException("Bạn đã mua gói này trong ngày hôm nay rồi.");
        }
        if (member.getGuildCoins() < offer.priceCoins()) {
            throw new IllegalStateException("Không đủ Xu Bang Hội (cần " + offer.priceCoins() + " 🏅).");
        }

        member.setGuildCoins(member.getGuildCoins() - offer.priceCoins());
        purchased.add(offer.code());
        member.setShopPurchasedCodes(String.join(",", purchased));
        memberRepo.save(member);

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
        if (originalGuildService != null) {
            originalGuildService.recordActiveProgress(profile.getId(), 4, 1);
        }

        return new ShopBuyResultDto("Đã đổi thành công: " + offer.name(), offer.code());
    }

    private void seedNpcGuildsIfEmpty() {
        // Use the lowest-ID profile as a stable database-backed mutex so different
        // players cannot seed the NPC guild directory concurrently on separate nodes.
        playerRepo.findLowestIdForUpdate()
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ khóa khởi tạo Bang Hội."));
        if (guildRepo.count() > 0) {
            return;
        }
        Guild g1 = new Guild();
        g1.setName("Học Viện Ánh Dương");
        g1.setBannerIcon("☀️");
        g1.setNotice("Chào mừng tân binh! Điểm danh & đánh Boss mỗi ngày.");
        g1.setLevel(2);
        g1.setExp(240L);
        g1.setMemberCount(14);
        g1.setBossStage(1);
        g1.setBossMaxHp(getGuildBossMaxHp(1));
        g1.setBossCurrentHp(195_000L);
        g1.setNpc(true);
        guildRepo.save(g1);

        Guild g2 = new Guild();
        g2.setName("Bạch Hổ Chiến Đoàn");
        g2.setBannerIcon("🐯");
        g2.setNotice("Chinh phục Boss Bang cấp cao — Săn trang bị Tím!");
        g2.setLevel(3);
        g2.setExp(520L);
        g2.setMemberCount(22);
        g2.setBossStage(2);
        g2.setBossMaxHp(getGuildBossMaxHp(2));
        g2.setBossCurrentHp(360_000L);
        g2.setNpc(true);
        guildRepo.save(g2);
    }

    private GuildMember getOrCreateMember(Long playerId) {
        LocalDate today = GameTime.today();
        GuildMember member = memberRepo.findByPlayerId(playerId).orElseGet(() -> {
            GuildMember created = new GuildMember();
            created.setPlayerId(playerId);
            created.setGuildId(null);
            created.setRoleTitle("Tự Do");
            created.setGuildCoins(bootstrapService.getStarterGuildCoins());
            created.setTotalContribution(0L);
            created.setDailyResetDate(today);
            created.setCheckedInToday(false);
            created.setDonationsUsedToday(0);
            created.setBossAttemptsUsedToday(0);
            created.setShopPurchasedCodes("");
            return memberRepo.save(created);
        });
        if (!today.equals(member.getDailyResetDate())) {
            member.setDailyResetDate(today);
            member.setCheckedInToday(false);
            member.setDonationsUsedToday(0);
            member.setBossAttemptsUsedToday(0);
            member.setShopPurchasedCodes("");
            member = memberRepo.save(member);
        }
        return member;
    }

    private Guild requirePlayerGuild(GuildMember member) {
        if (member.getGuildId() == null) {
            throw new IllegalStateException("Bạn chưa gia nhập Bang Hội nào!");
        }
        return guildRepo.findById(member.getGuildId())
                .orElseThrow(() -> new IllegalStateException("Bang Hội hiện tại không còn tồn tại."));
    }

    private Guild requirePlayerGuildForUpdate(GuildMember member) {
        if (member.getGuildId() == null) {
            throw new IllegalStateException("Bạn chưa gia nhập Bang Hội nào!");
        }
        return guildRepo.findByIdForUpdate(member.getGuildId())
                .orElseThrow(() -> new IllegalStateException("Bang Hội hiện tại không còn tồn tại."));
    }

    private void addGuildExp(Guild guild, long deltaExp) {
        guild.setExp(guild.getExp() + deltaExp);
        while (guild.getLevel() < MAX_GUILD_LEVEL) {
            long needed = getNextLevelExp(guild.getLevel());
            if (guild.getExp() >= needed) {
                guild.setExp(guild.getExp() - needed);
                guild.setLevel(guild.getLevel() + 1);
            } else {
                break;
            }
        }
    }

    private long getNextLevelExp(int level) {
        return (long) level * 500L;
    }

    private long getGuildBossMaxHp(int bossStage) {
        return 250_000L + (long) (Math.max(1, bossStage) - 1) * 150_000L;
    }

    private long getTechUpgradeCost(int currentLevel) {
        return 60L + (long) currentLevel * 40L;
    }

    private String describeTechBonus(HeroRole role, int level) {
        return switch (role) {
            case TANK -> String.format("+%d%% HP, +%d%% Thủ", level * 2, level * 2);
            case DPS -> String.format("+%d%% Công, +%.1f%% Bạo Kích", level * 2, level * 0.5);
            case CONTROL -> String.format("+%.1f%% HP, +%.1f%% Công, +%d Tốc", level * 1.5, level * 1.5, level);
            case SUPPORT -> String.format("+%d%% HP, +%.1f%% Công, +%d Tốc", level * 2, level * 1.5, level);
        };
    }

    private GuildOverviewDto.GuildInfoDto toGuildInfoDto(Guild g, boolean joined) {
        return new GuildOverviewDto.GuildInfoDto(
                g.getId(),
                g.getName(),
                g.getBannerIcon(),
                g.getNotice(),
                g.getLevel(),
                g.getExp(),
                getNextLevelExp(g.getLevel()),
                g.getMemberCount(),
                MAX_GUILD_MEMBERS,
                g.getBossStage(),
                g.getBossCurrentHp(),
                g.getBossMaxHp(),
                g.isNpc(),
                joined
        );
    }

    private String truncateCodePoints(String value, int maxCodePoints) {
        if (value == null || value.codePointCount(0, value.length()) <= maxCodePoints) {
            return value;
        }
        int endIndex = value.offsetByCodePoints(0, maxCodePoints);
        return value.substring(0, endIndex);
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
