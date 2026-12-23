package com.academy.arena.domain.catalog;

import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * C10 — Catalog dữ liệu gốc APK cho Thiên Phú (TAB_LearnSkill), Ấn Ký (TAB_RuneComp/Recast/Refine)
 * và Bảo Khí (TAB_Treasure / TAB_TreasureSuitAtt / TAB_TreasureRandomAtt / TAB_TreasureRule).
 */
@Component
public class OriginalC10Catalog {

    public record LearnSkillDef(
            int id,
            int itemId,
            String name,
            int icon,
            int lv,
            int skillId,
            List<int[]> needItems,
            List<int[]> forgetRefund,
            List<int[]> cost,
            int job,
            List<Integer> talentTypes,
            int heroType
    ) {
        public LearnSkillDef(int id, int itemId, String name, int icon, int lv, int skillId) {
            this(id, itemId, name, icon, lv, skillId, List.of(), List.of(), List.of(), 0, List.of(), 0);
        }
    }

    public record RuneRefineDef(int level, List<int[]> attributes, List<int[]> cost) { }

    public record TreasureDef(
            int configId,
            String name,
            int icon,
            int quality,
            int setType,
            String setName,
            int grade,
            int star,
            int position,
            String positionName,
            int baseAttType,
            int baseAttValue,
            List<int[]> sell,
            List<int[]> wash,
            List<int[]> synthesis,
            List<List<Integer>> randomAtt,
            List<int[]> exchange
    ) {
        public TreasureDef(int configId, String name, int icon, int quality, int setType, String setName,
                           int grade, int star, int position, String positionName, int baseAttType, int baseAttValue) {
            this(configId, name, icon, quality, setType, setName, grade, star, position, positionName,
                    baseAttType, baseAttValue, List.of(), List.of(), List.of(), List.of(), List.of());
        }

        /** Tên phẩm theo TAB_Describe 2773..2775. */
        public String gradeName() {
            return switch (grade) {
                case 1 -> "Thường";
                case 2 -> "Ưu Tú";
                default -> "Hoàn Mỹ";
            };
        }
    }

    public record TreasureRandomAttDef(int id, int attType, int attMin, int attMax, int washAtt,
                                       int randomMin, int randomMax, List<Integer> color, int nextStarAtt) { }

    /** Một dòng thuộc tính ngẫu nhiên của Bảo Khí: {@code id} = dòng TAB_TreasureRandomAtt, {@code wash} = số lần tẩy đã tích trên dòng đó. */
    public record TreasureProp(int id, int value, int wash) { }

    public record TreasureSkillDef(int id, int group, int level, int icon, String name, String desc) { }

    /** Bộ đang mặc: số món và cấp sao tính theo món thấp sao nhất cùng bộ (UIMyHeroTreasureAdd.lua:merge). */
    public record TreasureSuit(int setType, String setName, int count, int star) { }

    public record TreasureSetDef(int setType, String name) { }

    private final List<LearnSkillDef> learnSkills;
    private final Map<Integer, List<LearnSkillDef>> learnSkillsByItemId;
    private final Map<Integer, RuneRefineDef> runeRefines;
    private final Map<Integer, TreasureDef> treasuresById;
    private final List<TreasureRandomAttDef> randomAtts;
    private final Map<Integer, TreasureRandomAttDef> randomAttById;
    private final List<TreasureSetDef> treasureSets;
    private final Map<Integer, List<int[]>> suitAtts;
    private final Map<Integer, TreasureSkillDef> treasureSkills;
    private final int exchangeGrade;
    private final int washGrade;
    private final int treasureHeroStar;
    private final int normalWashGemCost;
    private final int highWashGemCost;

