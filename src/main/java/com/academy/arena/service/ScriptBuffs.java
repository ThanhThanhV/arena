package com.academy.arena.service;

import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.service.CombatScript.Buffer;
import com.academy.arena.service.CombatScript.Effect;
import com.academy.arena.service.CombatUnit.Layer;
import com.academy.arena.service.CombatUnit.Stat;

import java.util.EnumMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/** Dựng một thể buffer đang mang ({@link Layer}) từ TAB_Buffer + TAB_Effect. */
final class ScriptBuffs {

    private ScriptBuffs() { }

    /** Người gây ra hiệu ứng: tướng, hoặc nguồn ngoài sân (Duel Disk, Tiếp Ứng) khi {@code unit} = null. */
    record Source(CombatUnit unit, double atk, double hp, double spd) {
        static Source of(CombatUnit u) {
            return new Source(u, u.getEffectiveAtk(), u.getMaxHp(), u.getEffectiveSpd());
        }

        /** Trị số thuộc tính gốc: 18 / 2 = HP tối đa, 3 / 19 = công, 5 = tốc độ. */
        double attr(int id) {
            return switch (id) {
                case 2, 18 -> hp;
                case 5 -> spd;
                default -> atk;
            };
        }
    }

    /** Giá trị tuyệt đối của một effect theo chủ thể trong u_ParamVal1, đã áp trần u_ParamVal2. */
    static double amount(Effect e, Source source, CombatUnit holder) {
        double base = e.owner() == 2 && holder != null ? Source.of(holder).attr(e.attr()) : source.attr(e.attr());
        double v = base * e.pct();
        return e.capAtk() > 0.0 ? Math.min(v, source.atk() * e.capAtk()) : v;
    }

    /** @param scale hệ số hiệu quả (0.5 ở lần Liên Phát), chỉ áp cho lượng tuyệt đối: rơi HP, khiên, hồi */
    static Layer build(Buffer b, Source source, CombatUnit holder, double scale, long damageDealt) {
        Map<Stat, Double> stats = new EnumMap<>(Stat.class);
        double value = 0.0;
        boolean own = source.unit() == holder;
        for (Effect e : b.effects()) {
            double v = e.pct();
            switch (e.type()) {
                case 3 -> {
                    if (e.owner() == 1 && !own) add(stats, Stat.ATK_FLAT, v * source.atk());
                    else add(stats, Stat.ATK, v);
                }
                case 10 -> add(stats, Stat.ATK, -v);
                case 4 -> add(stats, Stat.HEAL_RECV, v);
                case 13 -> add(stats, Stat.HEAL_RECV, -v);
                case 5 -> {
                    // Chủ thể 1 = phòng thủ của người thi triển (Rimuru 63501611), quy về % của người mang
                    if (e.owner() == 1 && !own && source.unit() != null && holder != null) {
                        add(stats, Stat.DEF, v * source.unit().getEffectiveDef() / Math.max(1.0, holder.getBaseDef()));
                    } else add(stats, Stat.DEF, v);
                }
                case 11 -> add(stats, Stat.DEF, -v);
                case 6 -> add(stats, Stat.HEAL_OUT, v);
                case 12 -> add(stats, Stat.HEAL_OUT, -v);
                case 8 -> {
                    if (e.vals().length < 4) add(stats, Stat.SPD_FLAT, e.fixed());
                    else if (e.owner() == 1 && !own) add(stats, Stat.SPD_FLAT, v * source.spd());
                    else add(stats, Stat.SPD, v);
                }
                case 15 -> {
                    if (e.owner() == 1 && source.unit() == null) add(stats, Stat.SPD_FLAT, -v * source.spd());
                    else add(stats, Stat.SPD, -v);
                }
                case 9 -> add(stats, Stat.PHYS_DR, v);
                case 59 -> add(stats, Stat.PHYS_DR, -v);
                case 34 -> add(stats, Stat.MAGIC_DR, v);
                case 60 -> add(stats, Stat.DR, v);
                case 16 -> add(stats, Stat.PHYS_TAKEN, v);
                case 51 -> add(stats, Stat.MAGIC_TAKEN, v);
                case 58 -> {
                    // Đồng Hóa Cao Su: mô tả ghi "buff sát thương giảm 15%"
                    if (b.type() == 142) add(stats, Stat.DMG, -v);
                    else add(stats, Stat.TAKEN, v);
                }
                case 29 -> add(stats, Stat.CRIT, v);
                case 35 -> add(stats, Stat.CRIT, -v);
                case 30 -> add(stats, Stat.CRIT_RES, v);
                case 36 -> add(stats, Stat.CRIT_RES, -v);
                case 31 -> add(stats, Stat.ACC, v);
                case 37 -> add(stats, Stat.ACC, -v);
                case 32 -> add(stats, Stat.DODGE, v);
                case 33 -> add(stats, Stat.CRIT_DMG, v);
                case 57 -> add(stats, Stat.DMG, v);
                case 112 -> add(stats, Stat.PHYS_DMG, v);
                case 113 -> add(stats, Stat.MAGIC_DMG, v);
                case 70 -> add(stats, Stat.CTRL_HIT, -v);
                case 72 -> add(stats, b.type() == 34 ? Stat.CTRL_RES : Stat.CTRL_HIT, v); // Titania 235083 ghi "kháng khống chế"
                case 73 -> add(stats, Stat.CTRL_RES, v);
                case 24 -> add(stats, Stat.LIFE_STEAL, e.param(0) / 10000.0);
                case 88 -> add(stats, Stat.REFLECT, e.param(1) / 10000.0);
                case 115 -> add(stats, Stat.COEF_TAKEN, v);
                case 119 -> add(stats, Stat.CRIT_BLOCK, 1.0);
                case 120 -> add(stats, Stat.HEAL_CRIT, v);
                case 122 -> add(stats, Stat.HEAL_CRIT_DMG, v);
                case 143 -> add(stats, Stat.CRIT_GUARD, v);
                case 146 -> add(stats, Stat.ABN_GUARD, e.fixed());
                case 2 -> value = amount(e, source, holder) * healFactor(source) * scale;
                case 20, 21 -> value = amount(e, source, holder) * abnormalFactor(source) * scale;
                case 28 -> value = (e.attr() == 0 ? damageDealt * v : amount(e, source, holder)) * scale;
                case 67 -> value = v;
                case 117 -> value = b.type() == 82 ? v : value;
                case 135 -> value = e.param(0);
                default -> { }
            }
        }
        if (b.type() == 77) value = shockPct(b);
        return new Layer(b, show(b), b.rounds(), value, stats, source.unit());
    }

