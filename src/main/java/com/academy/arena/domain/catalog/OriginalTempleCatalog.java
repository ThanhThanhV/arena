package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Thánh Điện Dũng Sĩ (TAB_Temple) và tôn hiệu gốc TAB_RoleTitle 101..106. */
@Component
public class OriginalTempleCatalog {

    public record Skill(long id, long icon, int level, int quality, String name, String desc) { }

    /** evolution: [mã thuộc tính, hệ số nhân mỗi lần tiến hóa × 10000]. */
    public record Seat(int pos, String guard, long modelId, List<Skill> active, List<Skill> passive, int needArena,
                       List<MonsterSpawn> monsters, List<int[]> evolution, int fightGround, int titleId, int cooldown) { }

    public record Attr(int id, long value, String name, int icon) { }

    public record RoleTitle(int id, int icon, String name, String condition, List<Attr> attributes) { }

    private final List<Seat> seats = new ArrayList<>();
    private final Map<Integer, RoleTitle> titles = new LinkedHashMap<>();
    private final OriginalMonsterBook book;
    private final int bossBaseLevel;

    public OriginalTempleCatalog(ObjectMapper mapper) {
        JsonNode root = OriginalMonsterBook.read(mapper, "original-temple.json");
        book = new OriginalMonsterBook(root);
        bossBaseLevel = root.path("bossBaseLevel").asInt();
        for (JsonNode n : root.path("seats")) {
            List<int[]> evo = new ArrayList<>();
            for (JsonNode e : n.path("evolution")) evo.add(new int[]{e.get(0).asInt(), e.get(1).asInt()});
            seats.add(new Seat(n.path("pos").asInt(), n.path("guard").asText(), n.path("modelId").asLong(), skills(n.path("active")),
                    skills(n.path("passive")), n.path("needArena").asInt(), OriginalMonsterBook.spawns(n.path("monsters")), List.copyOf(evo),
                    n.path("fightGround").asInt(), n.path("titleId").asInt(), n.path("cooldown").asInt()));
        }
        for (JsonNode n : root.path("titles")) {
            List<Attr> attrs = new ArrayList<>();
            for (JsonNode a : n.path("attributes")) attrs.add(new Attr(a.get(0).asInt(), a.get(1).asLong(), a.get(2).asText(), a.get(3).asInt()));
            titles.put(n.path("id").asInt(), new RoleTitle(n.path("id").asInt(), n.path("icon").asInt(), n.path("name").asText(),
                    n.path("condition").asText(), List.copyOf(attrs)));
        }
    }

    private static List<Skill> skills(JsonNode list) {
        List<Skill> out = new ArrayList<>();
        for (JsonNode s : list) {
            out.add(new Skill(s.path("id").asLong(), s.path("icon").asLong(), s.path("level").asInt(), s.path("quality").asInt(),
                    s.path("name").asText(), s.path("desc").asText()));
        }
        return List.copyOf(out);
    }

    public List<Seat> seats() { return seats; }
    public Seat seat(int pos) { return seats.stream().filter(s -> s.pos() == pos).findFirst().orElse(null); }
    public RoleTitle title(int id) { return titles.get(id); }
    public List<RoleTitle> titles() { return List.copyOf(titles.values()); }
    public OriginalMonsterBook book() { return book; }
    public int bossBaseLevel() { return bossBaseLevel; }
}
