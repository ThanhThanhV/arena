package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Catalog đọc dữ liệu Duel Disk + Thẻ Quyết Đấu gốc APK (E4):
 * {@code TAB_DueldiskGrade}, {@code TAB_DueldiskLevel}, {@code TAB_DueldiskHole},
 * {@code TAB_DueldiskOpen}, {@code TAB_DuelCard} + {@code TAB_Skill} + {@code TAB_Item}.
 */
@Component
public class OriginalDuelDiskCatalog {

    private static final String RESOURCE_PATH = "classpath:static/classic/data/original-dueldisk.json";

    public record CostPair(int itemId, long count) { }

    public record AttrPair(int attrId, long value) { }

    public record GradeSpec(int grade, int maxLevel, List<AttrPair> attributes, List<CostPair> cost, int attRatio) { }

    public record LevelSpec(int level, List<AttrPair> attributes, List<CostPair> cost) { }

    public record HoleSpec(int hole, int clearGrade, List<Integer> skillRounds) { }

    public record OpenTaskSpec(int id, int type, int progress, String description) { }

    public record PackSpec(int itemId, String name, int quality, int icon, String description) { }

    public record CardSkillSpec(int kind, int skillId, String name, int level, int icon, String description) { }

    public record CardSpec(
            int id,
            int type,
            int quality,
            int star,
            int evoLevel,
            int evoNeedLevel,
            int itemId,
            String name,
            int icon,
            String features,
            String lore,
            String itemDescribe,
            int sequence,
            List<CostPair> starCost,
            List<CostPair> evoCost,
            List<CostPair> resolveReward,
            List<CardSkillSpec> skills
    ) {
        public String primarySkillName() {
            return skills.isEmpty() ? name : skills.get(0).name();
        }

        public String primarySkillDesc() {
            if (!skills.isEmpty() && skills.get(0).description() != null && !skills.get(0).description().isBlank()) {
                return skills.get(0).description();
            }
            return itemDescribe != null ? itemDescribe : "";
        }

        public int primarySkillIcon() {
            return skills.isEmpty() ? 0 : skills.get(0).icon();
        }

        /** Kỹ năng thứ 2 mở khóa khi Tiến hóa Kính Toái (TAB_DuelCard.u_Skill[2], kind == 2). */
        public CardSkillSpec secondarySkill() {
            for (CardSkillSpec s : skills) {
                if (s.kind() == 2) return s;
            }
            return skills.size() > 1 ? skills.get(1) : null;
        }

        /** Cờ xác nhận khi phân tách chuẩn TAB_DuelCard.NeedConfirm (1★ phẩm 2 = 0, còn lại = 1). */
        public boolean needConfirm() {
            return star >= 2 || quality >= 3 || evoLevel > 0;
        }
    }

    private final Map<Integer, GradeSpec> gradesById;
    private final Map<Integer, LevelSpec> levelsById;
    private final Map<Integer, HoleSpec> holesById;
    private final List<OpenTaskSpec> openTasks;
    private final Map<Integer, PackSpec> packsByItemId;
    private final Map<Integer, CardSpec> cardsById;
    private final Map<Integer, CardSpec> cardsByItemId;
    private final Map<Integer, List<CardSpec>> cardsByType;
    private final int maxGrade;
    private final int maxLevel;

    public OriginalDuelDiskCatalog(ObjectMapper mapper, ResourceLoader loader) {
        Resource res = loader.getResource(RESOURCE_PATH);
        try (var in = res.getInputStream()) {
            JsonNode root = mapper.readTree(in);

            Map<Integer, GradeSpec> gMap = new LinkedHashMap<>();
            int maxG = 1;
            for (JsonNode n : root.path("grades")) {
                int g = n.path("grade").asInt();
                maxG = Math.max(maxG, g);
                gMap.put(g, new GradeSpec(
                        g,
                        n.path("maxLevel").asInt(),
                        parseAttrs(n.path("attributes")),
                        parseCosts(n.path("cost")),
                        n.path("attRatio").asInt(2000)
                ));
            }

            Map<Integer, LevelSpec> lMap = new LinkedHashMap<>();
            int maxL = 1;
            for (JsonNode n : root.path("levels")) {
                int lv = n.path("level").asInt();
                maxL = Math.max(maxL, lv);
                lMap.put(lv, new LevelSpec(
                        lv,
                        parseAttrs(n.path("attributes")),
                        parseCosts(n.path("cost"))
                ));
            }

            Map<Integer, HoleSpec> hMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("holes")) {
                int hole = n.path("hole").asInt();
                List<Integer> rounds = new ArrayList<>();
                for (JsonNode r : n.path("skillRounds")) rounds.add(r.asInt());
                hMap.put(hole, new HoleSpec(hole, n.path("clearGrade").asInt(1), List.copyOf(rounds)));
            }

            List<OpenTaskSpec> tasks = new ArrayList<>();
            for (JsonNode n : root.path("openTasks")) {
                tasks.add(new OpenTaskSpec(
                        n.path("id").asInt(),
                        n.path("type").asInt(),
                        n.path("progress").asInt(),
                        n.path("description").asText("")
                ));
            }

            Map<Integer, PackSpec> pMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("packs")) {
                int itemId = n.path("itemId").asInt();
                pMap.put(itemId, new PackSpec(
                        itemId,
                        n.path("name").asText(""),
                        n.path("quality").asInt(2),
                        n.path("icon").asInt(itemId),
                        n.path("description").asText("")
                ));
            }

