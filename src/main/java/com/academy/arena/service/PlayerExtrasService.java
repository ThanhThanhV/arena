package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalRoleCosmeticCatalog;
import com.academy.arena.domain.catalog.OriginalRoleCosmeticCatalog.HeadFrameDef;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.Epic13BDtos.ClientConfigDto;
import com.academy.arena.dto.Epic13BDtos.HeadFrameDto;
import com.academy.arena.dto.Epic13BDtos.HeroShowcaseDto;
import com.academy.arena.dto.Epic13BDtos.MailDto;
import com.academy.arena.dto.Epic13BDtos.MailboxDto;
import com.academy.arena.dto.Epic13BDtos.MainQuestDto;
import com.academy.arena.dto.Epic13BDtos.OnlineRewardDto;
import com.academy.arena.dto.Epic13BDtos.OnlineTierDto;
import com.academy.arena.dto.Epic13BDtos.ProfileCardDto;
import com.academy.arena.dto.Epic13BDtos.TitleDto;
import com.academy.arena.dto.Epic13BDtos.UnlockDto;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import java.util.function.BiConsumer;
import java.util.function.ToLongFunction;

/**
 * Epic 13 phần B (BL-63) — các tính năng "khung" của bản gốc:
 * thưởng online theo thời gian, Nhiệm vụ chính (chuỗi), Hộp thư hệ thống, thẻ Thông tin cá nhân (tôn hiệu, đội hình hiển thị),
 * cấu hình client (mở khóa tính năng theo cấp; test-mode mở hết).
 * Mọi trạng thái lưu trong PlayerProfile.
 */
@Service
public class PlayerExtrasService {

    // ---------------- Thưởng online ----------------
    private record OnlineTier(int minutes, String label, BiConsumer<PlayerProfile, PlayerExtrasService> apply) {
    }

    private static final List<OnlineTier> ONLINE_TIERS = List.of(
            new OnlineTier(5, "🪙 20K Vàng", (p, s) -> p.setGold(p.getGold() + 20_000L)),
            new OnlineTier(15, "💎 50 Kim Cương", (p, s) -> p.setGems(p.getGems() + 50L)),
            new OnlineTier(30, "🧧 2 Vé Tầm Bảo", (p, s) -> p.setTreasureNormalTickets(p.getTreasureNormalTickets() + 2)),
            new OnlineTier(60, "🔹 1 Bảo Thạch Ma Lực", (p, s) -> p.setMagicCrystals(p.getMagicCrystals() + 1)),
            new OnlineTier(120, "💎 100 KC + 🎫 1 Vé Chiêu Mộ", (p, s) -> {
                p.setGems(p.getGems() + 100L);
                p.setSummonTickets(p.getSummonTickets() + 1);
            })
    );
    private static final long MAX_BEAT_GAP_SECONDS = 150L;

    // ---------------- Nhiệm vụ chính ----------------
    private enum Kind { STAGE, HERO_LEVEL, HERO_COUNT, HERO_STARS }

    private record MainQuest(String title, String desc, Kind kind, long target, String rewardLabel,
                             BiConsumer<PlayerProfile, PlayerExtrasService> apply) {
    }

