package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.time.LocalTime;
import java.util.List;

/** Giải Vô Địch Chiến Đấu: TAB_ChampionRule, TAB_ChampionReward, TAB_ChampionGambling, TAB_Thumbsup[10003]. */
@Component
public class OriginalChampionCatalog {

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Data(int openAt, int durationSeconds, int arenaScoreRatio, int bulletGold, int bulletCooldownSeconds,
                       int maxBet, List<Round> rounds, List<Reward> rewards, List<Odds> odds, Praise praise) { }

    /** sections = [chuẩn bị, dự đoán, thi đấu] tính bằng giây; chips = Xu Dự Đoán phát đầu vòng. */
    public record Round(int stage, int round, int winScore, List<Integer> sections, int number, int chips, int fightGround) {
        public int seconds() { return sections.stream().mapToInt(Integer::intValue).sum(); }
    }

    /** items = [[id vật phẩm, số lượng]] */
    public record Reward(int rankMin, int rankMax, List<List<Integer>> items) { }

    /** Tỉ lệ cược (÷10000) theo phần trăm của phe trái. */
    public record Odds(int min, int max, int left, int right) { }

    public record Praise(int topNum, int limit, List<List<Integer>> items) { }

    private final Data data;

    public OriginalChampionCatalog(ObjectMapper mapper) throws IOException {
        try (InputStream in = new ClassPathResource("static/classic/data/original-champion.json").getInputStream()) {
            data = mapper.readValue(in, Data.class);
        }
    }

    public Data data() { return data; }

    public List<Round> rounds() { return data.rounds(); }

    /** TAB_GlobleValue[10050] = 2105 → 21:05. */
    public LocalTime openTime() { return LocalTime.of(data.openAt() / 100, data.openAt() % 100); }

    public Reward rewardForRank(int rank) {
        return data.rewards().stream().filter(r -> rank >= r.rankMin() && rank <= r.rankMax()).findFirst().orElse(null);
    }

    public Odds oddsFor(int leftPercent) {
        return data.odds().stream().filter(o -> leftPercent >= o.min() && leftPercent <= o.max()).findFirst()
                .orElse(data.odds().get(data.odds().size() / 2));
    }
}
