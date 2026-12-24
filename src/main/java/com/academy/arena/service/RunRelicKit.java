package com.academy.arena.service;

import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.service.CombatUnit.Stat;
import com.fasterxml.jackson.databind.JsonNode;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Vật phẩm tăng cường chỉ có tác dụng trong một chặng (Chip Khuếch Đại của Xeno, Di vật Mê Cung…): phần chỉ số cộng thẳng trước trận,
 * phần còn lại kích hoạt trong trận. Con số lấy từ TAB_Skill / TAB_Effect / TAB_Buffer của kỹ năng gốc.
 */
public final class RunRelicKit {

    public enum Kind {
        /** Đầu hiệp. a = tỉ lệ, b = giá trị. */
        CLEANSE, REGEN, SHIELD, STACK_DAMAGE, OPENING_SPEED,
        /** Trước khi ra đòn / khi tính sát thương. */
        AMPLIFY, HEALTHY_DAMAGE, VS_SLOWED, VS_CURSED, PIERCE,
        /** Khi đánh trúng. */
        POISON, WEAKEN, CURSE, BLEED, FREEZE,
        /** Khi bị đánh, khi hạ gục. */
        INNER_BLEED, CRIT_HEAL, KILL_HEAL,
        /** Đánh thêm. */
        RECAST_PHYSICAL, RECAST_MAGIC, CRIT_PURSUIT,
        /** Buff của Boss Suton Oshan (TAB_StoneOceanBuff): liên kích đủ sát thương, giảm sát thương từ tướng Cuồng Bạo / Liên Phát, hồi sinh, giảm trị liệu, khiêu khích. */
        RECAST_FULL, TALENT_GUARD, REVIVE, HEAL_DOWN, TAUNT_HIT
    }

    /** targetType: 0 tất cả, 1 theo hệ (TAB_Hero.HeroRace), 2 theo phái (TAB_Hero.HeroType). stats: [mã thuộc tính, giá trị]. */
    public record Relic(int id, String name, int targetType, int targetValue, List<double[]> stats, Kind kind, double a, double b) {
        boolean matches(CombatUnit u) {
            return targetType == 0
                    || targetType == 1 && u.getTemplate().faction() == OriginalHeroStatCalculatorService.mapRaceToFaction(targetValue)
                    || targetType == 2 && u.getTemplate().role() == OriginalHeroStatCalculatorService.mapHeroTypeToRole(targetValue);
        }

        /** {"target":[loại, giá trị], "stats":[[mã, giá trị]], "fx":[Kind, a, b]} do hvbv_mode_lib.relic xuất. */
        public static Relic of(int id, JsonNode n) {
            List<double[]> stats = new ArrayList<>();
            n.path("stats").forEach(s -> stats.add(new double[]{s.get(0).asInt(), s.get(1).asDouble()}));
            JsonNode fx = n.path("fx");
            return new Relic(id, n.path("name").asText(), n.path("target").path(0).asInt(), n.path("target").path(1).asInt(), List.copyOf(stats),
                    fx.isEmpty() ? null : Kind.valueOf(fx.get(0).asText()), fx.path(1).asDouble(), fx.path(2).asDouble());
        }
    }

    private static final int WHOLE_BATTLE = 99;
    /** Mã riêng: tăng sát thương vật lý / ma pháp không có trong {@link CombatUnit#boostStat}. */
    private static final int PHYSICAL_DAMAGE = 201;
    private static final int MAGIC_DAMAGE = 202;

    private final Map<Kind, List<Relic>> byKind = new EnumMap<>(Kind.class);
    private int shieldReadyRound;
    private int critHealRound;

    private RunRelicKit() { }

    /** Gắn các vật phẩm hợp với tướng trước trận. */
    public static void apply(List<CombatUnit> team, List<Relic> relics) {
        for (CombatUnit u : team) {
            RunRelicKit kit = new RunRelicKit();
            for (Relic r : relics) {
                if (!r.matches(u)) continue;
                for (double[] s : r.stats()) {
                    int attr = (int) s[0];
                    if (attr == PHYSICAL_DAMAGE || attr == MAGIC_DAMAGE) {
                        u.putAura("RELIC_" + r.id(), null, WHOLE_BATTLE, Map.of(attr == PHYSICAL_DAMAGE ? Stat.PHYS_DMG : Stat.MAGIC_DMG, s[1]), 1);
                    } else {
                        u.boostStat(attr, s[1]);
                    }
                }
                if (r.kind() != null) kit.byKind.computeIfAbsent(r.kind(), k -> new ArrayList<>()).add(r);
            }
            u.setRelicKit(kit.byKind.isEmpty() ? null : kit);
        }
    }

    private static List<Relic> of(CombatUnit u, Kind kind) {
        RunRelicKit kit = u == null ? null : u.getRelicKit();
        return kit == null ? List.of() : kit.byKind.getOrDefault(kind, List.of());
    }

    static double sum(CombatUnit u, Kind kind) { return of(u, kind).stream().mapToDouble(Relic::a).sum(); }

    // ------------------------------------------------------------------ đầu hiệp, trước khi ra đòn