    private static final List<MainQuest> MAIN_QUESTS = List.of(
            new MainQuest("Bước chân đầu tiên", "Vượt ải 1-1", Kind.STAGE, 1, "🪙 10K Vàng", (p, s) -> p.setGold(p.getGold() + 10_000L)),
            new MainQuest("Rèn luyện", "Nâng 1 tướng lên Lv.10", Kind.HERO_LEVEL, 10, "📘 10K EXP", (p, s) -> p.setHeroExp(p.getHeroExp() + 10_000L)),
            new MainQuest("Chiêu mộ đồng đội", "Sở hữu 6 tướng", Kind.HERO_COUNT, 6, "🎫 2 Vé Chiêu Mộ", (p, s) -> p.setSummonTickets(p.getSummonTickets() + 2)),
            new MainQuest("Tiến vào học viện", "Vượt ải 1-3", Kind.STAGE, 3, "💎 100 Kim Cương", (p, s) -> p.setGems(p.getGems() + 100L)),
            new MainQuest("Hạ gục thủ lĩnh", "Vượt ải 1-5 (Boss)", Kind.STAGE, 5, "🔮 150 Đá Tiến Bậc", (p, s) -> p.setBreakthroughStones(p.getBreakthroughStones() + 150L)),
            new MainQuest("Học viên chăm chỉ", "Nâng 1 tướng lên Lv.30", Kind.HERO_LEVEL, 30, "🧧 3 Vé Tầm Bảo", (p, s) -> p.setTreasureNormalTickets(p.getTreasureNormalTickets() + 3)),
            new MainQuest("Đội hình hoàn chỉnh", "Sở hữu 10 tướng", Kind.HERO_COUNT, 10, "🔹 2 Bảo Thạch Ma Lực", (p, s) -> p.setMagicCrystals(p.getMagicCrystals() + 2)),
            new MainQuest("Chương mới", "Vượt ải 2-5 (Boss)", Kind.STAGE, 10, "💎 200 Kim Cương", (p, s) -> p.setGems(p.getGems() + 200L)),
            new MainQuest("Thức tỉnh sức mạnh", "Có 1 tướng đạt 6★", Kind.HERO_STARS, 6, "🌀 2 Lệnh Xuyên Không", (p, s) -> p.setTransmuteOrders(p.getTransmuteOrders() + 2)),
            new MainQuest("Bá Vương Học Viện", "Vượt toàn bộ 15 ải", Kind.STAGE, 15, "💎 500 KC + 🃏 100 Thẻ Anh Hùng", (p, s) -> {
                p.setGems(p.getGems() + 500L);
                p.setHeroCards(p.getHeroCards() + 100);
            })
    );

    // ---------------- Hộp thư hệ thống ----------------
    private record Mail(String id, String title, String body, String attachmentLabel,
                        BiConsumer<PlayerProfile, PlayerExtrasService> apply) {
    }

    private static final List<Mail> MAILS = List.of(
            new Mail("WELCOME", "Chào mừng tân học viên!", "Chào mừng bạn đến với Học Viện. Đây là quà nhập học, chúc bạn sớm trở thành Bá Vương!",
                    "💎 500 KC • 🎫 5 Vé Chiêu Mộ", (p, s) -> {
                        p.setGems(p.getGems() + 500L);
                        p.setSummonTickets(p.getSummonTickets() + 5);
                    }),
            new Mail("NEW_FEATURES", "Ra mắt Tầm Bảo, Triệu Hồi Hệ & Lịch Luyện", "Ba tính năng mới đã mở ở Thành Chính và Ra Trận. Nhận ngay quà khởi động!",
                    "🎏 3 Vé Tầm Bảo Cao Cấp • 🔹 3 Bảo Thạch • 🌀 2 Lệnh Xuyên Không", (p, s) -> {
                        p.setTreasurePremiumTickets(p.getTreasurePremiumTickets() + 3);
                        p.setMagicCrystals(p.getMagicCrystals() + 3);
                        p.setTransmuteOrders(p.getTransmuteOrders() + 2);
                    }),
            new Mail("MAINTENANCE", "Bù bảo trì", "Cảm ơn bạn đã kiên nhẫn trong đợt bảo trì cập nhật giao diện theo bản gốc.",
                    "💎 200 KC", (p, s) -> p.setGems(p.getGems() + 200L))
    );

    // ---------------- Tôn hiệu ----------------
    private record Title(String code, String name, String condition, ToLongFunction<PlayerProfile> metric, long need) {
    }

