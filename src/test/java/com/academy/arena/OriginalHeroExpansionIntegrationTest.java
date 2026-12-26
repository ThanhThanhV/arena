package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** E7 + E6 + E5 + E3 — Kiểm thử tích hợp 6 hệ thống mở rộng trên màn tướng gốc UIMyHero. */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalHeroExpansionIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalHeroExpansionCatalog catalog;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private com.academy.arena.repository.OriginalHeroExpansionStateRepository expansionStateRepo;
    @Autowired private com.academy.arena.service.OriginalHeroExpansionService expansionService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalApkExpansionTables() {
        assertEquals(48, catalog.allExclusives().size());
        assertNotNull(catalog.exclusiveForHero(11514)); // Saitama — Găng Tay Cự Nhân
        assertEquals("Găng Tay Cự Nhân", catalog.exclusiveForHero(11514).name());
        assertEquals(7, catalog.allFollowerGrades().size());
        assertEquals(9, catalog.allStands().size());
        assertNotNull(catalog.standForHero(11514)); // Saitama — The Hand
        assertEquals("The Hand", catalog.standForHero(11514).name());
        assertEquals(11, catalog.allOrbments().size());
        assertTrue(catalog.allOrbmentHoles().size() >= 6);
        assertEquals(40, catalog.allOrbmentGems().size());
        assertEquals(16, catalog.allTotems().size());
    }

    @Autowired private com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog progression;

    private long rawAid(int group, int attr, int upToStar) {
        return catalog.aidNodes(group).stream().filter(n -> n.starId() <= upToStar)
                .flatMap(n -> n.attributes().stream()).filter(p -> p.id() == attr).mapToLong(p -> p.val()).sum();
    }

    @Test
    void aidProjectAccumulatesBothTreesAndConvertsGrowthLikeTheClient() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(playerId);
        hero.setOriginalHeroId(11514L);
        hero.setLevel(200);
        hero.setStars(18);
        long hid = heroRepo.save(hero).getId();
        String base = "/api/original-heroes/expansions/" + hid;
        getJson(session, base);
        var st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        st.setAidStarId(14);
        expansionStateRepo.save(st);
        int group = catalog.aidGroupForHero(11514);
        var star = progression.getStarProgression(11514L, 18);
        var brk = progression.getBreakthrough(11514L, 0);
        double hpScale = 200 * (star.racialLifeMultiple() / 1e4) * (brk.lifeMultiple() / 1e4) / 1e4;

        var before = expansionService.computeHeroAttrMap(hid);
        assertEquals(rawAid(group, 22, 14) * hpScale, before.get(6), 2.0, "Tăng trưởng HP phải quy đổi theo cấp/sao/đột phá");
        assertEquals(rawAid(group, 24, 14) * 200 / 10000.0, before.get(8), 2.0);
        for (int growth = 22; growth <= 25; growth++) assertFalse(before.containsKey(growth));

        // Xem Cây Tà Ác không được làm mất chỉ số Cây Sự Sống
        JsonNode switched = postJson(session, base + "/aid/tree?tree=2").path("overview").path("aidProject");
        assertEquals(before, expansionService.computeHeroAttrMap(hid));
        assertEquals(300, switched.path("completionRate").asInt());
        assertEquals(28, switched.path("maxStarId").asInt());
        assertFalse(switched.path("totalAttributes").isEmpty());

        // Nút 15 cần 23 sao (TAB_GlobleValue 10388)
        assertNotEquals(200, mockMvc.perform(post(base + "/aid/activate").session(session).with(csrf()))
                .andReturn().getResponse().getStatus());
        st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        assertEquals(14, st.getAidStarId());
        st.setAidStarId(20);
        expansionStateRepo.save(st);
        assertEquals(rawAid(group, 22, 20) * hpScale, expansionService.computeHeroAttrMap(hid).get(6), 2.0);
    }

    @Test
    void exclusiveGradesAddTheirSkillAttributesAndReachCombat() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(playerId);
        hero.setOriginalHeroId(11512L); // Mikasa
        hero.setLevel(100);
        hero.setStars(18);
        long hid = heroRepo.save(hero).getId();
        getJson(session, "/api/original-heroes/expansions/" + hid);
        var st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        st.setExclusiveActivated(true);
        st.setExclusiveLevel(300);
        st.setExclusiveGrade(2);
        expansionStateRepo.save(st);
        assertFalse(expansionService.computeCombatExtras(hid).exclusiveSkills().contains(11151231));
        long physBefore = expansionService.computeHeroAttrMap(hid).getOrDefault(14, 0L);
        st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        st.setExclusiveGrade(3);
        expansionStateRepo.save(st);
        assertTrue(expansionService.computeCombatExtras(hid).exclusiveSkills().containsAll(java.util.List.of(11151221, 11151231)));
        assertEquals(1000L, expansionService.computeHeroAttrMap(hid).getOrDefault(14, 0L) - physBefore, "Bậc 3: ST vật lý +10%");
    }

    @Test
    void everyExclusiveSkillIsEitherAnAttributeOrACombatEffect() {
        java.util.Set<Integer> elsewhere = java.util.Set.of(15150221, 15250121, 15251321); // skill1ExtraCurseChance
        assertEquals(243, catalog.exclusiveSkills().size());
        java.util.Set<Integer> missing = new java.util.TreeSet<>();
        catalog.exclusiveSkills().forEach((id, attrs) -> {
            if (attrs.isEmpty() && !elsewhere.contains(id) && !com.academy.arena.service.ExclusiveSkillCatalog.isDefined(id)) missing.add(id);
        });
        assertEquals(java.util.Set.of(), missing);
    }

    @Test
    void aidSkillSelectionAndExclusiveCurseReachCombat() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(playerId);
        hero.setOriginalHeroId(52501L); // Meliodas (Ác Ma)
        hero.setLevel(100);
        hero.setStars(18);
        long hid = heroRepo.save(hero).getId();
        String base = "/api/original-heroes/expansions/" + hid;
        getJson(session, base);

        // Nút chưa thắp sáng: từ chối
        assertNotEquals(200, mockMvc.perform(post(base + "/aid/skill?starId=5&index=1").session(session).with(csrf()))
                .andReturn().getResponse().getStatus());

        var st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        st.setAidStarId(19);
        st.setExclusiveActivated(true);
        st.setExclusiveLevel(50);
        st.setExclusiveGrade(2);
        expansionStateRepo.save(st);
        assertEquals(4, expansionService.computeCombatExtras(hid).aidRound(), "Mức cánh mở trận theo TAB_AidProject.Round");

        assertTrue(expansionService.computeCombatExtras(hid).aidSkillLevels().isEmpty(), "Chưa chọn thì chưa có hiệu lực");
        JsonNode picked = postJson(session, base + "/aid/skill?starId=5&index=1");
        JsonNode node5 = picked.path("overview").path("aidProject").path("nodes").get(4);
        assertEquals("Thiên Sứ Mây Màu", node5.path("skills").get(0).path("name").asText());
        assertTrue(node5.path("skills").get(0).path("selected").asBoolean());
        postJson(session, base + "/aid/skill?starId=14&index=2");
        assertEquals(java.util.Map.of(1405, 1, 1416, 1), expansionService.computeCombatExtras(hid).aidSkillLevels());
        assertEquals(2000L, expansionService.computeHeroAttrMap(hid).getOrDefault(103, 0L),
                "Thiên Sứ Thai +10% và Vũ Khí Độc Quyền Bậc 1 +10% kháng bạo");
        postJson(session, base + "/aid/skill?starId=19&index=1");
        assertEquals(2, expansionService.computeCombatExtras(hid).aidSkillLevels().get(1405), "Cây Tà Ác thay cho cấp 1");
        assertEquals(0.25, expansionService.computeCombatExtras(hid).skill1ExtraCurseChance(), 1e-9);
        assertNotEquals(200, mockMvc.perform(post(base + "/aid/skill?starId=5&index=9").session(session).with(csrf()))
                .andReturn().getResponse().getStatus());
    }

    @Test
    void fullWorkflowAllSixHeroExpansionsBoostCombatPower() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode st0 = getJson(session, "/api/state");
        long playerId = st0.path("profile").path("id").asLong();

        // Tạo bản thể Saitama (11514) 18★ — có đủ cả Exclusive (Găng Tay Cự Nhân), AidProject, Stand (The Hand), Follower, Orbment, Totem!
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(50_000_000L);
        p.setGems(50_000L);
        p.setBreakthroughStones(100_000L);
        playerRepo.save(p);

        OriginalHeroInstance saitama = new OriginalHeroInstance();
        saitama.setPlayerId(playerId);
        saitama.setOriginalHeroId(11514L);
        saitama.setLevel(100);
        saitama.setBreakthrough(5);
        saitama.setStars(18);
        saitama.setShards(0);
        saitama = heroRepo.save(saitama);
        long hid = saitama.getId();

        // Xếp Saitama vào đội hình để kiểm tra biến thiên Lực Chiến
        mockMvc.perform(put("/api/original-heroes/formation")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":" + hid + "},"
                                + "{\"slotIndex\":1,\"originalHeroInstanceId\":null},{\"slotIndex\":2,\"originalHeroInstanceId\":null},"
                                + "{\"slotIndex\":3,\"originalHeroInstanceId\":null},{\"slotIndex\":4,\"originalHeroInstanceId\":null}]}"))
                .andExpect(status().isOk());

        long powerBefore = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerBefore > 0);

        // 0. Overview
        JsonNode ov = getJson(session, "/api/original-heroes/expansions/" + hid);
        assertTrue(ov.path("exclusive").path("supported").asBoolean());
        assertTrue(ov.path("aidProject").path("supported").asBoolean());
        assertTrue(ov.path("stand").path("supported").asBoolean());
        assertEquals("Găng Tay Cự Nhân", ov.path("exclusive").path("name").asText());
        assertEquals("The Hand", ov.path("stand").path("name").asText());

        // 1. E7a Exclusive: Kích hoạt -> Tăng cấp +5
        JsonNode exAct = postJson(session, "/api/original-heroes/expansions/" + hid + "/exclusive/activate");
        assertTrue(exAct.path("overview").path("exclusive").path("activated").asBoolean());
        JsonNode exLv = postJson(session, "/api/original-heroes/expansions/" + hid + "/exclusive/level-up?times=5");
        assertEquals(6, exLv.path("overview").path("exclusive").path("level").asInt());

        // 2. E7b AidProject: Thắp sáng 2 nút liên tiếp
        JsonNode aid1 = postJson(session, "/api/original-heroes/expansions/" + hid + "/aid/activate");
        assertEquals(1, aid1.path("overview").path("aidProject").path("currentStarId").asInt());
        JsonNode aid2 = postJson(session, "/api/original-heroes/expansions/" + hid + "/aid/activate");
        assertEquals(2, aid2.path("overview").path("aidProject").path("currentStarId").asInt());

        // 3. E7c Follower: Thăng 2 bậc -> Tẩy luyện -> Lưu
        postJson(session, "/api/original-heroes/expansions/" + hid + "/follower/upgrade");
        JsonNode fol2 = postJson(session, "/api/original-heroes/expansions/" + hid + "/follower/upgrade");
        assertEquals(2, fol2.path("overview").path("follower").path("grade").asInt());
        assertEquals(1, fol2.path("overview").path("follower").path("randomStats").size());

        JsonNode folRoll = objectMapper.readTree(mockMvc.perform(
                        post("/api/original-heroes/expansions/" + hid + "/follower/roll")
                                .session(session).with(csrf())
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"lockedSlots\":[]}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals(1, folRoll.path("overview").path("follower").path("pendingStats").size());
        JsonNode folSave = postJson(session, "/api/original-heroes/expansions/" + hid + "/follower/save");
        assertEquals(0, folSave.path("overview").path("follower").path("pendingStats").size());

        // 4. E6 Stand: Kích hoạt -> Bồi dưỡng 2 lần
        JsonNode stAct = postJson(session, "/api/original-heroes/expansions/" + hid + "/stand/activate");
        assertTrue(stAct.path("overview").path("stand").path("activated").asBoolean());
        JsonNode stTr = postJson(session, "/api/original-heroes/expansions/" + hid + "/stand/train");
        assertEquals(1, stTr.path("overview").path("stand").path("level").asInt());
        assertTrue(stTr.path("overview").path("stand").path("hpBonus").asLong() > 0);

        // 5. E5 Orbment: Trang bị Máy Dẫn Lực #1 -> Nâng sao -> Khảm Bảo Thạch -> Ghép 3->1
        JsonNode orbEq = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/equip?orbmentId=1");
        assertTrue(orbEq.path("overview").path("orbment").path("equipped").asBoolean());
        JsonNode orbStar = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/star-up");
        assertEquals(2, orbStar.path("overview").path("orbment").path("star").asInt());
        JsonNode orbSock = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/socket?hole=1&gemId=1");
        assertFalse(orbSock.path("overview").path("orbment").path("holes").get(0).path("equippedGem").isNull());
        JsonNode orbComp = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/compose-gem?gemId=1");
        assertTrue(orbComp.path("extra").path("resultItemId").asInt() > 0);

        // 6. E3 Totem: Trang bị Totem #1 -> Cường hóa +5
        JsonNode totEq = postJson(session, "/api/original-heroes/expansions/" + hid + "/totem/equip?totemId=1");
        assertTrue(totEq.path("overview").path("totem").path("equipped").asBoolean());
        JsonNode totLv = postJson(session, "/api/original-heroes/expansions/" + hid + "/totem/level-up?times=5");
        assertEquals(6, totLv.path("overview").path("totem").path("level").asInt());

        // 7. Lực chiến tổng của đội hình phải tăng rõ rệt sau khi kích hoạt 6 hệ thống!
        long powerAfter = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfter > powerBefore, "Lực chiến đội hình phải tăng sau khi bồi dưỡng 6 hệ thống mở rộng (" + powerBefore + " -> " + powerAfter + ")");
    }

    @Autowired private com.academy.arena.service.OriginalRewardService rewards;

    private OriginalHeroInstance newHero(long playerId, long heroId, int level, int stars) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(heroId);
        h.setLevel(level);
        h.setStars(stars);
        return heroRepo.save(h);
    }

    private int activateStatus(MockHttpSession session, String base, String query) throws Exception {
        return mockMvc.perform(post(base + "/aid/activate" + query).session(session).with(csrf())).andReturn().getResponse().getStatus();
    }

    /** u_Consume1 {0, 6, n}: nút 5/10/14/19/24/28 tốn n bản thể 6★ của chính tướng đó. */
    @Test
    void aidCrownNodesConsumeOwnSixStarCopies() throws Exception {
        for (int group : new int[]{1001, 1002, 1003, 1004, 1005, 1007}) {
            java.util.Map<Integer, Integer> need = new java.util.TreeMap<>();
            catalog.aidNodes(group).stream().filter(n -> n.heroCostCount() > 0).forEach(n -> need.put(n.starId(), n.heroCostCount()));
            assertEquals(java.util.Map.of(5, 1, 10, 1, 14, 2, 19, 1, 24, 1, 28, 2), need);
        }
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        OriginalHeroInstance hero = newHero(playerId, 51502L, 100, 13);
        long hid = hero.getId();
        String base = "/api/original-heroes/expansions/" + hid;
        getJson(session, base);
        var st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        st.setAidStarId(4);
        expansionStateRepo.save(st);
        JsonNode aid = getJson(session, base).path("aidProject");
        assertEquals(28, aid.path("allNodes").size());
        assertEquals(1, aid.path("allNodes").get(4).path("heroCostCount").asInt());
        assertEquals(4, aid.path("growthFactors").size());

        long copy = newHero(playerId, 51502L, 1, 6).getId();
        long fiveStar = newHero(playerId, 51502L, 1, 5).getId();
        long other = newHero(playerId, 11514L, 1, 6).getId();
        assertNotEquals(200, activateStatus(session, base, ""), "Thiếu bản thể");
        assertNotEquals(200, activateStatus(session, base, "?heroIds=" + fiveStar), "Sai sao");
        assertNotEquals(200, activateStatus(session, base, "?heroIds=" + other), "Sai tướng");
        assertNotEquals(200, activateStatus(session, base, "?heroIds=" + hid), "Chính nó");
        assertEquals(4, expansionStateRepo.findByHeroInstanceId(hid).orElseThrow().getAidStarId());
        assertTrue(heroRepo.findById(copy).isPresent());

        JsonNode done = postJson(session, base + "/aid/activate?heroIds=" + copy).path("overview").path("aidProject");
        assertEquals(5, done.path("currentStarId").asInt());
        assertEquals(1, done.path("round").asInt());
        assertTrue(heroRepo.findById(copy).isEmpty(), "Bản thể đã bị tiêu hao");
        assertTrue(heroRepo.findById(other).isPresent());
        assertNotEquals(200, activateStatus(session, base, "?heroIds=" + other), "Nút 6 không nhận bản thể");
    }

    /** TAB_Describe[3324] mục 6: Giải Ước Cao Cấp hoàn trả toàn bộ tiêu hao hoàn thiện. */
    @Test
    void advancedReturnGivesBackAidProjectCosts() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        OriginalHeroInstance hero = newHero(playerId, 51502L, 100, 13);
        long hid = hero.getId();
        getJson(session, "/api/original-heroes/expansions/" + hid);
        var st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        st.setAidStarId(14);
        st.setAidSkillsJson("{\"5\":1}");
        expansionStateRepo.save(st);
        JsonNode plain = getJson(session, "/api/original-heroes/backoff/return-preview/" + newHero(playerId, 51502L, 100, 13).getId());
        JsonNode pv = getJson(session, "/api/original-heroes/backoff/return-preview/" + hid);
        String self = "selfCopiesCount";
        rewards.addStack(playerId, pv.path("costItemId").asInt(), pv.path("costCount").asLong());
        assertEquals(plain.path("breakthroughStonesRefunded").asLong() + 22000, pv.path("breakthroughStonesRefunded").asLong());
        assertEquals(plain.path(self).asInt() + 8, pv.path(self).asInt());
        long fiveBefore = heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream().filter(h -> h.getStars() == 5 && h.getOriginalHeroId() == 51502L).count();
        long bleach = rewards.stackCount(playerId, 1032);
        postJson(session, "/api/original-heroes/backoff/return/" + hid);
        assertEquals(bleach + 40, rewards.stackCount(playerId, 1032) - (plainDoll(plain, 1032)));
        assertEquals(fiveBefore + pv.path(self).asInt(), heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream()
                .filter(h -> h.getStars() == 5 && h.getOriginalHeroId() == 51502L).count());
        st = expansionStateRepo.findByHeroInstanceId(hid).orElseThrow();
        assertEquals(0, st.getAidStarId());
        assertTrue(expansionService.computeCombatExtras(hid).aidSkillLevels().isEmpty());
    }

    private static long plainDoll(JsonNode preview, int itemId) {
        for (JsonNode d : preview.path("dolls")) if (d.path("itemId").asInt() == itemId) return d.path("count").asLong();
        return 0;
    }

    /** Số xem trước của UIHeroUniqueRaise / UIMyHeroFollower, cài lại vũ khí và thu hồi thứ hạng. */
    @Test
    void raiseScreensPreviewNextStepAndRefundInFull() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(50_000_000L);
        p.setGems(100_000L);
        playerRepo.save(p);
        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(playerId);
        hero.setOriginalHeroId(11514L);
        hero.setLevel(100);
        hero.setStars(9);
        hero = heroRepo.save(hero);
        String url = "/api/original-heroes/expansions/" + hero.getId();
        var state = new com.academy.arena.domain.entity.OriginalHeroExpansionState(playerId, hero.getId());
        state.setExclusiveActivated(true);
        state.setExclusiveLevel(50);
        state.setExclusiveGrade(1);
        state.setFollowerGrade(6);
        state.setFollowerStatsJson("[]");
        expansionStateRepo.save(state);

        JsonNode ov = getJson(session, url);
        JsonNode ex = ov.path("exclusive");
        assertTrue(ex.path("canGradeUp").asBoolean());
        assertEquals(200, ex.path("gradeGain").get(0).path("value").asLong(), "TAB_ExclusiveGrade: 400 - 200 HP");
        assertTrue(ex.path("finalAttributes").get(0).path("value").asLong() > ex.path("attributes").get(0).path("value").asLong());
        // Bậc 1 lên 2 cần tướng 10 sao
        mockMvc.perform(post(url + "/exclusive/grade-up").session(session).with(csrf())).andExpect(status().is4xxClientError());

        // Tùy Tùng: PVP tăng / giảm ST cộng dồn 1% mỗi bậc
        JsonNode fol = ov.path("follower");
        assertEquals(600, fol.path("baseAttributes").get(0).path("value").asLong());
        assertEquals(4, fol.path("lockCosts").size());
        assertEquals(600, fol.path("recycleCost").asLong());

        long gems = playerRepo.findById(playerId).orElseThrow().getGems();
        JsonNode reset = postJson(session, url + "/exclusive/reset");
        assertFalse(reset.path("overview").path("exclusive").path("activated").asBoolean());
        long returned = 0;
        for (JsonNode c : ex.path("resetRefund")) if (c.path("itemId").asInt() == 1114) returned = c.path("need").asLong();
        assertTrue(returned > 1000, "gồm cả vật liệu kích hoạt và tăng cấp");
        assertFalse(reset.path("extra").path("rewards").isEmpty());

        JsonNode back = postJson(session, url + "/follower/recycle");
        assertEquals(0, back.path("overview").path("follower").path("grade").asInt());
        assertEquals(gems - 100 - 600, playerRepo.findById(playerId).orElseThrow().getGems());
        mockMvc.perform(post(url + "/follower/recycle").session(session).with(csrf())).andExpect(status().is4xxClientError());
    }
}
