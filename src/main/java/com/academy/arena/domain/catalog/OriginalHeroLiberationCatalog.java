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
}
