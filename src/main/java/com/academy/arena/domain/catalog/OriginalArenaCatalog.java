package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * C1 — Đấu Trường gốc (arena_pb): đọc {@code static/classic/data/original-arena.json}
 * xuất từ {@code TAB_QualifyingReward}, {@code TAB_Thumbsup}, {@code TAB_SimpleShop},
 * {@code TAB_Vip[10041]}, {@code TAB_GlobleValue[10142]}, {@code TAB_ArenaRandom}.
 */
@Component
public class OriginalArenaCatalog {

    public record DropWeight(int dropId, int weight) { }

    public record TimeChestDef(int index, int battles, int dropId) { }

    public record RankRewardDef(int index, int rankMin, int rankMax, int dropId) {
        public boolean matches(int rank) {
            return rank >= rankMin && rank <= rankMax;
        }

        public String rankLabel() {
            if (rankMin == rankMax) return "Hạng " + rankMin;
            if (rankMax >= 99999) return "Hạng " + rankMin + "+";
            return "Hạng " + rankMin + "–" + rankMax;
        }
    }

    public record ThumbsupDef(int id, int topNum, int limit, int dropId, int showNum) { }

    private final int fightGround;
    private final int ticketItemId;
    private final int reputationItemId;
    private final int arenaShopId;
    private final int ticketBuyCostItemId;
    private final int ticketBuyCostAmount;
    private final int freeDailyVip0;
    private final Map<Integer, Integer> freeDailyByVip;
    private final int skipUnlockLevel;
    private final int skipUnlockBattles;
    private final ThumbsupDef thumbsup;
    private final List<DropWeight> winRewards;
    private final List<DropWeight> loseRewards;
    private final List<TimeChestDef> timeRewards;
    private final List<RankRewardDef> everydayRewards;
    private final List<RankRewardDef> endRewards;

    public OriginalArenaCatalog(ObjectMapper mapper) throws IOException {
        JsonNode root;
        try (InputStream in = new ClassPathResource("static/classic/data/original-arena.json").getInputStream()) {
            root = mapper.readTree(in);
        }
        this.fightGround = root.path("fightGround").asInt(5000);
        this.ticketItemId = root.path("ticketItemId").asInt(1007);
        this.reputationItemId = root.path("reputationItemId").asInt(8009);
        this.arenaShopId = root.path("arenaShopId").asInt(5);
        this.ticketBuyCostItemId = root.path("ticketBuyCostItemId").asInt(8002);
        this.ticketBuyCostAmount = root.path("ticketBuyCostAmount").asInt(15);
        this.freeDailyVip0 = root.path("freeDailyVip0").asInt(3);
        this.skipUnlockLevel = root.path("skipUnlockLevel").asInt(7);
        this.skipUnlockBattles = root.path("skipUnlockBattles").asInt(10);

        Map<Integer, Integer> vipMap = new LinkedHashMap<>();
        JsonNode vipNode = root.path("freeDailyByVip");
        if (vipNode.isObject()) {
            var it = vipNode.fields();
            while (it.hasNext()) {
                var e = it.next();
                vipMap.put(Integer.parseInt(e.getKey()), e.getValue().asInt(freeDailyVip0));
            }
        }
        this.freeDailyByVip = Map.copyOf(vipMap);

        JsonNode th = root.path("thumbsup");
        this.thumbsup = new ThumbsupDef(
                th.path("id").asInt(10001),
                th.path("topNum").asInt(50),
                th.path("limit").asInt(10),
                th.path("dropId").asInt(13901),
                th.path("showNum").asInt(100)
        );

        this.winRewards = parseDropWeights(root.path("winRewards"));
        this.loseRewards = parseDropWeights(root.path("loseRewards"));

        List<TimeChestDef> chests = new ArrayList<>();
        for (JsonNode n : root.path("timeRewards")) {
            chests.add(new TimeChestDef(n.path("index").asInt(), n.path("battles").asInt(), n.path("dropId").asInt()));
        }
        this.timeRewards = List.copyOf(chests);

        this.everydayRewards = parseRankRewards(root.path("everydayRewards"));
        this.endRewards = parseRankRewards(root.path("endRewards"));
    }

    private static List<DropWeight> parseDropWeights(JsonNode arr) {
        List<DropWeight> out = new ArrayList<>();
        for (JsonNode n : arr) {
            out.add(new DropWeight(n.path("dropId").asInt(), n.path("weight").asInt(100)));
        }
        return List.copyOf(out);
    }

    private static List<RankRewardDef> parseRankRewards(JsonNode arr) {
        List<RankRewardDef> out = new ArrayList<>();
        for (JsonNode n : arr) {
            out.add(new RankRewardDef(
                    n.path("index").asInt(),
                    n.path("rankMin").asInt(1),
                    n.path("rankMax").asInt(99999),
                    n.path("dropId").asInt()
            ));
        }
        return List.copyOf(out);
    }

    public int fightGround() { return fightGround; }
    public int ticketItemId() { return ticketItemId; }
    public int reputationItemId() { return reputationItemId; }
    public int arenaShopId() { return arenaShopId; }
    public int ticketBuyCostItemId() { return ticketBuyCostItemId; }
    public int ticketBuyCostAmount() { return ticketBuyCostAmount; }
    public int freeDailyVip0() { return freeDailyVip0; }
    public int skipUnlockLevel() { return skipUnlockLevel; }
    public int skipUnlockBattles() { return skipUnlockBattles; }
    public ThumbsupDef thumbsup() { return thumbsup; }
    public List<DropWeight> winRewards() { return winRewards; }
    public List<DropWeight> loseRewards() { return loseRewards; }
    public List<TimeChestDef> timeRewards() { return timeRewards; }
    public List<RankRewardDef> everydayRewards() { return everydayRewards; }
    public List<RankRewardDef> endRewards() { return endRewards; }

    public int freeDailyForVip(int vipLevel) {
        int lv = Math.max(0, vipLevel);
        if (freeDailyByVip.containsKey(lv)) return freeDailyByVip.get(lv);
        int best = freeDailyVip0;
        for (var e : freeDailyByVip.entrySet()) {
            if (e.getKey() <= lv) best = Math.max(best, e.getValue());
        }
        return best;
    }

    public RankRewardDef everydayRewardForRank(int rank) {
        int r = Math.max(1, rank);
        for (RankRewardDef def : everydayRewards) {
            if (def.matches(r)) return def;
        }
        return everydayRewards.isEmpty() ? null : everydayRewards.get(everydayRewards.size() - 1);
    }

    public RankRewardDef endRewardForRank(int rank) {
        int r = Math.max(1, rank);
        for (RankRewardDef def : endRewards) {
            if (def.matches(r)) return def;
        }
        return endRewards.isEmpty() ? null : endRewards.get(endRewards.size() - 1);
    }
}
