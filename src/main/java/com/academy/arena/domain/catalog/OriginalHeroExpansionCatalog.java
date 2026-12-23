package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.InputStream;
import java.util.*;

/**
 * Danh mục chuẩn APK cho 6 hệ thống mở rộng trên màn tướng UIMyHero:
 * E7 (Vũ Khí Độc Quyền TAB_Exclusive*, Bổ Hoàn TAB_AidProject, Tùy Tùng TAB_Follower*),
 * E6 (Stand / Thế Thân TAB_Stand*), E5 (Máy Dẫn Lực TAB_Orbment*), E3 (Totem TAB_Totem*).
 */
@Component
public class OriginalHeroExpansionCatalog {

    public record Pair(int id, long val) {}
    public record AttrMeta(int id, String name, boolean percent, int icon) {}

    // E7a — Exclusive Weapon
    public record ExclusiveWeapon(int id, int icon, String name, String desc, int heroId, List<Pair> activateCost, int lvType) {}
    public record ExclusiveLevel(int lvType, int level, List<Pair> attributes, List<Pair> cost, int score) {}
    public record ExclusiveGrade(int weaponId, int grade, int maxLevel, List<Pair> attributes, List<Pair> cost,
                                 List<Pair> skills, String desc, int score, int quality, int heroStar) {}

    // E7b — AidProject
    public record AidNode(int id, int groupId, int tree, int starId, int lineId, int round, int rate,
                          List<Pair> itemCost, List<Pair> attributes, List<Integer> skills, String name, int iconId, String desc,
                          int heroCostStar, int heroCostCount, int returnSelfStar, int returnSelfNum, List<Pair> itemReturn) {}

    /** Kỹ năng hoàn thiện (TAB_Skill 14xxx); groupId 1401..1422, level 1 = Cây Sự Sống, 2 = Cây Tà Ác. */
    public record AidSkill(int id, int groupId, int level, int icon, String name, String desc, List<Pair> attributes) {}

    // E7c — Follower
    public record FollowerGrade(int grade, String name, List<Pair> baseAttrs, List<Integer> randomTypes,
                                List<Pair> upCost, List<Pair> refreshCost, List<Pair> returnItems, List<Pair> returnCost) {}
    public record FollowerQuality(int quality, String label, String color) {}
    public record FollowerTier(int quality, int weight, int min, int max) {}
    public record FollowerRandom(int id, int randomType, int attrId, int ratio, int step, List<FollowerTier> tiers) {}
    public record FollowerLock(int lockNum, List<Pair> cost) {}

    // E6 — Stand
    public record StandSpec(int id, String name, int image, int icon, int heroId, int lvType,
                            List<Pair> activateCost, List<Pair> initialRadar, List<Pair> maxRadar, List<Pair> maxAttrs) {}
    public record StandLevel(int lvType, int level, List<Pair> cost, List<Pair> returnCost) {}
    public record StandGrade(int standId, int grade, int levelLimit, List<Pair> cost, List<Integer> skills,
                             List<Pair> radar, String desc, List<Pair> attributes) {}
    public record StandAttQuality(int id, int level, String label, List<Pair> attributes, int weight) {}
    public record StandSkillQuality(int type, String name, int level, String rank) {}

    // E5 — Orbment
    public record OrbmentSpec(int id, String name, int group, String groupName, int icon, int skillGroup,
                              List<Pair> cost, int starId, int gemLimit) {}
    public record OrbmentHole(int position, List<Integer> gemTypes) {}
    public record OrbmentGem(int id, String name, int itemId, int type, int level, int composeNeed,
                             List<Pair> composeResult, List<Pair> attributes) {}
    public record OrbmentStar(int starId, int starLevel, List<Pair> attributes, List<Pair> cost, List<Integer> holes) {}

