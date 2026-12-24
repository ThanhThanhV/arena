package com.heroidle.battle.effect;

import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.StatusDef.Kind;
import com.heroidle.battle.support.Params;

import java.util.Collections;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;

/** Nơi duy nhất nối tên "type" trong cấu hình với class xử lý. Thêm loại hiệu ứng: viết class rồi thêm một dòng ở standard(). */
public final class EffectRegistry {
    @FunctionalInterface
    public interface Parser { Effect parse(Params params, BattleData data); }

    private final Map<String, Parser> parsers = new TreeMap<>();

    public static EffectRegistry standard() {
        return new EffectRegistry()
                .register("DAMAGE", DamageEffect::parse)
                .register("STATUS", StatusEffect::parse)
                .register("HEAL", HealEffect::parse)
                .register("SHIELD", ShieldEffect::parse)
                .register("BREAK_SHIELD", BreakShieldEffect::parse)
                .register("CLEANSE", (p, d) -> RemoveStatusEffect.parse(p, Kind.DEBUFF))
                .register("DISPEL", (p, d) -> RemoveStatusEffect.parse(p, Kind.BUFF))
                .register("STEAL_BUFF", StealBuffEffect::parse)
                .register("REVIVE", ReviveEffect::parse)
                .register("EXTRA_TURN", ExtraTurnEffect::parse)
                .register("COOLDOWN", CooldownEffect::parse)
                .register("GROUND", GroundEffect::parse)
                .register("MOVE", MoveEffect::parse)
                .register("SHARE_DAMAGE", ShareDamageEffect::parse)
                .register("SHARE_HEAL", ShareHealEffect::parse);
    }

    public EffectRegistry register(String type, Parser parser) {
        if (parsers.putIfAbsent(type, parser) != null) throw new IllegalArgumentException("Đã có hiệu ứng " + type);
        return this;
    }

    public Set<String> types() { return Collections.unmodifiableSet(parsers.keySet()); }

    public Effect parse(Params p, BattleData data) {
        String type = p.string("type");
        Parser parser = parsers.get(type);
        if (parser == null) throw p.error("không có loại hiệu ứng " + type);
        Effect e = parser.parse(p, data);
        p.done();
        return e;
    }
}
