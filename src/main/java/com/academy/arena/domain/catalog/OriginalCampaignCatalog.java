package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * Chinh chiến gốc: TAB_Level (601 ải, id 0 = "Khởi đầu mới"), TAB_Chapter, TAB_StageClear, TAB_LevelPrice,
 * TAB_RoleExp, cấu hình treo máy/Tốc chiến trong TAB_Vip + TAB_PurchaseTimes, quái TAB_Monster và kỹ năng
 * TAB_Skill mà quái dùng. Nguồn: static/classic/data/original-campaign.json.
 */
@Component
public class OriginalCampaignCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-campaign.json";

    public record MonsterSpawn(long monsterId, int position) { }

    public record Level(int id, String name, String stageName, int chapterId, int stageId, int formationId,
                        int openLevel, int firstClearDrop, int hangUpDrop, int hangUpDrop2, int fightGround,
                        int bossShow, List<Integer> showClearReward, List<Integer> showDrop, int extraDrop,
                        int challengeCd, List<MonsterSpawn> monsters) { }

    public record Chapter(int id, String name, int mapId, List<Long> monsterShow, String description) { }

    public record StageClear(int id, int type, int rewardIndex, int param, List<int[]> reward, String description) { }

    public record Monster(long id, String name, int level, int heroType, int quality, int star, int race,
                          long normalAttackId, List<Long> skillIds, long shapeId, int monsterType, int size,
                          long fightValue, Map<Integer, Long> attributes) { }

    public record VipConfig(List<Integer> hangUpHours, List<Integer> fastFreeBase, List<Integer> fastBuyByVip,
                            List<Integer> fastFightPrice, int fastFightMinutes) { }

    private final Map<Integer, Level> levels;
    private final Map<Integer, Chapter> chapters;
    private final List<StageClear> stageClear;
    private final List<Integer> levelPriceGroups;
    private final TreeMap<Integer, Long> roleExp;
    private final Map<Long, Monster> monsters;
    private final Map<Long, OriginalHeroSkillLevel> skills;
    private final Map<Integer, List<Integer>> arrangements;
    private final VipConfig vip;
    private final int maxLevelId;

    public OriginalCampaignCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1 || !root.path("levels").isArray()) {
                throw new IllegalStateException("original-campaign.json không hợp lệ");
            }
            Map<Integer, Level> lv = new HashMap<>();
            int max = 0;
            for (JsonNode n : root.path("levels")) {
                List<MonsterSpawn> spawns = new ArrayList<>();
                for (JsonNode m : n.path("monsters")) {
                    spawns.add(new MonsterSpawn(m.get(0).asLong(), m.get(1).asInt()));
                }
                Level level = new Level(n.path("id").asInt(), n.path("name").asText(""),
                        n.path("stageName").asText(""), n.path("chapterId").asInt(), n.path("stageId").asInt(),
                        n.path("formationId").asInt(), n.path("openLevel").asInt(), n.path("firstClearDrop").asInt(),
                        n.path("hangUpDrop").asInt(), n.path("hangUpDrop2").asInt(), n.path("fightGround").asInt(),
                        n.path("bossShow").asInt(), ints(n.path("showClearReward")), ints(n.path("showDrop")),
                        n.path("extraDrop").asInt(), n.path("challengeCd").asInt(), List.copyOf(spawns));
                lv.put(level.id(), level);
                max = Math.max(max, level.id());
            }
            this.levels = Collections.unmodifiableMap(lv);
            this.maxLevelId = max;

            Map<Integer, Chapter> ch = new HashMap<>();
            for (JsonNode n : root.path("chapters")) {
                List<Long> show = new ArrayList<>();
                n.path("monsterShow").forEach(x -> show.add(x.asLong()));
                ch.put(n.path("id").asInt(), new Chapter(n.path("id").asInt(), n.path("name").asText(""),
                        n.path("mapId").asInt(), List.copyOf(show), n.path("description").asText("")));
            }
            this.chapters = Collections.unmodifiableMap(ch);

            List<StageClear> sc = new ArrayList<>();
            for (JsonNode n : root.path("stageClear")) {
                sc.add(new StageClear(n.path("id").asInt(), n.path("type").asInt(), n.path("rewardIndex").asInt(),
                        n.path("param").asInt(), pairs(n.path("reward")), n.path("description").asText("")));
            }
            this.stageClear = List.copyOf(sc);

            List<Integer> lp = new ArrayList<>();
            root.path("levelPrice").forEach(n -> lp.add(n.path("storyGroup").asInt()));
            this.levelPriceGroups = List.copyOf(lp);

            TreeMap<Integer, Long> re = new TreeMap<>();
            root.path("roleExp").forEach(n -> re.put(n.path("level").asInt(), n.path("exp").asLong()));
            this.roleExp = re;

            Map<Long, Monster> mons = new HashMap<>();
            root.path("monsters").fields().forEachRemaining(e -> {
                JsonNode n = e.getValue();
                Map<Integer, Long> attrs = new HashMap<>();
                n.path("attributes").fields().forEachRemaining(a -> attrs.put(Integer.parseInt(a.getKey()), a.getValue().asLong()));
                List<Long> sk = new ArrayList<>();
                n.path("skillIds").forEach(x -> sk.add(x.asLong()));
                long id = Long.parseLong(e.getKey());
                mons.put(id, new Monster(id, n.path("name").asText(""), n.path("level").asInt(),
                        n.path("heroType").asInt(), n.path("quality").asInt(), n.path("star").asInt(),
                        n.path("race").asInt(), n.path("normalAttackId").asLong(), List.copyOf(sk),
                        n.path("shapeId").asLong(), n.path("monsterType").asInt(), n.path("size").asInt(),
                        n.path("fightValue").asLong(), Map.copyOf(attrs)));
            });
            this.monsters = Collections.unmodifiableMap(mons);

            Map<Long, OriginalHeroSkillLevel> sks = new HashMap<>();
            root.path("skills").fields().forEachRemaining(e ->
                    sks.put(Long.parseLong(e.getKey()), OriginalHeroSkillLevel.from(e.getValue())));
            this.skills = Collections.unmodifiableMap(sks);

            Map<Integer, List<Integer>> arr = new HashMap<>();
            root.path("arrangements").forEach(n -> arr.put(n.path("id").asInt(), ints(n.path("positions"))));
            this.arrangements = Collections.unmodifiableMap(arr);

            JsonNode v = root.path("vip");
            this.vip = new VipConfig(ints(v.path("hangUpHours")), ints(v.path("fastFreeBase")),
                    ints(v.path("fastBuyByVip")), ints(root.path("fastFightPrice")),
                    root.path("fastFightMinutes").asInt(120));
            if (vip.hangUpHours().isEmpty() || vip.fastFreeBase().isEmpty() || vip.fastFightPrice().isEmpty()) {
                throw new IllegalStateException("original-campaign.json thiếu cấu hình treo máy/Tốc chiến");
            }
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    private static List<Integer> ints(JsonNode arr) {
        List<Integer> out = new ArrayList<>();
        if (arr != null && arr.isArray()) arr.forEach(x -> { if (x.isNumber()) out.add(x.asInt()); });
        return List.copyOf(out);
    }

    private static List<int[]> pairs(JsonNode arr) {
        List<int[]> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                if (p.isArray() && p.size() >= 2) out.add(new int[]{p.get(0).asInt(), p.get(1).asInt()});
            }
        }
        return List.copyOf(out);
    }

    public Level level(int id) {
        return levels.get(id);
    }

    public int maxLevelId() {
        return maxLevelId;
    }

    public Chapter chapter(int id) {
        return chapters.get(id);
    }

    public List<Chapter> chapters() {
        return chapters.values().stream().sorted(java.util.Comparator.comparingInt(Chapter::id)).toList();
    }

    public List<Level> levelsOfChapter(int chapterId) {
        return levels.values().stream().filter(l -> l.chapterId() == chapterId && l.id() > 0)
                .sorted(java.util.Comparator.comparingInt(Level::id)).toList();
    }

    /** TAB_StageClear theo Type (1 = Chinh chiến: Param = số ải đã vượt), sắp theo RewardIndex. */
    public List<StageClear> stageClear(int type) {
        return stageClear.stream().filter(s -> s.type() == type)
                .sorted(java.util.Comparator.comparingInt(StageClear::rewardIndex)).toList();
    }

    public List<Integer> levelPriceGroups() {
        return levelPriceGroups;
    }

    /** EXP cần để lên cấp kế từ cấp {@code level} (TAB_RoleExp.Exp); null nếu đã tối đa. */
    public Long expToNext(int level) {
        return roleExp.get(level);
    }

    public int maxPlayerLevel() {
        return roleExp.isEmpty() ? 1 : roleExp.lastKey();
    }

    public Monster monster(long id) {
        return monsters.get(id);
    }

    public OriginalHeroSkillLevel skill(long id) {
        return skills.get(id);
    }

    public List<Integer> arrangementPositions(int id) {
        return arrangements.getOrDefault(id, List.of());
    }

    public VipConfig vip() {
        return vip;
    }
}
