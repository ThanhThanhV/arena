package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

/** Khiêu Chiến Giới Hạn (TAB_EndlessLevel / EndlessChose / EndlessReward, TAB_StageClear loại 3). */
@Component
public class OriginalTrialCatalog {

    public record Level(int level, List<MonsterSpawn> monsters, int dropId) { }

    /** attr: mã TAB_Attribute; 0 = hồi ngay value % HP. */
    public record Buff(int id, long icon, int quality, String name, String desc, int attr, double value) { }

    public record RankReward(int from, int to, int dropId) { }

    public record FirstClear(int index, int level, List<int[]> reward) { }

    private final List<Level> levels = new ArrayList<>();
    private final List<Buff> buffs = new ArrayList<>();
    private final List<RankReward> rankRewards = new ArrayList<>();
    private final List<FirstClear> firstClear = new ArrayList<>();
    private final OriginalMonsterBook book;
    private final int buffEvery;
    private final int buffChoices;

    public OriginalTrialCatalog(ObjectMapper mapper) {
        JsonNode root = OriginalMonsterBook.read(mapper, "original-trial.json");
        book = new OriginalMonsterBook(root);
        for (JsonNode n : root.path("levels")) {
            levels.add(new Level(n.path("level").asInt(), OriginalMonsterBook.spawns(n.path("monsters")), n.path("drop").asInt()));
        }
        for (JsonNode n : root.path("buffs")) {
            buffs.add(new Buff(n.path("id").asInt(), n.path("icon").asLong(), n.path("quality").asInt(), n.path("name").asText(),
                    n.path("desc").asText(), n.path("attr").asInt(), n.path("value").asDouble()));
        }
        for (JsonNode n : root.path("rankRewards")) {
            rankRewards.add(new RankReward(n.path("from").asInt(), n.path("to").asInt(), n.path("dropId").asInt()));
        }
        for (JsonNode n : root.path("firstClear")) {
            List<int[]> reward = new ArrayList<>();
            for (JsonNode r : n.path("reward")) reward.add(new int[]{r.get(0).asInt(), r.get(1).asInt()});
            firstClear.add(new FirstClear(n.path("index").asInt(), n.path("level").asInt(), List.copyOf(reward)));
        }
        buffEvery = root.path("buffEvery").asInt();
        buffChoices = root.path("buffChoices").asInt();
    }

    public OriginalMonsterBook book() { return book; }
    public int maxLevel() { return levels.size(); }
    public Level level(int level) { return level >= 1 && level <= levels.size() ? levels.get(level - 1) : null; }
    public List<Buff> buffs() { return buffs; }
    public Buff buff(int id) { return buffs.stream().filter(b -> b.id() == id).findFirst().orElse(null); }
    public int buffEvery() { return buffEvery; }
    public int buffChoices() { return buffChoices; }
    public List<RankReward> rankRewards() { return rankRewards; }
    public RankReward rewardOfRank(int rank) {
        return rankRewards.stream().filter(r -> rank >= r.from() && rank <= r.to()).findFirst().orElse(null);
    }
    /** index bắt đầu từ 1; null khi đã nhận hết. */
    public FirstClear firstClear(int index) { return index >= 1 && index <= firstClear.size() ? firstClear.get(index - 1) : null; }
}