            Map<Integer, CardSpec> cMap = new LinkedHashMap<>();
            Map<Integer, CardSpec> byItem = new LinkedHashMap<>();
            Map<Integer, List<CardSpec>> byType = new LinkedHashMap<>();
            for (JsonNode n : root.path("cards")) {
                List<CardSkillSpec> sks = new ArrayList<>();
                for (JsonNode s : n.path("skills")) {
                    sks.add(new CardSkillSpec(
                            s.path("kind").asInt(1),
                            s.path("skillId").asInt(),
                            s.path("name").asText(""),
                            s.path("level").asInt(1),
                            s.path("icon").asInt(0),
                            s.path("description").asText("")
                    ));
                }
                CardSpec card = new CardSpec(
                        n.path("id").asInt(),
                        n.path("type").asInt(),
                        n.path("quality").asInt(2),
                        n.path("star").asInt(1),
                        n.path("evoLevel").asInt(0),
                        n.path("evoNeedLevel").asInt(0),
                        n.path("itemId").asInt(),
                        n.path("name").asText(""),
                        n.path("icon").asInt(),
                        n.path("features").asText(""),
                        n.path("lore").asText(""),
                        n.path("itemDescribe").asText(""),
                        n.path("sequence").asInt(0),
                        parseCosts(n.path("starCost")),
                        parseCosts(n.path("evoCost")),
                        parseCosts(n.path("resolveReward")),
                        List.copyOf(sks)
                );
                cMap.put(card.id(), card);
                byItem.put(card.itemId(), card);
                byType.computeIfAbsent(card.type(), k -> new ArrayList<>()).add(card);
            }
            for (var e : byType.entrySet()) {
                e.getValue().sort(Comparator.comparingInt(CardSpec::star).thenComparingInt(CardSpec::evoLevel));
                e.setValue(List.copyOf(e.getValue()));
            }

            this.gradesById = Collections.unmodifiableMap(gMap);
            this.levelsById = Collections.unmodifiableMap(lMap);
            this.holesById = Collections.unmodifiableMap(hMap);
            this.openTasks = List.copyOf(tasks);
            this.packsByItemId = Collections.unmodifiableMap(pMap);
            this.cardsById = Collections.unmodifiableMap(cMap);
            this.cardsByItemId = Collections.unmodifiableMap(byItem);
            this.cardsByType = Collections.unmodifiableMap(byType);
            this.maxGrade = maxG;
            this.maxLevel = maxL;
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được catalog Duel Disk gốc: " + RESOURCE_PATH, e);
        }
    }

    private static List<CostPair> parseCosts(JsonNode arr) {
        List<CostPair> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                if (p.isArray() && p.size() >= 2) {
                    out.add(new CostPair(p.get(0).asInt(), p.get(1).asLong()));
                }
            }
        }
        return List.copyOf(out);
    }

    private static List<AttrPair> parseAttrs(JsonNode arr) {
        List<AttrPair> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                if (p.isArray() && p.size() >= 2) {
                    out.add(new AttrPair(p.get(0).asInt(), p.get(1).asLong()));
                }
            }
        }
        return List.copyOf(out);
    }

    public List<GradeSpec> grades() { return List.copyOf(gradesById.values()); }
    public GradeSpec grade(int grade) { return gradesById.get(grade); }
    public LevelSpec level(int level) { return levelsById.get(level); }
    public List<HoleSpec> holes() { return List.copyOf(holesById.values()); }
    public HoleSpec hole(int hole) { return holesById.get(hole); }
    public List<OpenTaskSpec> openTasks() { return openTasks; }
    public List<PackSpec> packs() { return List.copyOf(packsByItemId.values()); }
    public PackSpec pack(int itemId) { return packsByItemId.get(itemId); }
    public List<CardSpec> cards() { return List.copyOf(cardsById.values()); }
    public CardSpec card(int id) { return cardsById.get(id); }
    public CardSpec cardByItemId(int itemId) { return cardsByItemId.get(itemId); }
    public List<CardSpec> cardsOfType(int type) { return cardsByType.getOrDefault(type, List.of()); }
    public Map<Integer, List<CardSpec>> families() { return cardsByType; }
    public int maxGrade() { return maxGrade; }
    public int maxLevel() { return maxLevel; }

    /** Tìm thẻ kế tiếp khi nâng sao (cùng Type, EvoLevel=0, Star+1). */
    public CardSpec nextStarCard(CardSpec cur) {
        if (cur == null || cur.evoLevel() > 0) return null;
        return cardsOfType(cur.type()).stream()
                .filter(c -> c.evoLevel() == 0 && c.star() == cur.star() + 1)
                .findFirst().orElse(null);
    }

    /** Tìm thẻ kế tiếp khi tiến hóa (cùng Type, Star=5, EvoLevel+1). */
    public CardSpec nextEvoCard(CardSpec cur) {
        if (cur == null || cur.star() < 5) return null;
        return cardsOfType(cur.type()).stream()
                .filter(c -> c.star() == cur.star() && c.evoLevel() == cur.evoLevel() + 1)
                .findFirst().orElse(null);
    }

    /** Lấy danh sách thẻ 1★ theo phẩm chất để tung khi Giám Định gói thẻ. */
    public List<CardSpec> baseCardsByQuality(int quality) {
        return cardsById.values().stream()
                .filter(c -> c.star() == 1 && c.evoLevel() == 0 && c.quality() == quality)
                .toList();
    }
}
