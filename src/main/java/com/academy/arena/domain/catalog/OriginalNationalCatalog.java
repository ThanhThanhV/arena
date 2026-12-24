package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** Đấu Trường Toàn Dân (TAB_National*): 9 bậc, tướng cùng bậc có cấp, sao, thiên phú như nhau. */
@Component
public class OriginalNationalCatalog {

    public record Tier(int id, String name, int from, int to, int dropId, int winDrop, int loseDrop, int teams, int artifactLv, int artifactSkill, int artifactRefine,
                       int pic, int box, int level, int stars, int breakthrough) { }

    /** talents: id thiên phú 6109xxx. */
    public record HeroSpec(int heroId, int level, int stars, int breakthrough, List<Integer> talents) { }

    public record Talent(int id, String name, int icon, int quality, int level, String text) { }

    public record Points(int win, int defLose, int lose, int defWin) { }

    public record PercentReward(int from, int to, int dropId) { }

    private final JsonNode root;
    private final List<Tier> tiers = new ArrayList<>();
    private final List<Integer> prices;
    private final List<Integer> artifacts;
    private final List<List<Integer>> robots = new ArrayList<>();
    private final Map<Integer, List<HeroSpec>> heroes = new TreeMap<>();
    private final Map<Integer, Talent> talents = new TreeMap<>();
    private final List<PercentReward> rewards = new ArrayList<>();

    public OriginalNationalCatalog(ObjectMapper mapper) {
        root = OriginalMonsterBook.read(mapper, "original-national.json");
        root.path("tiers").forEach(n -> tiers.add(new Tier(n.path("id").asInt(), n.path("name").asText(), n.path("from").asInt(), n.path("to").asInt(), n.path("dropId").asInt(), n.path("win").asInt(),
                n.path("lose").asInt(), n.path("teams").asInt(), n.path("artifactLv").asInt(), n.path("artifactSkill").asInt(), n.path("artifactRefine").asInt(), n.path("pic").asInt(),
                n.path("box").asInt(), n.path("level").asInt(), n.path("stars").asInt(), n.path("break").asInt())));
        prices = OriginalMonsterBook.ints(root.path("prices"));
        artifacts = OriginalMonsterBook.ints(root.path("artifacts"));
        root.path("robots").forEach(r -> robots.add(OriginalMonsterBook.ints(r)));
        root.path("heroes").fields().forEachRemaining(e -> {
            List<HeroSpec> list = new ArrayList<>();
            int id = Integer.parseInt(e.getKey());
            e.getValue().forEach(n -> list.add(new HeroSpec(id, n.get(0).asInt(), n.get(1).asInt(), n.get(2).asInt(), OriginalMonsterBook.ints(n.get(3)))));
            heroes.put(id, list);
        });
        root.path("talents").fields().forEachRemaining(e -> talents.put(Integer.parseInt(e.getKey()), new Talent(Integer.parseInt(e.getKey()), e.getValue().path("name").asText(),
                e.getValue().path("icon").asInt(), e.getValue().path("quality").asInt(), e.getValue().path("level").asInt(), e.getValue().path("text").asText())));
        root.path("rewards").forEach(r -> rewards.add(new PercentReward(r.get(0).asInt(), r.get(1).asInt(), r.get(2).asInt())));
    }

    private int num(String key) { return root.path(key).asInt(); }

    public int openLevel() { return num("openLevel"); }
    public int startScore() { return num("startScore"); }
    public int defUp() { return num("defUp"); }
    public int defDown() { return num("defDown"); }
    public int sameTierWeight() { return num("sameTierWeight"); }
    public int rematch() { return num("rematch"); }
    public int waitSeconds() { return num("waitSeconds"); }
    public int loseStreak() { return num("loseStreak"); }
    public int pool() { return num("pool"); }
    public int freeTries() { return num("freeTries"); }
    public int buyTries() { return num("buyTries"); }

    public int price(int bought) { return prices.get(Math.min(bought, prices.size() - 1)); }

    public List<Tier> tiers() { return tiers; }

    public Tier tier(int id) { return tiers.get(id - 1); }

    public Tier tierOf(long score) { return tiers.stream().filter(t -> score <= t.to()).findFirst().orElse(tiers.get(tiers.size() - 1)); }

    public List<Integer> artifacts() { return artifacts; }

    public List<List<Integer>> robots() { return robots; }

    public List<Integer> heroIds() { return List.copyOf(heroes.keySet()); }

    public boolean has(int heroId) { return heroes.containsKey(heroId); }

    public HeroSpec hero(int heroId, int tier) { return heroes.get(heroId).get(tier - 1); }

    public Talent talent(int id) { return talents.get(id); }

    /** TAB_NationalFight theo điểm hai bên. */
    public Points points(long attack, long defend) {
        for (JsonNode f : root.path("fights")) {
            if (attack >= f.get(0).asInt() && attack <= f.get(1).asInt() && defend >= f.get(2).asInt() && defend <= f.get(3).asInt()) {
                return new Points(f.get(4).asInt(), f.get(5).asInt(), f.get(6).asInt(), f.get(7).asInt());
            }
        }
        return new Points(100, 50, 50, 100);
    }

    /** TAB_NationalSearch.Weight1: chênh lệch điểm càng nhỏ càng dễ gặp; ngoài bảng thì 0. */
    public int searchWeight(long gap) {
        for (JsonNode s : root.path("search")) if (gap >= s.get(0).asInt() && gap <= s.get(1).asInt()) return s.get(2).asInt();
        return 0;
    }

    public List<PercentReward> rewards() { return rewards; }

    public PercentReward rewardOf(int percent) {
        return rewards.stream().filter(r -> percent >= r.from() && percent <= r.to()).findFirst().orElse(rewards.get(rewards.size() - 1));
    }
}