    public OriginalC10Catalog(ObjectMapper mapper) {
        JsonNode root = loadRoot(mapper);
        List<LearnSkillDef> ls = new ArrayList<>();
        Map<Integer, List<LearnSkillDef>> lsByItem = new LinkedHashMap<>();
        for (JsonNode n : root.path("learnSkills")) {
            List<Integer> tTypes = new ArrayList<>();
            JsonNode ttNode = n.path("talentType");
            if (ttNode.isArray()) {
                for (JsonNode e : ttNode) tTypes.add(e.asInt());
            }
            LearnSkillDef d = new LearnSkillDef(
                    n.path("id").asInt(),
                    n.path("itemId").asInt(),
                    n.path("name").asText(""),
                    n.path("icon").asInt(),
                    n.path("lv").asInt(1),
                    n.path("skillId").asInt(),
                    List.copyOf(parseIntArrays(n.path("needItems"))),
                    List.copyOf(parseIntArrays(n.path("forgetRefund"))),
                    List.copyOf(parseIntArrays(n.path("cost"))),
                    n.path("job").asInt(0),
                    List.copyOf(tTypes),
                    n.path("heroType").asInt(0)
            );
            ls.add(d);
            lsByItem.computeIfAbsent(d.itemId(), k -> new ArrayList<>()).add(d);
        }
        this.learnSkills = List.copyOf(ls);
        this.learnSkillsByItemId = Collections.unmodifiableMap(lsByItem);

        Map<Integer, RuneRefineDef> refMap = new LinkedHashMap<>();
        for (JsonNode n : root.path("runeRefine")) {
            int lv = n.path("level").asInt();
            List<int[]> attrs = parseIntArrays(n.path("attributes"));
            List<int[]> costs = parseIntArrays(n.path("cost"));
            refMap.put(lv, new RuneRefineDef(lv, List.copyOf(attrs), List.copyOf(costs)));
        }
        this.runeRefines = Collections.unmodifiableMap(refMap);

        Map<Integer, TreasureDef> tMap = new LinkedHashMap<>();
        for (JsonNode n : root.path("treasures")) {
            JsonNode ba = n.path("baseAtt");
            int attType = ba.isArray() && ba.size() >= 2 ? ba.get(0).asInt(6) : 6;
            int attVal = ba.isArray() && ba.size() >= 2 ? ba.get(1).asInt(0) : 0;
            TreasureDef td = new TreasureDef(
                    n.path("configId").asInt(),
                    n.path("name").asText(""),
                    n.path("icon").asInt(),
                    n.path("quality").asInt(2),
                    n.path("setType").asInt(1),
                    n.path("setName").asText(""),
                    n.path("grade").asInt(1),
                    n.path("star").asInt(1),
                    n.path("position").asInt(1),
                    n.path("positionName").asText(""),
                    attType,
                    attVal,
                    List.copyOf(parseIntArrays(n.path("sell"))),
                    List.copyOf(parseIntArrays(n.path("wash"))),
                    List.copyOf(parseIntArrays(n.path("synthesis"))),
                    parseIntArrays(n.path("randomAtt")).stream().map(a -> java.util.Arrays.stream(a).boxed().toList()).toList(),
                    List.copyOf(parseIntArrays(n.path("exchange")))
            );
            tMap.put(td.configId(), td);
        }
        this.treasuresById = Collections.unmodifiableMap(tMap);

        List<TreasureRandomAttDef> rAtts = new ArrayList<>();
        for (JsonNode n : root.path("treasureRandomAtts")) {
            rAtts.add(new TreasureRandomAttDef(
                    n.path("id").asInt(),
                    n.path("attType").asInt(),
                    n.path("attMin").asInt(),
                    n.path("attMax").asInt(),
                    n.path("washAtt").asInt(),
                    n.path("randomMin").asInt(10_000),
                    n.path("randomMax").asInt(10_000),
                    parseInts(n.path("color")),
                    n.path("nextStarAtt").asInt()
            ));
        }
        this.randomAtts = List.copyOf(rAtts);
        Map<Integer, TreasureRandomAttDef> byId = new LinkedHashMap<>();
        rAtts.forEach(a -> byId.put(a.id(), a));
        this.randomAttById = Collections.unmodifiableMap(byId);

        Map<Integer, List<int[]>> suits = new LinkedHashMap<>();
        for (JsonNode n : root.path("treasureSuitAtts")) {
            suits.put(n.path("setType").asInt() * 10 + n.path("star").asInt(), List.copyOf(parseIntArrays(n.path("bonuses"))));
        }
        this.suitAtts = Collections.unmodifiableMap(suits);
        Map<Integer, TreasureSkillDef> skills = new LinkedHashMap<>();
        for (JsonNode n : root.path("treasureSkills")) {
            skills.put(n.path("id").asInt(), new TreasureSkillDef(n.path("id").asInt(), n.path("group").asInt(),
                    n.path("level").asInt(), n.path("icon").asInt(), n.path("name").asText(""), n.path("desc").asText("")));
        }
        this.treasureSkills = Collections.unmodifiableMap(skills);
        JsonNode rule = root.path("treasureRule");
        this.exchangeGrade = rule.path("exchangeGrade").asInt(3);
        this.washGrade = rule.path("washGrade").asInt(2);
        this.treasureHeroStar = rule.path("heroStar").asInt(6);

        List<TreasureSetDef> sets = new ArrayList<>();
        for (JsonNode n : root.path("treasureSets")) {
            sets.add(new TreasureSetDef(n.path("setType").asInt(), n.path("name").asText("")));
        }
        this.treasureSets = List.copyOf(sets);

        int nWash = 50;
        int hWash = 200;
        JsonNode wc = root.path("treasureRule").path("washCost");
        if (wc.isArray()) {
            for (JsonNode row : wc) {
                if (row.isArray() && row.size() >= 3) {
                    int mode = row.get(0).asInt();
                    int cost = row.get(2).asInt();
                    if (mode == 1 && cost > 0) nWash = cost;
                    if (mode == 2 && cost > 0) hWash = cost;
                }
            }
        }
        this.normalWashGemCost = nWash;
        this.highWashGemCost = hWash;
    }

