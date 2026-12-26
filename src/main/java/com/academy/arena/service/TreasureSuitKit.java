package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalC10Catalog.TreasureSkillDef;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.domain.enums.BattleEventType;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Hiệu quả bộ 4 món Bảo Khí trong trận (TAB_TreasureSuitAtt kiểu 2 → TAB_Skill 1205x..1212x).
 * Dòng cấp 5 (12095, 12105, 12115, 12125) là phần cường hóa chỉ có ở bộ 4 sao.
 */
final class TreasureSuitKit {

    static final int VS_TANK = 1205;
    static final int VS_CONTROL = 1206;
    static final int VS_DPS = 1207;
    static final int VS_SUPPORT = 1208;
    static final int REFLECT = 1209;
    static final int RAMPING = 1210;
    static final int GEM_BURST = 1211;
    static final int HEAL_SHIELD = 1212;

    private static final String BLESS_KEY = "TREASURE_BLESS";

    /** Cấp sao 1..4 của kỹ năng cơ bản. */
    private final Map<Integer, TreasureSkillDef> base = new HashMap<>();
    /** Dòng cường hóa cấp 5. */
    private final Map<Integer, TreasureSkillDef> extra = new HashMap<>();

    private TreasureSuitKit() { }

    static TreasureSuitKit of(List<Integer> skillIds, OriginalC10Catalog catalog) {
        TreasureSuitKit kit = new TreasureSuitKit();
        for (int id : skillIds) {
            TreasureSkillDef s = catalog.getTreasureSkill(id);
            if (s != null) (s.level() >= 5 ? kit.extra : kit.base).put(s.group(), s);
        }
        return kit.base.isEmpty() ? null : kit;
    }

    private static TreasureSuitKit of(CombatUnit u) { return u == null ? null : u.getTreasureSuitKit(); }

    private int level(int group) {
        TreasureSkillDef s = base.get(group);
        return s == null ? 0 : s.level();
    }

    /** 1205..1208: +5% / 6% / 7% / 8% sát thương lên đúng vai trò. */
    static double damageBonus(CombatUnit actor, CombatUnit target) {
        TreasureSuitKit kit = of(actor);
        if (kit == null) return 0.0;
        HeroRole role = target.getTemplate().role();
        int group = role == HeroRole.TANK ? VS_TANK : role == HeroRole.CONTROL ? VS_CONTROL
                : role == HeroRole.DPS ? VS_DPS : VS_SUPPORT;
        int lv = kit.level(group);
        return lv == 0 ? 0.0 : 0.04 + lv * 0.01;
    }

    /** 1210: đầu mỗi hiệp +3% / 3,1% / 3,2% / 3,3% sát thương (bộ 4 sao thêm 1,5%), tối đa 5 tầng. */
    static void roundStart(int round, List<CombatUnit> team, List<BattleEventDto> events) {
        for (CombatUnit u : team) {
            TreasureSuitKit kit = of(u);
            int lv = kit == null || !u.isAlive() ? 0 : kit.level(RAMPING);
            if (lv == 0) continue;
            double pct = 0.029 + lv * 0.001 + (kit.extra.containsKey(RAMPING) ? 0.015 : 0.0);
            if (u.putAura("TREASURE_RAMP", null, 99, Map.of(CombatUnit.Stat.DMG, pct), 5)) {
                note(round, u, u, kit.base.get(RAMPING), null, "sát thương +" + fmt(pct) + "%", events);
            }
        }
    }

    /** 1209: phần HP tối đa của người mang bộ gây lại cho kẻ tấn công; 0 = không có. */
    static double reflectPct(CombatUnit defender) {
        TreasureSuitKit kit = of(defender);
        int lv = kit == null ? 0 : kit.level(REFLECT);
        return lv == 0 ? 0.0 : 0.024 + lv * 0.001;
    }

    /** 12095: kẻ bị phản kích có 20% tỉ lệ giảm 20% miễn sát thương trong 2 lượt. */
    static void afterReflect(int round, CombatUnit defender, CombatUnit attacker, double roll, List<BattleEventDto> events) {
        TreasureSkillDef s = of(defender).extra.get(REFLECT);
        if (s == null || !attacker.isAlive() || roll >= 0.20) return;
        attacker.putAura("TREASURE_REFLECT", StatusEffectType.GUARD_DOWN, 2, Map.of(CombatUnit.Stat.DR, -0.20), 1);
        note(round, defender, attacker, s, StatusEffectType.GUARD_DOWN, attacker.getTemplate().name() + " Miễn S.Thương giảm 20%", events);
    }

