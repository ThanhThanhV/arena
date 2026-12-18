package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * G5 — Catalog Hệ thống Tiếp Ứng gốc ({@code hearten_pb}, đọc {@code original-support.json}):
 * 10 nhân vật Tiếp Ứng ({@code TAB_Hearten}), 700 cấp Hẹn ({@code TAB_HeartenLevel}),
 * 121 cấp Kỹ năng ({@code TAB_HeartenSkill}), 730 cấp Du lịch ({@code TAB_HeartenRefine}),
 * 30 cấp Linh sủng ({@code TAB_HeartenSprite}), 40 bậc Linh Thú ({@code TAB_HeartenEquipComp}),
 * 9 mốc Duyên phận Linh Thú ({@code TAB_HeartenEquipSuite}) và 4 mục Sổ tay Linh Thú.
 */
@Component
public class OriginalSupportCatalog {

    public record AttrMeta(int id, String name, int icon, int percent) { }
    public record AttrPair(int attrId, long value) { }
    public record CostPair(int itemId, long count) { }

    public record SpriteSpec(int id, String name, int star, int icon, int draw,
                             int skillId, String skillName, String skillDesc) { }

    public record HeartenSpec(int id, String name, int quality, int icon, int skillGroupId,
                              int holySealItemId, String holySealName, List<AttrPair> holySealAttrs,
                              String description, String openDesc,
                              List<String> voices, List<SpriteSpec> sprites) { }

    public record LevelSpec(int heartenId, int lv, int exp, CostPair material, List<CostPair> consume,
                            int maxSkillLv, int maxSealNumber, int maxRefineLv,
                            int growMin, int growMax,
                            List<AttrPair> attributes, List<AttrPair> growAttributes) { }

    public record SkillSpec(int groupId, int level, int skillId, String name, int icon, String description,
                            CostPair material, List<CostPair> consume) { }

    public record RefineSpec(int heartenId, int lv, CostPair material, List<CostPair> consume, AttrPair attribute) { }

    public record EquipStageSpec(int pos, int star, int itemId, String name, String typeDesc,
                                 List<CostPair> consume, List<AttrPair> attributes) { }

    public record EquipSuiteSpec(int stage, int spriteStar, int appointmentPct, int giftPct,
                                 List<AttrPair> attributes, String description) { }

    public record EquipHandbookSpec(int pos, int itemId, String name, int star, String description, String source) { }

    private final int freeRegenSeconds;
    private final int resetSkillGemCost;
    private final int freeCapVip0;
    private final Map<Integer, AttrMeta> attrMeta = new LinkedHashMap<>();
    private final Map<Integer, HeartenSpec> heartenById = new LinkedHashMap<>();
    private final Map<Integer, Map<Integer, LevelSpec>> levelsByHearten = new HashMap<>();
    private final Map<Integer, Integer> maxLvByHearten = new HashMap<>();
    private final Map<Integer, Map<Integer, SkillSpec>> skillsByGroup = new HashMap<>();
    private final Map<Integer, Map<Integer, RefineSpec>> refinesByHearten = new HashMap<>();
    private final Map<Integer, Map<Integer, EquipStageSpec>> equipByPos = new HashMap<>();
    private final List<EquipSuiteSpec> suites = new ArrayList<>();
    private final List<EquipHandbookSpec> equipHandbook = new ArrayList<>();

