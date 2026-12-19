package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Bảng Giải Phóng tướng (TAB_HeroLiberation_1.lua) cho tướng 13★ → 14★ (Linh Nguyệt) → 15★ (Thánh Nhật).
 * 51 tướng có cấu hình riêng trong APK; các tướng playable 5★ khác rơi về mẫu chuẩn 11512 (đồng cấu trúc 4 Hồn Hỏa).
 */
@Component
public class OriginalHeroLiberationCatalog {

    private static final String RESOURCE = "classpath:static/classic/data/original-hero-liberation.json";
    private static final long FALLBACK_HERO_ID = 11512L;
    private static final int ITEM_BREAKTHROUGH_STONE = 1001;
    private static final int ITEM_SOUL_ESSENCE = 1032;

    private final Map<String, LiberationStepRow> rowsByKey;

    public OriginalHeroLiberationCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = mapper.readTree(input);
            JsonNode rows = root.path("rows");
            if (!rows.isArray() || rows.isEmpty()) {
                throw new IllegalStateException("Dữ liệu Giải Phóng APK rỗng: " + RESOURCE);
            }
            Map<String, LiberationStepRow> indexed = new LinkedHashMap<>();
            for (JsonNode row : rows) {
                long heroId = row.path("heroId").asLong();
                int starLevel = row.path("starLevel").asInt();
                int starStep = row.path("starStep").asInt();
                Map<Integer, Long> attrs = new LinkedHashMap<>();
                JsonNode attrNode = row.path("attributes");
                if (attrNode.isArray()) {
                    for (JsonNode pair : attrNode) {
                        if (pair.isArray() && pair.size() >= 2) {
                            attrs.merge(pair.get(0).asInt(), pair.get(1).asLong(), Long::sum);
                        }
                    }
                }
                long stoneCost = 0L;
                long soulCost = 0L;
                JsonNode consume2 = row.path("consume2");
                if (consume2.isArray()) {
                    for (JsonNode c : consume2) {
                        if (c.isArray() && c.size() >= 2) {
                            int itemId = c.get(0).asInt();
                            long amount = c.get(1).asLong(0L);
                            if (itemId == ITEM_BREAKTHROUGH_STONE) stoneCost += amount;
                            else if (itemId == ITEM_SOUL_ESSENCE) soulCost += amount;
                        }
                    }
                }
                LiberationStepRow parsed = new LiberationStepRow(
                        row.path("id").asInt(),
                        heroId,
                        starLevel,
                        starStep,
                        row.path("stepDesc").asText("Bậc sao " + starStep),
                        row.path("racialLifeMultiple").asLong(0L),
                        row.path("racialAttMultiple").asLong(0L),
                        Collections.unmodifiableMap(attrs),
                        stoneCost,
                        soulCost,
                        row.path("maxBreakLv").asInt(6),
                        row.path("maxLevel").asInt(340),
                        row.path("explain").asText("")
                );
                indexed.put(key(heroId, starLevel, starStep), parsed);
            }
            this.rowsByKey = Collections.unmodifiableMap(indexed);
        } catch (IOException ex) {
            throw new IllegalStateException("Không thể đọc dữ liệu Giải Phóng APK từ " + RESOURCE, ex);
        }
    }

    public LiberationStepRow getStep(long originalHeroId, int starLevel, int starStep) {
        LiberationStepRow exact = rowsByKey.get(key(originalHeroId, starLevel, starStep));
        if (exact != null) return exact;
        LiberationStepRow fallback = rowsByKey.get(key(FALLBACK_HERO_ID, starLevel, starStep));
        if (fallback != null) return fallback;
        throw new IllegalArgumentException(
                "Không tìm thấy bước Giải Phóng hero=" + originalHeroId + " star=" + starLevel + " step=" + starStep);
    }

    /** Trả về giới hạn cấp Giải Phóng (340) nếu tướng đã mở Hồn Hỏa 13★ hoặc đột phá 14★/15★. */
    public int resolveLiberationMaxLevel(long originalHeroId, int stars, int fireMask) {
        if (stars >= 14 || (stars == 13 && (fireMask & 0b1111) != 0)) {
            int lookupStar = Math.min(15, Math.max(13, stars));
            return getStep(originalHeroId, lookupStar, 1).maxLevel();
        }
        return 0;
    }

    /**
     * Tổng hợp thưởng tăng trưởng HP/ATK (%) và thuộc tính phẳng từ tất cả Hồn Hỏa đã thắp sáng
     * (bao gồm 4 Hồn Hỏa 13★ khi đạt 14★+, 4 Hồn Hỏa 14★ khi đạt 15★, và các bit hiện tại trong fireMask).
     */
    public LiberationStatBonus computeBonus(long originalHeroId, int stars, int fireMask) {
        if (stars < 13) {
            return new LiberationStatBonus(0.0, 0.0, Map.of());
        }
        double hpBonus = 0.0;
        double atkBonus = 0.0;
        Map<Integer, Long> flat = new LinkedHashMap<>();

        if (stars >= 14) {
            for (int step = 1; step <= 4; step++) {
                LiberationStepRow r = getStep(originalHeroId, 13, step);
                if (r.racialLifeMultiple() > 0L) hpBonus += 0.10;
                if (r.racialAttMultiple() > 0L) atkBonus += 0.10;
                r.attributes().forEach((k, v) -> flat.merge(k, v, Long::sum));
            }
        }
        if (stars >= 15) {
            for (int step = 1; step <= 4; step++) {
                LiberationStepRow r = getStep(originalHeroId, 14, step);
                if (r.racialLifeMultiple() > 0L) hpBonus += 0.10;
                if (r.racialAttMultiple() > 0L) atkBonus += 0.10;
                r.attributes().forEach((k, v) -> flat.merge(k, v, Long::sum));
            }
        }
        if (stars == 13 || stars == 14) {
            for (int step = 1; step <= 4; step++) {
                if ((fireMask & (1 << (step - 1))) == 0) continue;
                LiberationStepRow r = getStep(originalHeroId, stars, step);
                if (r.racialLifeMultiple() > 0L) hpBonus += 0.10;
                if (r.racialAttMultiple() > 0L) atkBonus += 0.10;
                r.attributes().forEach((k, v) -> flat.merge(k, v, Long::sum));
            }
        }
        return new LiberationStatBonus(hpBonus, atkBonus, Collections.unmodifiableMap(flat));
    }

    public int size() {
        return rowsByKey.size();
    }

    private static String key(long heroId, int starLevel, int starStep) {
        return heroId + ":" + starLevel + ":" + starStep;
    }

    public record LiberationStepRow(
            int id,
            long heroId,
            int starLevel,
            int starStep,
            String stepDesc,
            long racialLifeMultiple,
            long racialAttMultiple,
            Map<Integer, Long> attributes,
            long stoneCost,
            long soulCost,
            int maxBreakLv,
            int maxLevel,
            String explain
    ) { }

    public record LiberationStatBonus(
            double hpGrowthBonus,
            double atkGrowthBonus,
            Map<Integer, Long> flatAttributes
    ) { }

    /** F12 — 18 kỹ năng Tư Thế Giải Phóng (u_Rune ở sao 18/23 TAB_ElevateStar → TAB_Skill_3.lua: 30111..30422). */
    public record LiberationShapeDef(
            int shapeId,
            String name,
            String tierLabel,
            String description,
            boolean bankai,
            int abnormalDef,
            double dmgBonus,
            double atkBonus,
            double dmgReduction,
            double effectResist
    ) { }

    private static final Map<Integer, LiberationShapeDef> SHAPES = buildShapeCatalog();

    private static Map<Integer, LiberationShapeDef> buildShapeCatalog() {
        Map<Integer, LiberationShapeDef> m = new LinkedHashMap<>();
        // Vạn Giải (301xx / 302xx) — Phòng ST khác thường +100/+200 + tăng sát thương / phản kích / công
        m.put(30111, new LiberationShapeDef(30111, "Vạn Giải: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Phòng ST khác thường tăng 100; sau khi bắt đầu chiến đấu, trong 2 lượt tăng cho bản thân 4% sát thương vật lý, không thể thanh tẩy.",
                true, 100, 0.04, 0.0, 0.0, 0.0));
        m.put(30112, new LiberationShapeDef(30112, "Vạn Giải: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: phòng ST khác thường tăng đến 200, thời gian sát thương vật lý tăng đến 4 lượt, hiệu quả tăng đến 7%.",
                true, 200, 0.07, 0.0, 0.0, 0.0));
        m.put(30121, new LiberationShapeDef(30121, "Vạn Giải: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Phòng ST khác thường tăng 100; trong 2 lượt đầu, mỗi lần tấn công kèm mục tiêu 1 tầng Ăn Mòn (chịu ST ma pháp +2%, tối đa 5 tầng, không thể thanh tẩy).",
                true, 100, 0.04, 0.0, 0.0, 0.0));
        m.put(30122, new LiberationShapeDef(30122, "Vạn Giải: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: phòng ST khác thường tăng đến 200, trong 4 lượt đầu mỗi lần tấn công đều kèm Ăn Mòn.",
                true, 200, 0.07, 0.0, 0.0, 0.0));
        m.put(30211, new LiberationShapeDef(30211, "Vạn Giải: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Phòng ST khác thường tăng 100; trong 2 lượt đầu mỗi lần bị tấn công sẽ phản kích bằng sát thương thực 2% HP bản thân.",
                true, 100, 0.02, 0.0, 0.03, 0.0));
        m.put(30212, new LiberationShapeDef(30212, "Vạn Giải: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: phòng ST khác thường tăng đến 200, thời gian phản kích kéo dài đến 4 lượt, sát thương thực tăng thành 3% HP bản thân.",
                true, 200, 0.04, 0.0, 0.05, 0.0));
        m.put(30221, new LiberationShapeDef(30221, "Vạn Giải: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Phòng ST khác thường tăng 100; trong 3 lượt đầu khi dùng kỹ năng tấn công tăng 3% Công (tối đa 3 tầng), khi hồi phục gây ST thực 15% Công cho địch hàng trước.",
                true, 100, 0.0, 0.03, 0.0, 0.0));
        m.put(30222, new LiberationShapeDef(30222, "Vạn Giải: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: phòng ST khác thường tăng đến 200, duy trì tăng Công đến 6 lượt, sát thương thực gây cho địch hàng trước tăng thành 35% Công.",
                true, 200, 0.0, 0.06, 0.0, 0.0));
        // Quy Nhận / Thể Hoàn Hảo (303xx / 304xx) — Kháng khống chế & hồi phục / miễn thương
        m.put(30311, new LiberationShapeDef(30311, "Quy Nhận: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Sau khi bắt đầu chiến đấu, trong 2 lượt kháng 1 lần khống chế.",
                false, 0, 0.0, 0.0, 0.0, 0.15));
        m.put(30312, new LiberationShapeDef(30312, "Quy Nhận: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: kháng khống chế 1 lần kéo dài 4 lượt; mỗi lượt hồi phục HP bằng 25% tấn công của bản thân.",
                false, 0, 0.0, 0.0, 0.03, 0.25));
        m.put(30321, new LiberationShapeDef(30321, "Quy Nhận: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Sau khi bắt đầu chiến đấu, trong 2 lượt kháng 1 lần khống chế.",
                false, 0, 0.0, 0.0, 0.0, 0.15));
        m.put(30322, new LiberationShapeDef(30322, "Quy Nhận: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: kháng khống chế 1 lần kéo dài 4 lượt; sau khi kháng khống chế, hồi phục HP bằng 50% Công và tăng 5% miễn sát thương trong 4 lượt.",
                false, 0, 0.0, 0.0, 0.05, 0.25));
        m.put(30331, new LiberationShapeDef(30331, "Thể Hoàn Hảo: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Tư thế độc quyền Quincy: sau khi bắt đầu chiến đấu, trong 2 lượt kháng 1 lần khống chế.",
                false, 0, 0.0, 0.0, 0.0, 0.15));
        m.put(30332, new LiberationShapeDef(30332, "Thể Hoàn Hảo: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: kháng khống chế 1 lần kéo dài 4 lượt; mỗi khi đồng đội tử vong hồi phục HP bằng 25% Công bản thân (tối đa 4 lần).",
                false, 0, 0.0, 0.0, 0.05, 0.25));
        m.put(30411, new LiberationShapeDef(30411, "Quy Nhận: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Sau khi bắt đầu chiến đấu, trong 2 lượt kháng 1 lần khống chế.",
                false, 0, 0.0, 0.0, 0.0, 0.15));
        m.put(30412, new LiberationShapeDef(30412, "Quy Nhận: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: kháng khống chế 1 lần kéo dài 4 lượt; sau khi kháng khống chế tăng 30% kháng khống (không thể thanh tẩy) trong 4 lượt.",
                false, 0, 0.0, 0.0, 0.0, 0.30));
        m.put(30421, new LiberationShapeDef(30421, "Quy Nhận: Linh Nguyệt", "Linh Nguyệt (18★)",
                "Sau khi bắt đầu chiến đấu, trong 2 lượt kháng 1 lần khống chế.",
                false, 0, 0.0, 0.0, 0.0, 0.15));
        m.put(30422, new LiberationShapeDef(30422, "Quy Nhận: Linh Nhật", "Linh Nhật (23★)",
                "Cường hóa hiệu quả Linh Nguyệt: kháng khống chế 1 lần kéo dài 4 lượt; khi kháng khống chế có 30% loại bỏ 1 tầng khống chế cho toàn thể đồng đội.",
                false, 0, 0.0, 0.0, 0.03, 0.25));
        return Collections.unmodifiableMap(m);
    }

    public static LiberationShapeDef getShape(int shapeId) {
        LiberationShapeDef exact = SHAPES.get(shapeId);
        if (exact != null) return exact;
        boolean bankai = shapeId < 30300;
        boolean sun = (shapeId % 10) >= 2;
        return new LiberationShapeDef(
                shapeId,
                (bankai ? "Vạn Giải: " : "Quy Nhận: ") + (sun ? "Linh Nhật" : "Linh Nguyệt"),
                sun ? "Linh Nhật (23★)" : "Linh Nguyệt (18★)",
                bankai ? "Tư thế Giải Phóng tăng cường sát thương & phòng ST khác thường." : "Tư thế Giải Phóng tăng cường kháng khống chế & sinh tồn.",
                bankai, bankai ? (sun ? 200 : 100) : 0, bankai ? (sun ? 0.07 : 0.04) : 0.0, 0.0, 0.0, bankai ? 0.0 : (sun ? 0.25 : 0.15)
        );
    }
}
