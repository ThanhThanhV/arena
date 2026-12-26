package com.academy.arena.service;

import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.service.CombatUnit.Stat;
import com.academy.arena.service.HeroPassiveKit.Passive;

import java.util.Comparator;
import java.util.List;
import java.util.Map;

/**
 * Kích hoạt nội tại dạng buff ({@link HeroPassiveKit}). Buff "không thể thanh tẩy" (TAB_Buffer.Flag 0 / 3) lưu ở
 * {@link CombatUnit#putAura} và trừ lượt khi sang hiệp mới, vì trigger {12} của bản gốc gắn lại đúng 1 lần mỗi hiệp
 * với LastTime = 1; buff Flag 1 / 2 dùng trạng thái thường nên vẫn bị xua tan / thanh tẩy.
 */
final class HeroPassiveEngine {

    static final int WHOLE_BATTLE = 99;

    private HeroPassiveEngine() { }

    /** Đầu hiệp, gọi trước khi xếp lượt để buff tốc độ có tác dụng ngay. */
    static void roundStart(int round, List<CombatUnit> team, List<CombatUnit> foes, List<BattleEventDto> events) {
        for (CombatUnit u : List.copyOf(team)) {
            if (u.passive(425024) != null) kingAura(round, u, team, events);
            if (!u.isAlive() || u.getPassiveKit() == null) continue;
            if (u.markPassivesOpened()) opening(round, u, team, foes, events);
            Passive p = u.passive(535164);
            if (p != null) {
                // $101: bản thân + đồng đội công cao nhất
                Map<Stat, Double> armor = Map.of(Stat.CTRL_RES, p.at(0), Stat.DR, p.at(1));
                aura(round, u, u, p, StatusEffectType.GUARD_ARMOR, 1, armor, events);
                topAtk(team, u, 1).forEach(a -> aura(round, u, a, p, StatusEffectType.GUARD_ARMOR, 1, armor, events));
            }
            Passive shana = u.passive(225154);
            if (shana != null) {
                if (u.getCurrentHp() * 10L >= u.getMaxHp() * 3L) {
                    aura(round, u, u, shana, StatusEffectType.CRIT_UP, 1, Map.of(Stat.CRIT, shana.at(0)), events);
                } else {
                    aura(round, u, u, shana, StatusEffectType.ATK_UP, 1, Map.of(Stat.ATK, shana.at(1)), events);
                }
            }
            Passive dio = u.passive(625044);
            if (dio != null) {
                for (CombatUnit a : team) {
                    if (a.isAlive() && !a.hasAura(key(dio, u))) {
                        aura(round, u, a, dio, StatusEffectType.LIFE_STEAL_UP, WHOLE_BATTLE, Map.of(Stat.LIFE_STEAL, dio.at(0)), events);
                    }
                }
            }
            Passive ishtar = u.passive(415124);
            if (ishtar != null) {
                // Trigger {12} chạy mỗi hiệp nên chiến binh vào sân sau cũng nhận {Vương Miện Lấp Lánh}
                for (CombatUnit a : team) {
                    if (a.isAlive() && a.getTemplate().role() == HeroRole.DPS && !a.hasAura(key(ishtar, u))) {
                        aura(round, u, a, ishtar, StatusEffectType.CROWN, WHOLE_BATTLE,
                                Map.of(Stat.ACC, ishtar.at(0), Stat.CRIT_DMG, ishtar.at(1)), events);
                    }
                }
            }
            Passive valkyrie = u.passive(435013);
            if (valkyrie != null) {
                // $52: đồng đội HP thấp nhất trừ bản thân
                team.stream().filter(a -> a != u && a.isAlive()).min(Comparator.comparingDouble(HeroPassiveEngine::hpRatio)).ifPresent(a -> {
                    long shield = Math.max(1L, Math.round(u.getEffectiveAtk() * valkyrie.at(0)));
                    a.applyShield(shield, 2);
                    emit(round, u, a, valkyrie, StatusEffectType.SHIELD, shield, a.getTemplate().name() + " nhận Khiên " + shield, events);
                });
            }
            Passive kaguya = u.passive(645022);
            if (kaguya != null && (u.removeStatus(StatusEffectType.STUN) | u.removeStatus(StatusEffectType.FREEZE))) {
                emit(round, u, u, kaguya, null, 0L, u.getTemplate().name() + " xóa khống chế của bản thân", events);
            }
        }
    }

