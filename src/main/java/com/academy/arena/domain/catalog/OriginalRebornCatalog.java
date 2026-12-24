package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalChessCatalog.RankReward;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Edo Tensei (TAB_RebornBoss / RebornBossRank): 9 Boss cho mỗi nấc Cấp Thế Giới. */
@Component
public class OriginalRebornCatalog {

    /** slot 1 (mạnh nhất) .. 9; reborn, cooldown tính bằng giây. */
    public record Boss(int id, int worldFrom, int worldTo, int slot, MonsterSpawn monster, int rankId, int killDrop, int joinDrop, int reborn, int cooldown, String des) { }

    private final List<Boss> bosses = new ArrayList<>();
    private final Map<Integer, List<RankReward>> ranks = new HashMap<>();
    private final OriginalMonsterBook book;
    private final JsonNode root;

    public OriginalRebornCatalog(ObjectMapper mapper) {
        root = OriginalMonsterBook.read(mapper, "original-reborn.json");
        book = new OriginalMonsterBook(root);
        for (JsonNode n : root.path("bosses")) {
            bosses.add(new Boss(n.path("id").asInt(), n.path("world").get(0).asInt(), n.path("world").get(1).asInt(), n.path("slot").asInt(),
                    new MonsterSpawn(n.path("monster").get(0).asLong(), n.path("monster").get(1).asInt()), n.path("rank").asInt(), n.path("kill").asInt(), n.path("join").asInt(),
                    n.path("reborn").asInt(), n.path("cooldown").asInt(), n.path("des").asText()));
        }
        root.path("ranks").fields().forEachRemaining(e -> {
            List<RankReward> rows = new ArrayList<>();
            e.getValue().forEach(r -> rows.add(new RankReward(r.path("from").asInt(), r.path("to").asInt(), r.path("dropId").asInt())));
            ranks.put(Integer.parseInt(e.getKey()), rows);
        });
    }

    public OriginalMonsterBook book() { return book; }
    public Boss boss(int id) { return bosses.stream().filter(b -> b.id() == id).findFirst().orElseThrow(); }
    public Boss at(int slot, int worldLevel) {
        return bosses.stream().filter(b -> b.slot() == slot && worldLevel >= b.worldFrom() && worldLevel <= b.worldTo()).findFirst().orElseThrow(() -> new IllegalArgumentException("Không có Boss này."));
    }
    public int slots() { return bosses.stream().mapToInt(Boss::slot).max().orElse(0); }
    public List<RankReward> ranks(int rankId) { return ranks.getOrDefault(rankId, List.of()); }
    public int openLevel() { return root.path("openLevel").asInt(); }
    public int times() { return root.path("times").asInt(); }
    /** Số giây hồi 1 lượt. */
    public int recover() { return root.path("recover").asInt(); }
}
