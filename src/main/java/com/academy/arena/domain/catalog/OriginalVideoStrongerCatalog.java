package com.academy.arena.domain.catalog;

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

/**
 * Danh mục dữ liệu gốc cho G7 (Video phát lại TAB_ReVideo) và G8 (Mạnh Hơn TAB_Stronger* + Cấp Thế Giới TAB_RoleWorldLv).
 * Nạp từ classpath:static/classic/data/original-video-stronger.json.
 */
@Component
public class OriginalVideoStrongerCatalog {

    public record ReVideoConfig(
            int dailyPraiseLimit,
            int praiseGoldReward,
            int minReportLevel,
            int maxPersonalRecords,
            int maxCollectRecords
    ) { }

    public record TierScore(int param, int score) { }

    public record StrongerCategoryDef(
            int type,
            String name,
            String desc,
            int icon,
            int openLv,
            int sourceId,
            int maxScore,
            List<TierScore> tiers
    ) {
        public int scoreFor(int paramValue) {
            if (paramValue <= 0 || tiers.isEmpty()) return 0;
            int best = 0;
            for (TierScore t : tiers) {
                if (t.param() <= paramValue && t.score() > best) {
                    best = t.score();
                }
            }
            if (best == 0 && paramValue > 0) {
                return tiers.get(0).score();
            }
            return best;
        }
    }

    public record TeamMemberDef(int heroId, int star) { }

    public record StrongerHeroTeamDef(
            int id,
            String name,
            String coreDesc,
            String strategyDesc,
            List<TeamMemberDef> team
    ) { }

    public record RecommendLineupDef(
            int id,
            String name,
            List<Integer> heroIds,
            List<String> heroRoles,
            String analysis,
            int order
    ) { }

    public record StrongerItemDef(
            int id,
            String name,
            int icon,
            String desc,
            List<Integer> sourceIds,
            int openLv
    ) { }

    public record StrongerFaqDef(
            int id,
            String title,
            List<String> lines
    ) { }

    private final ReVideoConfig reVideoConfig;
    private final Map<Integer, Integer> worldLevelByDay;
    private final List<StrongerCategoryDef> categories;
    private final Map<Integer, StrongerCategoryDef> categoryByType;
    private final List<StrongerHeroTeamDef> strongerHeroes;
    private final List<RecommendLineupDef> recommendLineups;
    private final List<StrongerItemDef> strongerItems;
    private final List<StrongerFaqDef> strongerFaqs;

    public OriginalVideoStrongerCatalog(ObjectMapper objectMapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-video-stronger.json");
        try (InputStream is = res.getInputStream()) {
            JsonNode root = objectMapper.readTree(is);

            JsonNode rv = root.path("revideo");
            this.reVideoConfig = new ReVideoConfig(
                    rv.path("dailyPraiseLimit").asInt(3),
                    rv.path("praiseGoldReward").asInt(3000),
                    rv.path("minReportLevel").asInt(30),
                    rv.path("maxPersonalRecords").asInt(20),
                    rv.path("maxCollectRecords").asInt(20)
            );

            Map<Integer, Integer> wlMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("worldLevels")) {
                wlMap.put(n.path("day").asInt(), n.path("worldLevel").asInt());
            }
            this.worldLevelByDay = Collections.unmodifiableMap(wlMap);

            List<StrongerCategoryDef> cats = new ArrayList<>();
            Map<Integer, StrongerCategoryDef> catMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("strongerCategories")) {
                List<TierScore> tiers = new ArrayList<>();
                for (JsonNode t : n.path("tiers")) {
                    tiers.add(new TierScore(t.path("param").asInt(), t.path("score").asInt()));
                }
                StrongerCategoryDef def = new StrongerCategoryDef(
                        n.path("type").asInt(),
                        n.path("name").asText(""),
                        n.path("desc").asText(""),
                        n.path("icon").asInt(1),
                        n.path("openLv").asInt(0),
                        n.path("sourceId").asInt(0),
                        n.path("maxScore").asInt(100),
                        Collections.unmodifiableList(tiers)
                );
                cats.add(def);
                catMap.put(def.type(), def);
            }
            this.categories = Collections.unmodifiableList(cats);
            this.categoryByType = Collections.unmodifiableMap(catMap);