    /**
     * Gilgamesh 425024: trigger {12} gắn lại buff 1 hiệp mỗi đầu hiệp, nên người vào sân sau cũng nhận và Gilgamesh gục thì hiệp sau mất.
     * Giữ một buff cả trận rồi gỡ khi cần, để màn hình không nhấp nháy mỗi hiệp.
     */
    private static void kingAura(int round, CombatUnit u, List<CombatUnit> team, List<BattleEventDto> events) {
        Passive p = u.passive(425024);
        if (!u.isAlive()) {
            for (CombatUnit a : team) a.removeAura(key(p, u));
            return;
        }
        if (!u.hasAura(key(p, u))) {
            u.putAura(key(p, u) + "_CRIT", StatusEffectType.CRIT_DMG_UP, WHOLE_BATTLE, Map.of(Stat.CRIT_DMG, p.at(0)), 1);
            aura(round, u, u, p, StatusEffectType.ATK_UP, WHOLE_BATTLE, Map.of(Stat.ATK, p.at(1)), events);
        }
        for (CombatUnit a : team) {
            if (a != u && a.isAlive() && a.getTemplate().faction() == Faction.DIVINE && !a.hasAura(key(p, u))) {
                aura(round, u, a, p, StatusEffectType.ATK_UP, WHOLE_BATTLE, Map.of(Stat.ATK, p.at(2)), events);
            }
        }
    }

    private static void opening(int round, CombatUnit u, List<CombatUnit> team, List<CombatUnit> foes, List<BattleEventDto> events) {
        Passive p = u.passive(225134);
        if (p != null) {
            for (CombatUnit f : foes) {
                if (f.isAlive() && f.applyStatus(StatusEffectType.HEAL_REDUCE, 4, p.at(0))) {
                    emit(round, u, f, p, StatusEffectType.HEAL_REDUCE, 0L, f.getTemplate().name() + " bị giảm trị liệu", events);
                }
            }
        }
        p = u.passive(435174);
        if (p != null) {
            for (CombatUnit a : team) {
                if (a.isAlive()) aura(round, u, a, p, StatusEffectType.ABN_GUARD_UP, 4, Map.of(Stat.ABN_GUARD, p.at(0)), events);
            }
        }
        p = u.passive(515152);
        if (p != null) aura(round, u, u, p, StatusEffectType.DEF_UP, WHOLE_BATTLE, Map.of(Stat.DEF, p.at(0)), events);
        p = u.passive(545064);
        if (p != null) {
            for (CombatUnit f : foes) {
                if (f.isAlive() && !f.hasStatus(StatusEffectType.IMMUNITY)) {
                    aura(round, u, f, p, StatusEffectType.ATK_DOWN, 2, Map.of(Stat.ATK, -p.at(0)), events);
                }
            }
        }
        p = u.passive(545142);
        if (p != null) {
            for (CombatUnit a : topAtk(team, null, 2)) {
                a.applyStatus(StatusEffectType.DEF_UP, 2, p.at(0));
                emit(round, u, a, p, StatusEffectType.DEF_UP, 0L, a.getTemplate().name() + " tăng Thủ", events);
            }
        }
        p = u.passive(545184);
        if (p != null) {
            // 2 tầng, mỗi hiệp mất 1 tầng
            u.putAura(key(p, u) + "_2", StatusEffectType.SPD_UP, 2, Map.of(Stat.SPD, p.at(0)), 1);
            aura(round, u, u, p, StatusEffectType.SPD_UP, 1, Map.of(Stat.SPD, p.at(0)), events);
        }
        p = u.passive(415142);
        if (p != null) {
            u.putAura(key(p, u), null, WHOLE_BATTLE, Map.of(Stat.CTRL_RES, p.at(0), Stat.CTRL_HIT, -p.at(1)), 1);
            emit(round, u, u, p, null, 0L, u.getTemplate().name() + " tăng kháng khống", events);
        }
        p = u.passive(415182);
        if (p != null) aura(round, u, u, p, StatusEffectType.HAKI, WHOLE_BATTLE, Map.of(Stat.FLAT_GUARD_HP, p.at(0)), events);
        p = u.passive(415184);
        if (p != null) {
            // Trigger gốc xét đội có hero 41512 (Ishtar) hoặc 41514 (Tohka)
            boolean king = team.stream().anyMatch(a -> a != u && a.isAlive() && (a.heroId() == 41512L || a.heroId() == 41514L));
            if (king) {
                aura(round, u, u, p, StatusEffectType.PIRATE_KING, WHOLE_BATTLE, Map.of(Stat.DMG, p.at(0)), events);
            } else {
                u.putAura(key(p, u), null, WHOLE_BATTLE, Map.of(Stat.DMG, p.at(1)), 1);
                emit(round, u, u, p, null, 0L, u.getTemplate().name() + " tăng sát thương", events);
            }
        }
        p = u.passive(615034);
        if (p != null) {
            for (CombatUnit a : team) {
                if (a != u && a.isAlive()) aura(round, u, a, p, StatusEffectType.HOLY_SEAL, WHOLE_BATTLE, Map.of(Stat.DR, p.at(0)), events);
            }
        }
    }