    private static JsonNode loadRoot(ObjectMapper mapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-c10.json");
        try (InputStream in = res.getInputStream()) {
            return mapper.readTree(in);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được static/classic/data/original-c10.json", ex);
        }
    }

    private static List<Integer> parseInts(JsonNode node) {
        List<Integer> out = new ArrayList<>();
        if (node != null && node.isArray()) node.forEach(e -> out.add(e.asInt()));
        return List.copyOf(out);
    }

    private static List<int[]> parseIntArrays(JsonNode node) {
        List<int[]> out = new ArrayList<>();
        if (node == null || !node.isArray()) return out;
        for (JsonNode e : node) {
            if (e.isArray() && e.size() > 0) {
                int[] arr = new int[e.size()];
                for (int i = 0; i < e.size(); i++) arr[i] = e.get(i).asInt();
                out.add(arr);
            }
        }
        return out;
    }

    public List<LearnSkillDef> getLearnSkills() { return learnSkills; }
    public List<LearnSkillDef> getLearnSkillLevels(int itemId) { return learnSkillsByItemId.getOrDefault(itemId, List.of()); }
    public LearnSkillDef getLearnSkill(int itemId, int lv) {
        for (LearnSkillDef d : learnSkillsByItemId.getOrDefault(itemId, List.of())) {
            if (d.lv() == lv) return d;
        }
        return null;
    }
    public RuneRefineDef getRuneRefine(int level) { return runeRefines.get(level); }
    public Map<Integer, RuneRefineDef> getAllRuneRefines() { return runeRefines; }
    public TreasureDef getTreasure(int configId) { return treasuresById.get(configId); }
    public int getTreasureCount() { return treasuresById.size(); }
    public List<TreasureSetDef> getTreasureSets() { return treasureSets; }
    public List<TreasureRandomAttDef> getRandomAtts() { return randomAtts; }
    public int getNormalWashGemCost() { return normalWashGemCost; }
    public int getHighWashGemCost() { return highWashGemCost; }

    /** Ánh xạ phẩm Ấn Ký -> TAB_Item ItemType 7001 (1401102..1401106 = Ấn Ký II..VI). */
    public static int runeItemIdForGrade(SigilGrade grade) {
        if (grade == null) return 1401102;
        return switch (grade) {
            case GREEN -> 1401102;
            case BLUE -> 1401103;
            case PURPLE -> 1401104;
            case RED -> 1401105;
            case GOLD -> 1401106;
        };
    }

    /** Ánh xạ ngược TAB_Item 1401101..1401106 -> SigilGrade. */
    public static SigilGrade sigilGradeForItemId(int itemId) {
        return switch (itemId) {
            case 1401101, 1401102 -> SigilGrade.GREEN;
            case 1401103 -> SigilGrade.BLUE;
            case 1401104 -> SigilGrade.PURPLE;
            case 1401105 -> SigilGrade.RED;
            case 1401106 -> SigilGrade.GOLD;
            default -> SigilGrade.GREEN;
        };
    }

