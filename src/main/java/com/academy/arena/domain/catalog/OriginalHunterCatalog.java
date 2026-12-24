package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.service.RunRelicKit.Kind;
import com.academy.arena.service.RunRelicKit.Relic;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Thợ Săn × Thí Luyện (TAB_HunterTrial) và Thảo Phạt × Vua Kiến (TAB_HunterAnt). */
@Component
public class OriginalHunterCatalog {

    public record Trial(int map, List<MonsterSpawn> monsters, int firstDrop, int clearDrop, long power) { }

    /** need: số ải Thợ Săn phải vượt; teams và skills cùng thứ tự: đội i nhận Buff của hộ vệ i. */
    public record Ant(int need, List<List<MonsterSpawn>> teams, List<Integer> skills, int reward) { }

    public record Guard(String name, int icon, int level, int quality, String text, Relic relic) { }

    /** AVA mở khi vượt {@code level} ải Vua Kiến (TAB_RoleHead.u_Rule loại 10). */
    public record Head(int level, int icon, int quality, String name) { }

    private final List<Trial> trials = new ArrayList<>();
    private final List<Ant> ants = new ArrayList<>();
    private final Map<Integer, Guard> guards = new HashMap<>();
    private final List<Head> heads = new ArrayList<>();
    private final OriginalMonsterBook book;
    private final int openStage;
    private final int tries;
    private final int freeAfter;
    private final int rankSize;
    private final int sweeps;

    public OriginalHunterCatalog(ObjectMapper mapper) {
        JsonNode root = OriginalMonsterBook.read(mapper, "original-hunter.json.gz");
        book = new OriginalMonsterBook(root);
        for (JsonNode n : root.path("trial")) trials.add(new Trial(n.get(0).asInt(), OriginalMonsterBook.spawns(n.get(1)), n.get(2).asInt(), n.get(3).asInt(), n.get(4).asLong()));
        for (JsonNode n : root.path("ant")) {
            List<List<MonsterSpawn>> teams = new ArrayList<>();
            n.path("teams").forEach(t -> teams.add(OriginalMonsterBook.spawns(t)));
            ants.add(new Ant(n.path("need").asInt(), List.copyOf(teams), OriginalMonsterBook.ints(n.path("skills")), n.path("reward").asInt()));
        }
        root.path("buffs").fields().forEachRemaining(e -> {
            JsonNode n = e.getValue();
            int id = Integer.parseInt(e.getKey());
            List<double[]> stats = new ArrayList<>();
            n.path("stats").forEach(s -> stats.add(new double[]{s.get(0).asInt(), s.get(1).asDouble()}));
            double regen = n.path("regen").asDouble();
            String name = n.path("name").asText();
            guards.put(id, new Guard(name, n.path("icon").asInt(), n.path("level").asInt(), n.path("quality").asInt(), n.path("text").asText(),
                    new Relic(id, name, 0, 0, stats, regen > 0 ? Kind.REGEN : null, 1, regen)));
        });
        for (JsonNode n : root.path("heads")) heads.add(new Head(n.get(0).asInt(), n.get(1).asInt(), n.get(2).asInt(), n.get(3).asText()));
        openStage = root.path("openStage").asInt();
        tries = root.path("tries").asInt();
        freeAfter = root.path("freeAfter").asInt();
        rankSize = root.path("rankSize").asInt();
        sweeps = root.path("sweeps").asInt();
    }

    public OriginalMonsterBook book() { return book; }
    /** null khi đã vượt hết. */
    public Trial trial(int floor) { return floor < 1 || floor > trials.size() ? null : trials.get(floor - 1); }
    public int trials() { return trials.size(); }
    /** null khi đã vượt hết. */
    public Ant ant(int level) { return level < 1 || level > ants.size() ? null : ants.get(level - 1); }
    public int ants() { return ants.size(); }
    public Guard guard(int skillId) { return guards.get(skillId); }
    public List<Head> heads() { return heads; }
    public int openStage() { return openStage; }
    public int tries() { return tries; }
    /** Vượt quá số ải này thì không giới hạn lượt ngày. */
    public int freeAfter() { return freeAfter; }
    public int rankSize() { return rankSize; }
    public int sweeps() { return sweeps; }
}