    static void roundStart(int round, List<CombatUnit> team, Random rng, List<BattleEventDto> events) {
        for (CombatUnit u : team) {
            RunRelicKit kit = u.getRelicKit();
            if (kit == null || !u.isAlive()) continue;
            if (round == 1) {
                for (Relic r : of(u, Kind.OPENING_SPEED)) {
                    u.putAura("RELIC_" + r.id(), StatusEffectType.SPD_UP, (int) r.b(), Map.of(Stat.SPD, r.a()), 1);
                    emit(round, u, u, r, StatusEffectType.SPD_UP, 0L, "tăng " + pct(r.a()) + " tốc độ", events);
                }
            }
            for (Relic r : of(u, Kind.STACK_DAMAGE)) u.putAura("RELIC_" + r.id(), null, WHOLE_BATTLE, Map.of(Stat.DMG, r.a()), WHOLE_BATTLE);
            for (Relic r : of(u, Kind.CLEANSE)) {
                if (u.hasAnyDebuff() && rng.nextDouble() < r.a() && !u.cleanseDebuffs(99).isEmpty()) {
                    emit(round, u, u, r, null, 0L, u.getTemplate().name() + " xóa trạng thái xấu", events);
                }
            }
            for (Relic r : of(u, Kind.REGEN)) if (rng.nextDouble() < r.a()) heal(round, u, r, r.b(), events);
            for (Relic r : of(u, Kind.SHIELD)) {
                if (round < kit.shieldReadyRound || rng.nextDouble() >= r.a()) continue;
                kit.shieldReadyRound = round + 2;
                long shield = Math.max(1L, Math.round(u.getMaxHp() * r.b()));
                u.applyShield(shield, 2);
                emit(round, u, u, r, StatusEffectType.SHIELD, shield, u.getTemplate().name() + " nhận Khiên " + shield, events);
            }
        }
    }

    static void beforeAction(int round, CombatUnit actor, Random rng, List<BattleEventDto> events) {
        for (Relic r : of(actor, Kind.AMPLIFY)) {
            if (!actor.isAlive() || rng.nextDouble() >= r.a()) continue;
            actor.putAura("RELIC_" + r.id(), null, 1, Map.of(Stat.DMG, r.b()), 1);
            emit(round, actor, actor, r, null, 0L, "tăng " + pct(r.b()) + " sát thương", events);
        }
    }

    // ------------------------------------------------------------------ tính sát thương

    static double damageBonus(CombatUnit actor, CombatUnit target) {
        double v = 0.0;
        if (target.getRelicKit() != null && (actor.hasTalent(TalentCode.FURY_CRIT) || actor.hasTalent(TalentCode.ULT_RECAST))) v -= sum(target, Kind.TALENT_GUARD);
        if (actor.getRelicKit() == null) return v;
        if (actor.getCurrentHp() * 10L > actor.getMaxHp() * 9L) v += sum(actor, Kind.HEALTHY_DAMAGE);
        if (target.hasStatus(StatusEffectType.SPD_DOWN) || target.hasStatus(StatusEffectType.FREEZE)) v += sum(actor, Kind.VS_SLOWED);
        return v;
    }

    static double critBonus(CombatUnit actor, CombatUnit target) {
        return target.hasStatus(StatusEffectType.CURSE) ? sum(actor, Kind.VS_CURSED) : 0.0;
    }

    static double critDamageBonus(CombatUnit actor, CombatUnit target) {
        return target.hasStatus(StatusEffectType.CURSE) ? of(actor, Kind.VS_CURSED).stream().mapToDouble(Relic::b).sum() : 0.0;
    }

    /** Vật Liên / Pháp Liên: tỉ lệ thi triển lại với 50% hiệu quả. */
    static double recastChance(CombatUnit actor) {
        return sum(actor, actor.isMagicDamage() ? Kind.RECAST_MAGIC : Kind.RECAST_PHYSICAL) + sum(actor, Kind.RECAST_FULL);
    }

    /** Liên kích của Boss Suton Oshan giữ nguyên hiệu quả, các loại khác còn một nửa. */
    static double recastScale(CombatUnit actor, double half) { return of(actor, Kind.RECAST_FULL).isEmpty() ? half : 1.0; }

    /** Tỉ lệ HP hồi sinh nếu lần tử vong này được cứu, 0 nếu không. */
    static double reviveHp(CombatUnit dead, Random rng) {
        for (Relic r : of(dead, Kind.REVIVE)) if (rng.nextDouble() < r.a()) return r.b();
        return 0.0;
    }

    // ------------------------------------------------------------------ trúng đòn, hạ gục

