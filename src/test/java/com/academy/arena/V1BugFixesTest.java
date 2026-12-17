package com.academy.arena;

import com.academy.arena.domain.entity.DuelDiskProfile;
import com.academy.arena.domain.entity.DuelMonsterInstance;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.enums.DuelMonsterCode;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.DuelDiskProfileRepository;
import com.academy.arena.repository.DuelMonsterRepository;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.HeroShardStashRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.UserAccountRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.DuelDiskService;
import com.academy.arena.service.QuestService;
import com.academy.arena.service.BattlePassService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.SummonService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.io.InputStream;
import java.time.Duration;
import java.time.Instant;
import java.util.Properties;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class V1BugFixesTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private JdbcTemplate jdbcTemplate;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private UserAccountRepository userAccountRepo;
    @Autowired private GuestCleanupService guestCleanupService;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private SigilRepository sigilRepo;
    @Autowired private RelicRepository relicRepo;
    @Autowired private DuelDiskProfileRepository duelDiskProfileRepo;
    @Autowired private DuelMonsterRepository duelMonsterRepo;
    @Autowired private FriendshipRepository friendshipRepo;
    @Autowired private HeroShardStashRepository heroShardStashRepo;
    @Autowired private HeroInstanceRepository heroRepo;
    @Autowired private SummonService summonService;

    @Test
    void bug01ActiveGuestWithOldAfkClaimIsNotPurged() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        Long guestId = objectMapper.readTree(stateRes.getResponse().getContentAsString())
                .get("profile").get("id").asLong();

        // Simulate old AFK claim (48h ago) while guest was recently active (5m ago)
        PlayerProfile p = playerRepo.findById(guestId).orElseThrow();
        p.setLastAfkClaimAt(Instant.now().minus(Duration.ofHours(48)));
        p.setLastActiveAt(Instant.now().minus(Duration.ofMinutes(5)));
        playerRepo.saveAndFlush(p);

        guestCleanupService.purgeStaleOrphanGuests();
        assertTrue(playerRepo.existsById(guestId), "Active guest must NOT be purged just because AFK claim is old");

        // Now mark guest truly inactive (> 24h) -> stale cleanup must purge it
        p = playerRepo.findById(guestId).orElseThrow();
        p.setLastActiveAt(Instant.now().minus(Duration.ofHours(26)));
        playerRepo.saveAndFlush(p);

        guestCleanupService.purgeStaleOrphanGuests();
        assertFalse(playerRepo.existsById(guestId), "Inactive guest (>24h lastActiveAt) must be purged");
    }

    @Test
    void bug02GuestPurgeDeletesSigilsRelicsDuelDiskAndAllOwnedRecords() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        Long guestId = objectMapper.readTree(stateRes.getResponse().getContentAsString())
                .get("profile").get("id").asLong();

        // Seed a second Guest and a bidirectional friendship; both rows must be removed on purge.
        MockHttpSession friendSession = new MockHttpSession();
        MvcResult friendState = mockMvc.perform(get("/api/state").session(friendSession))
                .andExpect(status().isOk()).andReturn();
        Long friendId = objectMapper.readTree(friendState.getResponse().getContentAsString())
                .get("profile").get("id").asLong();
        friendshipRepo.save(new Friendship(guestId, friendId, Friendship.ACCEPTED));
        friendshipRepo.save(new Friendship(friendId, guestId, Friendship.ACCEPTED));
        assertEquals(1, friendshipRepo.findByPlayerId(guestId).size());
        assertEquals(1, friendshipRepo.findByFriendIdAndStatus(guestId, Friendship.ACCEPTED).size());

        // Seed sigil, relic, duel disk profile, and duel monster explicitly
        SigilInstance s = new SigilInstance();
        s.setPlayerId(guestId);
        s.setSigilType(SigilType.ATTACK);
        s.setGrade(SigilGrade.RED);
        s.setSkill1Code(TalentCode.values()[0]);
        s.setSkill1Grade(2);
        sigilRepo.save(s);

        RelicInstance r = new RelicInstance();
        r.setPlayerId(guestId);
        r.setSetType(RelicSetType.CRIMSON_FLAME);
        r.setSlotType(RelicSlotType.CROWN);
        r.setGrade(RelicGrade.LEGENDARY);
        r.setStars(1);
        r.setEnhanceLevel(0);
        relicRepo.save(r);

        DuelDiskProfile dd = duelDiskProfileRepo.findByPlayerId(guestId).orElseGet(() -> {
            DuelDiskProfile created = new DuelDiskProfile();
            created.setPlayerId(guestId);
            created.setLevel(5);
            created.setTier(1);
            return duelDiskProfileRepo.save(created);
        });
        assertNotNull(dd.getId());

        DuelMonsterInstance dm = new DuelMonsterInstance();
        dm.setPlayerId(guestId);
        dm.setMonsterCode(DuelMonsterCode.values()[0]);
        dm.setUnlocked(true);
        dm.setStars(1);
        dm.setShards(5);
        duelMonsterRepo.save(dm);

        assertTrue(sigilRepo.countByPlayerId(guestId) > 0);
        assertTrue(relicRepo.countByPlayerId(guestId) > 0);
        assertTrue(duelDiskProfileRepo.findByPlayerId(guestId).isPresent());
        assertTrue(duelMonsterRepo.countByPlayerId(guestId) > 0);

        boolean purged = guestCleanupService.purgeOrphanGuest(guestId);
        assertTrue(purged);
        assertFalse(playerRepo.existsById(guestId));
        assertTrue(playerRepo.existsById(friendId), "Other player's profile must remain intact");
        assertTrue(friendshipRepo.findByPlayerId(guestId).isEmpty(), "Outgoing friendships must be deleted");
        assertTrue(friendshipRepo.findByFriendIdAndStatus(guestId, Friendship.ACCEPTED).isEmpty(), "Incoming friendships must be deleted");
        assertEquals(0, sigilRepo.countByPlayerId(guestId));
        assertEquals(0, relicRepo.countByPlayerId(guestId));
        assertTrue(duelDiskProfileRepo.findByPlayerId(guestId).isEmpty());
        assertEquals(0, duelMonsterRepo.countByPlayerId(guestId));
        assertTrue(heroShardStashRepo.findByPlayerIdOrderByIdAsc(guestId).isEmpty());
    }

    @Test
    void bug03RegisteredAccountIsNeverPurgedByCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        mockMvc.perform(get("/api/state").session(session)).andExpect(status().isOk());

        String regBody = """
                {"username":"race_guard_user","password":"password123","displayName":"RaceGuard","keepGuestProgress":true}
                """;
        MvcResult regRes = mockMvc.perform(post("/api/auth/register")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(regBody))
                .andExpect(status().isOk())
                .andReturn();
        Long playerId = objectMapper.readTree(regRes.getResponse().getContentAsString()).get("playerId").asLong();

        // Attempt cleanup on registered profile must return false and preserve account & profile
        assertFalse(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(playerRepo.existsById(playerId));
        assertTrue(userAccountRepo.findByPlayerId(playerId).isPresent());
    }

    @Test
    void bug04DefaultMainPropertiesDisablesTestModeAndBalancedEconomyWorks() throws Exception {
        Properties props = new Properties();
        try (InputStream in = getClass().getClassLoader().getResourceAsStream("application.properties")) {
            // Confirm production file directly from src/main/resources
        }
        try (InputStream in = java.nio.file.Files.newInputStream(
                java.nio.file.Path.of("src/main/resources/application.properties"))) {
            props.load(in);
        }
        String val = props.getProperty("academy.starter.test-mode", "");
        assertTrue(val.equals("false") || val.endsWith(":false}"),
                "Default application.properties must default academy.starter.test-mode to false, got: " + val);

        // Verify balanced starter values when starterTestMode=false
        PlayerBootstrapService balanced = new PlayerBootstrapService(
                null, null, null, null, null, null, null, null, null, null, null, null, null, false
        );
        assertEquals(12_000L, balanced.getStarterGold());
        assertEquals(1_500L, balanced.getStarterGems());
        assertEquals(10, balanced.getStarterSummonTickets());
    }

    @Test
    void bug12RepeatedBootstrapDoesNotDuplicateStarterBackfill() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult first = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        Long playerId = objectMapper.readTree(first.getResponse().getContentAsString())
                .get("profile").get("id").asLong();

        String[] tables = {"equipment_instances", "artifact_instances", "inventory_items", "talent_items", "sigils", "relics"};
        List<Integer> firstCounts = new ArrayList<>();
        for (String table : tables) {
            firstCounts.add(jdbcTemplate.queryForObject(
                    "SELECT COUNT(*) FROM " + table + " WHERE player_id = ?", Integer.class, playerId));
        }

        mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk());

        List<Integer> secondCounts = new ArrayList<>();
        for (String table : tables) {
            secondCounts.add(jdbcTemplate.queryForObject(
                    "SELECT COUNT(*) FROM " + table + " WHERE player_id = ?", Integer.class, playerId));
        }
        assertEquals(firstCounts, secondCounts,
                "Repeated bootstrap must not duplicate starter equipment, artifacts, inventory, talents, sigils or relics");
    }

    @Test
    void bug11SharedHeroGrantEntryPointCannotBypassFiveHundredSlotLimit() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        Long playerId = objectMapper.readTree(stateRes.getResponse().getContentAsString())
                .get("profile").get("id").asLong();
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();

        long existingHeroes = heroRepo.countByPlayerId(playerId);
        int heroesToAdd = (int) (500 - existingHeroes);
        assertTrue(heroesToAdd >= 0, "Test guest should start below the hero storage cap");
        List<HeroInstance> heroes = new ArrayList<>();
        for (int i = 0; i < heroesToAdd; i++) {
            HeroInstance hero = new HeroInstance();
            hero.setPlayerId(playerId);
            hero.setTemplateCode("CAP_TEST_" + i);
            hero.setLevel(1);
            hero.setTier(1);
            hero.setStars(1);
            hero.setShards(0);
            heroes.add(hero);
        }
        heroRepo.saveAll(heroes);
        heroRepo.flush();
        assertEquals(500, heroRepo.countByPlayerId(playerId));

        assertThrows(IllegalStateException.class, () -> summonService.grantHero(
                profile, Rarity.SSR, null, null, new HashSet<>(), ThreadLocalRandom.current()
        ));
        assertEquals(500, heroRepo.countByPlayerId(playerId),
                "Direct calls to the shared grant method must not exceed the hero storage cap");
    }

    @Test
    void bug05FormationRejectsDuplicateSlotIndexesExplicitly() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = objectMapper.readTree(stateRes.getResponse().getContentAsString()).get("profile").get("id").asLong();
        HeroInstance hero0 = new HeroInstance();
        hero0.setPlayerId(playerId);
        hero0.setTemplateCode("SCI_AEGIS");
        hero0.setLevel(5);
        hero0.setTier(1);
        hero0.setStars(3);
        hero0.setShards(0);
        hero0 = heroRepo.save(hero0);
        HeroInstance hero1 = new HeroInstance();
        hero1.setPlayerId(playerId);
        hero1.setTemplateCode("CMB_KIRA");
        hero1.setLevel(5);
        hero1.setTier(1);
        hero1.setStars(3);
        hero1.setShards(0);
        hero1 = heroRepo.save(hero1);
        long h0 = hero0.getId();
        long h1 = hero1.getId();

        String dupSlotBody = """
                {
                  "pattern": "BALANCED",
                  "slots": [
                    {"slotIndex": 0, "heroInstanceId": %d},
                    {"slotIndex": 0, "heroInstanceId": %d}
                  ]
                }
                """.formatted(h0, h1);

        mockMvc.perform(put("/api/formation")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(dupSlotBody))
                .andExpect(status().isBadRequest());
    }

    @Autowired private DuelDiskService duelDiskService;
    @Autowired private QuestService questService;

    @Test
    void duelDiskInitializationIsSerializedAcrossConcurrentRequests() throws Exception {
        PlayerProfile profile = bootstrapService.createNewPlayerProfile("Duel Disk Race Test");
        ExecutorService executor = Executors.newFixedThreadPool(2);
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        try {
            Future<?> first = executor.submit(() -> {
                ready.countDown();
                start.await();
                duelDiskService.ensureInitialized(profile.getId());
                return null;
            });
            Future<?> second = executor.submit(() -> {
                ready.countDown();
                start.await();
                duelDiskService.ensureInitialized(profile.getId());
                return null;
            });

            assertTrue(ready.await(5, TimeUnit.SECONDS));
            start.countDown();
            first.get(15, TimeUnit.SECONDS);
            second.get(15, TimeUnit.SECONDS);

            assertEquals(DuelMonsterCode.values().length,
                    duelMonsterRepo.findByPlayerIdOrderByIdAsc(profile.getId()).size());
            assertTrue(duelDiskProfileRepo.findByPlayerId(profile.getId()).isPresent());
        } finally {
            executor.shutdownNow();
        }
    }


    @Test
    void guildBossBattleAwardsBattlePassBattleXp() {
        PlayerProfile profile = bootstrapService.createNewPlayerProfile("Guild Boss Pass XP Test");
        int initialXp = profile.getPassXp();

        questService.recordGuildAction(profile.getId(), true);

        PlayerProfile updated = playerRepo.findById(profile.getId()).orElseThrow();
        assertEquals(initialXp + BattlePassService.BATTLE_XP, updated.getPassXp());
        assertEquals(BattlePassService.BATTLE_XP, updated.getPassBattleXpToday());
    }

}
