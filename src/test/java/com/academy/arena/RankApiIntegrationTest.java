package com.academy.arena;

import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.dto.RankDtos.RankOverviewDto;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
class RankApiIntegrationTest {

    @Autowired
    private TestRestTemplate rest;

    @Test
    void rankOverviewReturnsAllFiveServerBoardsAndDetailWorks() {
        ResponseEntity<RankOverviewDto> overviewRes = rest.getForEntity("/api/ranks", RankOverviewDto.class);
        assertThat(overviewRes.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(overviewRes.getBody()).isNotNull();
        List<String> types = overviewRes.getBody().boards().stream().map(b -> b.type()).toList();
        assertThat(types).containsExactly("POWER", "CAMPAIGN", "TOWER", "ARENA", "GUILD");

        for (String type : types) {
            ResponseEntity<RankBoardDetailDto> detailRes = rest.getForEntity("/api/ranks/" + type, RankBoardDetailDto.class);
            assertThat(detailRes.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(detailRes.getBody()).isNotNull();
            assertThat(detailRes.getBody().type()).isEqualTo(type);
            assertThat(detailRes.getBody().entries()).isNotNull();
        }
    }

    @Test
    void unknownRankBoardReturnsNotFound() {
        ResponseEntity<String> res = rest.getForEntity("/api/ranks/UNKNOWN_BOARD", String.class);
        assertThat(res.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
    }
}
