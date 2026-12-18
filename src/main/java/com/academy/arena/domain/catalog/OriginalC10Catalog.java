package com.academy.arena.domain.catalog;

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

    public record LearnSkillDef(int id, int itemId, String name, int icon, int lv, int skillId) { }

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
            int baseAttValue
    ) { }

    public record TreasureRandomAttDef(int id, int attType, int attMin, int attMax, int washAtt) { }

    public record TreasureSetDef(int setType, String name) { }

    private final List<LearnSkillDef> learnSkills;
    private final Map<Integer, List<LearnSkillDef>> learnSkillsByItemId;
    private final Map<Integer, RuneRefineDef> runeRefines;
    private final Map<Integer, TreasureDef> treasuresById;
    private final List<TreasureRandomAttDef> randomAtts;
    private final List<TreasureSetDef> treasureSets;
    private final int normalWashGemCost;
    private final int highWashGemCost;

    public OriginalC10Catalog(ObjectMapper mapper) {
        JsonNode root = loadRoot(mapper);
        List<LearnSkillDef> ls = new ArrayList<>();
        Map<Integer, List<LearnSkillDef>> lsByItem = new LinkedHashMap<>();
        for (JsonNode n : root.path("learnSkills")) {
            LearnSkillDef d = new LearnSkillDef(
                    n.path("id").asInt(),
                    n.path("itemId").asInt(),
                    n.path("name").asText(""),
                    n.path("icon").asInt(),
                    n.path("lv").asInt(1),
                    n.path("skillId").asInt()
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
                    attVal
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
                    n.path("washAtt").asInt()
            ));
        }
        this.randomAtts = List.copyOf(rAtts);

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

    /** Roll thuộc tính ngẫu nhiên cho Bảo Khí từ TAB_TreasureRandomAtt (highMode = tỷ lệ cao hơn). */
    public int[] rollTreasureSubStat(RelicGrade grade, boolean highMode, Random rng) {
        if (randomAtts.isEmpty()) return new int[]{7, 250};
        // Lọc nhóm chỉ số cơ bản (id 1..12 = 1★, 101..112 = 2★, 201..212 = 3★+) theo phẩm
        int tierBase = switch (grade == null ? RelicGrade.COMMON : grade) {
            case COMMON, RARE -> 0;
            case EPIC -> 100;
            case LEGENDARY -> 200;
            case PERFECT -> 300;
        };
        List<TreasureRandomAttDef> pool = randomAtts.stream()
                .filter(a -> a.id() > tierBase && a.id() <= tierBase + 99)
                .toList();
        if (pool.isEmpty()) pool = randomAtts.subList(0, Math.min(12, randomAtts.size()));
        TreasureRandomAttDef pick = pool.get(rng.nextInt(pool.size()));
        int lo = Math.min(pick.attMin(), pick.attMax());
        int hi = Math.max(pick.attMin(), pick.attMax());
        int span = Math.max(1, hi - lo + 1);
        int val = highMode
                ? lo + (int) Math.round(span * (0.55 + rng.nextDouble() * 0.45))
                : lo + rng.nextInt(span);
        val = Math.max(lo, Math.min(hi, val));
        return new int[]{pick.attType(), val};
    }

    public static String formatAttribute(int attType, int value) {
        boolean pct = (attType >= 10 && attType <= 17) || attType >= 102;
        String label = switch (attType) {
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
            case 106, 109 -> "Bạo thương";
            case 107 -> "Khống chế";
            case 108 -> "Kháng khống";
            case 110 -> "Miễn thương";
            case 111 -> "Trị liệu";
            case 112 -> "Miễn thương";
            default -> "Thuộc tính #" + attType;
        };
        if (pct) {
            return String.format("+%.1f%% %s", value / 100.0, label);
        }
        return "+" + String.format("%,d", value).replace(',', '.') + " " + label;
    }
}