    /** Mất HP (TAB_Buffer Type 21). */
    static boolean losingHp(CombatUnit u) {
        return u.hasStatus(StatusEffectType.BLEED) || u.hasStatus(StatusEffectType.BURN) || u.hasStatus(StatusEffectType.INNER_BLEED);
    }

    private static double hpRatio(CombatUnit u) { return (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp()); }

    /** Tăng ST theo điều kiện của mục tiêu / bản thân. */
    static double damageBonus(CombatUnit actor, CombatUnit target) {
        if (actor.getPassiveKit() == null) return 0.0;
        HeroRole role = target.getTemplate().role();
        double bonus = 0.0;
        Passive p = actor.passive(125154);
        if (p != null && hpRatio(target) > 0.70) bonus += p.at(0);
        p = actor.passive(425154);
        if (p != null && hpRatio(target) > 0.60) bonus += p.at(1);
        p = actor.passive(515074);
        if (p != null) {
            if (hpRatio(target) < p.at(1)) bonus += p.at(0);
            if (role == HeroRole.TANK) bonus += p.at(2);
        }
        p = actor.passive(515124);
        if (p != null && (role == HeroRole.SUPPORT || role == HeroRole.CONTROL)) bonus += p.at(0);
        p = actor.passive(515154);
        if (p != null && hpRatio(actor) > 0.40) bonus += p.at(0);
        for (int group : new int[]{315144, 325154, 115154}) {
            p = actor.passive(group);
            if (p != null && losingHp(target)) bonus += p.at(0);
        }
        p = actor.passive(224073);
        if (p != null && target.hasStatus(StatusEffectType.STUN)) bonus += p.at(0);
        p = actor.passive(225144);
        if (p != null && hpRatio(target) < 0.50) bonus += p.at(0);
        p = actor.passive(315104);
        if (p != null && role == HeroRole.SUPPORT && actor.getAttackKind() == CombatUnit.AttackKind.ULTIMATE) bonus += p.at(1);
        return bonus;
    }

    /** DIO: đánh thường nhắm địch HP thấp nhất; null nếu tướng đánh hàng trước như bình thường. */
    static CombatUnit basicTarget(CombatUnit actor, List<CombatUnit> foes) {
        return actor.passive(625040) == null ? null : foes.stream().filter(CombatUnit::isAlive)
                .min(Comparator.comparingDouble(HeroPassiveEngine::hpRatio)).orElse(null);
    }

    /** Asuna / Kakashi: đánh thường ưu tiên mục tiêu đang Mất HP. Trả về nguyên danh sách nếu không áp dụng. */
    static List<CombatUnit> preferLosingHp(CombatUnit actor, List<CombatUnit> foes) {
        if (foes.stream().anyMatch(f -> f.isAlive() && f.hasStatus(StatusEffectType.TAUNT))) return foes;
        for (int group : new int[]{315144, 325154}) {
            Passive p = actor.passive(group);
            if (p == null || p.at(1) <= 0.0) continue;
            List<CombatUnit> bleeding = foes.stream().filter(f -> f.isAlive() && losingHp(f)).toList();
            if (!bleeding.isEmpty()) return bleeding;
        }
        return foes;
    }

    /** Ayanami Rei: công theo tổng số tầng {Ấn Ký Diệt Thần} trên địch, tính tối đa 10 tầng. */
    static double markAtkBonus(CombatUnit rei) {
        Passive p = rei.passive(145114);
        if (p == null) return 0.0;
        int marks = rei.getOpponents().stream().filter(CombatUnit::isAlive).map(f -> f.getStatus(StatusEffectType.GOD_SLAYER_MARK))
                .filter(s -> s != null && s.getSourceUnit() == rei).mapToInt(CombatUnit.ActiveStatus::getStacks).sum();
        return p.at(1) * Math.min(10, marks);
    }

    /** Mục tiêu đủ 3 tầng {Ấn Ký Diệt Thần} chịu thêm sát thương. */
    static double damageTakenFactor(CombatUnit target) {
        CombatUnit.ActiveStatus mark = target.getStatus(StatusEffectType.GOD_SLAYER_MARK);
        return mark != null && mark.getStacks() >= 3 ? 1.0 + mark.getValue() : 1.0;
    }

    static double critBonus(CombatUnit actor, CombatUnit target) {
        if (actor.getPassiveKit() == null || !losingHp(target)) return 0.0;
        Passive akame = actor.passive(315104);
        Passive hiei = actor.passive(325164);
        return (akame == null ? 0.0 : akame.at(0)) + (hiei == null ? 0.0 : hiei.at(0));
    }

    static double critDamageBonus(CombatUnit actor, CombatUnit target) {
        Passive hiei = actor.passive(325164);
        return hiei != null && losingHp(target) ? hiei.at(1) : 0.0;
    }

