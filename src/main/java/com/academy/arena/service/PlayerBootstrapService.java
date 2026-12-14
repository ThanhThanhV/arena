package com.academy.arena.service;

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
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class PlayerBootstrapService {

    public static final String GUEST_PLAYER_ID_ATTR = "ACADEMY_GUEST_PLAYER_ID";
    public static final long STARTER_RESOURCE_AMOUNT = 1_000_000_000L;
    public static final int STARTER_SUMMON_TICKETS = 1_000_000_000;

    private final boolean starterTestMode;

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
                    "ALTER TABLE equipment_instances MODIFY COLUMN grade VARCHAR(20) NOT NULL",
                    "ALTER TABLE inventory_items MODIFY COLUMN item_code VARCHAR(40) NOT NULL"
            }) {
                try {
                    jdbcTemplate.execute(ddl);
                } catch (Exception ignored) {
                    // H2 or already VARCHAR
                }
            }
            Integer legacyOrange = jdbcTemplate.queryForObject(
                    "SELECT COUNT(*) FROM sigils WHERE grade = 'ORANGE'", Integer.class);
            if (legacyOrange != null && legacyOrange > 0) {
                jdbcTemplate.update("UPDATE sigils SET grade = 'GOLD' WHERE grade = 'RED'");
                jdbcTemplate.update("UPDATE sigils SET grade = 'RED' WHERE grade = 'ORANGE'");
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
        if (profile == null) return;
        Instant now = Instant.now();
        if (profile.getLastActiveAt() == null || profile.getLastActiveAt().isBefore(now.minusSeconds(60))) {
            profile.setLastActiveAt(now);
            playerRepo.save(profile);
        }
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
            Object lock = lockForSession(session);
            Long guestIdToLoad = null;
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

        synchronized (defaultGuestLock) {
            PlayerProfile profile = playerRepo.findGuestProfilesOrderByIdAsc().stream()
                    .findFirst()
                    .orElseGet(() -> createStarterPlayer("Học Viên #01"));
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
        profile.setPlayerLevel(1);
        profile.setGold(getStarterGold());
        profile.setHeroExp(getStarterHeroExp());
        profile.setBreakthroughStones(getStarterBreakthroughStones());
        profile.setGems(getStarterGems());
        profile.setSummonTickets(getStarterSummonTickets());
        profile.setHighestClearedStage(0);
        profile.setFormationPattern(FormationPattern.BALANCED);
        profile.setPityCounter(0);
        // Give 10 minutes of starter AFK rewards so the chest looks alive right away
        profile.setLastAfkClaimAt(Instant.now().minusSeconds(600));
        profile.setLastActiveAt(Instant.now());
        profile.setQuickBattleUsedToday(0);
        profile.setQuickBattleResetDate(LocalDate.now());
        profile.setSoulCoins(getStarterSoulCoins());
        profile.setTalentEssence(getStarterTalentEssence());
        profile.setEquippedArtifactCode("ART_SUN_BLADE");
        profile.setUnlockedCodexCodes("SCI_AEGIS,CMB_KIRA,MAG_LYRA,SCI_NOVA");
        profile = playerRepo.save(profile);

        // Starter squad (5-slot 3x3 grid): Front (0,1), Mid (2), Back (3,4 empty)
        HeroInstance tank = createHero(profile.getId(), "SCI_AEGIS", 5);
        HeroInstance dpsFront = createHero(profile.getId(), "CMB_KIRA", 5);
        HeroInstance dpsMid = createHero(profile.getId(), "MAG_LYRA", 5);
        HeroInstance support = createHero(profile.getId(), "SCI_NOVA", 5);

        List<Long> starterSlotHeroIds = List.of(
                tank.getId(),     // slot 0 -> front
                dpsFront.getId(), // slot 1 -> front
                dpsMid.getId(),   // slot 2 -> mid
                support.getId(),  // slot 3 -> back
                -1L               // slot 4 -> back empty
        );

        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            FormationSlot slot = new FormationSlot();
            slot.setPlayerId(profile.getId());
            slot.setSlotIndex(i);
            long hid = starterSlotHeroIds.get(i);
            slot.setHeroInstanceId(hid > 0 ? hid : null);
            slotRepo.save(slot);
        }

        return profile;
    }

    private void ensureEpic6Backfill(PlayerProfile profile) {
        boolean dirty = false;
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
        if (!profile.hasTalentEssenceInitialized()) {
            profile.setTalentEssence(getStarterTalentEssence());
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
                createStarterSigil(profile.getId(), SigilType.CRIT, SigilGrade.GOLD);
            } else {
                createStarterSigil(profile.getId(), SigilType.ATTACK, SigilGrade.GREEN);
                createStarterSigil(profile.getId(), SigilType.LIFE, SigilGrade.GREEN);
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

    private HeroInstance createHero(Long playerId, String templateCode, int level) {
        HeroTemplate template = catalog.getHero(templateCode);
        HeroInstance h = new HeroInstance();
        h.setPlayerId(playerId);
        h.setTemplateCode(templateCode);
        h.setLevel(level);
        h.setTier(1);
        h.setStars(template.rarity().getBaseStars());
        h.setShards(0);
        return heroRepo.save(h);
    }

    private String truncateCodePoints(String value, int maxCodePoints) {
        if (value == null || value.codePointCount(0, value.length()) <= maxCodePoints) {
            return value;
        }
        return value.substring(0, value.offsetByCodePoints(0, maxCodePoints));
    }
}
