package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * C2 — Săn Boss gốc (Tấn Công Thứ Nguyên / boss_pb):
 * đọc 100% số liệu từ {@code original-boss.json} (xuất từ TAB_BossLevel, TAB_BossLevelReward,
 * TAB_Monster[56001..56006], TAB_Skill, TAB_Vip[10051/10052], TAB_PurchaseTimes[12], TAB_GlobleValue[10078..10080]).
 */
@Component
public class OriginalBossCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-boss.json";

    public record EndRewardRank(int minRank, int maxRank, int dropId) { }

    public record BossBracket(
            int id,
            int minLevel,
            int maxLevel,
            int formationId,
            int fightGround,
            long modeId,
            int modeScale,
            List<Long> showSkills,
            String description,
            int koiReward,
            int everyReward,
            List<EndRewardRank> endRewards,
            List<MonsterSpawn> monsters
    ) { }

    public record DamageMilestone(int index, long damageThreshold, int rewardDropId) { }

    private final int freeAttempts;
    private final int buyAttempts;
    private final List<Integer> buyPrices;
    private final int openDaysAfterStart;
    private final int openHour;
    private final int closeHour;
    private final List<BossBracket> brackets;
    private final List<DamageMilestone> milestones;
    private final Map<Long, DamageMilestone> milestoneByThreshold;
    private final Map<Long, Monster> monsters;
    private final Map<Long, OriginalHeroSkillLevel> skills;

    public OriginalBossCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1) {
                throw new IllegalStateException("original-boss.json không hợp lệ");
            }
            this.freeAttempts = Math.max(1, root.path("freeAttempts").asInt(2));
            this.buyAttempts = Math.max(0, root.path("buyAttempts").asInt(2));
            List<Integer> prices = new ArrayList<>();
            root.path("buyPrices").forEach(x -> prices.add(x.asInt()));
            this.buyPrices = List.copyOf(prices);
            this.openDaysAfterStart = root.path("openDaysAfterStart").asInt(7);
            this.openHour = root.path("openHour").asInt(8);
            this.closeHour = root.path("closeHour").asInt(22);

            List<BossBracket> lvList = new ArrayList<>();
            for (JsonNode n : root.path("levels")) {
                List<Long> showSk = new ArrayList<>();
                n.path("showSkills").forEach(x -> showSk.add(x.asLong()));
                List<EndRewardRank> endRw = new ArrayList<>();
                for (JsonNode e : n.path("endRewards")) {
                    if (e.isArray() && e.size() >= 3) {
                        endRw.add(new EndRewardRank(e.get(0).asInt(), e.get(1).asInt(), e.get(2).asInt()));
                    }
                }
                List<MonsterSpawn> spawns = new ArrayList<>();
                for (JsonNode m : n.path("monsters")) {
                    if (m.isArray() && m.size() >= 2) {
                        spawns.add(new MonsterSpawn(m.get(0).asLong(), m.get(1).asInt()));
                    }
                }
                lvList.add(new BossBracket(
                        n.path("id").asInt(),
                        n.path("minLevel").asInt(),
                        n.path("maxLevel").asInt(),
                        n.path("formationId").asInt(5),
                        n.path("fightGround").asInt(6002),
                        n.path("modeId").asLong(425091L),
                        n.path("modeScale").asInt(60),
                        List.copyOf(showSk),
                        n.path("description").asText(""),
                        n.path("koiReward").asInt(),
                        n.path("everyReward").asInt(),
                        List.copyOf(endRw),
                        List.copyOf(spawns)
                ));
            }
            lvList.sort(Comparator.comparingInt(BossBracket::minLevel).thenComparingInt(BossBracket::id));
            this.brackets = List.copyOf(lvList);

            List<DamageMilestone> rawMs = new ArrayList<>();
            for (JsonNode n : root.path("milestones")) {
                rawMs.add(new DamageMilestone(0, n.path("damageThreshold").asLong(), n.path("rewardDropId").asInt()));
            }
            rawMs.sort(Comparator.comparingLong(DamageMilestone::damageThreshold));
            List<DamageMilestone> indexedMs = new ArrayList<>(rawMs.size());
            Map<Long, DamageMilestone> msMap = new HashMap<>();
            for (int i = 0; i < rawMs.size(); i++) {
                DamageMilestone m = new DamageMilestone(i, rawMs.get(i).damageThreshold(), rawMs.get(i).rewardDropId());
                indexedMs.add(m);
                msMap.put(m.damageThreshold(), m);
            }
            this.milestones = List.copyOf(indexedMs);
            this.milestoneByThreshold = Map.copyOf(msMap);

            Map<Long, Monster> monMap = new HashMap<>();
            root.path("monsters").fields().forEachRemaining(e -> {
                JsonNode n = e.getValue();
                Map<Integer, Long> attrs = new HashMap<>();
                n.path("attributes").fields().forEachRemaining(a -> attrs.put(Integer.parseInt(a.getKey()), a.getValue().asLong()));
                List<Long> sk = new ArrayList<>();
                n.path("skillIds").forEach(x -> sk.add(x.asLong()));
                long id = Long.parseLong(e.getKey());
                monMap.put(id, new Monster(id, n.path("name").asText(""), n.path("level").asInt(),
                        n.path("heroType").asInt(), n.path("quality").asInt(), n.path("star").asInt(),
                        n.path("race").asInt(), n.path("normalAttackId").asLong(), List.copyOf(sk),
                        n.path("shapeId").asLong(), n.path("monsterType").asInt(), n.path("size").asInt(),
                        n.path("fightValue").asLong(), Map.copyOf(attrs)));
            });
            this.monsters = Map.copyOf(monMap);

            Map<Long, OriginalHeroSkillLevel> skMap = new HashMap<>();
            root.path("skills").fields().forEachRemaining(e ->
                    skMap.put(Long.parseLong(e.getKey()), OriginalHeroSkillLevel.from(e.getValue())));
            this.skills = Map.copyOf(skMap);

            if (this.brackets.isEmpty() || this.milestones.isEmpty() || this.monsters.isEmpty()) {
                throw new IllegalStateException("original-boss.json thiếu dữ liệu Boss");
            }
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public int freeAttempts() { return freeAttempts; }
    public int buyAttempts() { return buyAttempts; }
    public List<Integer> buyPrices() { return buyPrices; }
    public int openDaysAfterStart() { return openDaysAfterStart; }
    public int openHour() { return openHour; }
    public int closeHour() { return closeHour; }
    public List<BossBracket> brackets() { return brackets; }
    public List<DamageMilestone> milestones() { return milestones; }
    public DamageMilestone milestone(long threshold) { return milestoneByThreshold.get(threshold); }
    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }

    public BossBracket bracketForLevel(int playerLevel) {
        for (BossBracket b : brackets) {
            if (playerLevel >= b.minLevel() && playerLevel <= b.maxLevel()) {
                return b;
            }
        }
        return playerLevel < brackets.get(0).minLevel()
                ? brackets.get(0)
                : brackets.get(brackets.size() - 1);
    }

    public long buyPriceForAttempt(int buyUsed) {
        if (buyPrices.isEmpty()) return 0L;
        int idx = Math.max(0, Math.min(buyPrices.size() - 1, buyUsed));
        return buyPrices.get(idx);
    }
}