            List<StrongerHeroTeamDef> teams = new ArrayList<>();
            for (JsonNode n : root.path("strongerHeroes")) {
                List<TeamMemberDef> members = new ArrayList<>();
                for (JsonNode m : n.path("team")) {
                    members.add(new TeamMemberDef(m.path("heroId").asInt(), m.path("star").asInt(6)));
                }
                teams.add(new StrongerHeroTeamDef(
                        n.path("id").asInt(),
                        n.path("name").asText(""),
                        n.path("coreDesc").asText(""),
                        n.path("strategyDesc").asText(""),
                        Collections.unmodifiableList(members)
                ));
            }
            this.strongerHeroes = Collections.unmodifiableList(teams);

            List<RecommendLineupDef> lineups = new ArrayList<>();
            for (JsonNode n : root.path("recommendLineups")) {
                List<Integer> hIds = new ArrayList<>();
                for (JsonNode x : n.path("heroIds")) hIds.add(x.asInt());
                List<String> roles = new ArrayList<>();
                for (JsonNode x : n.path("heroRoles")) roles.add(x.asText(""));
                lineups.add(new RecommendLineupDef(
                        n.path("id").asInt(),
                        n.path("name").asText(""),
                        Collections.unmodifiableList(hIds),
                        Collections.unmodifiableList(roles),
                        n.path("analysis").asText(""),
                        n.path("order").asInt(n.path("id").asInt())
                ));
            }
            this.recommendLineups = Collections.unmodifiableList(lineups);

            List<StrongerItemDef> items = new ArrayList<>();
            for (JsonNode n : root.path("strongerItems")) {
                List<Integer> src = new ArrayList<>();
                for (JsonNode x : n.path("sourceIds")) src.add(x.asInt());
                items.add(new StrongerItemDef(
                        n.path("id").asInt(),
                        n.path("name").asText(""),
                        n.path("icon").asInt(8001),
                        n.path("desc").asText(""),
                        Collections.unmodifiableList(src),
                        n.path("openLv").asInt(1)
                ));
            }
            this.strongerItems = Collections.unmodifiableList(items);

            List<StrongerFaqDef> faqs = new ArrayList<>();
            for (JsonNode n : root.path("strongerFaqs")) {
                List<String> lines = new ArrayList<>();
                for (JsonNode x : n.path("lines")) lines.add(x.asText(""));
                faqs.add(new StrongerFaqDef(
                        n.path("id").asInt(),
                        n.path("title").asText(""),
                        Collections.unmodifiableList(lines)
                ));
            }
            this.strongerFaqs = Collections.unmodifiableList(faqs);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được static/classic/data/original-video-stronger.json", ex);
        }
    }

    public ReVideoConfig getReVideoConfig() { return reVideoConfig; }

    public int getWorldLevelForDay(int serverDay) {
        if (worldLevelByDay.isEmpty()) return 21;
        int clamped = Math.max(1, Math.min(serverDay, worldLevelByDay.size()));
        return worldLevelByDay.getOrDefault(clamped, 21);
    }

    public int getWorldLevelDaysCount() { return worldLevelByDay.size(); }

    public List<StrongerCategoryDef> getCategories() { return categories; }

    public StrongerCategoryDef getCategory(int type) { return categoryByType.get(type); }

    public List<StrongerHeroTeamDef> getStrongerHeroes() { return strongerHeroes; }

    public List<RecommendLineupDef> getRecommendLineups() { return recommendLineups; }

    public List<StrongerItemDef> getStrongerItems() { return strongerItems; }

    public List<StrongerFaqDef> getStrongerFaqs() { return strongerFaqs; }
}
