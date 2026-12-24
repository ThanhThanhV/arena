package com.academy.arena;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalRewardService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.support.TransactionTemplate;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

/** Thưởng lên cấp nhân vật (TAB_RoleExp.HeroLvDrop). */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:level_reward_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalLevelRewardIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalRewardService rewards;
    @Autowired private TransactionTemplate tx;

    @Test
    void levelUpPaysTheTableReward() throws Exception {
        long playerId = mapper.readTree(mockMvc.perform(get("/api/state")).andReturn().getResponse().getContentAsString()).path("profile").path("id").asLong();
        tx.executeWithoutResult(s -> {
            PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
            p.setPlayerLevel(10);
            long before = p.getGems();
            while (p.getPlayerLevel() < 12) rewards.addPlayerExp(p, 1000);
            // cấp 11 và 12 thuộc nhóm 20 Kim Cương
            assertThat(p.getGems() - before).isEqualTo(20L * (p.getPlayerLevel() - 10));
        });
    }
}