    /** Lelouch / Saber: trần sát thương của một lần chịu đòn, Long.MAX_VALUE nếu không có. */
    static long damageCap(CombatUnit u) {
        long cap = Long.MAX_VALUE;
        for (int group : new int[]{425154, 435032}) {
            Passive p = u.passive(group);
            if (p != null && p.at(0) > 0.0) cap = Math.min(cap, Math.max(1L, Math.round(u.getMaxHp() * p.at(0))));
        }
        return cap;
    }

    /** Iori: HP còn 40% trở xuống thì chuyển một phần sát thương thành HP. */
    static double lowHpLifeSteal(CombatUnit u) {
        Passive p = u.passive(515154);
        return p != null && hpRatio(u) <= 0.40 ? p.at(1) : 0.0;
    }

    /** Kirito: cả đội dễ gây Mất HP hơn. */
    static double bleedChanceBonus(CombatUnit actor) {
        return actor.getTeam().stream().filter(CombatUnit::isAlive).map(u -> u.passive(315174))
                .filter(java.util.Objects::nonNull).mapToDouble(p -> p.at(0)).max().orElse(0.0);
    }

    /** Kirito: mỗi lần mục tiêu Mất HP chịu thêm sát thương theo công của Kirito. */
    static double bleedTickBonus(CombatUnit victim) {
        return victim.getOpponents().stream().filter(u -> u.isAlive() && u.passive(315174) != null)
                .mapToDouble(u -> u.passive(315174).at(1) * u.getEffectiveAtk()).max().orElse(0.0);
    }

    /** Sau mỗi đòn trúng mục tiêu còn sống: phản ứng của Akuma, rồi hiện các hiệu ứng đã gắn trước đòn. */
    static void onHit(int round, CombatUnit actor, CombatUnit target, java.util.Random rng, List<BattleEventDto> events) {
        Passive p = target.passive(335084);
        if (p != null && rng.nextDouble() < p.at(0)
                && actor.applyStatus(StatusEffectType.INNER_BLEED, 1, target.getMaxHp() * p.at(1), target)) {
            emit(round, target, actor, p, StatusEffectType.INNER_BLEED, 0L, actor.getTemplate().name() + " bị Nội Thương", events);
        }
        if (actor.getPassiveKit() == null) return;
        List<HitDebuff> shown = actor.takeHitDebuffs(target);
        // Đòn chia đều (Gilgamesh, Songoku) không tính riêng từng mục tiêu nên tới đây mới gắn
        if (shown == null) shown = rollHitDebuffs(actor, target, rng);
        for (HitDebuff d : shown) {
            emit(round, actor, target, d.passive(), d.type(), 0L,
                    target.getTemplate().name() + " dính [" + d.type().getDisplayName() + "]", events);
        }
    }

    /** Hiệu ứng "khi tấn công" đã gắn trước đòn, chờ đòn đánh hiện xong mới phát sự kiện. */
    record HitDebuff(Passive passive, StatusEffectType type) { }

    /** Trigger {2}: chạy ngay trước khi tính sát thương nên chính đòn đang đánh đã hưởng. Mỗi lần ra đòn chỉ xét một lần cho một mục tiêu. */
    static void beforeHit(CombatUnit actor, CombatUnit target, java.util.Random rng) {
        if (actor.getPassiveKit() != null && !actor.hasHitDebuffs(target)) actor.putHitDebuffs(target, rollHitDebuffs(actor, target, rng));
    }