    // E3 — Totem
    public record TotemSpec(int id, String name, String desc, int icon, List<Pair> resolve) {}
    public record TotemLevel(int totemId, int level, List<Pair> attributes, List<Pair> cost) {}
    public record TotemGrade(int totemId, int grade, int maxLevel, List<Pair> attributes, List<Pair> cost,
                             List<Integer> skills, String desc, int quality, String qualityName) {}

    private final Map<Integer, AttrMeta> attrMeta = new LinkedHashMap<>();

    private final Map<Integer, ExclusiveWeapon> exclusiveByHero = new LinkedHashMap<>();
    private final Map<Integer, ExclusiveWeapon> exclusiveById = new LinkedHashMap<>();
    private final Map<String, ExclusiveLevel> exclusiveLevels = new HashMap<>();
    private final Map<Integer, List<ExclusiveGrade>> exclusiveGradesByWeapon = new HashMap<>();

    private final Map<Integer, Integer> aidGroupByHero = new HashMap<>();
    /** TAB_Skill.u_Attribute của kỹ năng mở ở từng bậc Vũ Khí Độc Quyền. */
    private final Map<Integer, List<Pair>> exclusiveSkillAttributes = new HashMap<>();
    private final Map<String, List<AidNode>> aidNodesByGroupTree = new HashMap<>();
    private final Map<Integer, AidSkill> aidSkills = new HashMap<>();
    private final int aidUnlockStar;

    private final Map<Integer, FollowerGrade> followerGrades = new LinkedHashMap<>();
    private final Map<Integer, FollowerQuality> followerQualities = new LinkedHashMap<>();
    private final Map<Integer, List<FollowerRandom>> followerRandomsByType = new HashMap<>();
    private final Map<Integer, FollowerLock> followerLocks = new LinkedHashMap<>();

    private final Map<Integer, StandSpec> standByHero = new LinkedHashMap<>();
    private final Map<Integer, StandSpec> standById = new LinkedHashMap<>();
    private final Map<String, StandLevel> standLevels = new HashMap<>();
    private final Map<Integer, List<StandGrade>> standGradesByStand = new HashMap<>();
    private final List<StandAttQuality> standAttQualities = new ArrayList<>();
    private final Map<String, StandSkillQuality> standSkillQualities = new HashMap<>();

    private final Map<Integer, OrbmentSpec> orbmentsById = new LinkedHashMap<>();
    private final Map<Integer, OrbmentHole> orbmentHoles = new LinkedHashMap<>();
    private final Map<Integer, OrbmentGem> orbmentGemsById = new LinkedHashMap<>();
    private final Map<Integer, OrbmentGem> orbmentGemsByItemId = new HashMap<>();
    private final Map<Integer, List<OrbmentStar>> orbmentStarsByStarId = new HashMap<>();

    private final Map<Integer, TotemSpec> totemsById = new LinkedHashMap<>();
    private final Map<String, TotemLevel> totemLevels = new HashMap<>();
    private final Map<Integer, List<TotemGrade>> totemGradesByTotem = new HashMap<>();