    /** Ánh xạ Bảo Khí (kể cả bản ghi cũ chưa có originalConfigId) -> cấu hình TAB_Treasure chuẩn APK. */
    public TreasureDef resolveTreasure(RelicSetType setType, RelicSlotType slotType, RelicGrade grade, int stars, Integer originalConfigId) {
        if (originalConfigId != null) {
            TreasureDef exact = treasuresById.get(originalConfigId);
            if (exact != null) return exact;
        }
        int apkSet = mapSetTypeToApkSet(setType);
        int apkGrade = mapRelicGradeToApkGrade(grade);
        int apkStar = Math.max(1, Math.min(4, stars));
        int apkPos = mapSlotTypeToApkPosition(slotType);
        int cid = (100 + apkSet) * 1000 + apkGrade * 100 + apkStar * 10 + apkPos;
        TreasureDef found = treasuresById.get(cid);
        if (found != null) return found;
        // Fallback star=1, grade=1
        int fallbackId = (100 + apkSet) * 1000 + 110 + apkPos;
        return treasuresById.get(fallbackId);
    }

    public static int mapSetTypeToApkSet(RelicSetType setType) {
        if (setType == null) return 1;
        return switch (setType) {
            case CRIMSON_FLAME -> 2;   // Hỏa Diệm
            case VOID_AEGIS -> 1;      // Mộ Quang
            case STORM_TEMPEST -> 10;  // Song Nhẫn
            case CELESTIAL_GRACE -> 8; // Thánh Đường
        };
    }

    public static RelicSetType mapApkSetToRelicSet(int apkSet) {
        return switch (apkSet) {
            case 2, 5, 11 -> RelicSetType.CRIMSON_FLAME;
            case 1, 3, 9 -> RelicSetType.VOID_AEGIS;
            case 6, 7, 10 -> RelicSetType.STORM_TEMPEST;
            default -> RelicSetType.CELESTIAL_GRACE;
        };
    }

    public static int mapSlotTypeToApkPosition(RelicSlotType slotType) {
        if (slotType == null) return 1;
        return switch (slotType) {
            case CHALICE -> 1; // Chủ Thủ
            case TOME -> 2;    // Phụ Thủ
            case CROWN -> 3;   // Lễ Trang
            case PENDANT -> 4; // Trang Sức
        };
    }

    public static RelicSlotType mapApkPositionToSlotType(int pos) {
        return switch (pos) {
            case 1 -> RelicSlotType.CHALICE;
            case 2 -> RelicSlotType.TOME;
            case 3 -> RelicSlotType.CROWN;
            default -> RelicSlotType.PENDANT;
        };
    }

    public static int mapRelicGradeToApkGrade(RelicGrade grade) {
        if (grade == null) return 1;
        return switch (grade) {
            case COMMON, RARE -> 1;
            case EPIC -> 2;
            case LEGENDARY, PERFECT -> 3;
        };
    }

    public static RelicGrade mapApkGradeToRelicGrade(int apkGrade, int quality) {
        if (quality >= 6) return RelicGrade.PERFECT;
        return switch (apkGrade) {
            case 1 -> quality >= 3 ? RelicGrade.RARE : RelicGrade.COMMON;
            case 2 -> RelicGrade.EPIC;
            default -> RelicGrade.LEGENDARY;
        };
    }

    // ------------------------------------------------------------------ Bảo Khí: thuộc tính ngẫu nhiên, tẩy luyện, hiệu quả bộ

    /** Số lần tẩy trung bình để một dòng đi từ trị số nhỏ nhất tới tối đa: (AttMax - AttMin) / (WashAtt / 10000). */
    private static int washesToMax(TreasureRandomAttDef a) {
        return a.washAtt() <= 0 ? 1 : Math.max(1, (int) Math.round((a.attMax() - a.attMin()) * 10_000.0 / a.washAtt()));
    }

    public TreasureDef resolveTreasure(RelicInstance r) {
        return r == null ? null : resolveTreasure(r.getSetType(), r.getSlotType(), r.getGrade(), r.getStars(), r.getOriginalConfigId());
    }

    public TreasureRandomAttDef getRandomAtt(int id) { return randomAttById.get(id); }
    public TreasureSkillDef getTreasureSkill(int id) { return treasureSkills.get(id); }
    public int getExchangeGrade() { return exchangeGrade; }
    public int getWashGrade() { return washGrade; }
    public int getTreasureHeroStar() { return treasureHeroStar; }

    /** Bảo Khí tạo mới: mỗi dòng rút ngẫu nhiên một thuộc tính khác nhau, trị số ở mức chưa tẩy. */
    public List<TreasureProp> rollTreasureProps(TreasureDef def, Random rng) {
        List<TreasureProp> out = new ArrayList<>();
        for (int i = 0; i < def.randomAtt().size(); i++) {
            TreasureRandomAttDef a = pickRandomAtt(def, i, out, rng);
            if (a != null) out.add(new TreasureProp(a.id(), washValue(a, 0, rng), 0));
        }
        return List.copyOf(out);
    }

