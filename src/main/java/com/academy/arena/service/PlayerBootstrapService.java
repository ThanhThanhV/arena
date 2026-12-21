package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.ArtifactInstance;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.InventoryItem;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.ArtifactInstanceRepository;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.repository.UserAccountRepository;
import com.academy.arena.security.AccountPrincipal;
import jakarta.annotation.PostConstruct;
import jakarta.servlet.http.HttpSession;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.stream.Collectors;

@Service
public class PlayerBootstrapService {

    public static final String GUEST_PLAYER_ID_ATTR = "ACADEMY_GUEST_PLAYER_ID";
    public static final long STARTER_RESOURCE_AMOUNT = 1_000_000_000L;
    public static final int STARTER_SUMMON_TICKETS = 1_000_000_000;
    public static final int DEFAULT_ORIGINAL_HERO_SELECTOR_BOX_QTY = 500;

    private final boolean starterTestMode;

    /**
     * Chế độ dev cục bộ (run-local.ps1 bật): luôn giữ ~1 tỉ mỗi loại tài nguyên cho tài khoản đang chơi
     * (tụt dưới 100 triệu thì nạp lại), đủ chip cho mọi thiên phú và 1 Ấn Ký Vàng cho mỗi loại thuộc tính.
     * Tắt mặc định để test và máy chủ thật không bị ảnh hưởng.
     */
    @Value("${academy.dev.keep-resources:false}")
    private boolean devKeepResources;
    /**
     * Cấp người chơi tối thiểu (tạm thời cho giai đoạn tái hiện bản gốc: mở khoá mọi chức năng theo TAB_OpenShow).
     * 0 = tắt. Đặt qua academy.dev.player-level / ACADEMY_DEV_PLAYER_LEVEL.
     */
    @Value("${academy.dev.player-level:0}")
    private int devPlayerLevel;
    public static final long DEV_REFILL_BELOW = 100_000_000L;
    /** Các stack túi gốc được giữ ở chế độ dev; Xu Bảo Kiếm (1107) = 9.999, vật liệu Phụ Linh (1018/1019) = 99.999. */
    private static final int[] DEV_KEPT_ITEM_STACK_IDS = { 8003, 8009, 8010, 8011, 8015, 1004, 1006, 1007, 1008, 1009, 1032, 1107, 1018, 1019 };
    private static final int MAX_BACKFILL_MEMO_ENTRIES = 10_000;

    /**
     * PERF-2: chu kỳ tối thiểu giữa 2 lần chạy phần backfill nặng (đếm/nạp đồ khởi đầu, dev kit qua JDBC)
     * cho cùng một người chơi. getOrCreateDefaultPlayer() bị gọi nhiều lần trong mỗi request (và trong mỗi
     * lần dựng đội hình), trước đây mỗi lần tốn ~25–45 câu SQL. 0 = chạy mọi lần (hành vi cũ).
     */
    @Value("${academy.bootstrap.backfill-interval-ms:30000}")
    private long backfillIntervalMs = 30_000L;
    private final Map<Long, Long> backfillCheckedAtMs = new ConcurrentHashMap<>();

    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final ArtifactInstanceRepository artifactRepo;
    private final InventoryItemRepository inventoryRepo;
    private final TalentItemRepository talentItemRepo;
    private final SigilRepository sigilRepo;
    private final RelicRepository relicRepo;
    private final UserAccountRepository userAccountRepo;
    private final GameCatalog catalog;
    private final JdbcTemplate jdbcTemplate;
    private final TransactionTemplate requiresNewTx;
    private final Object[] sessionLocks = createLockStripes(64);
    private final Object defaultGuestLock = new Object();

    public PlayerBootstrapService(PlayerProfileRepository playerRepo,
                                  HeroInstanceRepository heroRepo,
                                  FormationSlotRepository slotRepo,
                                  EquipmentInstanceRepository equipmentRepo,
                                  ArtifactInstanceRepository artifactRepo,
                                  InventoryItemRepository inventoryRepo,
                                  TalentItemRepository talentItemRepo,
                                  SigilRepository sigilRepo,
                                  RelicRepository relicRepo,
                                  UserAccountRepository userAccountRepo,
                                  GameCatalog catalog,
                                  JdbcTemplate jdbcTemplate,
                                  PlatformTransactionManager transactionManager,
                                  @Value("${academy.starter.test-mode:false}") boolean starterTestMode) {
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.artifactRepo = artifactRepo;
        this.inventoryRepo = inventoryRepo;
        this.talentItemRepo = talentItemRepo;
        this.sigilRepo = sigilRepo;
        this.relicRepo = relicRepo;
        this.userAccountRepo = userAccountRepo;
        this.catalog = catalog;
        this.jdbcTemplate = jdbcTemplate;
        this.starterTestMode = starterTestMode;
        TransactionTemplate tx = new TransactionTemplate(transactionManager);
        tx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        this.requiresNewTx = tx;
    }

