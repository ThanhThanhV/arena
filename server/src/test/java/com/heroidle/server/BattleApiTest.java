package com.heroidle.server;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasSize;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class BattleApiTest {
    @Autowired
    private MockMvc mvc;

    private ResultActions fight(String body) throws Exception {
        return mvc.perform(post("/api/battle").contentType(MediaType.APPLICATION_JSON).content(body));
    }

    private static String duel(String hero, int level) {
        return """
                {"seed": 5,
                 "attackers": [{"hero": "%s", "cell": 1, "level": %d}],
                 "defenders": [{"hero": "bram", "cell": 1, "level": 10}]}""".formatted(hero, level);
    }

    @Test
    void traDuLieuTuong() throws Exception {
        mvc.perform(get("/api/data")).andExpect(status().isOk())
                .andExpect(jsonPath("$.heroes", hasSize(10)))
                .andExpect(jsonPath("$.statuses", hasSize(39)))
                .andExpect(jsonPath("$.elements.combos", hasSize(6)));
    }

    @Test
    void tinhTranVaLapLaiDuoc() throws Exception {
        String first = fight(duel("vex", 10)).andExpect(status().isOk())
                .andExpect(jsonPath("$.report.units", hasSize(2)))
                .andExpect(jsonPath("$.report.events[0].t").value("ROUND"))
                .andExpect(jsonPath("$.finalHp.A1").isNumber())
                .andReturn().getResponse().getContentAsString();
        assertEquals(first, fight(duel("vex", 10)).andReturn().getResponse().getContentAsString());
    }

    @Test
    void duLieuSaiBaoLoi400() throws Exception {
        fight(duel("nobody", 10)).andExpect(status().isBadRequest()).andExpect(content().string(containsString("nobody")));
        fight(duel("vex", 999)).andExpect(status().isBadRequest());
        fight("{}").andExpect(status().isBadRequest());
        fight("không phải json").andExpect(status().isBadRequest());
    }
}