    /** ST khác thường (rơi HP, Lời Nguyền) hưởng Tăng ST chung của người gây (TAB_Describe[4411]). */
    static double abnormalFactor(Source s) { return s.unit() == null ? 1.0 : 1.0 + s.unit().getGeneralDamageBonus(); }

    static double healFactor(Source s) { return s.unit() == null ? 1.0 : 1.0 + s.unit().getEffectiveHealBonus(); }

    private static double shockPct(Buffer b) {
        return b.triggers().stream().filter(t -> t.on(8)).flatMap(t -> t.script().branches().stream())
                .flatMap(x -> x.steps().stream()).flatMap(s -> s.effects().stream()).mapToDouble(Effect::pct).max().orElse(0.15);
    }

    private static void add(Map<Stat, Double> stats, Stat stat, double v) { stats.merge(stat, v, Double::sum); }

    /** Trạng thái hiện trên HUD; null = ẩn (TAB_Buffer.IsShow = 0). */
    static StatusEffectType show(Buffer b) {
        if (b.type() == 70000031) return StatusEffectType.NULLIFY;
        if (!b.visible()) return null;
        String name = b.name().toLowerCase(Locale.ROOT);
        return switch (b.type()) {
            case 21, 23 -> name.contains("thiêu") ? StatusEffectType.BURN
                    : name.contains("nội thương") ? StatusEffectType.INNER_BLEED : StatusEffectType.BLEED;
            case 22 -> StatusEffectType.STUN;
            case 24, 1024 -> StatusEffectType.SPD_DOWN;
            case 25 -> StatusEffectType.LIFE_STEAL_UP;
            case 27, 10027 -> StatusEffectType.DEF_DOWN;
            case 32 -> StatusEffectType.SHIELD;
            case 33 -> StatusEffectType.SILENCE;
            case 34 -> StatusEffectType.CTRL_RES_UP;
            case 38 -> b.effect(100) != null ? StatusEffectType.HEAL_BLOCK : StatusEffectType.HEAL_REDUCE;
            case 39 -> StatusEffectType.PROVOKED;
            case 45 -> name.contains("vương giả") ? StatusEffectType.KING_GUARD : StatusEffectType.FLAME_SHIELD;
            case 46 -> StatusEffectType.POISON;
            case 48 -> StatusEffectType.CURSE;
            case 49 -> null; // cùng lúc với {Kết Giới Linh Hồn}, chỉ hiện một biểu tượng
            case 52 -> StatusEffectType.REVIVE_BAN;
            case 54 -> StatusEffectType.HEAL_OUT_DOWN;
            case 55 -> StatusEffectType.HEAL_REDUCE;
            case 56 -> StatusEffectType.FREEZE;
            case 63 -> StatusEffectType.BLIND;
            case 64 -> StatusEffectType.CHARM;
            case 65 -> StatusEffectType.YOKAI_MARK;
            case 69 -> StatusEffectType.MAGIC_GUARD_DOWN;
            case 76 -> StatusEffectType.SOUL_MARK;
            case 77 -> StatusEffectType.SHOCK;
            case 82 -> b.effect(117) != null ? StatusEffectType.CRIT_RES_DRAIN : StatusEffectType.THRONE_BLESS;
            case 84 -> StatusEffectType.SLOW_HEAL;
            case 109 -> StatusEffectType.DAMAGE_GUARD;
            case 115, 70001010 -> StatusEffectType.NULLIFY;
            case 1239110, 1239120 -> StatusEffectType.BUFF_BLOCK;
            case 116 -> StatusEffectType.GEASS;
            case 118 -> StatusEffectType.TACTIC_ORDER;
            case 122 -> StatusEffectType.REISHI_MARK;
            case 130 -> StatusEffectType.WITCH_BLESS;
            case 140 -> StatusEffectType.TIME_STOP;
            case 142 -> StatusEffectType.RUBBER;
            case 144 -> StatusEffectType.TAILED_CLOAK;
            case 515184 -> StatusEffectType.SAGE_MODE;
            case 12351 -> StatusEffectType.PROTECT;
            default -> b.effect(80) != null ? StatusEffectType.CALM : b.effect(102) != null ? StatusEffectType.DAMAGE_SHARE : byEffect(b.effects());
        };
    }

