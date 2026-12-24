package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalChessCatalog.RankReward;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Vương Quốc Quyết Đấu (TAB_DuelgradeFloor / DuelGrade / DuelLevel / DuelAssistance / DuelPrice). */
@Component
public class OriginalDuelKingCatalog {

    /** teams, stars, base, round, death: mỗi phần tử một đội thủ vệ. stars là sao tối đa tướng phe ta được tính. */
    public record Level(String name, int race, List<List<MonsterSpawn>> teams, List<Integer> stars, List<Integer> base, List<Integer> round, List<Integer> death) { }

    /** random: [mã buff, trọng số]. */
    public record Grade(List<Level> levels, int fixed, List<int[]> random) { }

    public record Helper(int heroId, int level, int stars, int breakthrough) { }

    /** cards: [id vật phẩm thẻ, trọng số]. */
    public record Floor(List<Grade> grades, int dropId, List<int[]> cards, List<Helper> helpers) { }

    /** attr như {@code CombatUnit.boostStat}. */
    public record Buff(int attr, double value, String text) { }

    private final List<Floor> floors = new ArrayList<>();
    private final Map<Integer, Buff> buffs = new HashMap<>();
    private final List<RankReward> ranks = new ArrayList<>();
    private final OriginalMonsterBook book;
    private final JsonNode root;

    public OriginalDuelKingCatalog(ObjectMapper mapper) {
        root = OriginalMonsterBook.read(mapper, "original-duelking.json");
        book = new OriginalMonsterBook(root);
        for (JsonNode n : root.path("floors")) {
            List<Grade> grades = new ArrayList<>();
            for (JsonNode g : n.path("grades")) {
                List<Level> levels = new ArrayList<>();
                for (JsonNode l : g.path("levels")) {
                    List<List<MonsterSpawn>> teams = new ArrayList<>();
                    l.path("teams").forEach(t -> teams.add(OriginalMonsterBook.spawns(t)));
                    levels.add(new Level(l.path("name").asText(), l.path("race").asInt(), teams, OriginalMonsterBook.ints(l.path("stars")),
                            OriginalMonsterBook.ints(l.path("base")), OriginalMonsterBook.ints(l.path("round")), OriginalMonsterBook.ints(l.path("death"))));
                }
                grades.add(new Grade(levels, g.path("fixed").asInt(), pairs(g.path("random"))));
            }
            List<Helper> helpers = new ArrayList<>();
            n.path("helpers").forEach(h -> helpers.add(new Helper(h.get(0).asInt(), h.get(1).asInt(), h.get(2).asInt(), h.get(3).asInt())));
            floors.add(new Floor(grades, n.path("drop").asInt(), pairs(n.path("cards")), helpers));
        }
        root.path("buffs").fields().forEachRemaining(e -> buffs.put(Integer.parseInt(e.getKey()),
                new Buff(e.getValue().path("attr").asInt(), e.getValue().path("value").asDouble(), e.getValue().path("text").asText())));
        for (JsonNode n : root.path("ranks")) ranks.add(new RankReward(n.path("from").asInt(), n.path("to").asInt(), n.path("dropId").asInt()));
    }

    private static List<int[]> pairs(JsonNode n) {
        List<int[]> out = new ArrayList<>();
        n.forEach(x -> out.add(new int[]{x.get(0).asInt(), x.get(1).asInt()}));
        return out;
    }

    public OriginalMonsterBook book() { return book; }
    public List<Floor> floors() { return floors; }
    public Floor floor(int floor) { return floors.get(floor - 1); }
    public Buff buff(int id) { return buffs.get(id); }
    public List<RankReward> ranks() { return ranks; }
    public RankReward rewardOfRank(int rank) { return ranks.stream().filter(r -> rank >= r.from() && rank <= r.to()).findFirst().orElse(null); }
    public int openLevel() { return root.path("openLevel").asInt(); }
    /** TAB_GlobleValue 10414: càn quét tới cách kỷ lục tuần trước bấy nhiêu tầng. */
    public int autoBack() { return root.path("autoBack").asInt(); }
    /** TAB_GlobleValue 10415: tuần trước đạt từ tầng này mới càn quét được. */
    public int autoFrom() { return root.path("autoFrom").asInt(); }
}