    public OriginalHeroExpansionCatalog(ObjectMapper mapper) {
        int unlockStarTmp = 13;
        try (InputStream is = new ClassPathResource("static/classic/data/original-hero-expansions.json").getInputStream()) {
            JsonNode root = mapper.readTree(is);

            // Attributes
            JsonNode attrsNode = root.path("attributes");
            attrsNode.fields().forEachRemaining(e -> {
                int id = Integer.parseInt(e.getKey());
                JsonNode v = e.getValue();
                attrMeta.put(id, new AttrMeta(id, v.path("name").asText("Thuộc tính #" + id),
                        v.path("percent").asBoolean(false), v.path("icon").asInt(2)));
            });

            // Exclusive
            JsonNode ex = root.path("exclusive");
            for (JsonNode n : ex.path("weapons")) {
                ExclusiveWeapon w = new ExclusiveWeapon(
                        n.path("id").asInt(), n.path("icon").asInt(), n.path("name").asText(),
                        n.path("desc").asText(), n.path("heroId").asInt(),
                        readPairs(n.path("activateCost")), n.path("lvType").asInt(1));
                exclusiveById.put(w.id(), w);
                if (w.heroId() > 0) exclusiveByHero.put(w.heroId(), w);
            }
            for (JsonNode n : ex.path("levels")) {
                ExclusiveLevel l = new ExclusiveLevel(
                        n.path("lvType").asInt(1), n.path("level").asInt(1),
                        readPairs(n.path("attributes")), readPairs(n.path("cost")), n.path("score").asInt(0));
                exclusiveLevels.put(l.lvType() + ":" + l.level(), l);
            }
            for (JsonNode n : ex.path("grades")) {
                ExclusiveGrade g = new ExclusiveGrade(
                        n.path("weaponId").asInt(), n.path("grade").asInt(), n.path("maxLevel").asInt(20),
                        readPairs(n.path("attributes")), readPairs(n.path("cost")), readPairs(n.path("skills")),
                        n.path("desc").asText(), n.path("score").asInt(0), n.path("quality").asInt(3), n.path("heroStar").asInt(9));
                exclusiveGradesByWeapon.computeIfAbsent(g.weaponId(), k -> new ArrayList<>()).add(g);
            }
            for (JsonNode n : ex.path("skills")) {
                exclusiveSkillAttributes.put(n.path("id").asInt(), readPairs(n.path("attributes")));
            }
            exclusiveGradesByWeapon.values().forEach(l -> l.sort(Comparator.comparingInt(ExclusiveGrade::grade)));

            // AidProject
            JsonNode aid = root.path("aidProject");
            unlockStarTmp = aid.path("unlockStar").asInt(13);
            aid.path("heroGroups").fields().forEachRemaining(e ->
                    aidGroupByHero.put(Integer.parseInt(e.getKey()), e.getValue().asInt()));
            for (JsonNode n : aid.path("nodes")) {
                AidNode node = new AidNode(
                        n.path("id").asInt(), n.path("groupId").asInt(), n.path("tree").asInt(1),
                        n.path("starId").asInt(1), n.path("lineId").asInt(1), n.path("round").asInt(0),
                        n.path("rate").asInt(0), readPairs(n.path("itemCost")), readPairs(n.path("attributes")),
                        readInts(n.path("skills")), n.path("name").asText(), n.path("iconId").asInt(1), n.path("desc").asText(),
                        n.path("heroCost").path(0).asInt(0), n.path("heroCost").path(1).asInt(0),
                        n.path("selfReturn").path(0).asInt(0), n.path("selfReturn").path(1).asInt(0),
                        readPairs(n.path("itemReturn")));
                aidNodesByGroupTree.computeIfAbsent(node.groupId() + ":" + node.tree(), k -> new ArrayList<>()).add(node);
            }
            for (JsonNode s : aid.path("skills")) {
                aidSkills.put(s.path("id").asInt(), new AidSkill(s.path("id").asInt(), s.path("groupId").asInt(),
                        s.path("level").asInt(1), s.path("icon").asInt(), s.path("name").asText(), s.path("desc").asText(),
                        readPairs(s.path("attributes"))));
            }
            aidNodesByGroupTree.values().forEach(l -> l.sort(Comparator.comparingInt(AidNode::starId)));

            // Follower
            JsonNode fol = root.path("follower");
            for (JsonNode n : fol.path("grades")) {
                FollowerGrade fg = new FollowerGrade(
                        n.path("grade").asInt(), n.path("name").asText(), readPairs(n.path("baseAttrs")),
                        readInts(n.path("randomTypes")), readPairs(n.path("upCost")), readPairs(n.path("refreshCost")),
                        readPairs(n.path("returnItems")), readPairs(n.path("returnCost")));
                followerGrades.put(fg.grade(), fg);
            }
            for (JsonNode n : fol.path("qualities")) {
                FollowerQuality fq = new FollowerQuality(n.path("quality").asInt(), n.path("label").asText(), n.path("color").asText("FFFFFF"));
                followerQualities.put(fq.quality(), fq);
            }
            for (JsonNode n : fol.path("randoms")) {
                List<FollowerTier> tiers = new ArrayList<>();
                for (JsonNode t : n.path("tiers")) {
                    tiers.add(new FollowerTier(t.path("quality").asInt(), t.path("weight").asInt(), t.path("min").asInt(), t.path("max").asInt()));
                }
                FollowerRandom fr = new FollowerRandom(
                        n.path("id").asInt(), n.path("randomType").asInt(), n.path("attrId").asInt(),
                        n.path("ratio").asInt(100), n.path("step").asInt(10), tiers);
                followerRandomsByType.computeIfAbsent(fr.randomType(), k -> new ArrayList<>()).add(fr);
            }
            for (JsonNode n : fol.path("locks")) {
                FollowerLock fl = new FollowerLock(n.path("lockNum").asInt(), readPairs(n.path("cost")));
                followerLocks.put(fl.lockNum(), fl);
            }

            // Stand
            JsonNode st = root.path("stand");
            for (JsonNode n : st.path("stands")) {
                StandSpec sp = new StandSpec(
                        n.path("id").asInt(), n.path("name").asText(), n.path("image").asInt(),
                        n.path("icon").asInt(), n.path("heroId").asInt(), n.path("lvType").asInt(1),
                        readPairs(n.path("activateCost")), readPairs(n.path("initialRadar")),
                        readPairs(n.path("maxRadar")), readPairs(n.path("maxAttrs")));
                standById.put(sp.id(), sp);
                if (sp.heroId() > 0) standByHero.put(sp.heroId(), sp);
            }
            for (JsonNode n : st.path("levels")) {
                StandLevel sl = new StandLevel(n.path("lvType").asInt(1), n.path("level").asInt(),
                        readPairs(n.path("cost")), readPairs(n.path("returnCost")));
                standLevels.put(sl.lvType() + ":" + sl.level(), sl);
            }
            for (JsonNode n : st.path("grades")) {
                StandGrade sg = new StandGrade(
                        n.path("standId").asInt(), n.path("grade").asInt(), n.path("levelLimit").asInt(20),
                        readPairs(n.path("cost")), readInts(n.path("skills")), readPairs(n.path("radar")),
                        n.path("desc").asText(), readPairs(n.path("attributes")));
                standGradesByStand.computeIfAbsent(sg.standId(), k -> new ArrayList<>()).add(sg);
            }
            standGradesByStand.values().forEach(l -> l.sort(Comparator.comparingInt(StandGrade::grade)));
            for (JsonNode n : st.path("attQualities")) {
                standAttQualities.add(new StandAttQuality(
                        n.path("id").asInt(), n.path("level").asInt(), n.path("label").asText(),
                        readPairs(n.path("attributes")), n.path("weight").asInt(1000)));
            }
            for (JsonNode n : st.path("skillQualities")) {
                StandSkillQuality sq = new StandSkillQuality(
                        n.path("type").asInt(), n.path("name").asText(), n.path("level").asInt(), n.path("rank").asText("E"));
                standSkillQualities.put(sq.type() + ":" + sq.level(), sq);
            }

            // Orbment
            JsonNode orb = root.path("orbment");
            for (JsonNode n : orb.path("orbments")) {
                OrbmentSpec os = new OrbmentSpec(
                        n.path("id").asInt(), n.path("name").asText(), n.path("group").asInt(),
                        n.path("groupName").asText(), n.path("icon").asInt(), n.path("skillGroup").asInt(),
                        readPairs(n.path("cost")), n.path("starId").asInt(), n.path("gemLimit").asInt(3));
                orbmentsById.put(os.id(), os);
            }
            for (JsonNode n : orb.path("holes")) {
                OrbmentHole oh = new OrbmentHole(n.path("position").asInt(), readInts(n.path("gemTypes")));
                orbmentHoles.put(oh.position(), oh);
            }
            for (JsonNode n : orb.path("gems")) {
                OrbmentGem og = new OrbmentGem(
                        n.path("id").asInt(), n.path("name").asText(), n.path("itemId").asInt(),
                        n.path("type").asInt(), n.path("level").asInt(), n.path("composeNeed").asInt(3),
                        readPairs(n.path("composeResult")), readPairs(n.path("attributes")));
                orbmentGemsById.put(og.id(), og);
                if (og.itemId() > 0) orbmentGemsByItemId.put(og.itemId(), og);
            }
            for (JsonNode n : orb.path("stars")) {
                OrbmentStar os = new OrbmentStar(
                        n.path("starId").asInt(), n.path("starLevel").asInt(),
                        readPairs(n.path("attributes")), readPairs(n.path("cost")), readInts(n.path("holes")));
                orbmentStarsByStarId.computeIfAbsent(os.starId(), k -> new ArrayList<>()).add(os);
            }
            orbmentStarsByStarId.values().forEach(l -> l.sort(Comparator.comparingInt(OrbmentStar::starLevel)));

            // Totem
            JsonNode tot = root.path("totem");
            for (JsonNode n : tot.path("totems")) {
                TotemSpec ts = new TotemSpec(
                        n.path("id").asInt(), n.path("name").asText(), n.path("desc").asText(),
                        n.path("icon").asInt(), readPairs(n.path("resolve")));
                totemsById.put(ts.id(), ts);
            }
            for (JsonNode n : tot.path("levels")) {
                TotemLevel tl = new TotemLevel(n.path("totemId").asInt(), n.path("level").asInt(),
                        readPairs(n.path("attributes")), readPairs(n.path("cost")));
                totemLevels.put(tl.totemId() + ":" + tl.level(), tl);
            }
            for (JsonNode n : tot.path("grades")) {
                TotemGrade tg = new TotemGrade(
                        n.path("totemId").asInt(), n.path("grade").asInt(), n.path("maxLevel").asInt(20),
                        readPairs(n.path("attributes")), readPairs(n.path("cost")), readInts(n.path("skills")),
                        n.path("desc").asText(), n.path("quality").asInt(3), n.path("qualityName").asText());
                totemGradesByTotem.computeIfAbsent(tg.totemId(), k -> new ArrayList<>()).add(tg);
            }
            totemGradesByTotem.values().forEach(l -> l.sort(Comparator.comparingInt(TotemGrade::grade)));
        } catch (Exception e) {
            throw new IllegalStateException("Không thể đọc static/classic/data/original-hero-expansions.json", e);
        }
        this.aidUnlockStar = unlockStarTmp;
    }