    private static List<HitDebuff> rollHitDebuffs(CombatUnit actor, CombatUnit target, java.util.Random rng) {
        CombatUnit.AttackKind kind = actor.getAttackKind();
        double scale = actor.getRecastScale();
        List<HitDebuff> shown = new java.util.ArrayList<>();
        Passive p;
        p = actor.passive(125154);
        if (p != null && p.at(1) > 0.0 && hpRatio(target) < 0.70 && rng.nextDouble() < p.at(1)) {
            add(shown, actor, target, p, StatusEffectType.DEF_DOWN, 2, 0.30); // TAB_Effect[12515431]
        }
        p = actor.passive(445074);
        if (p != null && kind == CombatUnit.AttackKind.BASIC && rng.nextDouble() < p.at(0)) {
            add(shown, actor, target, p, StatusEffectType.DEF_DOWN, (int) p.at(1), 0.20); // TAB_Effect[44507431]
        }
        p = actor.passive(145114);
        if (p != null && rng.nextDouble() < p.at(0)) {
            add(shown, actor, target, p, StatusEffectType.GOD_SLAYER_MARK, WHOLE_BATTLE, p.at(2));
        }
        p = actor.passive(524033);
        if (p != null && rng.nextDouble() < p.at(0)) {
            // TAB_Effect[52403311]: 5% HP tối đa của mục tiêu, không quá 1000% công
            add(shown, actor, target, p, StatusEffectType.POISON, 2,
                    Math.min(target.getMaxHp() * 0.05, actor.getEffectiveAtk() * 10.0));
        }
        p = actor.passive(515094);
        if (p != null && rng.nextDouble() < p.at(1)) {
            add(shown, actor, target, p, StatusEffectType.YOKAI_MARK, 2, 0.20); // TAB_Effect[51509432]
        }
        p = actor.passive(315104);
        if (p != null && kind == CombatUnit.AttackKind.ULTIMATE && target.getTemplate().role() == HeroRole.SUPPORT
                && rng.nextDouble() < (p.at(2) + actor.getEffectiveEffectHit() - target.getEffectiveEffectResist()) * scale) {
            add(shown, actor, target, p, StatusEffectType.SILENCE, 2, 0.0);
        }
        p = actor.passive(625044);
        // Trigger {2} và report_62504 hiệp 4, 8: đánh thường cũng kích hoạt, không riêng kỹ năng
        // OddsType 1: chịu Khống Chế của DIO và Kháng Khống Chế của mục tiêu
        if (p != null && kind != CombatUnit.AttackKind.NONE
                && rng.nextDouble() < (p.at(3) + actor.getEffectiveEffectHit() - target.getEffectiveEffectResist()) * scale) {
            add(shown, actor, target, p, StatusEffectType.INNER_BLEED, 1, actor.getMaxHp() * 0.07); // TAB_Effect[62504430]
            double stolen = p.at(4) * target.getEffectiveAtk();
            String key = key(p, actor) + "_STEAL_" + target.getUnitId();
            if (!target.hasAura(key)) {
                target.putAura(key, StatusEffectType.ATK_STOLEN, 1, Map.of(Stat.ATK, -p.at(4)), 1);
                actor.putAura(key, null, 1, Map.of(Stat.ATK, stolen / Math.max(1.0, actor.getBaseAtk())), 1);
            }
        }
        return shown;
    }

    private static void add(List<HitDebuff> shown, CombatUnit actor, CombatUnit target, Passive p, StatusEffectType type, int turns, double value) {
        if (target.applyStatus(type, turns, value, actor)) shown.add(new HitDebuff(p, type));
    }

    static void heal(int round, CombatUnit source, CombatUnit target, Passive p, double amount, List<BattleEventDto> events) {
        long healed = target.isAlive() ? target.heal(Math.round(amount)) : 0L;
        if (healed <= 0L) return;
        events.add(new BattleEventDto(round, BattleEventType.HEAL, source.getUnitId(), target.getUnitId(), p.name(), healed,
                target.getShield(), target.getCurrentHp(), source.getSkill1Cd(), source.getSkill2Cd(), false, false, null,
                target.activeStatusList(), source.activeStatusList(),
                "💚 [" + p.name() + "] hồi " + healed + " HP cho " + target.getTemplate().name()));
    }

    /** Ngay trước khi tướng ra tay. */
    static void beforeAction(int round, CombatUnit actor, List<CombatUnit> team, List<CombatUnit> foes, List<BattleEventDto> events) {
        for (CombatUnit f : foes) {
            Passive maple = f.isAlive() ? f.passive(135094) : null;
            if (maple == null) continue;
            int cmp = Integer.compare(actor.getEffectiveSpd(), f.getEffectiveSpd());
            f.putAura(key(maple, f), null, 1, cmp < 0 ? Map.of(Stat.DR, maple.at(0))
                    : cmp > 0 ? Map.of(Stat.CTRL_RES, maple.at(1)) : Map.of(), 1);
        }
        Passive p = actor.passive(415144);
        if (p != null) {
            boolean fastest = team.stream().noneMatch(a -> a.isAlive() && a.getEffectiveSpd() > actor.getEffectiveSpd());
            if (fastest) {
                actor.putAura(key(p, actor) + "_FAST", null, 1, Map.of(Stat.DMG, p.at(0), Stat.CRIT, p.at(1)), 1);
                emit(round, actor, actor, p, null, 0L, actor.getTemplate().name() + " ra tay nhanh nhất, đòn này mạnh hơn", events);
            } else if (!actor.hasAura(key(p, actor))) {
                aura(round, actor, actor, p, StatusEffectType.DIVINE_RELEASE, WHOLE_BATTLE, Map.of(
                        Stat.PHYS_DR, p.at(2), Stat.MAGIC_DR, p.at(3), Stat.DR, p.at(4), Stat.CTRL_RES, p.at(5),
                        Stat.HEAL_RECV, p.at(6), Stat.ACC, p.at(7), Stat.CRIT_DMG, p.at(8), Stat.PHYS_DMG, p.at(9),
                        Stat.LIFE_STEAL, p.at(10)), events);
            }
        }
        p = actor.passive(115144);
        if (p != null && team.stream().noneMatch(a -> a.isAlive() && a.getEffectiveSpd() > actor.getEffectiveSpd())) {
            actor.putAura(key(p, actor) + "_FAST", null, 1, Map.of(Stat.DMG, p.at(0), Stat.CRIT, p.at(1)), 1);
            emit(round, actor, actor, p, null, 0L, actor.getTemplate().name() + " ra tay đầu tiên, đòn này mạnh hơn", events);
        }
        p = actor.passive(445164);
        double converted = p == null ? 0.0 : p.at(0) * actor.getEffectiveHealBonus();
        if (converted > 0.0) {
            for (CombatUnit a : team) {
                if (a.isAlive()) aura(round, actor, a, p, StatusEffectType.MAGIC_DMG_UP, 1, Map.of(Stat.MAGIC_DMG, converted), events);
            }
        }
    }