    private TreasureRandomAttDef pickRandomAtt(TreasureDef def, int line, List<TreasureProp> taken, Random rng) {
        List<TreasureRandomAttDef> pool = def.randomAtt().get(line).stream().map(randomAttById::get)
                .filter(a -> a != null && taken.stream().noneMatch(p -> p != null && p.id() == a.id())).toList();
        return pool.isEmpty() ? null : pool.get(rng.nextInt(pool.size()));
    }

    /** Trị số sau {@code wash} lần tẩy: AttMin + wash × WashAtt/10000, dao động RandomMin..RandomMax, chặn trong AttMin..AttMax. */
    private static int washValue(TreasureRandomAttDef a, int wash, Random rng) {
        double base = a.attMin() + wash * (a.washAtt() / 10_000.0);
        double swing = (a.randomMin() + rng.nextDouble() * Math.max(0, a.randomMax() - a.randomMin())) / 10_000.0;
        return (int) Math.max(a.attMin(), Math.min(a.attMax(), Math.round(base * swing)));
    }

    /**
     * Một lần tẩy (TAB_Rule 74): dòng khóa giữ loại và chỉ đổi trị số, dòng không khóa rút lại loại;
     * mức hoàn thiện chỉ tăng chứ không giảm, kể cả khi đổi loại.
     */
    public List<TreasureProp> washTreasureProps(TreasureDef def, List<TreasureProp> current, java.util.Set<Integer> lockedLines, Random rng) {
        List<TreasureProp> out = new ArrayList<>(Collections.nCopies(current.size(), null));
        for (int pass = 0; pass < 2; pass++) { // dòng khóa trước, để dòng còn lại không rút trùng loại
            for (int i = 0; i < current.size(); i++) {
                TreasureProp old = current.get(i);
                boolean locked = lockedLines.contains(i);
                if (locked != (pass == 0)) continue;
                TreasureRandomAttDef a = locked ? randomAttById.get(old.id()) : pickRandomAtt(def, i, out, rng);
                int wash = old.wash() + 1;
                int value = washValue(a, wash, rng);
                value = Math.max(value, atRatio(a, propRatio(old)));
                out.set(i, new TreasureProp(a.id(), value, wash));
            }
        }
        return List.copyOf(out);
    }

    public boolean isMaxed(TreasureProp p) {
        TreasureRandomAttDef a = randomAttById.get(p.id());
        return a != null && p.value() >= a.attMax();
    }

    /** Mức hoàn thiện của một dòng, 0..1. */
    public double propRatio(TreasureProp p) {
        TreasureRandomAttDef a = randomAttById.get(p.id());
        if (a == null || a.attMax() <= a.attMin()) return 1.0;
        return Math.max(0.0, Math.min(1.0, (p.value() - a.attMin()) / (double) (a.attMax() - a.attMin())));
    }

    private static int atRatio(TreasureRandomAttDef a, double ratio) {
        return (int) Math.round(a.attMin() + ratio * (a.attMax() - a.attMin()));
    }

    /** Chuyển các dòng sang cấu hình khác, giữ mức hoàn thiện và số lần tẩy. Ghép lên sao giữ loại; đổi Bảo Khí rút lại loại (UITreasureChoose hiện "???"). */
    public List<TreasureProp> carryProps(List<TreasureProp> props, TreasureDef target, boolean keepType, Random rng) {
        List<TreasureProp> out = new ArrayList<>();
        for (int i = 0; i < target.randomAtt().size(); i++) {
            TreasureProp old = i < props.size() ? props.get(i) : null;
            TreasureRandomAttDef oldDef = old == null ? null : randomAttById.get(old.id());
            TreasureRandomAttDef a = oldDef == null || !keepType ? null : target.randomAtt().get(i).stream().map(randomAttById::get)
                    .filter(x -> x != null && x.attType() == oldDef.attType() && out.stream().noneMatch(p -> p.id() == x.id()))
                    .findFirst().orElse(null);
            if (a == null) a = pickRandomAtt(target, i, out, rng);
            if (a == null) continue;
            double ratio = old == null ? 0.0 : propRatio(old);
            out.add(new TreasureProp(a.id(), atRatio(a, ratio), old == null ? 0 : old.wash()));
        }
        return List.copyOf(out);
    }

