package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * A13 — Bảng gốc TAB_ForgeOpen & TAB_ForgeLevel cho hệ thống Phụ Linh / Đúc Hồn (UIEquipSoul, ≥10★).
 * Xuất từ APK gốc vào static/classic/data/original-forge.json.
 */
@Component
public class OriginalForgeCatalog {

    private static final String RESOURCE = "classpath:static/classic/data/original-forge.json";

    public record ForgeOpenRule(
            int id,
            int heroRace,
            int position,
            int requiredRace,
            int requiredStars,
            int requiredCount,
            List<int[]> clearAttrs,
            int restitutionItemId,
            int restitutionCount
    ) { }

    public record ForgeLevelRule(
            int id,
            int position,
            int level,
            int skillPosition,
            int skillUp,
            List<int[]> costs,
            int effQuality,
            int effStar,
            int recastItemId,
            int recastCount
    ) { }

    private final Map<String, ForgeOpenRule> openByRacePos;
    private final Map<String, ForgeLevelRule> levelByPosLv;
    private final Map<Integer, List<ForgeLevelRule>> levelsByPos;

    public OriginalForgeCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Map<String, ForgeOpenRule> openMap = new LinkedHashMap<>();
        Map<String, ForgeLevelRule> lvMap = new LinkedHashMap<>();
        Map<Integer, List<ForgeLevelRule>> byPos = new LinkedHashMap<>();

        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var in = resource.getInputStream()) {
            JsonNode root = mapper.readTree(in);
            for (JsonNode row : root.path("forgeOpen")) {
                int id = row.path("id").asInt();
                int race = row.path("HeroRace").asInt();
                int pos = row.path("Position").asInt();
                JsonNode cost0 = row.path("u_Cost").isArray() && !row.path("u_Cost").isEmpty()
                        ? row.path("u_Cost").get(0) : null;
                int reqRace = cost0 != null && cost0.size() >= 3 ? cost0.get(0).asInt() : race;
                int reqStars = cost0 != null && cost0.size() >= 3 ? cost0.get(1).asInt() : 5;
                int reqCount = cost0 != null && cost0.size() >= 3 ? cost0.get(2).asInt() : 1;

                List<int[]> clearAttrs = new ArrayList<>();
                for (JsonNode pair : row.path("u_ClearAttr")) {
                    if (pair.isArray() && pair.size() >= 2) {
                        clearAttrs.add(new int[]{pair.get(0).asInt(), pair.get(1).asInt()});
                    }
                }
                JsonNode rest = row.path("u_Restitution");
                int restItem = rest.isArray() && rest.size() >= 2 ? rest.get(0).asInt() : 10021;
                int restCount = rest.isArray() && rest.size() >= 2 ? rest.get(1).asInt() : 1;

                ForgeOpenRule rule = new ForgeOpenRule(
                        id, race, pos, reqRace, reqStars, reqCount,
                        List.copyOf(clearAttrs), restItem, restCount);
                openMap.put(race + ":" + pos, rule);
            }

            for (JsonNode row : root.path("forgeLevel")) {
                int id = row.path("id").asInt();
                int pos = row.path("Position").asInt();
                int lv = row.path("Level").asInt();
                int skillPos = row.path("Skill").asInt(pos);
                int skillUp = row.path("Skillup").asInt(lv);

                List<int[]> costs = new ArrayList<>();
                for (JsonNode pair : row.path("u_Cost")) {
                    if (pair.isArray() && pair.size() >= 2) {
                        costs.add(new int[]{pair.get(0).asInt(), pair.get(1).asInt()});
                    }
                }
                int effQ = row.path("EffQuality").asInt(5);
                int effS = row.path("EffStar").asInt(0);
                JsonNode recast = row.path("u_Recast");
                int recastItem = recast.isArray() && recast.size() >= 2 ? recast.get(0).asInt() : 8002;
                int recastCount = recast.isArray() && recast.size() >= 2 ? recast.get(1).asInt() : 50;

                ForgeLevelRule rule = new ForgeLevelRule(
                        id, pos, lv, skillPos, skillUp,
                        List.copyOf(costs), effQ, effS, recastItem, recastCount);
                lvMap.put(pos + ":" + lv, rule);
                byPos.computeIfAbsent(pos, k -> new ArrayList<>()).add(rule);
            }
        } catch (IOException ex) {
            throw new IllegalStateException("Không tải được dữ liệu Phụ Linh gốc từ " + RESOURCE, ex);
        }

        if (openMap.isEmpty() || lvMap.isEmpty()) {
            throw new IllegalStateException("Dữ liệu original-forge.json rỗng.");
        }
        this.openByRacePos = Collections.unmodifiableMap(openMap);
        this.levelByPosLv = Collections.unmodifiableMap(lvMap);
        Map<Integer, List<ForgeLevelRule>> frozenByPos = new LinkedHashMap<>();
        byPos.forEach((k, v) -> frozenByPos.put(k, List.copyOf(v)));
        this.levelsByPos = Collections.unmodifiableMap(frozenByPos);
    }

    public ForgeOpenRule getOpenRule(int heroRace, int position) {
        ForgeOpenRule r = openByRacePos.get(heroRace + ":" + position);
        if (r == null) {
            // Fallback an toàn cho hệ mở rộng nếu có
            r = openByRacePos.get("1:" + position);
        }
        if (r == null) {
            throw new IllegalArgumentException("Không có quy tắc mở Phụ Linh cho hệ " + heroRace + " vị trí " + position);
        }
        return r;
    }

    public ForgeLevelRule findLevelRule(int position, int level) {
        return levelByPosLv.get(position + ":" + level);
    }

    public ForgeLevelRule getLevelRule(int position, int level) {
        ForgeLevelRule r = findLevelRule(position, level);
        if (r == null) {
            throw new IllegalArgumentException("Không có quy tắc cấp Phụ Linh cho vị trí " + position + " cấp " + level);
        }
        return r;
    }

    public List<ForgeLevelRule> getLevelsForPosition(int position) {
        return levelsByPos.getOrDefault(position, List.of());
    }

    public int openRuleCount() {
        return openByRacePos.size();
    }

    public int levelRuleCount() {
        return levelByPosLv.size();
    }
}