    /** Sau khi tung xong một kỹ năng chủ động. */
    static void afterSkill(int round, CombatUnit actor, boolean ultimate, List<CombatUnit> team, List<CombatUnit> foes, java.util.Random rng,
                           List<BattleEventDto> events) {
        if (!actor.isAlive()) return;
        Passive p = actor.passive(425104);
        if (p != null && ultimate) {
            // Mikoto: TAB_Trigger[707] {10,425103} "$17?42510431" = 3 địch ngẫu nhiên, chắc chắn trúng (report_1133: đủ 3 / 3 / 2 địch còn sống)
            List<CombatUnit> pool = new java.util.ArrayList<>(foes.stream().filter(CombatUnit::isAlive).toList());
            java.util.Collections.shuffle(pool, rng);
            for (CombatUnit f : pool.subList(0, Math.min(p.level() >= 3 ? 3 : 2, pool.size()))) {
                if (f.applyStatus(StatusEffectType.SEAL, 2, 0.0, actor)) {
                    emit(round, actor, f, p, StatusEffectType.SEAL, 0L, f.getTemplate().name() + " bị Phong Ấn", events);
                }
            }
        }
        p = actor.passive(615032);
        if (p != null && !ultimate && actor.markFirstSkill1()) {
            actor.addTimedMod(StatusEffectType.DAMAGE_REDUCTION, key(p, actor), p.at(0), 2, 1);
            emit(round, actor, actor, p, StatusEffectType.DAMAGE_REDUCTION, 0L, actor.getTemplate().name() + " tăng Miễn S.Thương", events);
        }
        p = actor.passive(245114);
        if (p != null && !ultimate) {
            for (CombatUnit a : topAtk(team, null, p.level() >= 2 ? 3 : 2)) { // Rem: Lv.1 $39, từ Lv.2 $40
                a.addTimedMod(StatusEffectType.CRIT_UP, key(p, actor), p.at(0), 2, 1);
                emit(round, actor, a, p, StatusEffectType.CRIT_UP, 0L, a.getTemplate().name() + " tăng Bạo Kích", events);
            }
        }
        p = actor.passive(645024);
        if (p != null && ultimate && p.at(1) > 0.0) {
            for (CombatUnit a : team.stream().filter(CombatUnit::isAlive)
                    .sorted(Comparator.comparingDouble(HeroPassiveEngine::hpRatio)).limit(2).toList()) {
                a.putAura(CombatUnit.DEATH_DELAY_KEY, StatusEffectType.DEATH_DELAY, 1, Map.of(), 1);
                emit(round, actor, a, p, StatusEffectType.DEATH_DELAY, 0L, a.getTemplate().name() + " tạm thời không thể tử vong", events);
            }
        }
        p = actor.passive(615034);
        if (p != null && ultimate) {
            String seal = key(p, actor);
            double gained = 0.0;
            for (CombatUnit a : team) {
                if (a == actor || !a.isAlive() || !a.removeAura(seal)) continue;
                // TAB_Effect[61503431] {3,3,100,20000}{2,1,19,500}: đồng đội mất 5% công, Yhwach nhận 200% phần đó = 10% ("x2" đã nằm trong số mô tả; report_61503)
                gained += p.at(1) * a.getEffectiveAtk();
                a.putAura(seal + "_TAKEN", StatusEffectType.SOUL_TAKEN, WHOLE_BATTLE, Map.of(Stat.ATK, -p.at(1) / 2.0), 1);
                emit(round, actor, a, p, StatusEffectType.SOUL_TAKEN, 0L, "Thu hồi linh hồn từ " + a.getTemplate().name(), events);
            }
            if (gained > 0.0) {
                actor.putAura(seal + "_ATK", null, WHOLE_BATTLE,
                        Map.of(Stat.ATK, gained / Math.max(1.0, actor.getBaseAtk())), 1);
                emit(round, actor, actor, p, StatusEffectType.ATK_UP, 0L, actor.getTemplate().name() + " hấp thu lực công đồng đội", events);
            }
        }
    }