    public OriginalSupportCatalog(ObjectMapper mapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-support.json");
        try (InputStream is = res.getInputStream()) {
            JsonNode root = mapper.readTree(is);
            this.freeRegenSeconds = root.path("freeRegenSeconds").asInt(10800);
            this.resetSkillGemCost = root.path("resetSkillGemCost").asInt(300);
            this.freeCapVip0 = root.path("freeCapVip0").asInt(5);

            JsonNode attrs = root.path("attributes");
            attrs.fields().forEachRemaining(e -> {
                JsonNode a = e.getValue();
                AttrMeta m = new AttrMeta(a.path("id").asInt(), a.path("name").asText(),
                        a.path("icon").asInt(2), a.path("percent").asInt(1));
                attrMeta.put(m.id(), m);
            });

            for (JsonNode n : root.path("heartens")) {
                List<String> voices = new ArrayList<>();
                for (JsonNode v : n.path("voices")) voices.add(v.asText());
                List<SpriteSpec> sprites = new ArrayList<>();
                for (JsonNode s : n.path("sprites")) {
                    sprites.add(new SpriteSpec(
                            s.path("id").asInt(), s.path("name").asText(), s.path("star").asInt(),
                            s.path("icon").asInt(), s.path("draw").asInt(),
                            s.path("skillId").asInt(), s.path("skillName").asText(), s.path("skillDesc").asText()
                    ));
                }
                HeartenSpec hs = new HeartenSpec(
                        n.path("id").asInt(), n.path("name").asText(), n.path("quality").asInt(4),
                        n.path("icon").asInt(1), n.path("skillGroupId").asInt(),
                        n.path("holySealItemId").asInt(1037), n.path("holySealName").asText(),
                        parseAttrs(n.path("holySealAttrs")),
                        n.path("description").asText(), n.path("openDesc").asText(),
                        List.copyOf(voices), List.copyOf(sprites)
                );
                heartenById.put(hs.id(), hs);
            }

            for (JsonNode n : root.path("levels")) {
                LevelSpec ls = new LevelSpec(
                        n.path("heartenId").asInt(), n.path("lv").asInt(), n.path("exp").asInt(),
                        parseSingleCost(n.path("material")), parseCosts(n.path("consume")),
                        n.path("maxSkillLv").asInt(1), n.path("maxSealNumber").asInt(1), n.path("maxRefineLv").asInt(0),
                        n.path("growMin").asInt(8), n.path("growMax").asInt(12),
                        parseAttrs(n.path("attributes")), parseAttrs(n.path("growAttributes"))
                );
                levelsByHearten.computeIfAbsent(ls.heartenId(), k -> new LinkedHashMap<>()).put(ls.lv(), ls);
                maxLvByHearten.merge(ls.heartenId(), ls.lv(), Math::max);
            }

            for (JsonNode n : root.path("skills")) {
                SkillSpec ss = new SkillSpec(
                        n.path("groupId").asInt(), n.path("level").asInt(), n.path("skillId").asInt(),
                        n.path("name").asText(), n.path("icon").asInt(), n.path("description").asText(),
                        parseSingleCost(n.path("material")), parseCosts(n.path("consume"))
                );
                skillsByGroup.computeIfAbsent(ss.groupId(), k -> new LinkedHashMap<>()).put(ss.level(), ss);
            }

            for (JsonNode n : root.path("refines")) {
                JsonNode ua = n.path("attribute");
                AttrPair ap = (ua.isArray() && ua.size() >= 2) ? new AttrPair(ua.get(0).asInt(), ua.get(1).asLong()) : null;
                RefineSpec rs = new RefineSpec(
                        n.path("heartenId").asInt(), n.path("lv").asInt(),
                        parseSingleCost(n.path("material")), parseCosts(n.path("consume")), ap
                );
                refinesByHearten.computeIfAbsent(rs.heartenId(), k -> new LinkedHashMap<>()).put(rs.lv(), rs);
            }

            for (JsonNode n : root.path("equipStages")) {
                EquipStageSpec es = new EquipStageSpec(
                        n.path("pos").asInt(), n.path("star").asInt(), n.path("itemId").asInt(),
                        n.path("name").asText(), n.path("typeDesc").asText("Linh Thú"),
                        parseCosts(n.path("consume")), parseAttrs(n.path("attributes"))
                );
                equipByPos.computeIfAbsent(es.pos(), k -> new LinkedHashMap<>()).put(es.star(), es);
            }

            for (JsonNode n : root.path("equipSuites")) {
                suites.add(new EquipSuiteSpec(
                        n.path("stage").asInt(), n.path("spriteStar").asInt(),
                        n.path("appointmentPct").asInt(), n.path("giftPct").asInt(),
                        parseAttrs(n.path("attributes")), n.path("description").asText()
                ));
            }
            suites.sort(Comparator.comparingInt(EquipSuiteSpec::stage));

            for (JsonNode n : root.path("equipHandbook")) {
                equipHandbook.add(new EquipHandbookSpec(
                        n.path("pos").asInt(), n.path("itemId").asInt(), n.path("name").asText(),
                        n.path("star").asInt(5), n.path("description").asText(), n.path("source").asText()
                ));
            }
            equipHandbook.sort(Comparator.comparingInt(EquipHandbookSpec::pos));
        } catch (IOException e) {
            throw new IllegalStateException("Không tải được static/classic/data/original-support.json", e);
        }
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

    private static CostPair parseSingleCost(JsonNode arr) {
        if (arr != null && arr.isArray() && arr.size() >= 2) {
            return new CostPair(arr.get(0).asInt(), arr.get(1).asLong());
        }
        return null;
    }

    public int freeRegenSeconds() { return freeRegenSeconds; }
    public int resetSkillGemCost() { return resetSkillGemCost; }
    public int freeCapVip0() { return freeCapVip0; }
    public AttrMeta attr(int id) { return attrMeta.getOrDefault(id, new AttrMeta(id, "Thuộc tính", 2, 1)); }
    public List<HeartenSpec> heartens() { return List.copyOf(heartenById.values()); }
    public HeartenSpec hearten(int id) { return heartenById.get(id); }
    public LevelSpec level(int heartenId, int lv) { return levelsByHearten.getOrDefault(heartenId, Map.of()).get(lv); }
    public int maxLevel(int heartenId) { return maxLvByHearten.getOrDefault(heartenId, 70); }
    public SkillSpec skill(int groupId, int lv) { return skillsByGroup.getOrDefault(groupId, Map.of()).get(lv); }
    public int maxSkillLevel(int groupId) {
        return skillsByGroup.getOrDefault(groupId, Map.of()).keySet().stream().mapToInt(Integer::intValue).max().orElse(1);
    }
    public RefineSpec refine(int heartenId, int lv) { return refinesByHearten.getOrDefault(heartenId, Map.of()).get(lv); }
    public Map<Integer, RefineSpec> refines(int heartenId) { return refinesByHearten.getOrDefault(heartenId, Map.of()); }
    public EquipStageSpec equipStage(int pos, int star) { return equipByPos.getOrDefault(pos, Map.of()).get(star); }
    public int maxEquipStar(int pos) {
        return equipByPos.getOrDefault(pos, Map.of()).keySet().stream().mapToInt(Integer::intValue).max().orElse(9);
    }
    public List<EquipSuiteSpec> suites() { return List.copyOf(suites); }
    public EquipSuiteSpec suite(int stage) {
        return suites.stream().filter(s -> s.stage() == stage).findFirst().orElse(null);
    }
    public List<EquipHandbookSpec> equipHandbook() { return List.copyOf(equipHandbook); }
}