    /**
     * Thuộc tính ngẫu nhiên hiện có. Bảo Khí cũ (chỉ có 1 dòng phụ kiểu trước đây hoặc chưa có dòng nào) được suy ra cố định theo id:
     * dòng cũ giữ loại và mức hoàn thiện, dòng thiếu rút theo hạt giống là id nên lần đọc nào cũng như nhau.
     */
    public List<TreasureProp> propsOf(RelicInstance r, TreasureDef def) {
        if (r == null || def == null || def.randomAtt().isEmpty()) return List.of();
        List<TreasureProp> stored = parseProps(r.getProps());
        if (stored.size() == def.randomAtt().size() && stored.stream().allMatch(p -> randomAttById.containsKey(p.id()))) return stored;
        Random seeded = new Random((r.getId() == null ? 0L : r.getId()) * 1_000_003L + def.position());
        List<TreasureProp> out = new ArrayList<>();
        for (int i = 0; i < def.randomAtt().size(); i++) {
            TreasureProp p = null;
            if (i == 0 && r.getSubStatType() != null && r.getSubStatValue() != null) {
                int tier = legacyTierBase(r.getGrade());
                TreasureRandomAttDef from = randomAtts.stream().filter(a -> a.id() > tier && a.id() <= tier + 99
                        && a.attType() == r.getSubStatType()).findFirst().orElse(null);
                TreasureRandomAttDef to = def.randomAtt().get(0).stream().map(randomAttById::get)
                        .filter(a -> a != null && a.attType() == r.getSubStatType()).findFirst().orElse(null);
                if (from != null && to != null) {
                    double ratio = propRatio(new TreasureProp(from.id(), r.getSubStatValue(), 0));
                    p = new TreasureProp(to.id(), atRatio(to, ratio),
                            (int) Math.round(ratio * washesToMax(to)));
                }
            }
            if (p == null) {
                TreasureRandomAttDef a = pickRandomAtt(def, i, out, seeded);
                if (a == null) continue;
                p = new TreasureProp(a.id(), washValue(a, 0, seeded), 0);
            }
            out.add(p);
        }
        return List.copyOf(out);
    }

    private static int legacyTierBase(RelicGrade grade) {
        return switch (grade == null ? RelicGrade.COMMON : grade) {
            case COMMON, RARE -> 0;
            case EPIC -> 100;
            case LEGENDARY -> 200;
            case PERFECT -> 300;
        };
    }

    public static List<TreasureProp> parseProps(String raw) {
        List<TreasureProp> out = new ArrayList<>();
        if (raw == null || raw.isBlank()) return out;
        for (String part : raw.split(";")) {
            String[] f = part.split(":");
            if (f.length == 3) out.add(new TreasureProp(Integer.parseInt(f[0]), Integer.parseInt(f[1]), Integer.parseInt(f[2])));
        }
        return out;
    }

    public static String formatProps(List<TreasureProp> props) {
        return props == null || props.isEmpty() ? null : props.stream()
                .map(p -> p.id() + ":" + p.value() + ":" + p.wash()).collect(java.util.stream.Collectors.joining(";"));
    }

    public String propText(TreasureProp p) {
        TreasureRandomAttDef a = randomAttById.get(p.id());
        return a == null ? "" : formatAttribute(a.attType(), p.value());
    }

    public String propsText(List<TreasureProp> props) {
        return props.isEmpty() ? null : props.stream().map(this::propText).collect(java.util.stream.Collectors.joining(" • "));
    }

    /** Gom các món đang mặc theo 12 bộ gốc. */
    public List<TreasureSuit> suitsOf(List<RelicInstance> relics) {
        Map<Integer, TreasureSuit> map = new LinkedHashMap<>();
        if (relics != null) {
            for (RelicInstance r : relics) {
                TreasureDef d = resolveTreasure(r);
                if (d == null) continue;
                map.merge(d.setType(), new TreasureSuit(d.setType(), d.setName(), 1, d.star()),
                        (a, b) -> new TreasureSuit(a.setType(), a.setName(), a.count() + 1, Math.min(a.star(), b.star())));
            }
        }
        return List.copyOf(map.values());
    }

    /** Dòng hiệu quả {số món, 1=thuộc tính / 2=kỹ năng, ...} của TAB_TreasureSuitAtt. */
    public List<int[]> suitBonuses(int setType, int star) {
        return suitAtts.getOrDefault(setType * 10 + star, List.of());
    }