    /** Sau khi tướng kết thúc lượt. {@code attacks} = số lần tấn công chủ động (Liên Phát tính thêm 1). */
    static void afterAction(int round, CombatUnit actor, int attacks, List<CombatUnit> team, List<CombatUnit> foes, List<BattleEventDto> events) {
        Passive tohka = actor.passive(415144);
        if (tohka != null) actor.removeAura(key(tohka, actor) + "_FAST");
        Passive saitama = actor.passive(115144);
        if (saitama != null) actor.removeAura(key(saitama, actor) + "_FAST");
        if (attacks > 0) {
            for (CombatUnit ishtar : team) {
                Passive p = ishtar.isAlive() ? ishtar.passive(415124) : null;
                if (p == null) continue;
                for (CombatUnit a : team) {
                    if (!a.isAlive()) continue;
                    boolean grew = false;
                    for (int i = 0; i < attacks; i++) {
                        grew |= a.putAura(key(p, ishtar) + "_ATK", StatusEffectType.ATK_UP, 1, Map.of(Stat.ATK, p.at(2)), 5);
                    }
                    if (grew) emit(round, ishtar, a, p, StatusEffectType.ATK_UP, 0L, a.getTemplate().name() + " tăng Công", events);
                }
            }
        }
        Passive bayo = actor.isAlive() ? actor.passive(545184) : null;
        if (bayo != null) {
            foes.stream().filter(CombatUnit::isAlive)
                    .min(Comparator.comparingDouble(f -> (double) f.getCurrentHp() / f.getMaxHp()))
                    .filter(f -> f.applyStatus(StatusEffectType.HEAL_REDUCE, 1, bayo.at(2)))
                    .ifPresent(f -> emit(round, actor, f, bayo, StatusEffectType.HEAL_REDUCE, 0L, f.getTemplate().name() + " bị giảm trị liệu", events));
        }
        lowHp(round, team, events);
        lowHp(round, foes, events);
    }

    /** Trigger {6,50}: HP tụt dưới 50% thì kích hoạt 1 lần, giữ hết trận. */
    private static void lowHp(int round, List<CombatUnit> units, List<BattleEventDto> events) {
        for (CombatUnit u : units) {
            if (!u.isAlive() || u.getPassiveKit() == null || u.getCurrentHp() * 2L >= u.getMaxHp()) continue;
            Passive p = u.passive(544013);
            if (p != null && !u.hasAura(key(p, u))) {
                aura(round, u, u, p, StatusEffectType.LIFE_STEAL_UP, WHOLE_BATTLE, Map.of(Stat.DR, p.at(0), Stat.LIFE_STEAL, p.at(1)), events);
            }
            p = u.passive(545184);
            if (p != null && !u.hasAura(key(p, u) + "_DODGE")) {
                u.putAura(key(p, u) + "_DODGE", StatusEffectType.DODGE_UP, WHOLE_BATTLE, Map.of(Stat.DODGE, p.at(1)), 1);
                emit(round, u, u, p, StatusEffectType.DODGE_UP, 0L, u.getTemplate().name() + " tăng Né tránh", events);
            }
        }
    }

    /** DIO: mỗi lần bị tấn công thêm 1 tầng HIGH (HUD cập nhật theo sự kiện đòn đánh). */
    static void onAttacked(CombatUnit target) {
        addMikasaMark(target);
        Passive p = target.passive(625044);
        if (p != null && p.at(1) > 0.0 && target.isAlive()) {
            target.putAura(key(p, target) + "_HIGH", StatusEffectType.HIGH, WHOLE_BATTLE,
                    Map.of(Stat.CTRL_HIT, p.at(1), Stat.SPD, p.at(2)), 10);
        }
    }

    /** Mikasa: mỗi lần bị tấn công (hoặc do Vũ Khí Độc Quyền) thêm 1 tầng, tối đa 10. */
    static void addMikasaMark(CombatUnit u) {
        Passive p = u.passive(115124);
        if (p != null && u.isAlive()) {
            u.putAura(key(p, u), StatusEffectType.MIKASA_MARK, WHOLE_BATTLE, Map.of(Stat.ATK, p.at(0)), 10);
        }
    }