    @PostConstruct
    void migrateLegacySigilGrades() {
        try {
            // Ensure MySQL columns accept newly added enum values even if Hibernate initially created MySQL ENUM(...)
            for (String ddl : new String[] {
                    "ALTER TABLE sigils MODIFY COLUMN grade VARCHAR(20) NOT NULL",
                    "ALTER TABLE sigils MODIFY COLUMN skill1_code VARCHAR(30) NOT NULL",
                    "ALTER TABLE sigils MODIFY COLUMN skill2_code VARCHAR(30) NULL",
                    "ALTER TABLE sigils MODIFY COLUMN pending_skill1_code VARCHAR(30) NULL",
                    "ALTER TABLE sigils MODIFY COLUMN pending_skill2_code VARCHAR(30) NULL",
                    "ALTER TABLE talent_items MODIFY COLUMN talent_code VARCHAR(30) NOT NULL",
                    "ALTER TABLE equipment_instances MODIFY COLUMN grade VARCHAR(20) NOT NULL",
                    "ALTER TABLE inventory_items MODIFY COLUMN item_code VARCHAR(40) NOT NULL"
            }) {
                try {
                    jdbcTemplate.execute(ddl);
                } catch (Exception ignored) {
                    // H2 or already VARCHAR
                }
            }
            // Đồng bộ thiên phú gốc HVBV: Khiên (AEGIS_WARD) / Thần Lực (DAMAGE_AMP) là kỹ năng Độc quyền,
            // không xuất hiện trên Ấn Ký → đổi kỹ năng Ấn Ký cũ sang kỹ năng tương đương (giữ nguyên cấp).
            for (String[] swap : new String[][] {{"AEGIS_WARD", "START_GUARD"}, {"DAMAGE_AMP", "VALOR"}}) {
                for (String col : new String[] {"skill1_code", "skill2_code", "pending_skill1_code", "pending_skill2_code"}) {
                    try {
                        jdbcTemplate.update("UPDATE sigils SET " + col + " = ? WHERE " + col + " = ?", swap[1], swap[0]);
                    } catch (Exception ignored) {
                        // bảng chưa có
                    }
                }
            }
            Integer legacyOrange = jdbcTemplate.queryForObject(
                    "SELECT COUNT(*) FROM sigils WHERE grade = 'ORANGE'", Integer.class);
            if (legacyOrange != null && legacyOrange > 0) {
                jdbcTemplate.update("UPDATE sigils SET grade = 'GOLD' WHERE grade = 'RED'");
                jdbcTemplate.update("UPDATE sigils SET grade = 'RED' WHERE grade = 'ORANGE'");
            }
            if (!starterTestMode) {
                // Gỡ Duel Disk Lv30 RA_PHOENIX sinh nhầm khi tạm bật starter.test-mode (gây sát thương toàn sân đầu hiệp 1)
                try {
                    jdbcTemplate.update(
                            "UPDATE duel_disk_profiles SET level = 1, tier = 1, slot0_monster = 'WINGED_KURIBOH', "
                                    + "slot1_monster = NULL, slot2_monster = NULL, slot3_monster = NULL "
                                    + "WHERE level = 30 AND tier = 2 AND slot0_monster = 'RA_PHOENIX'");
                } catch (Exception ignored) {
                    // bảng chưa có
                }
            }
        } catch (Exception ignored) {
            // Table may not exist yet on fresh database
        }
    }

