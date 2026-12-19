package com.academy.arena.domain.catalog;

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
 * Danh mục thưởng mốc Bảng Xếp Hạng chuẩn APK (TAB_RankReward_1.lua: 123 mốc POWER / CAMPAIGN / TOWER, Drop 501 = 50 KC).
 */
@Component
public class OriginalRankRewardCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-rank-rewards.json";

    public record RankRewardDef(
            int id,
            int rankId,
            String boardType,
            int order,
            long targetValue,
            int dropId,
            String description
    ) { }

    private final int rewardItemId;
    private final long rewardCount;
    private final Map<String, List<RankRewardDef>> byBoard;
    private final Map<Integer, RankRewardDef> byId;

    public OriginalRankRewardCatalog(ObjectMapper mapper, ResourceLoader loader) {
        try (var in = loader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            JsonNode dropNode = root.path("dropReward");
            this.rewardItemId = dropNode.path("itemId").asInt(8002);
            this.rewardCount = dropNode.path("count").asLong(50L);

            Map<String, List<RankRewardDef>> grouped = new HashMap<>();
            Map<Integer, RankRewardDef> idMap = new HashMap<>();
            for (JsonNode n : root.path("rewards")) {
                RankRewardDef def = new RankRewardDef(
                        n.path("id").asInt(),
                        n.path("rankId").asInt(),
                        n.path("boardType").asText(""),
                        n.path("order").asInt(),
                        n.path("targetValue").asLong(),
                        n.path("dropId").asInt(501),
                        n.path("description").asText("")
                );
                grouped.computeIfAbsent(def.boardType(), k -> new ArrayList<>()).add(def);
                idMap.put(def.id(), def);
            }
            Map<String, List<RankRewardDef>> immutable = new HashMap<>();
            grouped.forEach((k, v) -> {
                v.sort(Comparator.comparingInt(RankRewardDef::order));
                immutable.put(k, List.copyOf(v));
            });
            this.byBoard = Map.copyOf(immutable);
            this.byId = Map.copyOf(idMap);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public int rewardItemId() { return rewardItemId; }
    public long rewardCount() { return rewardCount; }

    public List<RankRewardDef> forBoard(String boardType) {
        return byBoard.getOrDefault(boardType == null ? "" : boardType.toUpperCase(), List.of());
    }

    public RankRewardDef byId(int id) {
        return byId.get(id);
    }

    public int totalCount() {
        return byId.size();
    }
}
