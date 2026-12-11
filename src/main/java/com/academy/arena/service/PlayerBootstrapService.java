package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.ArtifactInstance;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.InventoryItem;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.repository.ArtifactInstanceRepository;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.UserAccountRepository;
import com.academy.arena.security.AccountPrincipal;
import jakarta.servlet.http.HttpSession;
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

@Service
public class PlayerBootstrapService {

    public static final String GUEST_PLAYER_ID_ATTR = "ACADEMY_GUEST_PLAYER_ID";

    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final ArtifactInstanceRepository artifactRepo;
    private final InventoryItemRepository inventoryRepo;
    private final UserAccountRepository userAccountRepo;
    private final GameCatalog catalog;
    private final TransactionTemplate requiresNewTx;
    private final Object[] sessionLocks = createLockStripes(64);
    private final Object defaultGuestLock = new Object();

    public PlayerBootstrapService(PlayerProfileRepository playerRepo,
                                  HeroInstanceRepository heroRepo,
                                  FormationSlotRepository slotRepo,
                                  EquipmentInstanceRepository equipmentRepo,
                                  ArtifactInstanceRepository artifactRepo,
                                  InventoryItemRepository inventoryRepo,
                                  UserAccountRepository userAccountRepo,
                                  GameCatalog catalog,
                                  PlatformTransactionManager transactionManager) {
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.artifactRepo = artifactRepo;
        this.inventoryRepo = inventoryRepo;
        this.userAccountRepo = userAccountRepo;
        this.catalog = catalog;
        TransactionTemplate tx = new TransactionTemplate(transactionManager);
        tx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        this.requiresNewTx = tx;
    }

    private static Object[] createLockStripes(int count) {
        Object[] locks = new Object[count];
        for (int i = 0; i < count; i++) {
            locks[i] = new Object();
        }
        return locks;
    }

    @Transactional
    public PlayerProfile getOrCreateDefaultPlayer() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal principal) {
            PlayerProfile accountProfile = playerRepo.findById(principal.playerId())
                    .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi cho tài khoản " + principal.username()));
            ensureEpic6Backfill(accountProfile);
            return accountProfile;
        }

        if (RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attrs) {
            HttpSession session = attrs.getRequest().getSession(true);
            Object lock = sessionLocks[Math.floorMod(session.getId().hashCode(), sessionLocks.length)];
            Long guestIdToLoad = null;
            synchronized (lock) {
                Object attr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
                if (attr instanceof Long guestId) {
                    Optional<PlayerProfile> existing = playerRepo.findById(guestId)
                            .filter(p -> userAccountRepo.findByPlayerId(p.getId()).isEmpty());
                    if (existing.isPresent()) {
                        PlayerProfile guest = existing.get();
                        ensureEpic6Backfill(guest);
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
            Object attr = session.getAttribute(GUEST_PLAYER_ID_ATTR);
            if (attr instanceof Long guestId) {
                Optional<PlayerProfile> guestOpt = playerRepo.findById(guestId)
                        .filter(p -> userAccountRepo.findByPlayerId(p.getId()).isEmpty());
                if (guestOpt.isPresent()) {
                    PlayerProfile guest = guestOpt.get();
                    if (displayName != null && !displayName.isBlank()) {
                        guest.setUsername(safeName);
                        guest = playerRepo.save(guest);
                    }
                    ensureEpic6Backfill(guest);
                    return guest;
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
        profile.setGold(25000L);
        profile.setHeroExp(15000L);
        profile.setBreakthroughStones(400L);
        profile.setGems(3000L);
        profile.setSummonTickets(15);
        profile.setHighestClearedStage(0);
        profile.setFormationPattern(FormationPattern.BALANCED);
        profile.setPityCounter(0);
        // Give 10 minutes of starter AFK rewards so the chest looks alive right away
        profile.setLastAfkClaimAt(Instant.now().minusSeconds(600));
        profile.setQuickBattleUsedToday(0);
        profile.setQuickBattleResetDate(LocalDate.now());
        profile.setSoulCoins(400L);
        profile.setEquippedArtifactCode("ART_SUN_BLADE");
        profile = playerRepo.save(profile);

        // Starter squad: 1 Tank (front), 2 DPS (1 front, 1 back), 1 Support (back)
        HeroInstance tank = createHero(profile.getId(), "SCI_AEGIS", 5);
        HeroInstance dpsFront = createHero(profile.getId(), "CMB_KIRA", 5);
        HeroInstance dpsBack = createHero(profile.getId(), "MAG_LYRA", 5);
        HeroInstance support = createHero(profile.getId(), "SCI_NOVA", 5);

        List<Long> starterSlotHeroIds = List.of(
                tank.getId(),     // slot 0 (front)
                dpsFront.getId(), // slot 1 (front)
                -1L,              // slot 2 (front empty)
                dpsBack.getId(),  // slot 3 (back)
                support.getId(),  // slot 4 (back)
                -1L               // slot 5 (back empty)
        );

        for (int i = 0; i < 6; i++) {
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
                profile.setSoulCoins(400L);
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
        if (dirty) {
            playerRepo.save(profile);
        }
    }

    private void createStarterItem(Long playerId, InventoryItemCode code, int qty) {
        InventoryItem item = new InventoryItem();
        item.setPlayerId(playerId);
        item.setItemCode(code);
        item.setQuantity(qty);
        inventoryRepo.save(item);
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
