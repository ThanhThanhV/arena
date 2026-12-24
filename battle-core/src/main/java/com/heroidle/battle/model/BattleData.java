package com.heroidle.battle.model;

import com.heroidle.battle.effect.Effect;
import com.heroidle.battle.effect.EffectRegistry;
import com.heroidle.battle.model.PassiveDef.Trigger;
import com.heroidle.battle.support.Json;
import com.heroidle.battle.support.Params;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Toàn bộ dữ liệu luật đã kiểm tra: buff, debuff, hệ, combo. Bất biến, dùng chung cho mọi trận. */
public final class BattleData {
    private final EffectRegistry registry;
    private final Map<String, StatusDef> statuses = new LinkedHashMap<>();
    private final Map<String, Set<String>> counters = new LinkedHashMap<>();
    private final List<ComboDef> combos = new ArrayList<>();

    private BattleData(EffectRegistry registry) { this.registry = registry; }

    /** Dữ liệu đi kèm core. */
    public static BattleData standard() { return parse(EffectRegistry.standard(), resource("/battle/statuses.json"), resource("/battle/elements.json")); }

    public static BattleData parse(EffectRegistry registry, String statusesJson, String elementsJson) {
        BattleData d = new BattleData(registry);
        Params s = new Params("statuses", Json.parse(statusesJson));
        for (Params p : s.objects("statuses")) {
            StatusDef def = StatusDef.parse(p);
            if (d.statuses.put(def.id(), def) != null) throw p.error("trùng id " + def.id());
        }
        s.done();
        Params e = new Params("elements", Json.parse(elementsJson));
        for (Params p : e.objects("elements")) {
            d.counters.put(p.string("id"), Set.copyOf(p.strings("counters")));
            p.done();
        }
        for (StatusDef def : d.statuses.values()) if (def.breakOnElement() != null) d.checkElement(s, def.breakOnElement());
        for (Set<String> c : d.counters.values()) for (String x : c) d.checkElement(e, x);
        Set<String> pairs = new HashSet<>();
        for (Params p : e.objects("combos")) {
            ComboDef c = new ComboDef(p.string("id"), p.string("name"), p.string("mark"), p.string("by"),
                    p.number("damageBonus", 0), d.effects(p, "before"), d.effects(p, "after"));
            d.checkElement(p, c.mark());
            d.checkElement(p, c.by());
            if (!pairs.add(c.mark() + ">" + c.by())) throw p.error("cặp hệ đã có combo");
            p.done();
            d.combos.add(c);
        }
        e.done();
        return d;
    }

    public Map<String, StatusDef> statuses() { return Collections.unmodifiableMap(statuses); }
    public StatusDef status(String id) {
        StatusDef d = statuses.get(id);
        if (d == null) throw new IllegalArgumentException("Không có hiệu ứng " + id);
        return d;
    }
    public Set<String> elements() { return counters.keySet(); }
    public boolean counters(String attacker, String target) { return counters.get(attacker).contains(target); }
    public List<ComboDef> combos() { return Collections.unmodifiableList(combos); }
    public ComboDef combo(String mark, String by) {
        for (ComboDef c : combos) if (c.mark().equals(mark) && c.by().equals(by)) return c;
        return null;
    }

    // ---------------------------------------------------------------- tướng

    public HeroDef hero(String json) {
        Params p = new Params("tướng", Json.parse(json));
        String id = p.string("id");
        Params b = p.object("base");
        Map<Stat, Double> base = new EnumMap<>(Stat.class);
        base.put(Stat.ATK, b.number("atk"));
        base.put(Stat.DEF, b.number("def"));
        base.put(Stat.SPD, b.number("spd"));
        base.put(Stat.CRIT, b.number("crit", 0.10));
        base.put(Stat.CRIT_DMG, b.number("critDmg", 1.5));
        base.put(Stat.EFF_HIT, b.number("effHit", 0));
        base.put(Stat.EFF_RES, b.number("effRes", 0));
        HeroDef h = new HeroDef(id, p.string("name"), p.string("element"), p.choice("role", HeroDef.Role.class), b.number("hp"), base,
                skill(p.object("basic"), true), skill(p.object("skill1"), false), skill(p.object("skill2"), false),
                p.has("passive") ? passive(p.object("passive")) : null);
        checkElement(p, h.element());
        if (h.skill1().cycle() < 2) throw p.error("chu kỳ C1 phải từ 2, nếu không C2 không bao giờ có lượt");
        b.done();
        p.done();
        return h;
    }

    private SkillDef skill(Params p, boolean basic) {
        SkillDef s = new SkillDef(basic ? "basic" : p.string("id"), basic ? 1 : p.integer("startTurn", 0, 1),
                basic ? 1 : p.integer("cycle", 0, 1), AreaDef.parse(p.object("area")), effects(p, "effects"));
        if (s.effects().isEmpty()) throw p.error("chiêu không có hiệu ứng");
        p.done();
        return s;
    }

    private PassiveDef passive(Params p) {
        Trigger t = p.choice("trigger", Trigger.class);
        PassiveDef d = new PassiveDef(p.string("id"), t, p.chance("chance", 1), p.chance("hpBelow", 0), p.integer("perTurn", 0, 0),
                p.integer("perRound", 0, 0), p.integer("perBattle", t == Trigger.HP_BELOW ? 1 : 0, 0),
                p.has("area") ? AreaDef.parse(p.object("area")) : null, effects(p, "effects"));
        if (d.effects().isEmpty()) throw p.error("nội tại không có hiệu ứng");
        if (t == Trigger.HP_BELOW && (d.hpBelow() <= 0 || d.perBattle() == 0)) throw p.error("HP_BELOW cần hpBelow và perBattle lớn hơn 0");
        p.done();
        return d;
    }

    private List<Effect> effects(Params p, String key) {
        List<Effect> out = new ArrayList<>();
        for (Params e : p.objects(key)) out.add(registry.parse(e, this));
        return List.copyOf(out);
    }

    private void checkElement(Params p, String id) { if (!counters.containsKey(id)) throw p.error("không có hệ " + id); }

    public static String resource(String path) {
        try (InputStream in = BattleData.class.getResourceAsStream(path)) {
            if (in == null) throw new IllegalArgumentException("Thiếu file " + path);
            return new String(in.readAllBytes(), StandardCharsets.UTF_8);
        } catch (IOException e) { throw new IllegalStateException(e); }
    }
}