    private static final List<Title> TITLES = List.of(
            new Title("NEWBIE", "Tân Binh", "Mặc định", p -> 1, 1),
            new Title("ELITE", "Học Viên Ưu Tú", "Vượt ải 1-5", PlayerProfile::getHighestClearedStage, 5),
            new Title("CONQUEROR", "Kẻ Chinh Phạt", "Vượt ải 2-5", PlayerProfile::getHighestClearedStage, 10),
            new Title("OVERLORD", "Bá Vương Học Viện", "Vượt toàn bộ 15 ải", PlayerProfile::getHighestClearedStage, 15),
            new Title("LUCKY", "Kẻ May Mắn", "Đạt 500 May mắn Tầm Bảo", PlayerProfile::getTreasureLuck, 500)
    );

    // ---------------- Mở khóa theo cấp (cấp = 1 + ải/2) ----------------
    private static final List<UnlockDto> UNLOCKS = List.of(
            new UnlockDto("tower", "Tháp Vô Tận", 2),
            new UnlockDto("awaken", "Thức Tỉnh", 2),
            new UnlockDto("arena", "Đấu Trường", 3),
            new UnlockDto("treasure", "Tầm Bảo", 3),
            new UnlockDto("bounty", "Lịch Luyện", 3),
            new UnlockDto("guild", "Bang Hội", 4),
            new UnlockDto("adventure", "Mạo Hiểm", 2),
            new UnlockDto("fsummon", "Triệu Hồi Hệ", 5)
    );

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final OriginalHeroInstanceRepository originalHeroRepo;
    private final OriginalHeroCatalog originalHeroCatalog;
    private final GameCatalog catalog;
    private final WelfareService welfareService;
    private final GuildMemberRepository guildMemberRepo;
    private final GuildRepository guildRepo;
    private final boolean testMode;
    private OriginalRoleCosmeticCatalog cosmeticCatalog;
    private OriginalItemStackRepository itemStackRepo;

    private com.academy.arena.repository.FormationSlotRepository formationSlotRepo;

    @Autowired(required = false)
    public void setFormationSlotRepo(com.academy.arena.repository.FormationSlotRepository formationSlotRepo) {
        this.formationSlotRepo = formationSlotRepo;
    }

    @Autowired(required = false)
    public void setCosmeticDeps(OriginalRoleCosmeticCatalog cosmeticCatalog, OriginalItemStackRepository itemStackRepo) {
        this.cosmeticCatalog = cosmeticCatalog;
        this.itemStackRepo = itemStackRepo;
    }