    static void onHit(int round, CombatUnit actor, CombatUnit target, double controlFactor, Random rng, List<BattleEventDto> events) {
        for (Relic r : of(target, Kind.INNER_BLEED)) {
            // Không cho Akuma (nội tại 33508) cộng dồn
            if (target.passive(335084) == null && rng.nextDouble() < r.a()) {
                debuff(round, target, actor, r, StatusEffectType.INNER_BLEED, 1, target.getMaxHp() * r.b(), events);
            }
        }
        if (actor.getRelicKit() == null) return;
        for (Relic r : of(actor, Kind.POISON)) {
            if (rng.nextDouble() < r.a()) {
                debuff(round, actor, target, r, StatusEffectType.POISON, 1, Math.min(target.getMaxHp() * r.b(), actor.getEffectiveAtk() * 10.0), events);
            }
        }
        for (Relic r : of(actor, Kind.WEAKEN)) if (rng.nextDouble() < r.a()) debuff(round, actor, target, r, StatusEffectType.ATK_DOWN, 2, r.b(), events);
        for (Relic r : of(actor, Kind.CURSE)) {
            if (rng.nextDouble() < r.a()) debuff(round, actor, target, r, StatusEffectType.CURSE, 2, actor.getEffectiveAtk() * r.b(), events);
        }
        for (Relic r : of(actor, Kind.BLEED)) {
            if (rng.nextDouble() < r.a()) debuff(round, actor, target, r, StatusEffectType.BLEED, 1, actor.getEffectiveAtk() * r.b(), events);
        }
        for (Relic r : of(actor, Kind.HEAL_DOWN)) {
            if (target.putAura("RELIC_" + r.id(), StatusEffectType.HEAL_BLOCK, 2, Map.of(Stat.HEAL_RECV, -r.a()), 1)) {
                emit(round, actor, target, r, StatusEffectType.HEAL_BLOCK, 0L, target.getTemplate().name() + " giảm " + pct(r.a()) + " được trị liệu", events);
            }
        }
        for (Relic r : of(actor, Kind.TAUNT_HIT)) {
            if (rng.nextDouble() < r.a() && target.applyProvoke(actor, 1)) {
                emit(round, actor, target, r, StatusEffectType.PROVOKED, 0L, target.getTemplate().name() + " bị Khiêu Khích", events);
            }
        }
        for (Relic r : of(actor, Kind.FREEZE)) {
            if (rng.nextDouble() < r.a() * controlFactor * actor.getRecastScale()) debuff(round, actor, target, r, StatusEffectType.FREEZE, (int) r.b(), 0.0, events);
        }
    }

    /** Chịu bạo kích: hồi HP, mỗi hiệp một lần. */
    static void onCrit(int round, CombatUnit victim, List<BattleEventDto> events) {
        RunRelicKit kit = victim.getRelicKit();
        List<Relic> list = of(victim, Kind.CRIT_HEAL);
        if (list.isEmpty() || !victim.isAlive() || kit.critHealRound == round) return;
        kit.critHealRound = round;
        for (Relic r : list) heal(round, victim, r, r.a(), events);
    }

    static void onDefeated(int round, CombatUnit dead, List<BattleEventDto> events) {
        CombatUnit killer = dead.getLastAttacker();
        for (Relic r : of(killer, Kind.KILL_HEAL)) if (killer.isAlive()) heal(round, killer, r, r.a(), events);
    }

    // ------------------------------------------------------------------ dùng chung

    private static void debuff(int round, CombatUnit actor, CombatUnit target, Relic r, StatusEffectType type, int turns, double value, List<BattleEventDto> events) {
        if (target.isAlive() && target.applyStatus(type, turns, value, actor)) {
            emit(round, actor, target, r, type, 0L, target.getTemplate().name() + " dính [" + type.getDisplayName() + "]", events);
        }
    }

    private static void heal(int round, CombatUnit u, Relic r, double pct, List<BattleEventDto> events) {
        long healed = u.heal(Math.max(1L, Math.round(u.getMaxHp() * pct)));
        if (healed <= 0L) return;
        events.add(new BattleEventDto(round, BattleEventType.HEAL, u.getUnitId(), u.getUnitId(), r.name(), healed, u.getShield(), u.getCurrentHp(),
                u.getSkill1Cd(), u.getSkill2Cd(), false, false, null, u.activeStatusList(), u.activeStatusList(),
                "💚 [" + r.name() + "] hồi " + healed + " HP cho " + u.getTemplate().name()));
    }

    private static void emit(int round, CombatUnit source, CombatUnit target, Relic r, StatusEffectType show, long amount, String msg, List<BattleEventDto> events) {
        events.add(new BattleEventDto(round, BattleEventType.PASSIVE_TRIGGER, source.getUnitId(), target.getUnitId(), r.name(), amount,
                target.getShield(), target.getCurrentHp(), source.getSkill1Cd(), source.getSkill2Cd(), false, false, show,
                target.activeStatusList(), source.activeStatusList(), "💠 [" + r.name() + "] " + msg));
    }

    private static String pct(double v) { return Math.round(v * 100) + "%"; }

    /** Bạo Truy: vật công bạo kích thì đánh thường thêm; dùng chung giới hạn 2 lần đánh thêm mỗi lượt với thiên phú. */
    static boolean pursues(CombatUnit actor) {
        return !of(actor, Kind.CRIT_PURSUIT).isEmpty() && !actor.isMagicDamage() && actor.canFollowUp(TalentCode.CRIT_PURSUIT);
    }
}
