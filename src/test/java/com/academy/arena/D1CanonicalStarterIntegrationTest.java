package com.academy.arena;

import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatTeamBuilderService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.transaction.support.TransactionTemplate;

import static org.hamcrest.Matchers.hasSize;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * D1 — Tân thủ & trạng thái game `/api/state` 100% tướng gốc:
 * - Nick mới không có bản ghi trong `hero_instances` (không tạo 4 tướng prototype).
 * - `/api/state` không trả dữ liệu tướng prototype (`heroes == []`, `codex == []`).
 * - `totalTeamPower` chỉ tính từ đội hình tướng gốc canonical.
 */
@SpringBootTest
@AutoConfigureMockMvc
class D1CanonicalStarterIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private HeroInstanceRepository prototypeHeroRepo;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private TransactionTemplate transactionTemplate;

    @Test
    void newPlayerHasZeroPrototypeHeroesAndStateUsesOnlyOriginalFormationPower() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Nick mới gọi /api/state: 0 dòng hero_instances, heroes=[], codex=[], trận pháp APK mặc định
        MvcResult initRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.profile.formationPattern").value("APK_RING_WIND"))
                .andExpect(jsonPath("$.heroes", hasSize(0)))
                .andExpect(jsonPath("$.codex", hasSize(0)))
                .andExpect(jsonPath("$.formationSlots", hasSize(5)))
                .andExpect(jsonPath("$.formationPatterns", hasSize(6)))
                .andExpect(jsonPath("$.totalTeamPower").value(0))
                .andReturn();

        JsonNode initJson = objectMapper.readTree(initRes.getResponse().getContentAsString());
        long playerId = initJson.path("profile").path("id").asLong();
        assertEquals(0L, prototypeHeroRepo.countByPlayerId(playerId),
                "Nick mới không được có bản ghi nào trong bảng hero_instances");
        assertEquals(0L, originalHeroRepo.countByPlayerId(playerId));

        // 2. Dù có dữ liệu prototype tồn dư trong hero_instances, /api/state vẫn không trả và không cộng lực chiến prototype
        HeroInstance legacy = new HeroInstance();
        legacy.setPlayerId(playerId);
        legacy.setTemplateCode("SCI_AEGIS");
        legacy.setLevel(50);
        legacy.setTier(3);
        legacy.setStars(6);
        legacy.setShards(0);
        prototypeHeroRepo.saveAndFlush(legacy);

        mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.heroes", hasSize(0)))
                .andExpect(jsonPath("$.totalTeamPower").value(0));

        // Dọn lại bảng prototype về 0 cho nick này
        prototypeHeroRepo.delete(legacy);
        prototypeHeroRepo.flush();
        assertEquals(0L, prototypeHeroRepo.countByPlayerId(playerId));

        // 3. Mở Túi Anh Hùng + Đội hình gốc → tự cấp tướng hướng dẫn 12516 (Angewomon) vào ô 2
        mockMvc.perform(get("/api/original-heroes/collection").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.ownedHeroes").value(1));

        MvcResult formRes = mockMvc.perform(get("/api/original-heroes/formation").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.pattern").value("APK_RING_WIND"))
                .andReturn();
        JsonNode formJson = objectMapper.readTree(formRes.getResponse().getContentAsString());
        long canonicalSlot2Id = formJson.path("slots").get(2).path("originalHeroInstanceId").asLong();
        assertTrue(canonicalSlot2Id > 0L, "Ô giữa (slot 2) phải gán tướng gốc hướng dẫn 12516");

        // 4. Gọi lại /api/state: vẫn 0 hero_instances, heroes=[], nhưng totalTeamPower khớp đội hình gốc canonical
        MvcResult afterRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.heroes", hasSize(0)))
                .andExpect(jsonPath("$.formationSlots[2].heroInstanceId").value(canonicalSlot2Id))
                .andReturn();
        JsonNode afterJson = objectMapper.readTree(afterRes.getResponse().getContentAsString());
        long statePower = afterJson.path("totalTeamPower").asLong();

        Long canonicalPowerObj = transactionTemplate.execute(status -> {
            PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
            return teamBuilder.buildActiveFormationTeam(profile).totalPower();
        });
        long canonicalPower = canonicalPowerObj != null ? canonicalPowerObj : 0L;
        assertTrue(canonicalPower > 0L, "Đội hình tướng gốc phải có lực chiến > 0");
        assertEquals(canonicalPower, statePower,
                "totalTeamPower trong /api/state phải bằng chính xác lực chiến đội hình tướng gốc");
        assertEquals(0L, prototypeHeroRepo.countByPlayerId(playerId),
                "Sau khi vào game và bày trận gốc, bảng hero_instances vẫn phải có 0 bản ghi");
    }
}
