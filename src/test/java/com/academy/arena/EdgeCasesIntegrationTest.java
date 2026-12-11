package com.academy.arena;

import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.PveProgress;
import com.academy.arena.domain.entity.ShopDailyState;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.academy.arena.repository.ShopDailyStateRepository;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class EdgeCasesIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private PlayerBootstrapService bootstrapService;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private HeroInstanceRepository heroRepo;

    @Autowired
    private FormationSlotRepository slotRepo;

    @Autowired
    private EquipmentInstanceRepository equipmentRepo;

    @Autowired
    private PveProgressRepository pveRepo;

    @Autowired
    private InventoryItemRepository inventoryRepo;

    @Autowired
    private ArenaProfileRepository arenaRepo;

    @Autowired
    private GuildRepository guildRepo;

    @Autowired
    private GuildMemberRepository guildMemberRepo;

    @Autowired
    private ShopDailyStateRepository shopDailyRepo;

    @Test
    void arenaLeaderboardOrderAndDailyLimitAreEnforced() throws Exception {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        MvcResult ovRes = mockMvc.perform(get("/api/arena/overview"))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode ov = objectMapper.readTree(ovRes.getResponse().getContentAsString());

        JsonNode lb = ov.get("leaderboard");
        assertTrue(lb.size() >= 7);
        int expectedPlayerRank = -1;
        for (int i = 0; i < lb.size(); i++) {
            JsonNode row = lb.get(i);
            assertEquals(i + 1, row.get("rank").asInt());
            if (row.get("isPlayer").asBoolean()) {
                expectedPlayerRank = i + 1;
            }
            if (i > 0) {
                JsonNode prev = lb.get(i - 1);
                int prevRating = prev.get("rating").asInt();
                int curRating = row.get("rating").asInt();
                assertTrue(prevRating >= curRating,
                        "Leaderboard must be descending: " + prevRating + " vs " + curRating);
                if (prevRating == curRating) {
                    assertTrue(prev.get("combatPower").asInt() >= row.get("combatPower").asInt());
                }
            }
        }
        assertEquals(expectedPlayerRank, ov.get("playerRank").asInt());

        ArenaProfile savedArena = arenaRepo.findByPlayerId(profile.getId()).orElseThrow();
        int savedAttempts = savedArena.getDailyAttemptsUsed();
        try {
            int used = ov.get("dailyAttemptsUsed").asInt();
            int limit = ov.get("dailyAttemptsLimit").asInt();
            for (int i = used; i < limit; i++) {
                mockMvc.perform(post("/api/arena/challenge/0"))
                        .andExpect(status().isOk());
            }
            mockMvc.perform(post("/api/arena/challenge/0"))
                    .andExpect(status().isConflict());
        } finally {
            ArenaProfile latest = arenaRepo.findByPlayerId(profile.getId()).orElseThrow();
            latest.setDailyAttemptsUsed(savedAttempts);
            arenaRepo.save(latest);
        }
    }

    @Test
    void losingDungeonStillDeductsAttemptAndTowerExceedsFloor50() throws Exception {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();

        List<FormationSlot> originalSlots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId());
        List<Long> savedSlotHeroIds = new ArrayList<>();
        for (FormationSlot s : originalSlots) {
            savedSlotHeroIds.add(s.getHeroInstanceId());
        }

        HeroInstance soloWeak = new HeroInstance();
        soloWeak.setPlayerId(profile.getId());
        soloWeak.setTemplateCode("DIV_AURORA");
        soloWeak.setLevel(1);
        soloWeak.setTier(1);
        soloWeak.setStars(Rarity.R.getBaseStars());
        soloWeak.setShards(0);
        soloWeak = heroRepo.save(soloWeak);

        mockMvc.perform(get("/api/pve/overview")).andExpect(status().isOk());
        PveProgress savedProg = pveRepo.findByPlayerId(profile.getId()).orElseThrow();
        int savedTowerFloor = savedProg.getHighestTowerFloor();
        int savedStonesUsed = savedProg.getStoneDungeonUsed();
        long savedDailyBossDmg = savedProg.getDailyBossDamage();
        String savedMilestones = savedProg.getClaimedBossMilestones();

        try {
            for (int i = 0; i < originalSlots.size(); i++) {
                FormationSlot s = originalSlots.get(i);
                s.setHeroInstanceId(i == 0 ? soloWeak.getId() : null);
                slotRepo.save(s);
            }

            if (savedStonesUsed >= 2) {
                savedProg.setStoneDungeonUsed(0);
                pveRepo.save(savedProg);
            }

            JsonNode beforeOv = objectMapper.readTree(
                    mockMvc.perform(get("/api/pve/overview")).andReturn().getResponse().getContentAsString()
            );
            int stonesUsedBefore = findDungeonUsed(beforeOv, "STONES");

            MvcResult lossRes = mockMvc.perform(post("/api/pve/dungeon/STONES/battle").param("tier", "3"))
                    .andExpect(status().isOk())
                    .andReturn();
            JsonNode lossJson = objectMapper.readTree(lossRes.getResponse().getContentAsString());
            assertFalse(lossJson.get("victory").asBoolean(), "Solo Lv.1 R hero should lose Tier 3 dungeon");

            JsonNode afterOv = objectMapper.readTree(
                    mockMvc.perform(get("/api/pve/overview")).andReturn().getResponse().getContentAsString()
            );
            assertEquals(stonesUsedBefore + 1, findDungeonUsed(afterOv, "STONES"));

            if (stonesUsedBefore + 1 < 2) {
                mockMvc.perform(post("/api/pve/dungeon/STONES/battle").param("tier", "3"))
                        .andExpect(status().isOk());
            }
            mockMvc.perform(post("/api/pve/dungeon/STONES/battle").param("tier", "3"))
                    .andExpect(status().isConflict());

            for (int i = 0; i < originalSlots.size(); i++) {
                FormationSlot s = originalSlots.get(i);
                s.setHeroInstanceId(savedSlotHeroIds.get(i));
                slotRepo.save(s);
            }

            PveProgress floorProg = pveRepo.findByPlayerId(profile.getId()).orElseThrow();
            floorProg.setHighestTowerFloor(50);
            pveRepo.save(floorProg);

            mockMvc.perform(post("/api/pve/tower/battle"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.stageCode").value("T-51"));

            floorProg = pveRepo.findByPlayerId(profile.getId()).orElseThrow();
            floorProg.setHighestTowerFloor(250);
            pveRepo.save(floorProg);

            mockMvc.perform(get("/api/pve/overview"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.maxTowerFloor").value(0))
                    .andExpect(jsonPath("$.nextTowerRecommendedPower", greaterThan(0)));

            floorProg = pveRepo.findByPlayerId(profile.getId()).orElseThrow();
            floorProg.setDailyBossDamage(Math.max(15_000L, floorProg.getDailyBossDamage()));
            pveRepo.save(floorProg);
            JsonNode bossOv = objectMapper.readTree(
                    mockMvc.perform(get("/api/pve/overview")).andReturn().getResponse().getContentAsString()
            );
            if (!bossOv.get("boss").get("milestones").get(0).get("claimed").asBoolean()) {
                mockMvc.perform(post("/api/pve/boss/claim/0")).andExpect(status().isOk());
            }
            mockMvc.perform(post("/api/pve/boss/claim/0")).andExpect(status().isConflict());
        } finally {
            for (int i = 0; i < originalSlots.size(); i++) {
                FormationSlot s = originalSlots.get(i);
                s.setHeroInstanceId(savedSlotHeroIds.get(i));
                slotRepo.save(s);
            }
            heroRepo.deleteById(soloWeak.getId());
            PveProgress restoreProg = pveRepo.findByPlayerId(profile.getId()).orElse(null);
            if (restoreProg != null) {
                restoreProg.setHighestTowerFloor(savedTowerFloor);
                restoreProg.setStoneDungeonUsed(savedStonesUsed);
                restoreProg.setDailyBossDamage(savedDailyBossDmg);
                restoreProg.setClaimedBossMilestones(savedMilestones);
                pveRepo.save(restoreProg);
            }
        }
    }

    @Test
    void guildLimitsShopInventoryHeroStarUpAndErrorHandlingWork() throws Exception {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        long savedSoulCoins = profile.getSoulCoins();
        profile.setGold(Math.max(profile.getGold(), 50_000L));
        profile.setGems(Math.max(profile.getGems(), 2_000L));
        playerRepo.save(profile);

        // 1. Guild Donate limit (3/day) & Boss limit (2/day), restoring member/guild state afterwards
        JsonNode guildOv = objectMapper.readTree(
                mockMvc.perform(get("/api/guild/overview")).andReturn().getResponse().getContentAsString()
        );
        GuildMember savedMember = guildMemberRepo.findByPlayerId(profile.getId()).orElseThrow();
        Long savedGuildId = savedMember.getGuildId();
        String savedRoleTitle = savedMember.getRoleTitle();
        int savedDonations = savedMember.getDonationsUsedToday();
        int savedBossAttempts = savedMember.getBossAttemptsUsedToday();
        boolean joinedTemporaryGuild = false;
        long tempJoinedGuildId = -1L;

        try {
            if (!guildOv.get("inGuild").asBoolean()) {
                tempJoinedGuildId = guildOv.get("directory").get(0).get("id").asLong();
                mockMvc.perform(post("/api/guild/join/" + tempJoinedGuildId)).andExpect(status().isOk());
                joinedTemporaryGuild = true;
                guildOv = objectMapper.readTree(
                        mockMvc.perform(get("/api/guild/overview")).andReturn().getResponse().getContentAsString()
                );
            }

            int donationsUsed = guildOv.get("memberStatus").get("donationsUsedToday").asInt();
            int donateLimit = guildOv.get("memberStatus").get("dailyDonateLimit").asInt();
            for (int i = donationsUsed; i < donateLimit; i++) {
                mockMvc.perform(post("/api/guild/donate").param("type", "GOLD")).andExpect(status().isOk());
            }
            mockMvc.perform(post("/api/guild/donate").param("type", "GOLD")).andExpect(status().isConflict());

            int bossUsed = guildOv.get("memberStatus").get("bossAttemptsUsedToday").asInt();
            int bossLimit = guildOv.get("memberStatus").get("dailyBossLimit").asInt();
            for (int i = bossUsed; i < bossLimit; i++) {
                mockMvc.perform(post("/api/guild/boss/battle")).andExpect(status().isOk());
            }
            mockMvc.perform(post("/api/guild/boss/battle")).andExpect(status().isConflict());
        } finally {
            if (joinedTemporaryGuild) {
                Guild joinedG = guildRepo.findById(tempJoinedGuildId).orElse(null);
                if (joinedG != null && joinedG.getMemberCount() > 0) {
                    joinedG.setMemberCount(joinedG.getMemberCount() - 1);
                    guildRepo.save(joinedG);
                }
            }
            GuildMember latestMember = guildMemberRepo.findByPlayerId(profile.getId()).orElseThrow();
            latestMember.setGuildId(savedGuildId);
            latestMember.setRoleTitle(savedRoleTitle);
            latestMember.setDonationsUsedToday(savedDonations);
            latestMember.setBossAttemptsUsedToday(savedBossAttempts);
            guildMemberRepo.save(latestMember);
        }

        // 2. Shop: duplicate offer -> 409; insufficient currency -> 409
        JsonNode shopJson = objectMapper.readTree(
                mockMvc.perform(get("/api/shop")).andReturn().getResponse().getContentAsString()
        );
        ShopDailyState savedShop = shopDailyRepo.findByPlayerId(profile.getId()).orElseThrow();
        int savedShopRefreshes = savedShop.getRefreshesUsedToday();
        String savedShopCodes = savedShop.getPurchasedCodes();

        try {
            String offerCode = null;
            for (JsonNode off : shopJson.get("generalOffers")) {
                if (!off.get("purchased").asBoolean()) {
                    offerCode = off.get("code").asText();
                    break;
                }
            }
            if (offerCode == null) {
                shopJson = objectMapper.readTree(
                        mockMvc.perform(post("/api/shop/refresh")).andExpect(status().isOk()).andReturn().getResponse().getContentAsString()
                );
                offerCode = shopJson.get("generalOffers").get(0).get("code").asText();
            }
            mockMvc.perform(post("/api/shop/buy/" + offerCode)).andExpect(status().isOk());
            mockMvc.perform(post("/api/shop/buy/" + offerCode)).andExpect(status().isConflict());

            PlayerProfile fresh = bootstrapService.getOrCreateDefaultPlayer();
            fresh.setSoulCoins(0L);
            playerRepo.save(fresh);
            mockMvc.perform(post("/api/shop/buy/SOUL_STONES_150")).andExpect(status().isConflict());
        } finally {
            PlayerProfile restoreSoul = bootstrapService.getOrCreateDefaultPlayer();
            restoreSoul.setSoulCoins(savedSoulCoins);
            playerRepo.save(restoreSoul);

            ShopDailyState restoreShop = shopDailyRepo.findByPlayerId(profile.getId()).orElseThrow();
            restoreShop.setRefreshesUsedToday(savedShopRefreshes);
            restoreShop.setPurchasedCodes(savedShopCodes);
            shopDailyRepo.save(restoreShop);
        }

        // 3. Inventory: 0 quantity -> 409; invalid heroId -> 400
        inventoryRepo.findByPlayerIdAndItemCode(profile.getId(), InventoryItemCode.EXP_POUCH)
                .ifPresent(it -> {
                    it.setQuantity(0);
                    inventoryRepo.save(it);
                });
        mockMvc.perform(post("/api/inventory/open").param("itemCode", "EXP_POUCH"))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "SHARD_SELECTOR_25")
                        .param("heroId", "9999999"))
                .andExpect(status().is4xxClientError());

        // 4. Hero Star-Up: 50 shards + same-faction fodder with equipped gear
        HeroInstance targetHero = new HeroInstance();
        targetHero.setPlayerId(profile.getId());
        targetHero.setTemplateCode("DIV_AURORA");
        targetHero.setLevel(1);
        targetHero.setTier(1);
        targetHero.setStars(Rarity.R.getBaseStars());
        targetHero.setShards(50);
        targetHero = heroRepo.save(targetHero);

        HeroInstance fodderHero = new HeroInstance();
        fodderHero.setPlayerId(profile.getId());
        fodderHero.setTemplateCode("DIV_SOLARION");
        fodderHero.setLevel(1);
        fodderHero.setTier(1);
        fodderHero.setStars(Rarity.SR.getBaseStars());
        fodderHero.setShards(0);
        fodderHero = heroRepo.save(fodderHero);

        EquipmentInstance fodderGear = new EquipmentInstance();
        fodderGear.setPlayerId(profile.getId());
        fodderGear.setSlotType(EquipmentSlotType.WEAPON);
        fodderGear.setSetType(EquipmentSetType.VALOR);
        fodderGear.setGrade(EquipmentGrade.GREEN);
        fodderGear.setEnhanceLevel(0);
        fodderGear.setEquippedHeroId(fodderHero.getId());
        fodderGear = equipmentRepo.save(fodderGear);

        try {
            mockMvc.perform(post("/api/heroes/" + targetHero.getId() + "/star-up"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.stars").value(Rarity.R.getBaseStars() + 1))
                    .andExpect(jsonPath("$.shards").value(0));

            mockMvc.perform(post("/api/heroes/" + targetHero.getId() + "/star-up")
                            .param("fodderHeroId", String.valueOf(fodderHero.getId())))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.stars").value(Rarity.R.getBaseStars() + 2));

            assertTrue(heroRepo.findById(fodderHero.getId()).isEmpty(), "Fodder hero should be consumed");
            EquipmentInstance afterGear = equipmentRepo.findById(fodderGear.getId()).orElseThrow();
            assertNull(afterGear.getEquippedHeroId(), "Gear on fodder hero should be cleanly unequipped");
        } finally {
            equipmentRepo.deleteById(fodderGear.getId());
            heroRepo.findById(fodderHero.getId()).ifPresent(heroRepo::delete);
            heroRepo.findById(targetHero.getId()).ifPresent(heroRepo::delete);
        }

        // 5. Malformed enum input returns sanitized 400 message without leaking exception details
        mockMvc.perform(post("/api/pve/dungeon/INVALID_TYPE/battle"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("Dữ liệu gửi lên không đúng định dạng."));
    }

    private int findDungeonUsed(JsonNode pveOverview, String dungeonType) {
        for (JsonNode d : pveOverview.get("dungeons")) {
            if (dungeonType.equals(d.get("type").asText())) {
                return d.get("usedToday").asInt();
            }
        }
        fail("Dungeon not found in overview: " + dungeonType);
        return -1;
    }
}
