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
 * C9 — Bang Hội gốc (faction_pb): đọc {@code static/classic/data/original-guild.json}
 * xuất từ TAB_Guild, TAB_GuildBuild, TAB_GuildActive, TAB_GuildMembersLv, TAB_GuildRedEnvelope,
 * TAB_GuildLevel (150 chương PB Guild), TAB_GuildBossLevel (10 bậc Thủ Lĩnh), TAB_GuildBossReward (50 mốc).
 */
@Component
public class OriginalGuildCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-guild.json";

    public record GuildLevelDef(int level, long exp, int memberLimit, int viceChairman, int vitality) { }

    public record BuildTierDef(int id, int costItemId, long costAmount, List<int[]> rewards, String description) { }

    public record ActiveMissionDef(int id, String name, int resetType, int type, int param, int targetTimes, int activeReward) { }

    public record MemberActiveLevelDef(int level, int lvActive, List<int[]> attributes, List<int[]> rewards) {
        public long bonusAtk() {
            long sum = 0L;
            for (int[] a : attributes) if (a.length >= 2 && a[0] == 7) sum += a[1];
            return sum;
        }
        public long bonusHp() {
            long sum = 0L;
            for (int[] a : attributes) if (a.length >= 2 && a[0] == 6) sum += a[1];
            return sum;
        }
    }

    public record RedEnvelopeDef(int typeId, String name, int countDown, int issued, int itemId,
                                 long itemCount, long minAmount, int fixedItemId, long fixedItemCount, int sendCostGems) { }

    public record CopyChapterDef(int chapter, String name, long heroId, int star, int fightGround,
                                 List<MonsterSpawn> spawns, int killDropId, int hitDropId) { }

    public record BossBracketDef(int id, int minLevel, int maxLevel, List<MonsterSpawn> spawns,
                                 long shapeId, int fightGround, long damageCoefficient, List<Integer> previewItemIds) { }

    public record BossRewardDef(int index, long damage, int dropId, int boxType) { }

    private final int contributionItemId;
    private final int expItemId;
    private final List<GuildLevelDef> guildLevels;
    private final List<BuildTierDef> builds;
    private final List<ActiveMissionDef> activeMissions;
    private final List<MemberActiveLevelDef> memberLevels;
    private final List<RedEnvelopeDef> redEnvelopes;
    private final Map<Integer, CopyChapterDef> copiesByChapter;
    private final int maxCopyChapter;
    private final List<BossBracketDef> bossLevels;
    private final List<BossRewardDef> bossRewards;
    private final Map<Long, Monster> monsters;
    private final Map<Long, OriginalHeroSkillLevel> skills;

    public OriginalGuildCatalog(ObjectMapper mapper, ResourceLoader loader) {
        try (var in = loader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            this.contributionItemId = root.path("contributionItemId").asInt(8007);
            this.expItemId = root.path("expItemId").asInt(8008);

            List<GuildLevelDef> gls = new ArrayList<>();
            for (JsonNode n : root.path("guildLevels")) {
                gls.add(new GuildLevelDef(n.path("level").asInt(), n.path("exp").asLong(),
                        n.path("memberLimit").asInt(15), n.path("viceChairman").asInt(2), n.path("vitality").asInt(2000)));
            }
            gls.sort(Comparator.comparingInt(GuildLevelDef::level));
            this.guildLevels = List.copyOf(gls);

            List<BuildTierDef> bds = new ArrayList<>();
            for (JsonNode n : root.path("builds")) {
                bds.add(new BuildTierDef(n.path("id").asInt(), n.path("costItemId").asInt(8001),
                        n.path("costAmount").asLong(), readPairs(n.path("rewards")), n.path("description").asText("")));
            }
            this.builds = List.copyOf(bds);

            List<ActiveMissionDef> ams = new ArrayList<>();
            for (JsonNode n : root.path("activeMissions")) {
                ams.add(new ActiveMissionDef(n.path("id").asInt(), n.path("name").asText(""),
                        n.path("resetType").asInt(1), n.path("type").asInt(), n.path("param").asInt(),
                        n.path("targetTimes").asInt(1), n.path("activeReward").asInt(5)));
            }
            this.activeMissions = List.copyOf(ams);

            List<MemberActiveLevelDef> mls = new ArrayList<>();
            for (JsonNode n : root.path("memberLevels")) {
                mls.add(new MemberActiveLevelDef(n.path("level").asInt(), n.path("lvActive").asInt(),
                        readPairs(n.path("attributes")), readPairs(n.path("rewards"))));
            }
            mls.sort(Comparator.comparingInt(MemberActiveLevelDef::level));
            this.memberLevels = List.copyOf(mls);

            List<RedEnvelopeDef> reds = new ArrayList<>();
            for (JsonNode n : root.path("redEnvelopes")) {
                reds.add(new RedEnvelopeDef(n.path("typeId").asInt(), n.path("name").asText(""),
                        n.path("countDown").asInt(86400), n.path("issued").asInt(10), n.path("itemId").asInt(8001),
                        n.path("itemCount").asLong(), n.path("minAmount").asLong(10),
                        n.path("fixedItemId").asInt(8011), n.path("fixedItemCount").asLong(), n.path("sendCostGems").asInt(50)));
            }
            this.redEnvelopes = List.copyOf(reds);

            Map<Integer, CopyChapterDef> cpMap = new HashMap<>();
            int maxCh = 1;
            for (JsonNode n : root.path("copies")) {
                int ch = n.path("chapter").asInt();
                maxCh = Math.max(maxCh, ch);
                cpMap.put(ch, new CopyChapterDef(ch, n.path("name").asText("Chương " + ch),
                        n.path("heroId").asLong(), n.path("star").asInt(1), n.path("fightGround").asInt(4000),
                        readSpawns(n.path("spawns")), n.path("killDropId").asInt(), n.path("hitDropId").asInt()));
            }
            this.copiesByChapter = Map.copyOf(cpMap);
            this.maxCopyChapter = maxCh;

            List<BossBracketDef> bls = new ArrayList<>();
            for (JsonNode n : root.path("bossLevels")) {
                List<Integer> prev = new ArrayList<>();
                n.path("previewItemIds").forEach(x -> prev.add(x.asInt()));
                bls.add(new BossBracketDef(n.path("id").asInt(), n.path("minLevel").asInt(), n.path("maxLevel").asInt(999),
                        readSpawns(n.path("spawns")), n.path("shapeId").asLong(120001L), n.path("fightGround").asInt(4003),
                        n.path("damageCoefficient").asLong(100000L), List.copyOf(prev)));
            }
            bls.sort(Comparator.comparingInt(BossBracketDef::minLevel));
            this.bossLevels = List.copyOf(bls);

            List<BossRewardDef> brs = new ArrayList<>();
            for (JsonNode n : root.path("bossRewards")) {
                brs.add(new BossRewardDef(n.path("index").asInt(), n.path("damage").asLong(),
                        n.path("dropId").asInt(), n.path("boxType").asInt(1)));
            }
            brs.sort(Comparator.comparingInt(BossRewardDef::index));
            this.bossRewards = List.copyOf(brs);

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
                        n.path("shapeId").asLong(), n.path("monsterType").asInt(), 0,
                        n.path("fightValue").asLong(), Map.copyOf(attrs)));
            });
            this.monsters = Map.copyOf(monMap);

            Map<Long, OriginalHeroSkillLevel> skMap = new HashMap<>();
            root.path("skills").fields().forEachRemaining(e ->
                    skMap.put(Long.parseLong(e.getKey()), OriginalHeroSkillLevel.from(e.getValue())));
            this.skills = Map.copyOf(skMap);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    private static List<int[]> readPairs(JsonNode arr) {
        List<int[]> out = new ArrayList<>();
        for (JsonNode n : arr) {
            if (n.isArray() && n.size() >= 2) out.add(new int[]{n.get(0).asInt(), n.get(1).asInt()});
        }
        return List.copyOf(out);
    }

    private static List<MonsterSpawn> readSpawns(JsonNode arr) {
        List<MonsterSpawn> out = new ArrayList<>();
        for (JsonNode n : arr) {
            if (n.isArray() && n.size() >= 2) out.add(new MonsterSpawn(n.get(0).asLong(), n.get(1).asInt()));
        }
        return List.copyOf(out);
    }

    public int contributionItemId() { return contributionItemId; }
    public int expItemId() { return expItemId; }
    public List<GuildLevelDef> guildLevels() { return guildLevels; }
    public List<BuildTierDef> builds() { return builds; }
    public List<ActiveMissionDef> activeMissions() { return activeMissions; }
    public List<MemberActiveLevelDef> memberLevels() { return memberLevels; }
    public List<RedEnvelopeDef> redEnvelopes() { return redEnvelopes; }
    public int maxCopyChapter() { return maxCopyChapter; }
    public List<BossBracketDef> bossLevels() { return bossLevels; }
    public List<BossRewardDef> bossRewards() { return bossRewards; }
    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }

    public BuildTierDef buildTier(int id) {
        return builds.stream().filter(b -> b.id() == id).findFirst().orElse(null);
    }

    public RedEnvelopeDef redEnvelope(int typeId) {
        return redEnvelopes.stream().filter(r -> r.typeId() == typeId).findFirst().orElse(null);
    }

    public CopyChapterDef copyChapter(int chapter) {
        int clamped = Math.max(1, Math.min(maxCopyChapter, chapter));
        return copiesByChapter.get(clamped);
    }

    public GuildLevelDef guildLevel(int level) {
        int lv = Math.max(1, Math.min(guildLevels.size(), level));
        return guildLevels.get(lv - 1);
    }

    public MemberActiveLevelDef memberLevel(int level) {
        if (level < 1 || level > memberLevels.size()) return null;
        return memberLevels.get(level - 1);
    }

    public int memberActiveLevelForPoints(int points) {
        int lv = 0;
        for (MemberActiveLevelDef d : memberLevels) {
            if (points >= d.lvActive()) lv = d.level();
            else break;
        }
        return lv;
    }

    public BossBracketDef bossForLevel(int playerLevel) {
        for (BossBracketDef b : bossLevels) {
            if (playerLevel >= b.minLevel() && playerLevel <= b.maxLevel()) return b;
        }
        return bossLevels.get(bossLevels.size() - 1);
    }

    public BossRewardDef bossReward(int index) {
        return bossRewards.stream().filter(r -> r.index() == index).findFirst().orElse(null);
    }
}