    private static List<Pair> readPairs(JsonNode arr) {
        List<Pair> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                if (p.isArray() && p.size() >= 2) {
                    out.add(new Pair(p.get(0).asInt(), p.get(1).asLong()));
                }
            }
        }
        return out;
    }

    private static List<Integer> readInts(JsonNode arr) {
        List<Integer> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                out.add(p.asInt());
            }
        }
        return out;
    }

    public AttrMeta attr(int attrId) {
        return attrMeta.getOrDefault(attrId, new AttrMeta(attrId, "Thuộc tính #" + attrId, attrId >= 100, 2));
    }

    public ExclusiveWeapon exclusiveForHero(int heroId) { return exclusiveByHero.get(heroId); }
    public Collection<ExclusiveWeapon> allExclusives() { return exclusiveById.values(); }
    public ExclusiveLevel exclusiveLevel(int lvType, int level) { return exclusiveLevels.get(lvType + ":" + level); }
    public List<ExclusiveGrade> exclusiveGrades(int weaponId) { return exclusiveGradesByWeapon.getOrDefault(weaponId, List.of()); }
    public ExclusiveGrade exclusiveGrade(int weaponId, int grade) {
        return exclusiveGrades(weaponId).stream().filter(g -> g.grade() == grade).findFirst().orElse(null);
    }

    public int aidUnlockStar() { return aidUnlockStar; }
    public Integer aidGroupForHero(int heroId) { return aidGroupByHero.get(heroId); }
    public AidSkill aidSkill(int id) { return aidSkills.get(id); }
    public Map<Integer, List<Pair>> exclusiveSkills() { return Collections.unmodifiableMap(exclusiveSkillAttributes); }

    /** Cả Cây Sự Sống (nút 1–14) lẫn Cây Tà Ác (nút 15–28): một hành trình liên tục theo starId. */
    public List<AidNode> aidNodes(int groupId) {
        List<AidNode> all = new ArrayList<>(aidNodes(groupId, 1));
        all.addAll(aidNodes(groupId, 2));
        return all;
    }

    public AidNode aidNode(int groupId, int starId) {
        return aidNodes(groupId).stream().filter(n -> n.starId() == starId).findFirst().orElse(null);
    }

    public List<AidNode> aidNodes(int groupId, int tree) { return aidNodesByGroupTree.getOrDefault(groupId + ":" + tree, List.of()); }

    public FollowerGrade followerGrade(int grade) { return followerGrades.get(grade); }
    public Collection<FollowerGrade> allFollowerGrades() { return followerGrades.values(); }
    public FollowerQuality followerQuality(int q) { return followerQualities.getOrDefault(q, new FollowerQuality(1, "E", "BFBFBF")); }
    public List<FollowerRandom> followerRandoms(int randomType) { return followerRandomsByType.getOrDefault(randomType, List.of()); }
    public FollowerLock followerLock(int lockNum) { return followerLocks.get(lockNum); }

    public StandSpec standForHero(int heroId) { return standByHero.get(heroId); }
    public Collection<StandSpec> allStands() { return standById.values(); }
    public StandLevel standLevel(int lvType, int level) { return standLevels.get(lvType + ":" + level); }
    public List<StandGrade> standGrades(int standId) { return standGradesByStand.getOrDefault(standId, List.of()); }
    public StandGrade standGrade(int standId, int grade) {
        return standGrades(standId).stream().filter(g -> g.grade() == grade).findFirst().orElse(null);
    }
    public List<StandAttQuality> standAttQualities() { return standAttQualities; }
    public StandSkillQuality standSkillQuality(int type, int level) {
        return standSkillQualities.getOrDefault(type + ":" + level, new StandSkillQuality(type, "Chỉ số #" + type, level, "E"));
    }

    public Collection<OrbmentSpec> allOrbments() { return orbmentsById.values(); }
    public OrbmentSpec orbment(int id) { return orbmentsById.get(id); }
    public Collection<OrbmentHole> allOrbmentHoles() { return orbmentHoles.values(); }
    public OrbmentHole orbmentHole(int pos) { return orbmentHoles.get(pos); }
    public Collection<OrbmentGem> allOrbmentGems() { return orbmentGemsById.values(); }
    public OrbmentGem orbmentGem(int id) { return orbmentGemsById.get(id); }
    public OrbmentGem orbmentGemByItem(int itemId) { return orbmentGemsByItemId.get(itemId); }
    public List<OrbmentStar> orbmentStars(int starId) { return orbmentStarsByStarId.getOrDefault(starId, List.of()); }
    public OrbmentStar orbmentStar(int starId, int starLevel) {
        return orbmentStars(starId).stream().filter(s -> s.starLevel() == starLevel).findFirst().orElse(null);
    }

    public Collection<TotemSpec> allTotems() { return totemsById.values(); }
    public TotemSpec totem(int id) { return totemsById.get(id); }
    public TotemLevel totemLevel(int totemId, int level) { return totemLevels.get(totemId + ":" + level); }
    public List<TotemGrade> totemGrades(int totemId) { return totemGradesByTotem.getOrDefault(totemId, List.of()); }
    public TotemGrade totemGrade(int totemId, int grade) {
        return totemGrades(totemId).stream().filter(g -> g.grade() == grade).findFirst().orElse(null);
    }
}
