package com.heroidle.battle.model;

import java.util.Map;

/** Dữ liệu chiến đấu của một tướng. Độ hiếm, hình ảnh, cốt truyện không thuộc về core. */
public record HeroDef(String id, String name, String element, Role role, double hp, Map<Stat, Double> base,
                      SkillDef basic, SkillDef skill1, SkillDef skill2, PassiveDef passive) {
    public enum Role { TANK, DAMAGE, SUPPORT, CONTROL }

    public double base(Stat stat) { return base.getOrDefault(stat, 0.0); }
}