    /** Akuma: hồi sinh 1 lần rồi nhận Miễn S.Thương 2 lượt. */
    static boolean tryAkumaRevive(int round, CombatUnit u, List<BattleEventDto> events) {
        Passive p = u.passive(335083);
        if (p == null || !u.markPassiveRevive()) return false;
        long hp = u.revive(Math.max(1L, Math.round(u.getMaxHp() * p.at(0))));
        u.addTimedMod(StatusEffectType.DAMAGE_REDUCTION, key(p, u), p.at(1), 2, 1);
        events.add(new BattleEventDto(round, BattleEventType.HEAL, u.getUnitId(), u.getUnitId(), p.name(), hp,
                u.getShield(), u.getCurrentHp(), u.getSkill1Cd(), u.getSkill2Cd(), false, false, StatusEffectType.DAMAGE_REDUCTION,
                u.activeStatusList(), u.activeStatusList(),
                "🔥 [" + p.name() + "]! " + u.getTemplate().name() + " hồi sinh với " + hp + " HP"));
        return true;
    }

    /** Belldandy: tử vong lần đầu thì hồi HP cho đồng đội còn sống. */
    static void onFirstLethal(int round, CombatUnit u, List<BattleEventDto> events) {
        Passive p = u.passive(445064);
        if (p == null || !u.markPassiveRevive()) return;
        double amount = u.getEffectiveAtk() * p.at(0) * (1.0 + u.getEffectiveHealBonus());
        for (CombatUnit a : u.getTeam()) if (a != u) heal(round, u, a, p, amount, events);
    }

    /** Sesshomaru: địch mang Ấn Ký Yêu Lực tử vong thì cả đội hồi HP. Lelouch: mục tiêu Geass tử vong thì nợ 1 lần Freyja. */
    static void onEnemyDeath(int round, CombatUnit dead, List<BattleEventDto> events) {
        for (CombatUnit u : dead.getOpponents()) {
            if (!u.isAlive()) continue;
            Passive p = u.passive(515094);
            if (p != null && dead.hasStatus(StatusEffectType.YOKAI_MARK)) {
                double amount = u.getEffectiveAtk() * p.at(0) * (1.0 + u.getEffectiveHealBonus());
                for (CombatUnit a : u.getTeam()) heal(round, u, a, p, amount, events);
            }
            p = u.passive(515084);
            if (p != null && dead.getLastAttacker() == u) {
                heal(round, u, u, p, u.getMaxHp() * p.at(0), events);
                u.putAura(key(p, u), null, WHOLE_BATTLE, Map.of(Stat.ATK, p.at(1)), 99); // 51508411: IsShow 0
                emit(round, u, u, p, StatusEffectType.ATK_UP, 0L, u.getTemplate().name() + " nhận 1 tầng Sức mạnh phá hủy", events);
            }
            p = u.passive(425154);
            if (p != null && p.at(2) > 0.0 && dead.hasStatus(StatusEffectType.GEASS)) u.setFreyjaPending(true);
        }
    }

    /** Yhwach: đồng đội mang Khắc Ấn / Thu Hồi Linh Hồn tử vong → Thánh Biệt. */
    static void onDeath(int round, CombatUnit dead, List<BattleEventDto> events) {
        for (CombatUnit u : dead.getTeam()) {
            Passive p = u != dead && u.isAlive() ? u.passive(615034) : null;
            if (p == null) continue;
            String seal = key(p, u);
            if (dead.removeAura(seal) | dead.removeAura(seal + "_TAKEN")) {
                u.putAura(seal + "_SLAY", StatusEffectType.HOLY_SLAY, WHOLE_BATTLE, Map.of(Stat.DMG, p.at(2)), 4); // 61503434: CoexistType 5, tối đa 4
                emit(round, u, u, p, StatusEffectType.HOLY_SLAY, 0L, u.getTemplate().name() + " phát động Thánh Biệt", events);
            }
        }
    }

    private static List<CombatUnit> topAtk(List<CombatUnit> team, CombatUnit except, int n) {
        return team.stream().filter(a -> a.isAlive() && a != except)
                .sorted(Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed()).limit(n).toList();
    }

    private static String key(Passive p, CombatUnit source) {
        return p.group() + "_" + source.getUnitId();
    }

    private static void aura(int round, CombatUnit source, CombatUnit target, Passive p, StatusEffectType show, int rounds,
                             Map<Stat, Double> stats, List<BattleEventDto> events) {
        target.putAura(key(p, source), show, rounds, stats, 1);
        if (!target.hasAura(key(p, source))) return; // bị {Triệt tiêu} chặn
        emit(round, source, target, p, show, 0L, target.getTemplate().name() + " nhận [" + show.getDisplayName() + "]", events);
    }

    static void emit(int round, CombatUnit source, CombatUnit target, Passive p, StatusEffectType show, long amount,
                             String msg, List<BattleEventDto> events) {
        events.add(new BattleEventDto(round, BattleEventType.PASSIVE_TRIGGER, source.getUnitId(), target.getUnitId(),
                p.name(), amount, target.getShield(), target.getCurrentHp(), source.getSkill1Cd(), source.getSkill2Cd(),
                false, false, show, target.activeStatusList(), source.activeStatusList(), "✨ [" + p.name() + "] " + msg));
    }
}