    /** 1211: tỉ lệ kích hoạt khi bạo kích 25% / 26% / 27% / 28%, bộ 4 sao thêm 10%. */
    static double burstChance(CombatUnit actor) {
        TreasureSuitKit kit = of(actor);
        int lv = kit == null ? 0 : kit.level(GEM_BURST);
        return lv == 0 ? 0.0 : 0.24 + lv * 0.01 + (kit.extra.containsKey(GEM_BURST) ? 0.10 : 0.0);
    }

    static long burstDamage(CombatUnit actor, CombatUnit target) {
        return Math.max(1L, Math.min(Math.round(target.getMaxHp() * 0.08), Math.round(actor.getEffectiveAtk() * 1.2)));
    }

    static String skillName(CombatUnit owner, int group) { return of(owner).base.get(group).name(); }

    /** 1212: trị liệu tạo khiên 20% / 21% / 22% / 23% lượng trị liệu trong 2 lượt; bộ 4 sao có 20% tỉ lệ thêm Chúc Phúc Thiên. */
    static void onHeal(int round, CombatUnit healer, CombatUnit target, long healAmount, java.util.Random rng, List<BattleEventDto> events) {
        TreasureSuitKit kit = of(healer);
        int lv = kit == null || healAmount <= 0L || !target.isAlive() ? 0 : kit.level(HEAL_SHIELD);
        if (lv == 0) return;
        long shield = Math.max(1L, Math.round(healAmount * (0.19 + lv * 0.01)));
        if (target.applyShield(shield, 2)) {
            note(round, healer, target, kit.base.get(HEAL_SHIELD), StatusEffectType.SHIELD,
                    target.getTemplate().name() + " nhận khiên " + shield, events);
        }
        TreasureSkillDef bless = kit.extra.get(HEAL_SHIELD);
        if (bless != null && rng.nextDouble() < 0.20) {
            target.putAura(BLESS_KEY, null, 2, Map.of(), 1);
            target.setTreasureBless(healer, Math.max(1L, Math.round(healAmount * 0.05)));
            note(round, healer, target, bless, null, target.getTemplate().name() + " nhận [Chúc Phúc Thiên]", events);
        }
    }

    /** Chúc Phúc Thiên: cuối mỗi hiệp hồi 5% lượng trị liệu đã nhận. */
    static void roundEnd(int round, List<CombatUnit> team, List<BattleEventDto> events) {
        for (CombatUnit u : team) {
            if (!u.isAlive() || !u.hasAura(BLESS_KEY)) continue;
            CombatUnit src = u.getTreasureBlessSource();
            long healed = u.heal(u.getTreasureBlessAmount());
            if (healed <= 0L) continue;
            events.add(new BattleEventDto(round, BattleEventType.HEAL, src.getUnitId(), u.getUnitId(), "Chúc Phúc Thiên", healed,
                    u.getShield(), u.getCurrentHp(), src.getSkill1Cd(), src.getSkill2Cd(), false, false, null,
                    u.activeStatusList(), src.activeStatusList(),
                    "💚 [Chúc Phúc Thiên] hồi " + healed + " HP cho " + u.getTemplate().name()));
        }
    }

    private static void note(int round, CombatUnit source, CombatUnit target, TreasureSkillDef s, StatusEffectType show,
                             String msg, List<BattleEventDto> events) {
        events.add(new BattleEventDto(round, BattleEventType.PASSIVE_TRIGGER, source.getUnitId(), target.getUnitId(),
                s.name(), 0L, target.getShield(), target.getCurrentHp(), source.getSkill1Cd(), source.getSkill2Cd(),
                false, false, show, target.activeStatusList(), source.activeStatusList(), "✨ [" + s.name() + "] " + msg));
    }

    private static String fmt(double pct) { return String.format(java.util.Locale.forLanguageTag("vi"), "%.1f", pct * 100.0); }
}