    public long getStarterGold() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 12_000L;
    }

    public long getStarterHeroExp() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 8_000L;
    }

    public long getStarterBreakthroughStones() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 120L;
    }

    public long getStarterGems() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 1_500L;
    }

    public int getStarterSummonTickets() {
        return starterTestMode ? STARTER_SUMMON_TICKETS : 10;
    }

    public long getStarterSoulCoins() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 250L;
    }

    public long getStarterArenaCoins() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 200L;
    }

    public long getStarterGuildCoins() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 200L;
    }

    public long getStarterSigilShards() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 0L;
    }

    public long getStarterTalentEssence() {
        return starterTestMode ? STARTER_RESOURCE_AMOUNT : 150L;
    }

    private static Object[] createLockStripes(int count) {
        Object[] locks = new Object[count];
        for (int i = 0; i < count; i++) {
            locks[i] = new Object();
        }
        return locks;
    }

    private Object lockForSession(HttpSession session) {
        return sessionLocks[Math.floorMod(session.getId().hashCode(), sessionLocks.length)];
    }

    private void touchLastActiveIfStale(PlayerProfile profile) {
        if (profile == null || profile.getId() == null) return;
        if (TransactionSynchronizationManager.isCurrentTransactionReadOnly()) return;
        Instant now = Instant.now();
        Instant cutoff = now.minusSeconds(60);
        if (profile.getLastActiveAt() == null || profile.getLastActiveAt().isBefore(cutoff)) {
            // Bulk JPQL update không tăng @Version, tránh 409 OptimisticLock khi nhiều GET gọi song song
            playerRepo.touchLastActiveAt(profile.getId(), now, cutoff);
        }
    }

    /**
     * Khởi tạo hồ sơ Guest cho {@link HttpSession} TRƯỚC KHI vào bất kỳ {@code @Transactional} nào
     * (gọi từ filter web). Tránh tuyệt đối deadlock cạn Hikari pool khi nhiều request đồng thời
     * trên cùng session chưa có {@code GUEST_PLAYER_ID_ATTR} đều ôm connection trước rồi mới đòi {@code requiresNewTx}.
     */
    public void ensureGuestSessionInitialized(HttpSession session) {
        if (session == null) return;
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal) {
            return;
        }
        if (session.getAttribute(GUEST_PLAYER_ID_ATTR) instanceof Long) {
            return;
        }
        synchronized (lockForSession(session)) {
            if (session.getAttribute(GUEST_PLAYER_ID_ATTR) instanceof Long) {
                return;
            }
            Long createdId = requiresNewTx.execute(status -> {
                PlayerProfile created = createStarterPlayer("Học Viên #01");
                ensureEpic6Backfill(created);
                return created.getId();
            });
            session.setAttribute(GUEST_PLAYER_ID_ATTR, createdId);
        }
    }

    /**
     * Trả về {@code playerId} hiện tại từ SecurityContext hoặc HttpSession mà KHÔNG nạp {@link PlayerProfile}
     * vào Hibernate L1 cache (0 SQL). Trả {@code null} nếu ngoài ngữ cảnh web hoặc session chưa khởi tạo.
     */
    public Long resolveCurrentPlayerId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal principal) {
            return principal.playerId();
        }
        if (RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attrs) {
            HttpSession session = attrs.getRequest().getSession(false);
            if (session != null && session.getAttribute(GUEST_PLAYER_ID_ATTR) instanceof Long guestId) {
                return guestId;
            }
        }
        return null;
    }

    @Transactional
    public PlayerProfile getOrCreateDefaultPlayer() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal principal) {
            PlayerProfile accountProfile = playerRepo.findById(principal.playerId())
                    .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi cho tài khoản " + principal.username()));
            ensureEpic6Backfill(accountProfile);
            touchLastActiveIfStale(accountProfile);
            return accountProfile;
        }

        if (RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attrs) {
            HttpSession session = attrs.getRequest().getSession(true);
            Object existingAttr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
            if (existingAttr instanceof Long guestId) {
                Optional<PlayerProfile> existing = playerRepo.findById(guestId)
                        .filter(p -> userAccountRepo.findByPlayerId(p.getId()).isEmpty());
                if (existing.isPresent()) {
                    PlayerProfile guest = existing.get();
                    ensureEpic6Backfill(guest);
                    touchLastActiveIfStale(guest);
                    return guest;
                }
            }
            Object lock = lockForSession(session);
            Long guestIdToLoad;
            synchronized (lock) {
                Object attr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
                if (attr instanceof Long guestId) {
                    Optional<PlayerProfile> existing = playerRepo.findById(guestId)
                            .filter(p -> userAccountRepo.findByPlayerId(p.getId()).isEmpty());
                    if (existing.isPresent()) {
                        PlayerProfile guest = existing.get();
                        ensureEpic6Backfill(guest);
                        touchLastActiveIfStale(guest);
                        return guest;
                    }
                }
                Long createdId = requiresNewTx.execute(status -> {
                    PlayerProfile created = createStarterPlayer("Học Viên #01");
                    ensureEpic6Backfill(created);
                    return created.getId();
                });
                session.setAttribute(GUEST_PLAYER_ID_ATTR, createdId);
                guestIdToLoad = createdId;
            }
            Optional<PlayerProfile> managed = playerRepo.findById(guestIdToLoad);
            if (managed.isPresent()) {
                return managed.get();
            }
            final Long fallbackId = guestIdToLoad;
            return requiresNewTx.execute(status -> playerRepo.findById(fallbackId)
                    .orElseThrow(() -> new IllegalStateException("Không thể tải hồ sơ khách vừa khởi tạo.")));
        }

        List<PlayerProfile> guests = playerRepo.findGuestProfilesOrderByIdAsc();
        if (!guests.isEmpty()) {
            PlayerProfile profile = guests.get(0);
            ensureEpic6Backfill(profile);
            touchLastActiveIfStale(profile);
            return profile;
        }
        synchronized (defaultGuestLock) {
            PlayerProfile profile = playerRepo.findGuestProfilesOrderByIdAsc().stream()
                    .findFirst()
                    .orElseGet(() -> createStarterPlayer("Học Viên #01"));
            ensureEpic6Backfill(profile);
            touchLastActiveIfStale(profile);
            return profile;
        }
    }

    /**
     * Nạp hồ sơ người chơi hiện tại và khóa ngay {@code PESSIMISTIC_WRITE} mà KHÔNG nạp bản chưa khóa
     * vào Hibernate L1 cache trước đó — tránh triệt để lỗi lock-upgrade {@code ObjectOptimisticLockingFailureException} (409)
     * và tuần tự hóa sạch các request khởi tạo bảng state phụ (1-1) khi nhiều API gọi song song lúc boot.
     */
    @Transactional
    public PlayerProfile getOrCreateDefaultPlayerForUpdate() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal principal) {
            PlayerProfile locked = playerRepo.findByIdForUpdate(principal.playerId())
                    .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi cho tài khoản " + principal.username()));
            ensureEpic6Backfill(locked);
            touchLastActiveIfStale(locked);
            return locked;
        }

        if (RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attrs) {
            HttpSession session = attrs.getRequest().getSession(true);
            Object existingAttr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
            if (existingAttr instanceof Long guestId) {
                // Quan trọng cho MySQL InnoDB REPEATABLE_READ: khóa SELECT ... FOR UPDATE PHẢI chạy trước mọi plain SELECT
                // (như userAccountRepo.findByPlayerId) để MVCC read-view chỉ được tạo SAU khi giành được lock hàng.
                Optional<PlayerProfile> locked = playerRepo.findByIdForUpdate(guestId);
                if (locked.isPresent() && userAccountRepo.findByPlayerId(guestId).isEmpty()) {
                    PlayerProfile guest = locked.get();
                    ensureEpic6Backfill(guest);
                    touchLastActiveIfStale(guest);
                    return guest;
                }
            }
            Object lock = lockForSession(session);
            Long guestIdToLoad;
            synchronized (lock) {
                Object attr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
                if (attr instanceof Long guestId) {
                    Optional<PlayerProfile> locked = playerRepo.findByIdForUpdate(guestId);
                    if (locked.isPresent() && userAccountRepo.findByPlayerId(guestId).isEmpty()) {
                        PlayerProfile guest = locked.get();
                        ensureEpic6Backfill(guest);
                        touchLastActiveIfStale(guest);
                        return guest;
                    }
                }
                Long createdId = requiresNewTx.execute(status -> {
                    PlayerProfile created = createStarterPlayer("Học Viên #01");
                    ensureEpic6Backfill(created);
                    return created.getId();
                });
                session.setAttribute(GUEST_PLAYER_ID_ATTR, createdId);
                guestIdToLoad = createdId;
            }
            PlayerProfile locked = playerRepo.findByIdForUpdate(guestIdToLoad)
                    .orElseThrow(() -> new IllegalStateException("Không thể tải hồ sơ khách vừa khởi tạo."));
            ensureEpic6Backfill(locked);
            touchLastActiveIfStale(locked);
            return locked;
        }

        List<Long> guestIds = playerRepo.findGuestProfileIdsOrderByIdAsc();
        if (!guestIds.isEmpty()) {
            Optional<PlayerProfile> locked = playerRepo.findByIdForUpdate(guestIds.get(0));
            if (locked.isPresent()) {
                PlayerProfile profile = locked.get();
                ensureEpic6Backfill(profile);
                touchLastActiveIfStale(profile);
                return profile;
            }
        }
        synchronized (defaultGuestLock) {
            List<Long> ids = playerRepo.findGuestProfileIdsOrderByIdAsc();
            PlayerProfile profile;
            if (!ids.isEmpty()) {
                profile = playerRepo.findByIdForUpdate(ids.get(0))
                        .orElseGet(() -> createStarterPlayer("Học Viên #01"));
            } else {
                profile = createStarterPlayer("Học Viên #01");
            }
            ensureEpic6Backfill(profile);
            touchLastActiveIfStale(profile);
            return profile;
        }
    }

    @Transactional
    public PlayerProfile claimOrCreateProfileForRegistration(String displayName,
                                                             boolean keepGuestProgress,
                                                             HttpSession session) {
        String safeName = truncateCodePoints(
                (displayName == null || displayName.isBlank()) ? "Học Viên Mới" : displayName.trim(),
                50
        );
        if (keepGuestProgress && session != null) {
            synchronized (lockForSession(session)) {
                Object attr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
                if (attr instanceof Long guestId) {
                    // Row-level PESSIMISTIC_WRITE serializes registration against GuestCleanupService.purgeOrphanGuest
                    Optional<PlayerProfile> guestOpt = playerRepo.findByIdForUpdate(guestId)
                            .filter(p -> userAccountRepo.findByPlayerId(p.getId()).isEmpty());
                    if (guestOpt.isPresent()) {
                        PlayerProfile guest = guestOpt.get();
                        guest.setLastActiveAt(Instant.now());
                        if (displayName != null && !displayName.isBlank()) {
                            guest.setUsername(safeName);
                        }
                        guest = playerRepo.save(guest);
                        ensureEpic6Backfill(guest);
                        return guest;
                    }
                }
            }
        }
        return createNewPlayerProfile(safeName);
    }

    @Transactional
    public PlayerProfile createNewPlayerProfile(String displayName) {
        String safeName = truncateCodePoints(
                (displayName == null || displayName.isBlank()) ? "Học Viên Mới" : displayName.trim(),
                50
        );
        PlayerProfile profile = createStarterPlayer(safeName);
        ensureEpic6Backfill(profile);
        return profile;
    }

    private PlayerProfile createStarterPlayer(String displayName) {
        PlayerProfile profile = new PlayerProfile();
        profile.setUsername(displayName);
        profile.setPlayerLevel(Math.max(1, devPlayerLevel));
        profile.setGold(getStarterGold());
        profile.setHeroExp(getStarterHeroExp());
        profile.setBreakthroughStones(getStarterBreakthroughStones());
        profile.setGems(getStarterGems());
        profile.setSummonTickets(getStarterSummonTickets());
        profile.setHighestClearedStage(0);
        profile.setFormationPattern(FormationPattern.APK_RING_WIND);
        profile.setPityCounter(0);
        // Give 10 minutes of starter AFK rewards so the chest looks alive right away
        profile.setLastAfkClaimAt(Instant.now().minusSeconds(600));
        profile.setLastActiveAt(Instant.now());
        profile.setQuickBattleUsedToday(0);
        profile.setQuickBattleResetDate(GameTime.today());
        profile.setSoulCoins(getStarterSoulCoins());
        profile.setTalentEssence(getStarterTalentEssence());
        profile.setSigilShards(getStarterSigilShards());
        profile.setEquippedArtifactCode("ART_SUN_BLADE");
        profile.setUnlockedCodexCodes("");
        if (devKeepResources) {
            applyDevResourceValuesOnly(profile);
        }
        profile = playerRepo.save(profile);
        // PERF-2: ID mới luôn phải chạy backfill đầy đủ (phòng trường hợp ID bị tái sử dụng, vd H2 test tạo lại schema)
        backfillCheckedAtMs.remove(profile.getId());

        // D1: Tài khoản mới không tạo 4 tướng prototype trong hero_instances;
        // 5 ô đội hình khởi tạo trống và nhận tướng gốc hướng dẫn (12516) qua OriginalHeroCollectionService / OriginalHeroFormationService.
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            FormationSlot slot = new FormationSlot();
            slot.setPlayerId(profile.getId());
            slot.setSlotIndex(i);
            slot.setHeroInstanceId(null);
            slot.setOriginalHeroInstanceId(null);
            slotRepo.save(slot);
        }

        return profile;
    }

    /**
     * PERF-2: true nếu phần backfill nặng của người chơi cần chạy lại (lần đầu trong JVM hoặc đã quá chu kỳ).
     * Nếu transaction hiện tại rollback thì xoá mốc để lần gọi sau kiểm tra lại ngay.
     */
    private boolean claimHeavyBackfill(Long playerId) {
        if (playerId == null || backfillIntervalMs <= 0) {
            return true;
        }
        long now = System.currentTimeMillis();
        if (backfillCheckedAtMs.size() >= MAX_BACKFILL_MEMO_ENTRIES) {
            backfillCheckedAtMs.entrySet().removeIf(e -> now - e.getValue() >= backfillIntervalMs);
        }
        final boolean[] claimed = { false };
        backfillCheckedAtMs.compute(playerId, (k, last) -> {
            if (last != null && now - last < backfillIntervalMs) {
                return last;
            }
            claimed[0] = true;
            return now;
        });
        if (!claimed[0]) {
            return false;
        }
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            final Long claimedAt = now;
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCompletion(int status) {
                    if (status != STATUS_COMMITTED) {
                        backfillCheckedAtMs.remove(playerId, claimedAt);
                    }
                }
            });
        }
        return true;
    }

    private void ensureEpic6Backfill(PlayerProfile profile) {
        boolean readOnly = TransactionSynchronizationManager.isCurrentTransactionReadOnly();
        boolean dirty = false;
        if (readOnly) {
            if (devKeepResources) {
                refillDevResourcesSafely(profile);
            }
            return;
        }
        if (devKeepResources) {
            // Số dư trên PlayerProfile: kiểm tra trong bộ nhớ, rẻ → luôn chạy để giữ ~1 tỉ ngay lập tức
            dirty |= applyDevResourceValuesOnly(profile);
        }
        if (devPlayerLevel > 0 && profile.getPlayerLevel() < devPlayerLevel) {
            profile.setPlayerLevel(devPlayerLevel);
            dirty = true;
        }
        if (!claimHeavyBackfill(profile.getId())) {
            if (dirty) {
                playerRepo.save(profile);
            }
            return;
        }
        if (devKeepResources) {
            applyDevResourceExtras(profile);
        }
        if (equipmentRepo.countByPlayerId(profile.getId()) == 0) {
            createEquipment(profile.getId(), EquipmentSlotType.WEAPON, EquipmentSetType.VALOR, EquipmentGrade.GREEN);
            createEquipment(profile.getId(), EquipmentSlotType.ARMOR, EquipmentSetType.VALOR, EquipmentGrade.GREEN);
            createEquipment(profile.getId(), EquipmentSlotType.BOOTS, EquipmentSetType.VALOR, EquipmentGrade.GREEN);
            createEquipment(profile.getId(), EquipmentSlotType.ACCESSORY, EquipmentSetType.VALOR, EquipmentGrade.GREEN);
            createEquipment(profile.getId(), EquipmentSlotType.ARMOR, EquipmentSetType.GUARDIAN, EquipmentGrade.GREEN);
            createEquipment(profile.getId(), EquipmentSlotType.WEAPON, EquipmentSetType.TEMPEST, EquipmentGrade.GREEN);
            if (profile.getSoulCoins() == 0L) {
                profile.setSoulCoins(getStarterSoulCoins());
                dirty = true;
            }
        }
        if (artifactRepo.countByPlayerId(profile.getId()) == 0) {
            ArtifactInstance art = new ArtifactInstance();
            art.setPlayerId(profile.getId());
            art.setArtifactCode("ART_SUN_BLADE");
            art.setLevel(1);
            artifactRepo.save(art);
            if (profile.getEquippedArtifactCode() == null) {
                profile.setEquippedArtifactCode("ART_SUN_BLADE");
                dirty = true;
            }
        }
        if (inventoryRepo.countByPlayerId(profile.getId()) == 0) {
            createStarterItem(profile.getId(), InventoryItemCode.GEAR_CHEST_BLUE, 1);
            createStarterItem(profile.getId(), InventoryItemCode.SHARD_SELECTOR_25, 1);
        }
        if (inventoryRepo.findByPlayerIdAndItemCode(profile.getId(), InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX).isEmpty()) {
            try {
                createStarterItem(profile.getId(), InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX, DEFAULT_ORIGINAL_HERO_SELECTOR_BOX_QTY);
            } catch (org.springframework.dao.DataIntegrityViolationException ignored) {
                // Đã được luồng song song cấp cùng lúc
            }
        }
        if (!profile.hasTalentEssenceInitialized()) {
            profile.setTalentEssence(getStarterTalentEssence());
            dirty = true;
        }
        if (starterTestMode && profile.getSigilShards() == 0L) {
            // Tài khoản test có sẵn từ trước khi thêm Mảnh Ấn Ký: cấp số dư test như các tài nguyên khác
            profile.setSigilShards(getStarterSigilShards());
            dirty = true;
        }
        if (starterTestMode) {
            List<TalentItemInstance> existingTalents = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId());
            Set<TalentCode> ownedCodes = existingTalents.stream()
                    .map(TalentItemInstance::getTalentCode)
                    .collect(Collectors.toSet());
            for (TalentCode code : TalentCode.values()) {
                if (!ownedCodes.contains(code)) {
                    createStarterTalentItems(profile.getId(), code, 1, 6);
                }
            }
        } else if (talentItemRepo.countByPlayerId(profile.getId()) == 0) {
            createStarterTalentItems(profile.getId(), TalentCode.FURY_CRIT, 1, 3);
            createStarterTalentItems(profile.getId(), TalentCode.DIVINE_BODY, 1, 3);
        }
        if (sigilRepo.countByPlayerId(profile.getId()) == 0) {
            if (starterTestMode) {
                // Starter kit: đủ 3 Ấn cùng loại cho Lục/Lam/Tím để trải nghiệm Hợp Thành 3→1 đúng cùng loại + 1 Đỏ + 1 Vàng
                for (SigilType st : SigilType.values()) {
                    createStarterSigil(profile.getId(), st, SigilGrade.GREEN);
                }
                createStarterSigil(profile.getId(), SigilType.ATTACK, SigilGrade.BLUE);
                createStarterSigil(profile.getId(), SigilType.ATTACK, SigilGrade.BLUE);
                createStarterSigil(profile.getId(), SigilType.ATTACK, SigilGrade.BLUE);
                createStarterSigil(profile.getId(), SigilType.CRIT, SigilGrade.PURPLE);
                createStarterSigil(profile.getId(), SigilType.CRIT, SigilGrade.PURPLE);
                createStarterSigil(profile.getId(), SigilType.CRIT, SigilGrade.PURPLE);
                createStarterSigil(profile.getId(), SigilType.ATTACK, SigilGrade.RED);
                createStarterSigilWithSkill(profile.getId(), SigilType.CRIT, SigilGrade.GOLD, TalentCode.ULT_RECAST, 4);
            } else {
                createStarterSigil(profile.getId(), SigilType.ATTACK, SigilGrade.GREEN);
                createStarterSigil(profile.getId(), SigilType.LIFE, SigilGrade.GREEN);
            }
        }
        if (starterTestMode) {
            List<SigilInstance> existingSigils = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
            boolean hasUltRecastSigil = existingSigils.stream().anyMatch(s ->
                    s.getSkill1Code() == TalentCode.ULT_RECAST || s.getSkill2Code() == TalentCode.ULT_RECAST);
            if (!hasUltRecastSigil) {
                createStarterSigilWithSkill(profile.getId(), SigilType.ATTACK, SigilGrade.GOLD, TalentCode.ULT_RECAST, 4);
            }
        }
        if (relicRepo.countByPlayerId(profile.getId()) == 0) {
            if (starterTestMode) {
                // Starter kit Bảo Khí: 4 món Hoàn mỹ (Liệt Diễm), 4 món Truyền Thuyết (Thánh Thuẫn), 2 Sử Thi (Cuồng Phong), 2 Sử Thi (Thánh Quang) + 2 phôi Hoàn mỹ
                for (RelicSlotType slot : RelicSlotType.values()) {
                    createStarterRelic(profile.getId(), slot, RelicSetType.CRIMSON_FLAME, RelicGrade.PERFECT, 4);
                }
                for (RelicSlotType slot : RelicSlotType.values()) {
                    createStarterRelic(profile.getId(), slot, RelicSetType.VOID_AEGIS, RelicGrade.LEGENDARY, 3);
                }
                createStarterRelic(profile.getId(), RelicSlotType.CROWN, RelicSetType.STORM_TEMPEST, RelicGrade.EPIC, 2);
                createStarterRelic(profile.getId(), RelicSlotType.CHALICE, RelicSetType.STORM_TEMPEST, RelicGrade.EPIC, 2);
                createStarterRelic(profile.getId(), RelicSlotType.TOME, RelicSetType.CELESTIAL_GRACE, RelicGrade.EPIC, 2);
                createStarterRelic(profile.getId(), RelicSlotType.PENDANT, RelicSetType.CELESTIAL_GRACE, RelicGrade.EPIC, 2);
                createStarterRelic(profile.getId(), RelicSlotType.CROWN, RelicSetType.CRIMSON_FLAME, RelicGrade.PERFECT, 1);
                createStarterRelic(profile.getId(), RelicSlotType.CHALICE, RelicSetType.CRIMSON_FLAME, RelicGrade.PERFECT, 1);
            } else {
                createStarterRelic(profile.getId(), RelicSlotType.CROWN, RelicSetType.CRIMSON_FLAME, RelicGrade.COMMON, 1);
                createStarterRelic(profile.getId(), RelicSlotType.CHALICE, RelicSetType.CRIMSON_FLAME, RelicGrade.COMMON, 1);
            }
        }
        if (dirty) {
            playerRepo.save(profile);
        }
        migrateFormationSlotsToFive(profile.getId());
    }

    private void refillDevResourcesSafely(PlayerProfile profile) {
        if (profile == null || profile.getId() == null) return;
        boolean needsProfileRefill = profile.getGold() < DEV_REFILL_BELOW
                || profile.getHeroExp() < DEV_REFILL_BELOW
                || profile.getBreakthroughStones() < DEV_REFILL_BELOW
                || profile.getGems() < DEV_REFILL_BELOW
                || profile.getSoulCoins() < DEV_REFILL_BELOW
                || profile.getTalentEssence() < DEV_REFILL_BELOW
                || profile.getSigilShards() < DEV_REFILL_BELOW
                || profile.getSummonTickets() < DEV_REFILL_BELOW
                || profile.getNormalSummonTickets() < DEV_REFILL_BELOW
                || profile.getFriendshipPoints() < DEV_REFILL_BELOW
                || profile.getSummonPoints() < DEV_REFILL_BELOW
                || profile.getTreasureNormalTickets() < DEV_REFILL_BELOW
                || profile.getTreasurePremiumTickets() < DEV_REFILL_BELOW
                || profile.getMagicCrystals() < DEV_REFILL_BELOW
                || profile.getTransmuteOrders() < DEV_REFILL_BELOW
                || profile.getHeroCards() < DEV_REFILL_BELOW;
        boolean needsSoulForgeRefill = false;
        try {
            Integer toppedUpSoulMaterials = jdbcTemplate.queryForObject(
                    "SELECT COUNT(*) FROM original_item_stacks WHERE player_id = ? "
                            + "AND item_id IN (1018, 1019) AND item_count >= 99999",
                    Integer.class, profile.getId());
            needsSoulForgeRefill = toppedUpSoulMaterials == null || toppedUpSoulMaterials < 2;
        } catch (Exception ignored) {
            // Bảng túi gốc chưa sẵn sàng; lần backfill ghi tiếp theo sẽ xử lý.
        }
        if (!needsProfileRefill && !needsSoulForgeRefill) return;
        Long pid = profile.getId();
        try {
            requiresNewTx.executeWithoutResult(status -> playerRepo.findByIdForUpdate(pid).ifPresent(locked -> {
                if (applyDevResourceKit(locked)) {
                    playerRepo.save(locked);
                }
            }));
            // Chỉ đồng bộ vào object đang giữ trong tx read-only (không flush), tránh dirty entity stale ở tx ghi
            if (TransactionSynchronizationManager.isCurrentTransactionReadOnly()) {
                applyDevResourceValuesOnly(profile);
            }
        } catch (Exception ignored) {
            // Bỏ qua nếu đang có luồng khác refill cùng lúc
        }
    }

    private boolean applyDevResourceValuesOnly(PlayerProfile p) {
        final long full = STARTER_RESOURCE_AMOUNT;
        final int fullInt = STARTER_SUMMON_TICKETS;
        boolean d = false;
        if (p.getGold() < DEV_REFILL_BELOW) { p.setGold(full); d = true; }
        if (p.getHeroExp() < DEV_REFILL_BELOW) { p.setHeroExp(full); d = true; }
        if (p.getBreakthroughStones() < DEV_REFILL_BELOW) { p.setBreakthroughStones(full); d = true; }
        if (p.getGems() < DEV_REFILL_BELOW) { p.setGems(full); d = true; }
        if (p.getSoulCoins() < DEV_REFILL_BELOW) { p.setSoulCoins(full); d = true; }
        if (p.getTalentEssence() < DEV_REFILL_BELOW) { p.setTalentEssence(full); d = true; }
        if (p.getSigilShards() < DEV_REFILL_BELOW) { p.setSigilShards(full); d = true; }
        if (p.getSummonTickets() < DEV_REFILL_BELOW) { p.setSummonTickets(fullInt); d = true; }
        if (p.getNormalSummonTickets() < DEV_REFILL_BELOW) { p.setNormalSummonTickets(fullInt); d = true; }
        if (p.getFriendshipPoints() < DEV_REFILL_BELOW) { p.setFriendshipPoints(fullInt); d = true; }
        if (p.getSummonPoints() < DEV_REFILL_BELOW) { p.setSummonPoints(fullInt); d = true; }
        if (p.getTreasureNormalTickets() < DEV_REFILL_BELOW) { p.setTreasureNormalTickets(fullInt); d = true; }
        if (p.getTreasurePremiumTickets() < DEV_REFILL_BELOW) { p.setTreasurePremiumTickets(fullInt); d = true; }
        if (p.getMagicCrystals() < DEV_REFILL_BELOW) { p.setMagicCrystals(fullInt); d = true; }
        if (p.getTransmuteOrders() < DEV_REFILL_BELOW) { p.setTransmuteOrders(fullInt); d = true; }
        if (p.getHeroCards() < DEV_REFILL_BELOW) { p.setHeroCards(fullInt); d = true; }
        return d;
    }

    private boolean applyDevResourceKit(PlayerProfile p) {
        boolean d = applyDevResourceValuesOnly(p);
        applyDevResourceExtras(p);
        return d;
    }

    /** Phần dev kit nằm ngoài PlayerProfile (JDBC + chip thiên phú + Ấn Ký Vàng); được gọi theo chu kỳ PERF-2. */
    private void applyDevResourceExtras(PlayerProfile p) {
        final long full = STARTER_RESOURCE_AMOUNT;
        if (p.getId() != null) {
            for (String sql : new String[] {
                    "UPDATE arena_profiles SET arena_coins = ? WHERE player_id = ? AND arena_coins < ?",
                    "UPDATE guild_members SET guild_coins = ? WHERE player_id = ? AND guild_coins < ?"}) {
                try {
                    jdbcTemplate.update(sql, full, p.getId(), DEV_REFILL_BELOW);
                } catch (Exception ignored) {
                    // bảng chưa có
                }
            }
            // Các loại tiền tệ / nguyên liệu trong túi gốc (original_item_stacks): 1 SELECT + 1 UPDATE gộp thay vì 22 câu
            StringBuilder idList = new StringBuilder();
            for (int itemId : DEV_KEPT_ITEM_STACK_IDS) {
                if (idList.length() > 0) idList.append(',');
                idList.append(itemId);
            }
            try {
                Set<Integer> existing = new HashSet<>(jdbcTemplate.queryForList(
                        "SELECT item_id FROM original_item_stacks WHERE player_id = ? AND item_id IN (" + idList + ")",
                        Integer.class, p.getId()));
                List<Integer> missing = new ArrayList<>();
                for (int itemId : DEV_KEPT_ITEM_STACK_IDS) {
                    if (!existing.contains(itemId)) missing.add(itemId);
                }
                for (int itemId : missing) {
                    try {
                        jdbcTemplate.update(
                                "INSERT INTO original_item_stacks (player_id, item_id, item_count, version) VALUES (?, ?, ?, 0)",
                                p.getId(), itemId, itemId == 1107 ? 9_999L : (itemId == 1018 || itemId == 1019 ? 99_999L : full));
                    } catch (Exception ignored) {
                        // tranh chấp song song
                    }
                }
                if (missing.size() < DEV_KEPT_ITEM_STACK_IDS.length) {
                    jdbcTemplate.update(
                            "UPDATE original_item_stacks SET item_count = CASE WHEN item_id = 1107 THEN 9999 " +
                                    "WHEN item_id IN (1018, 1019) THEN 99999 ELSE ? END " +
                                    "WHERE player_id = ? AND item_id IN (" + idList + ") " +
                                    "AND ((item_id = 1107 AND item_count < 9999) " +
                                    "OR (item_id IN (1018, 1019) AND item_count < 99999) " +
                                    "OR (item_id NOT IN (1107, 1018, 1019) AND item_count < ?))",
                            full, p.getId(), DEV_REFILL_BELOW);
                }
            } catch (Exception ignored) {
                // bảng chưa có
            }
            // Đủ chip cho cả 48 thiên phú (ít nhất 3 cái mỗi loại để thử ghép / lĩnh hội)
            Map<TalentCode, Long> owned = talentItemRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                    .filter(t -> t.getTalentCode() != null)
                    .collect(Collectors.groupingBy(TalentItemInstance::getTalentCode, Collectors.counting()));
            for (TalentCode code : TalentCode.values()) {
                long have = owned.getOrDefault(code, 0L);
                if (have < 3) {
                    createStarterTalentItems(p.getId(), code, 1, (int) (3 - have));
                }
            }
            // Mỗi loại thuộc tính có ít nhất 1 Ấn Ký Vàng
            Set<SigilType> goldTypes = sigilRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                    .filter(sg -> sg.getGrade() == SigilGrade.GOLD && sg.getSigilType() != null)
                    .map(SigilInstance::getSigilType)
                    .collect(Collectors.toSet());
            for (SigilType st : SigilType.values()) {
                if (!goldTypes.contains(st)) {
                    createStarterSigil(p.getId(), st, SigilGrade.GOLD);
                }
            }
        }
    }

    private void migrateFormationSlotsToFive(Long playerId) {
        List<FormationSlot> slots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId);
        List<FormationSlot> extra = slots.stream()
                .filter(s -> s.getSlotIndex() >= FormationPattern.MAX_TEAM_SIZE)
                .toList();
        if (!extra.isEmpty()) {
            List<FormationSlot> kept = slots.stream()
                    .filter(s -> s.getSlotIndex() >= 0 && s.getSlotIndex() < FormationPattern.MAX_TEAM_SIZE)
                    .toList();
            for (FormationSlot ex : extra) {
                Long heroId = ex.getHeroInstanceId();
                if (heroId != null) {
                    for (FormationSlot k : kept) {
                        if (k.getHeroInstanceId() == null) {
                            k.setHeroInstanceId(heroId);
                            slotRepo.save(k);
                            break;
                        }
                    }
                }
                slotRepo.delete(ex);
            }
        }
    }

    private void createStarterItem(Long playerId, InventoryItemCode code, int qty) {
        InventoryItem item = new InventoryItem();
        item.setPlayerId(playerId);
        item.setItemCode(code);
        item.setQuantity(qty);
        inventoryRepo.save(item);
    }

    private void createStarterTalentItems(Long playerId, TalentCode code, int grade, int qty) {
        for (int i = 0; i < qty; i++) {
            TalentItemInstance item = new TalentItemInstance();
            item.setPlayerId(playerId);
            item.setTalentCode(code);
            item.setGrade(grade);
            item.setEquippedHeroId(null);
            item.setEquippedSlotIndex(null);
            talentItemRepo.save(item);
        }
    }

    private void createStarterSigil(Long playerId, SigilType type, SigilGrade grade) {
        SigilInstance s = new SigilInstance();
        s.setPlayerId(playerId);
        s.setSigilType(type);
        s.setGrade(grade);
        SigilService.rollSkillsForGrade(s, grade);
        s.setEquippedHeroId(null);
        s.setEquippedSlotIndex(null);
        sigilRepo.save(s);
    }

    private void createStarterSigilWithSkill(Long playerId, SigilType type, SigilGrade grade,
                                             TalentCode guaranteedSkill, int guaranteedGrade) {
        SigilInstance s = new SigilInstance();
        s.setPlayerId(playerId);
        s.setSigilType(type);
        s.setGrade(grade);
        SigilService.rollSkillsForGrade(s, grade);
        s.setSkill1Code(guaranteedSkill);
        s.setSkill1Grade(Math.max(1, Math.min(TalentCode.MAX_GRADE, guaranteedGrade)));
        if (s.getSkill2Code() == guaranteedSkill) {
            s.setSkill2Code(TalentCode.nextInSigilPool(guaranteedSkill));
        }
        s.setEquippedHeroId(null);
        s.setEquippedSlotIndex(null);
        sigilRepo.save(s);
    }

    private void createStarterRelic(Long playerId, RelicSlotType slot, RelicSetType setType, RelicGrade grade, int stars) {
        RelicInstance r = new RelicInstance();
        r.setPlayerId(playerId);
        r.setSlotType(slot);
        r.setSetType(setType);
        r.setGrade(grade);
        r.setStars(Math.max(1, Math.min(grade.getMaxStars(), stars)));
        r.setEnhanceLevel(0);
        r.setEquippedHeroId(null);
        relicRepo.save(r);
    }

    private void createEquipment(Long playerId, EquipmentSlotType slotType, EquipmentSetType setType, EquipmentGrade grade) {
        EquipmentInstance eq = new EquipmentInstance();
        eq.setPlayerId(playerId);
        eq.setSlotType(slotType);
        eq.setSetType(setType);
        eq.setGrade(grade);
        eq.setEnhanceLevel(0);
        eq.setEquippedHeroId(null);
        equipmentRepo.save(eq);
    }

    private String truncateCodePoints(String value, int maxCodePoints) {
        if (value == null || value.codePointCount(0, value.length()) <= maxCodePoints) {
            return value;
        }
        return value.substring(0, value.offsetByCodePoints(0, maxCodePoints));
    }
}