    private static StatusEffectType byEffect(List<Effect> effects) {
        for (Effect e : effects) {
            StatusEffectType t = switch (e.type()) {
                case 3 -> StatusEffectType.ATK_UP;
                case 4 -> StatusEffectType.HEAL_RECV_UP;
                case 5 -> StatusEffectType.DEF_UP;
                case 6 -> StatusEffectType.HEAL_OUT_UP;
                case 8 -> StatusEffectType.SPD_UP;
                case 10 -> StatusEffectType.ATK_DOWN;
                case 11 -> StatusEffectType.DEF_DOWN;
                case 13 -> StatusEffectType.HEAL_REDUCE;
                case 16 -> StatusEffectType.PHYS_GUARD_DOWN;
                case 24 -> StatusEffectType.LIFE_STEAL_UP;
                case 29 -> StatusEffectType.CRIT_UP;
                case 30 -> StatusEffectType.CRIT_RES_UP;
                case 31 -> StatusEffectType.ACC_UP;
                case 32 -> StatusEffectType.DODGE_UP;
                case 33 -> StatusEffectType.CRIT_DMG_UP;
                case 35 -> StatusEffectType.CRIT_DOWN;
                case 36 -> StatusEffectType.CRIT_RES_DOWN;
                case 37 -> StatusEffectType.ACC_DOWN;
                case 51 -> StatusEffectType.MAGIC_GUARD_DOWN;
                case 57 -> StatusEffectType.DMG_UP;
                case 58 -> StatusEffectType.DMG_TAKEN_UP;
                case 60 -> StatusEffectType.DAMAGE_REDUCTION;
                case 73 -> StatusEffectType.CTRL_RES_UP;
                case 112 -> StatusEffectType.PHYS_DMG_UP;
                case 113 -> StatusEffectType.MAGIC_DMG_UP;
                case 120 -> StatusEffectType.HEAL_CRIT_UP;
                case 143 -> StatusEffectType.CRIT_GUARD_UP;
                case 146 -> StatusEffectType.ABN_GUARD_UP;
                default -> null;
            };
            if (t != null) return t;
        }
        return null;
    }
}
