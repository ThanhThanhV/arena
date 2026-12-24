package com.heroidle.battle;

import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.HeroDef;
import com.heroidle.battle.support.Json;
import com.heroidle.battle.support.Params;

import java.util.Collection;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Dàn tướng đi kèm core, theo thứ tự trong heroes/index.json. */
public final class HeroRoster {
    private static final String FOLDER = "/battle/heroes/";
    private final Map<String, HeroDef> heroes = new LinkedHashMap<>();

    private HeroRoster() { }

    public static HeroRoster standard(BattleData data) {
        HeroRoster r = new HeroRoster();
        for (String id : ids()) {
            HeroDef h = data.hero(source(id));
            if (!h.id().equals(id)) throw new IllegalArgumentException("File " + id + ".json lại khai báo id " + h.id());
            if (r.heroes.put(id, h) != null) throw new IllegalArgumentException("index.json trùng tướng " + id);
        }
        return r;
    }

    public static List<String> ids() {
        Params p = new Params("index", Json.parse(BattleData.resource(FOLDER + "index.json")));
        return p.strings("heroes");
    }

    /** Nội dung JSON gốc của một tướng. */
    public static String source(String id) { return BattleData.resource(FOLDER + id + ".json"); }

    public Collection<HeroDef> all() { return Collections.unmodifiableCollection(heroes.values()); }

    public HeroDef get(String id) {
        HeroDef h = heroes.get(id);
        if (h == null) throw new IllegalArgumentException("Không có tướng " + id);
        return h;
    }
}