    public PlayerExtrasService(PlayerBootstrapService bootstrapService,
                               PlayerProfileRepository playerRepo,
                               HeroInstanceRepository heroRepo,
                               OriginalHeroInstanceRepository originalHeroRepo,
                               OriginalHeroCatalog originalHeroCatalog,
                               GameCatalog catalog,
                               WelfareService welfareService,
                               GuildMemberRepository guildMemberRepo,
                               GuildRepository guildRepo,
                               @Value("${academy.starter.test-mode:false}") boolean testMode) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.originalHeroRepo = originalHeroRepo;
        this.originalHeroCatalog = originalHeroCatalog;
        this.catalog = catalog;
        this.welfareService = welfareService;
        this.guildMemberRepo = guildMemberRepo;
        this.guildRepo = guildRepo;
        this.testMode = testMode;
    }

    public ClientConfigDto getClientConfig() {
        return new ClientConfigDto(testMode, UNLOCKS);
    }

    // ---------- Online ----------
    private static void rollOnlineDay(PlayerProfile p) {
        LocalDate today = GameTime.today();
        if (!today.equals(p.getOnlineDate())) {
            p.setOnlineDate(today);
            p.setOnlineSeconds(0);
            p.setOnlineClaimed("");
            p.setOnlineLastBeat(null);
        }
    }

    @Transactional
    public OnlineRewardDto heartbeat() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        rollOnlineDay(p);
        Instant now = Instant.now();
        if (p.getOnlineLastBeat() != null) {
            long gap = Duration.between(p.getOnlineLastBeat(), now).getSeconds();
            if (gap > 0 && gap <= MAX_BEAT_GAP_SECONDS) {
                p.setOnlineSeconds((int) Math.min(24L * 3600L, p.getOnlineSeconds() + gap));
            }
        }
        p.setOnlineLastBeat(now);
        return onlineDto(playerRepo.save(p));
    }

    @Transactional
    public OnlineRewardDto claimOnline(int index) {
        if (index < 0 || index >= ONLINE_TIERS.size()) {
            throw new IllegalArgumentException("Mốc thưởng online không hợp lệ.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        rollOnlineDay(p);
        Set<String> claimed = split(p.getOnlineClaimed());
        OnlineTier tier = ONLINE_TIERS.get(index);
        if (claimed.contains(String.valueOf(index))) {
            throw new IllegalStateException("Đã nhận mốc thưởng online này hôm nay.");
        }
        if (p.getOnlineSeconds() < tier.minutes() * 60) {
            throw new IllegalStateException("Cần online đủ " + tier.minutes() + " phút.");
        }
        tier.apply().accept(p, this);
        claimed.add(String.valueOf(index));
        p.setOnlineClaimed(String.join(",", claimed));
        return onlineDto(playerRepo.save(p));
    }

    private OnlineRewardDto onlineDto(PlayerProfile p) {
        Set<String> claimed = split(p.getOnlineClaimed());
        List<OnlineTierDto> tiers = new ArrayList<>();
        for (int i = 0; i < ONLINE_TIERS.size(); i++) {
            OnlineTier t = ONLINE_TIERS.get(i);
            boolean c = claimed.contains(String.valueOf(i));
            tiers.add(new OnlineTierDto(i, t.minutes(), t.label(), c, !c && p.getOnlineSeconds() >= t.minutes() * 60));
        }
        return new OnlineRewardDto(p.getOnlineSeconds(), tiers);
    }

    // ---------- Nhiệm vụ chính ----------
    private long progressOf(PlayerProfile p, MainQuest q) {
        List<OriginalHeroInstance> origHeroes = originalHeroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        return switch (q.kind()) {
            case STAGE -> p.getHighestClearedStage();
            case HERO_COUNT -> !origHeroes.isEmpty() ? origHeroes.size() : heroRepo.countByPlayerId(p.getId());
            case HERO_LEVEL -> !origHeroes.isEmpty()
                    ? origHeroes.stream().mapToLong(OriginalHeroInstance::getLevel).max().orElse(0)
                    : heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream().mapToLong(HeroInstance::getLevel).max().orElse(0);
            case HERO_STARS -> !origHeroes.isEmpty()
                    ? origHeroes.stream().mapToLong(OriginalHeroInstance::getStars).max().orElse(0)
                    : heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream().mapToLong(HeroInstance::getStars).max().orElse(0);
        };
    }

    @Transactional
    public MainQuestDto getMainQuest() {
        return mainDto(bootstrapService.getOrCreateDefaultPlayer());
    }

    @Transactional
    public MainQuestDto claimMainQuest() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        int idx = p.getMainQuestIndex();
        if (idx >= MAIN_QUESTS.size()) {
            throw new IllegalStateException("Bạn đã hoàn thành toàn bộ Nhiệm vụ chính.");
        }
        MainQuest q = MAIN_QUESTS.get(idx);
        if (progressOf(p, q) < q.target()) {
            throw new IllegalStateException("Chưa hoàn thành: " + q.desc());
        }
        q.apply().accept(p, this);
        p.setMainQuestIndex(idx + 1);
        return mainDto(playerRepo.save(p));
    }

    private MainQuestDto mainDto(PlayerProfile p) {
        int idx = p.getMainQuestIndex();
        if (idx >= MAIN_QUESTS.size()) {
            return new MainQuestDto(idx, MAIN_QUESTS.size(), "Đã hoàn thành", "Bạn đã hoàn thành toàn bộ Nhiệm vụ chính!", 1, 1, "", false, true);
        }
        MainQuest q = MAIN_QUESTS.get(idx);
        long prog = Math.min(q.target(), progressOf(p, q));
        return new MainQuestDto(idx, MAIN_QUESTS.size(), q.title(), q.desc(), prog, q.target(), q.rewardLabel(), prog >= q.target(), false);
    }

    // ---------- Hộp thư ----------
    @Transactional
    public MailboxDto getMailbox() {
        return mailDto(bootstrapService.getOrCreateDefaultPlayer());
    }

    @Transactional
    public MailboxDto readMail(String id) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        findMail(id);
        Set<String> read = split(p.getMailRead());
        read.add(id);
        p.setMailRead(String.join(",", read));
        return mailDto(playerRepo.save(p));
    }

    @Transactional
    public MailboxDto claimMail(String id) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        Mail m = findMail(id);
        Set<String> claimed = split(p.getMailClaimed());
        if (claimed.contains(id)) {
            throw new IllegalStateException("Đã nhận quà đính kèm thư này.");
        }
        m.apply().accept(p, this);
        claimed.add(id);
        Set<String> read = split(p.getMailRead());
        read.add(id);
        p.setMailClaimed(String.join(",", claimed));
        p.setMailRead(String.join(",", read));
        return mailDto(playerRepo.save(p));
    }

    @Transactional
    public MailboxDto claimAllMail() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        Set<String> claimed = split(p.getMailClaimed());
        Set<String> read = split(p.getMailRead());
        for (Mail m : MAILS) {
            if (claimed.add(m.id())) {
                m.apply().accept(p, this);
                read.add(m.id());
            }
        }
        p.setMailClaimed(String.join(",", claimed));
        p.setMailRead(String.join(",", read));
        return mailDto(playerRepo.save(p));
    }

    private static Mail findMail(String id) {
        return MAILS.stream().filter(m -> m.id().equals(id)).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy thư " + id));
    }

    private MailboxDto mailDto(PlayerProfile p) {
        Set<String> claimed = split(p.getMailClaimed());
        Set<String> read = split(p.getMailRead());
        List<MailDto> list = MAILS.stream()
                .map(m -> new MailDto(m.id(), m.title(), "Ban Giám Hiệu", m.body(), m.attachmentLabel(),
                        read.contains(m.id()), claimed.contains(m.id())))
                .toList();
        int unread = (int) list.stream().filter(m -> !m.read()).count();
        int unclaimed = (int) list.stream().filter(m -> !m.claimed()).count();
        return new MailboxDto(list, unread, unclaimed);
    }

    // ---------- Thông tin cá nhân ----------
    @Transactional(readOnly = true)
    public ProfileCardDto getProfileCard() {
        return cardDto(bootstrapService.getOrCreateDefaultPlayer());
    }

    /** Nhóm 3: xem thẻ cá nhân của người chơi khác (bạn bè, chat, bang hội). */
    public ProfileCardDto getProfileCardOf(Long playerId) {
        bootstrapService.getOrCreateDefaultPlayer();
        PlayerProfile p = playerRepo.findById(playerId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
        return cardDto(p);
    }

    /** Hình tượng đại diện: AVA đang chọn, chưa chọn thì tướng đầu đội Ra Trận. */
    public String headModelOf(PlayerProfile p) {
        if (p.getAvatarModelId() != null && !p.getAvatarModelId().isBlank()) return p.getAvatarModelId().replace("herohead_", "");
        List<OriginalHeroInstance> heroes = originalHeroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        OriginalHeroInstance h = (formationSlotRepo == null ? java.util.stream.Stream.<Long>empty()
                : formationSlotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream().map(s -> s.getOriginalHeroInstanceId()))
                .flatMap(id -> heroes.stream().filter(x -> x.getId().equals(id))).findFirst().orElse(heroes.isEmpty() ? null : heroes.get(0));
        return h == null ? "112021" : RunTeamService.modelOf(h, originalHeroCatalog.getHero(h.getOriginalHeroId()));
    }

    private OriginalRoleTitleService roleTitles;
    private OriginalHunterService hunterService;

    @Autowired(required = false)
    public void setHunterService(@org.springframework.context.annotation.Lazy OriginalHunterService hunterService) { this.hunterService = hunterService; }

    @Autowired(required = false)
    public void setRoleTitles(@org.springframework.context.annotation.Lazy OriginalRoleTitleService roleTitles) { this.roleTitles = roleTitles; }

    /** Icon khung đầu tướng đang đeo (headframe_<icon>.png). */
    public int frameIconOf(PlayerProfile p) {
        if (cosmeticCatalog == null) return 1;
        return cosmeticCatalog.frames().stream().filter(f -> f.id() == p.getAvatarFrameId())
                .mapToInt(HeadFrameDef::icon).findFirst().orElse(1);
    }

    /** Nhóm 3: tên tôn hiệu đang đeo của một người chơi. */
    public String titleNameOf(PlayerProfile p) {
        String code = p.getTitleCode() == null ? "NEWBIE" : p.getTitleCode();
        if (roleTitles != null && roleTitles.byCode(code) != null) {
            var t = roleTitles.worn(p);
            return t == null ? "Tân Binh" : t.name();
        }
        return TITLES.stream().filter(t -> t.code().equals(code)).map(Title::name).findFirst().orElse("Tân Binh");
    }

    public static final long RENAME_GEM_COST = 200L;

    @Transactional
    public ProfileCardDto renamePlayer(String newName) {
        String clean = newName == null ? "" : newName.trim();
        if (clean.length() < 2 || clean.length() > 20) {
            throw new IllegalArgumentException("Tên nhân vật phải dài từ 2 đến 20 ký tự.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        if (clean.equals(p.getUsername())) {
            return cardDto(p);
        }
        long cost = p.getRenameCount() == 0 ? 0L : RENAME_GEM_COST;
        if (cost > 0 && p.getGems() < cost) {
            throw new IllegalStateException("Cần " + cost + " Kim Cương để đổi tên nhân vật.");
        }
        if (cost > 0) {
            p.setGems(p.getGems() - cost);
        }
        p.setUsername(clean);
        p.setRenameCount(p.getRenameCount() + 1);
        return cardDto(playerRepo.save(p));
    }

    @Transactional
    public ProfileCardDto setAvatar(String modelId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        String clean = modelId == null ? "" : modelId.trim();
        if (clean.isEmpty() || "0".equals(clean)) {
            p.setAvatarModelId(null);
            return cardDto(playerRepo.save(p));
        }
        if (!clean.matches("^[0-9]{3,10}$")) {
            throw new IllegalArgumentException("Mã ảnh đại diện không hợp lệ.");
        }
        if (hunterService != null) hunterService.checkHead(p.getId(), clean);
        p.setAvatarModelId(clean);
        return cardDto(playerRepo.save(p));
    }

    /** F26 (CHANGE_APPEARANCE / UNLOCK_FRAME): đổi Khung AVA đã mở khóa (TAB_RoleHeadFrame). */
    @Transactional
    public ProfileCardDto setAvatarFrame(int frameId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        if (cosmeticCatalog == null) {
            if (frameId != 1) throw new IllegalArgumentException("Không tìm thấy khung ảnh đại diện #" + frameId);
            p.setAvatarFrameId(1);
            return cardDto(playerRepo.save(p));
        }
        HeadFrameDef def = cosmeticCatalog.frame(frameId);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy khung ảnh đại diện #" + frameId);
        }
        int vipLv = welfareService.getVipPerks(p.getId()).vipLevel();
        if (!isFrameUnlocked(p, def, vipLv)) {
            throw new IllegalStateException("Chưa mở khóa khung [" + def.name() + "]: " + def.description());
        }
        p.setAvatarFrameId(def.id());
        return cardDto(playerRepo.save(p));
    }

    /** F26 (CHANGE_APPEARANCE): đổi Hình tượng đại diện nhân vật (TAB_RoleModel). */
    @Transactional
    public ProfileCardDto setRoleModel(String modelId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        String clean = modelId == null ? "" : modelId.trim();
        if (clean.isEmpty() || "0".equals(clean)) {
            p.setRoleModelId(null);
            return cardDto(playerRepo.save(p));
        }
        if (!clean.matches("^[0-9]{3,10}$")) {
            throw new IllegalArgumentException("Mã hình tượng không hợp lệ.");
        }
        p.setRoleModelId(clean);
        return cardDto(playerRepo.save(p));
    }

    private boolean isFrameUnlocked(PlayerProfile p, HeadFrameDef def, int vipLv) {
        if (def.id() == 1 || def.ruleType() == 0) return true;
        if (def.ruleType() == 2) return vipLv >= def.ruleParam();
        if (def.ruleType() == 3 && def.ruleParam() > 0 && itemStackRepo != null) {
            boolean ownsItem = itemStackRepo.findByPlayerIdAndItemId(p.getId(), def.ruleParam())
                    .map(s -> s.getCount() > 0)
                    .orElse(false);
            if (ownsItem) return true;
        }
        // QUY ƯỚC Q28: mở thêm một số khung thành tựu cơ bản theo cấp nhân vật trong bản chơi đơn offline
        if (def.id() == 103 && p.getPlayerLevel() >= 30) return true;
        if (def.id() == 104 && p.getPlayerLevel() >= 50) return true;
        if (def.id() == 105 && p.getPlayerLevel() >= 80) return true;
        return false;
    }

    @Transactional
    public ProfileCardDto setTitle(String code) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        var origin = roleTitles == null ? null : roleTitles.byCode(code);
        if (origin != null) {
            if (!roleTitles.ownedIds(p.getId()).contains(origin.id())) throw new IllegalStateException("Chưa mở tôn hiệu: " + origin.condition());
            p.setTitleCode(code);
            return cardDto(playerRepo.save(p));
        }
        Title t = TITLES.stream().filter(x -> x.code().equals(code)).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Tôn hiệu không tồn tại."));
        if (t.metric().applyAsLong(p) < t.need()) {
            throw new IllegalStateException("Chưa mở tôn hiệu: " + t.condition());
        }
        p.setTitleCode(code);
        return cardDto(playerRepo.save(p));
    }

    private ProfileCardDto cardDto(PlayerProfile p) {
        List<TitleDto> titles = new java.util.ArrayList<>();
        if (roleTitles != null) {
            var owned = roleTitles.ownedIds(p.getId());
            for (var t : roleTitles.all()) {
                titles.add(new TitleDto(OriginalRoleTitleService.codeOf(t.id()), t.name(), t.condition(), owned.contains(t.id()), t.icon(),
                        t.attributes().stream().map(a -> a.name() + (a.id() >= 10 ? " +" + a.value() / 100 + "%" : " +" + a.value())).toList()));
            }
        }
        TITLES.forEach(t -> titles.add(new TitleDto(t.code(), t.name(), t.condition(), t.metric().applyAsLong(p) >= t.need(), 0, List.of())));
        String code = p.getTitleCode() == null ? "NEWBIE" : p.getTitleCode();
        String titleName = titleNameOf(p);
        String guildName = guildMemberRepo.findByPlayerId(p.getId())
                .map(m -> m.getGuildId() == null ? null : guildRepo.findById(m.getGuildId()).map(g -> g.getName()).orElse(null))
                .orElse(null);
        List<OriginalHeroInstance> origHeroes = originalHeroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        List<HeroShowcaseDto> showcase;
        if (!origHeroes.isEmpty()) {
            // Tướng đang lên trận (đội hình Ra Trận, theo thứ tự ô); chưa bày trận thì lấy 5 tướng mạnh nhất
            java.util.Map<Long, OriginalHeroInstance> byId = new java.util.HashMap<>();
            origHeroes.forEach(h -> byId.put(h.getId(), h));
            List<OriginalHeroInstance> deployed = formationSlotRepo == null ? List.of()
                    : formationSlotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                        .map(s -> s.getOriginalHeroInstanceId() == null ? null : byId.get(s.getOriginalHeroInstanceId()))
                        .filter(java.util.Objects::nonNull)
                        .distinct()
                        .toList();
            java.util.stream.Stream<OriginalHeroInstance> pick = !deployed.isEmpty()
                    ? deployed.stream()
                    : origHeroes.stream()
                        .sorted(Comparator.comparingInt(OriginalHeroInstance::getStars)
                                .thenComparingInt(OriginalHeroInstance::getLevel).reversed())
                        .limit(5);
            showcase = pick
                    .map(h -> {
                        var source = originalHeroCatalog.getHero(h.getOriginalHeroId());
                        String name = source != null ? source.path("name").asText("#" + h.getOriginalHeroId()) : ("#" + h.getOriginalHeroId());
                        String modelId = h.getSelectedModelId();
                        if ((modelId == null || modelId.isBlank()) && source != null) {
                            modelId = source.path("modelId").asText("");
                        }
                        String assetKey = (modelId != null && !modelId.isBlank()) ? ("sanim_" + modelId) : "";
                        return new HeroShowcaseDto(name, assetKey, h.getLevel(), h.getStars(),
                                source != null ? source.path("race").asInt(0) : 0,
                                source != null ? source.path("quality").asInt(0) : 0);
                    })
                    .toList();
        } else {
            showcase = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                    .sorted(Comparator.comparingInt(HeroInstance::getStars).thenComparingInt(HeroInstance::getLevel).reversed())
                    .limit(5)
                    .map(h -> {
                        var t = catalog.getHero(h.getTemplateCode());
                        return new HeroShowcaseDto(t.name(), t.assetKey(), h.getLevel(), h.getStars());
                    })
                    .toList();
        }
        long nextRenameCost = p.getRenameCount() == 0 ? 0L : RENAME_GEM_COST;
        String avatarModel = p.getAvatarModelId();
        if ((avatarModel == null || avatarModel.isBlank()) && !showcase.isEmpty()) {
            String ak = showcase.get(0).assetKey();
            if (ak != null && ak.startsWith("sanim_")) {
                avatarModel = ak.substring("sanim_".length());
            }
        }
        int vipLevel = welfareService.getVipPerks(p.getId()).vipLevel();
        int equippedFrameId = p.getAvatarFrameId();
        int equippedFrameIcon = 1;
        List<HeadFrameDto> frameDtos = new ArrayList<>();
        if (cosmeticCatalog != null) {
            for (HeadFrameDef def : cosmeticCatalog.frames()) {
                boolean unlocked = isFrameUnlocked(p, def, vipLevel);
                boolean eq = def.id() == equippedFrameId;
                if (eq) equippedFrameIcon = def.icon();
                frameDtos.add(new HeadFrameDto(def.id(), def.icon(), def.name(), def.description(), unlocked, eq));
            }
        } else {
            frameDtos.add(new HeadFrameDto(1, 1, "Học viên", "Biểu tượng Học viên", true, true));
        }
        String roleModel = p.getRoleModelId();
        if (roleModel == null || roleModel.isBlank()) {
            roleModel = avatarModel;
        }
        return new ProfileCardDto(p.getId(), p.getUsername(), p.getPlayerLevel(), vipLevel,
                code, titleName, p.getHighestClearedStage(), guildName == null ? "Không" : guildName, titles, showcase,
                p.getRenameCount(), nextRenameCost, avatarModel, equippedFrameId, equippedFrameIcon, roleModel, frameDtos);
    }

    private static Set<String> split(String raw) {
        return raw == null || raw.isBlank() ? new LinkedHashSet<>() : new LinkedHashSet<>(Arrays.asList(raw.split(",")));
    }

}