    /** Tổng thuộc tính của các món: cố định + ngẫu nhiên + hiệu quả bộ dạng thuộc tính. */
    public Map<Integer, Long> treasureAttrMap(List<RelicInstance> relics) {
        Map<Integer, Long> attrs = new LinkedHashMap<>();
        if (relics == null) return attrs;
        for (RelicInstance r : relics) {
            TreasureDef d = resolveTreasure(r);
            if (d == null) continue;
            attrs.merge(d.baseAttType(), (long) d.baseAttValue(), Long::sum);
            for (TreasureProp p : propsOf(r, d)) attrs.merge(randomAttById.get(p.id()).attType(), (long) p.value(), Long::sum);
        }
        for (TreasureSuit s : suitsOf(relics)) {
            for (int[] b : suitBonuses(s.setType(), s.star())) {
                if (b[1] == 1 && s.count() >= b[0]) attrs.merge(b[2], (long) b[3], Long::sum);
            }
        }
        return attrs;
    }

    /** Id TAB_Skill của hiệu quả bộ 4 món đang kích hoạt. */
    public List<Integer> treasureSkillIds(List<RelicInstance> relics) {
        List<Integer> ids = new ArrayList<>();
        for (TreasureSuit s : suitsOf(relics)) {
            for (int[] b : suitBonuses(s.setType(), s.star())) {
                if (b[1] == 2 && s.count() >= b[0]) ids.add(b[2]);
            }
        }
        return ids;
    }

    /** Mô tả một dòng hiệu quả bộ. */
    public String suitBonusText(int[] b) {
        if (b[1] == 1) return formatAttribute(b[2], b[3]);
        TreasureSkillDef sk = treasureSkills.get(b[2]);
        return sk == null ? "Kỹ năng #" + b[2] : sk.name() + " — " + sk.desc();
    }

    public List<String> activeSuitLines(List<RelicInstance> relics) {
        List<String> out = new ArrayList<>();
        for (TreasureSuit s : suitsOf(relics)) {
            for (int[] b : suitBonuses(s.setType(), s.star())) {
                if (s.count() >= b[0]) out.add(s.setName() + " " + s.star() + "★ (" + b[0] + " món): " + suitBonusText(b));
            }
        }
        return out;
    }

    /** Số hiệu icon UIAttribute theo cột Icon của TAB_Attribute. */
    public static int attributeIcon(int attType) {
        return switch (attType) {
            case 3, 7, 11, 14, 15 -> 3;
            case 4, 8, 12 -> 4;
            case 5, 9, 13 -> 5;
            case 16, 17, 110 -> 111;
            case 102, 103, 104, 105, 106 -> attType;
            case 107, 108, 109, 111 -> attType + 1;
            case 112 -> 114;
            default -> 2;
        };
    }

    /** Trị số dạng "2.5%" hoặc "1.765". */
    public static String attributeValue(int attType, int value) {
        boolean pct = (attType >= 10 && attType <= 17) || attType >= 102;
        return pct ? String.format(java.util.Locale.ROOT, "%.2f", value / 100.0).replaceAll("\\.?0+$", "") + "%"
                : String.format(java.util.Locale.ROOT, "%,d", value).replace(',', '.');
    }

    public static String formatAttribute(int attType, int value) {
        return "+" + attributeValue(attType, value) + " " + attributeLabel(attType);
    }

    public static String attributeLabel(int attType) {
        return switch (attType) {
            case 2, 6, 10 -> "HP";
            case 3, 7, 11 -> "Công";
            case 4, 8, 12 -> "Thủ";
            case 5, 9, 13 -> "Tốc độ";
            case 14 -> "ST vật lý";
            case 15 -> "ST ma pháp";
            case 16 -> "Miễn vật lý";
            case 17 -> "Miễn ma pháp";
            case 102 -> "Bạo kích";
            case 103 -> "Kháng bạo";
            case 104 -> "Né tránh";
            case 105 -> "Chính xác";
            case 106 -> "Bạo thương";
            case 109 -> "Tăng sát thương";
            case 107 -> "Khống chế";
            case 108 -> "Kháng khống";
            case 110 -> "Miễn giảm ST";
            case 111 -> "Trị liệu";
            case 112 -> "Được trị liệu";
            default -> "Thuộc tính #" + attType;
        };
    }
}
