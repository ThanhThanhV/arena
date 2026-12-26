package com.academy.arena.service;

import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.service.CombatEngineService.DamageApplication;
import com.academy.arena.service.CombatEngineService.DamageResult;
import com.academy.arena.service.CombatScript.Branch;
import com.academy.arena.service.CombatScript.Buffer;
import com.academy.arena.service.CombatScript.Effect;
import com.academy.arena.service.CombatScript.Node;
import com.academy.arena.service.CombatScript.NodeKind;
import com.academy.arena.service.CombatScript.Program;
import com.academy.arena.service.CombatScript.Step;
import com.academy.arena.service.CombatScript.Trigger;
import com.academy.arena.service.CombatUnit.Layer;
import com.academy.arena.service.CombatUnit.Stat;
import com.academy.arena.service.ScriptBuffs.Source;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

/**
 * Chạy {@link CombatScript} trong trận: chiêu chủ động của tướng / quái, thẻ Duel Disk, Tiếp Ứng, Linh Sủng,
 * Thẻ Tarot, Máy Dẫn Lực, Thế Thân.
 *
 * <p>Thứ tự của một đòn: trigger {2} (trước khi tính sát thương) → sát thương → trigger {41,1} → trigger {7} khi hạ gục
 * → trigger {4,k,0,20} từng mục tiêu → trigger {4,k,0,1} một lần. Đã đối chiếu với báo cáo trận của client (report_1133).
 */
final class SkillScriptRunner {

    /** Cách ghi sự kiện của nguồn phát: chiêu của tướng, thẻ, Tiếp Ứng... */
    interface Emitter {
        void emit(CombatUnit target, BattleEventType kind, long amount, StatusEffectType applied, boolean crit, boolean counter,
                  String msg, List<Long> hits, List<BattleEventDto> out);
    }

    private static final String BUFF_BLOCKED = " [" + StatusEffectType.BUFF_BLOCK.getDisplayName() + "!]";

    private final CombatEngineService engine;

    SkillScriptRunner(CombatEngineService engine) { this.engine = engine; }

    /** Trạng thái của một lần thi triển. */
    static final class Cast {
        final int round;
        final Source source;
        final CombatUnit actor;
        final List<CombatUnit> allies;
        final List<CombatUnit> foes;
        final Random rng;
        final List<BattleEventDto> events;
        final double scale;
        final Emitter emitter;
        List<BattleEventDto> reactions = new ArrayList<>();
        /** Đích của bước trước, dùng cho $116 và $89. */
        List<CombatUnit> lastTargets = List.of();
        final Set<Trigger> firedOnce = new HashSet<>();
        final List<Hit> hits = new ArrayList<>();
        final Set<CombatUnit> supported = new LinkedHashSet<>();
        final List<CombatUnit> counterDefenders = new ArrayList<>();
        final Map<CombatUnit, List<CombatUnit.CurseStack>> detonations = new LinkedHashMap<>();
        long dealt;
        int kills;
        boolean healed;
        double coefficient = 1.0;
        double debuffBonus;
        boolean detonate;
        boolean struck;
        SkillTargetType targetOverride;
        /** Hiei 325163: mô tả "ưu tiên chọn địch có trạng thái {Mất HP}". */
        boolean preferLosingHp;
        /** Tên hệ trang bị đang chạy (Máy Dẫn Lực / Thế Thân), null với chiêu và nguồn ngoài sân. */
        String label;
        /** Trạng thái vừa gắn trong lúc xử lý một mục tiêu, để ghi vào sự kiện của mục tiêu đó. */
        List<StatusEffectType> applied = new ArrayList<>();
        boolean blocked;
        /** Buff bị {Triệt tiêu} của mục tiêu nuốt mất. */
        boolean buffBlocked;

        Cast(int round, Source source, List<CombatUnit> allies, List<CombatUnit> foes, Random rng,
             List<BattleEventDto> events, double scale, Emitter emitter) {
            this.round = round;
            this.source = source;
            this.actor = source.unit();
            this.allies = allies;
            this.foes = foes;
            this.rng = rng;
            this.events = events;
            this.scale = scale;
            this.emitter = emitter;
        }
    }

    record Hit(CombatUnit target, DamageResult result, long damage, long hpDamage) { }

    // ==================== CHIÊU CHỦ ĐỘNG ====================

    void castSkill(int round, CombatUnit actor, SkillDefinition skill, boolean ultimate, List<CombatUnit> allies,
                   List<CombatUnit> foes, Random rng, List<BattleEventDto> events, double scale) {
        actor.beginAttack(ultimate ? CombatUnit.AttackKind.ULTIMATE : CombatUnit.AttackKind.SKILL1);
        if (ultimate) actor.setSkill2Cd(skill.cooldown());
        else actor.setSkill1Cd(skill.cooldown());

        BattleEventType hitType = ultimate ? BattleEventType.ULTIMATE : BattleEventType.ACTIVE_SKILL;
        String prefix = actor.getTemplate().name() + (ultimate ? " tung Tuyệt Kỹ [" : " thi triển [") + skill.name() + "]";
        Cast c = new Cast(round, Source.of(actor), allies, foes, rng, events, scale, (target, kind, amount, applied, crit, counter, msg, hits, out) ->
                out.add(new BattleEventDto(round, kind == BattleEventType.ACTIVE_SKILL ? hitType : kind, actor.getUnitId(), target.getUnitId(),
                        skill.name(), amount, target.getShield(), target.getCurrentHp(), actor.getSkill1Cd(), actor.getSkill2Cd(),
                        crit, counter, applied, target.activeStatusList(), actor.activeStatusList(), prefix + msg, hits)));

        ExclusiveSkillCatalog.CastEffect fx = actor.getCastEffect();
        if (fx != null) {
            c.targetOverride = fx.target;
            c.debuffBonus = fx.effectChance;
            if (fx.requiredTalent == null || actor.hasTalent(fx.requiredTalent)) c.coefficient += fx.coefficient;
        }
        c.preferLosingHp = skill.description() != null && skill.description().toLowerCase(java.util.Locale.ROOT).contains("ưu tiên chọn địch có trạng thái {mất hp}");
        CombatUnit.CurseKitSpec curseKit = actor.getCurseKit();
        if (!ultimate && curseKit != null && curseKit.selfCleanseOnSkill1() > 0) {
            int removed = actor.cleanseRandomDebuffs(curseKit.selfCleanseOnSkill1(), rng).size();
            if (removed > 0) {
                c.reactions.add(CombatEngineService.curseEvent(round, actor, actor, "Thanh Tẩy", null,
                        "💧 " + actor.getTemplate().name() + " xóa " + removed + " debuff cho bản thân"));
            }
        }
        c.detonate = ultimate && curseKit != null && curseKit.detonateOnUltimate();

        Program program = CombatScript.program(skill.script());
        run(c, program);
        // Vũ Khí Độc Quyền Bậc 2; Orochi chỉ tính {Trụ Linh Khí} trước biến hình
        if (!ultimate && actor.getSkill1ExtraCurseChance() > 0.0
                && !(actor.isTransformed() && actor.getTransformKit().kind() == CombatUnit.TransformKind.OROCHI_DUAL_FORM)) {
            for (Hit h : c.hits) {
                if (CombatEngineService.rollCurse(actor, h.target(), actor.getSkill1ExtraCurseChance() * scale,
                        OriginalHeroSkillAdapter.CURSE_ATK_PCT, 2, scale, rng)) {
                    c.reactions.add(CombatEngineService.curseEvent(round, actor, h.target(), "Lời Nguyền", StatusEffectType.CURSE,
                            "🕯️ " + h.target().getTemplate().name() + " dính thêm Lời Nguyền"));
                }
            }
        }
        flush(c);
        finish(c, skill, fx);
        actor.layers().removeIf(l -> l.def != null && l.def.endsAfterAction());
    }

    /** Phần sau chiêu dùng chung với luồng cũ: hút HP, phản thương, phản kích, truy kích... */
    private void finish(Cast c, SkillDefinition skill, ExclusiveSkillCatalog.CastEffect fx) {
        CombatUnit actor = c.actor;
        int round = c.round;
        boolean crit = c.hits.stream().anyMatch(h -> h.result().crit());
        List<CombatUnit> struck = c.hits.stream().map(Hit::target).toList();
        if (crit && actor.isAlive()) actor.onAstaCritAction();
        if (c.struck) engine.applyAidBlind(round, actor, c.foes, c.rng, c.events);
        if (actor.isAlive() && c.dealt > 0L && skill.skillLifeStealPct() > 0.0 && fx != null && fx.drain > 0.0) {
            heal(c, actor, c.dealt * fx.drain, c.events, " hút sát thương hồi ");
        }
        List<CombatUnit> targets = new ArrayList<>(struck);
        c.supported.stream().filter(t -> !targets.contains(t)).forEach(targets::add);
        c.healed |= engine.applyExclusiveAfterCast(round, actor, skill, targets, struck, c.kills, c.allies, c.rng, c.events, c.scale);
        if (c.dealt > 0L) {
            engine.maybeTriggerLifeSteal(round, actor, c.dealt, c.events);
            for (Hit h : c.hits) {
                if (!actor.isAlive()) break;
                engine.maybeTriggerThornsReflect(round, h.target(), actor, h.hpDamage(), c.rng, c.events);
            }
        }
        for (int k = 0; k < c.kills; k++) engine.maybeTriggerExecuteHeal(round, actor, c.events);
        if (c.healed) engine.maybeTriggerClearHeart(round, actor, c.allies, c.rng, c.events);
        engine.triggerPostSkillPassives(round, actor, c.allies, c.events);
        for (CombatUnit defender : c.counterDefenders) {
            if (!actor.isAlive()) break;
            engine.maybeTriggerCounterAttack(round, defender, actor, c.rng, c.events);
        }
        // Sasuke 535163 (sát thương thực theo HP): mô tả ghi không kích hoạt truy kích, liên kích
        if (actor.isAlive() && c.dealt > 0L && skill.multiplier() > 0.0) {
            engine.maybeTriggerPursuits(round, actor, c.kills > 0, crit, c.foes, c.rng, c.events);
            engine.maybeTriggerExtraAttack(round, actor, struck.get(struck.size() - 1), c.foes, c.rng, c.events);
        }
    }

    // ==================== CHẠY SCRIPT ====================

    void run(Cast c, Program program) {
        Branch branch = pick(c, program);
        if (branch == null) return;
        List<Step> steps = merge(branch.steps());
        for (int i = 0; i < steps.size(); ) {
            if (c.actor != null && !c.actor.isAlive()) return;
            Step s = steps.get(i);
            if (isStrike(s)) {
                int j = i + 1;
                while (j < steps.size() && isStrike(steps.get(j)) && steps.get(j).op() == s.op()) j++;
                strike(c, steps.subList(i, j), program.shared());
                i = j;
            } else {
                boolean strikeAhead = steps.subList(i, steps.size()).stream().anyMatch(SkillScriptRunner::isStrike);
                List<CombatUnit> targets = targets(c, s.op());
                if (i == 0 && !strikeAhead && c.actor != null && targets.stream().allMatch(CombatUnit::isAlive)) {
                    targets = CombatEngineService.withExtraTargets(c.actor, targets, c.rng);
                }
                support(c, s, targets, strikeAhead ? c.reactions : c.events);
                i++;
            }
        }
        if (!c.struck) flush(c);
    }

    /**
     * Hai bước hỗ trợ liền nhau cùng nhóm mục tiêu cố định (vd {@code ($37#hồi)($37?buff)}) hiện chung một sự kiện.
     * $49 của Rei: tốc độ và công luôn vào cùng 2 người (report_1086, 1117).
     */
    private static List<Step> merge(List<Step> steps) {
        List<Step> out = new ArrayList<>();
        for (Step s : steps) {
            Step last = out.isEmpty() ? null : out.get(out.size() - 1);
            if (last != null && last.op() == s.op() && (s.op() == 21 || s.op() == 22 || s.op() == 32 || s.op() >= 37 && s.op() <= 41 || s.op() == 49 || s.op() == 51)
                    && !isStrike(s) && !isStrike(last)) {
                List<Node> nodes = new ArrayList<>(last.nodes());
                nodes.addAll(s.nodes());
                out.set(out.size() - 1, new Step(s.op(), nodes));
            } else {
                out.add(s);
            }
        }
        return out;
    }

    /** Đòn đánh chưa kết thúc thì các sự kiện phụ dồn lại, phát sau khi mọi mục tiêu đã hiện sát thương. */
    private void flush(Cast c) {
        if (c.reactions == c.events) return; // buffer của trang bị ghi thẳng vào biên bản
        c.events.addAll(c.reactions);
        c.reactions.clear();
    }

    private Branch pick(Cast c, Program p) {
        if (p.isEmpty()) return null;
        if (p.mode() == '^') {
            return p.branches().get(dead(c).isEmpty() && p.branches().size() > 1 ? 1 : 0);
        }
        if (p.mode() == '~') {
            int total = p.branches().stream().mapToInt(Branch::weight).sum();
            int roll = c.rng.nextInt(Math.max(1, total));
            for (Branch b : p.branches()) {
                roll -= b.weight();
                if (roll < 0) return b;
            }
        }
        return p.branches().get(0);
    }

    private static boolean isStrike(Step s) {
        // $51 / $37... + effect 41 không có trong bảng; effect 41 đứng riêng là sát thương thực (Sasuke, thẻ tiến hóa)
        return s.effects().stream().anyMatch(e -> e.type() == 0 || e.type() == 1 || e.type() == 41);
    }

    // ==================== RA ĐÒN ====================

    private void strike(Cast c, List<Step> group, List<Trigger> shared) {
        c.struck = true;
        List<Trigger> triggers = new ArrayList<>(shared);
        for (Step s : group) for (Trigger t : s.triggers()) if (!triggers.contains(t)) triggers.add(t);
        List<Step> pending = new ArrayList<>(group);
        int op = group.get(0).op();
        int share = shareScope(group.get(0));
        List<CombatUnit> killed = new ArrayList<>();
        int from = c.hits.size();
        while (!pending.isEmpty() && (c.actor == null || c.actor.isAlive())) {
            List<CombatUnit> targets = strikeTargets(c, op, share);
            if (targets.isEmpty()) break;
            // Đòn thêm chỉ phụ thuộc trạng thái trước khi đánh: ấn ký Mikasa đủ tầng, mục tiêu Yhwach không mang ấn ký
            pending.addAll(bonusHits(c, triggers, op, targets.get(0)));
            int used = strikeWave(c, targets, pending, shared, killed, share > 0);
            pending = new ArrayList<>(pending.subList(used, pending.size()));
        }
        afterStrike(c, triggers, op, killed, List.copyOf(c.hits.subList(from, c.hits.size())));
    }

    /** TAB_Effect Type 101 {19, trần, phạm vi}: 0 = không chia, 1 = chia cho mọi địch (Gilgamesh 425023), 2 = cùng hàng dọc (Songoku 51502x). */
    private static int shareScope(Step step) {
        return step.effects().stream().filter(e -> e.type() < 2 && e.param(0) == 101).mapToInt(e -> e.param(1)).findFirst().orElse(0);
    }

    /** Mục tiêu chính của $1 đứng đầu, sau đó tới các địch cùng chịu phần chia. */
    private List<CombatUnit> sharedTargets(Cast c, int op, int share) {
        List<CombatUnit> main = targets(c, op);
        if (main.isEmpty()) return main;
        List<CombatUnit> out = new ArrayList<>(List.of(main.get(0)));
        c.foes.stream().filter(f -> f.isAlive() && f != main.get(0) && (share == 1 || f.getLane() == main.get(0).getLane())).forEach(out::add);
        return out;
    }

    private List<CombatUnit> strikeTargets(Cast c, int op, int share) {
        List<CombatUnit> targets = c.targetOverride != null && c.targetOverride != SkillTargetType.ALL_ALLIES
                ? engine.resolveTargets(c.actor, c.targetOverride, c.allies, c.foes, c.rng)
                : share > 0 ? sharedTargets(c, op, share) : targets(c, op);
        if (c.actor != null) targets = CombatEngineService.withExtraTargets(c.actor, targets, c.rng);
        c.lastTargets = targets;
        return targets;
    }

    /** Đánh hết các nhịp vào từng mục tiêu; đơn mục tiêu gục giữa chừng thì trả số nhịp đã dùng để đổi mục tiêu. */
    private int strikeWave(Cast c, List<CombatUnit> targets, List<Step> beats, List<Trigger> shared, List<CombatUnit> killed,
                           boolean equalShare) {
        long alive = targets.stream().filter(CombatUnit::isAlive).count();
        int used = beats.size();
        applySureHit(c, beats, shared);
        List<CombatUnit> dodged = new ArrayList<>();
        // Biên bản gốc (report_1065, 1068, 1061): đòn chia tính một lần trên mục tiêu chính, mọi địch chịu chung con số và chung bạo kích
        DamageResult common = null;
        for (CombatUnit target : targets) {
            if (!target.isAlive() || (c.actor != null && !c.actor.isAlive())) continue;
            if (c.actor != null && engine.checkDodge(c.round, c.actor, target, c.rng, c.reactions)) {
                dodged.add(target);
                continue;
            }
            c.applied = new ArrayList<>();
            c.blocked = false;
            c.buffBlocked = false;
            long total = 0L;
            long hp = 0L;
            DamageResult shown = null;
            List<Long> parts = new ArrayList<>();
            int recipients = 1;
            int beat = 0;
            for (; beat < beats.size() && target.isAlive() && (c.actor == null || c.actor.isAlive()); beat++) {
                Step step = beats.get(beat);
                List<Trigger> triggers = new ArrayList<>(shared);
                triggers.addAll(step.triggers());
                List<Layer> temporary = new ArrayList<>();
                for (Trigger t : triggers) if (isBeforeHit(t)) fire(c, t, target, temporary);
                for (Node n : step.nodes()) if (n.kind() == NodeKind.BUFFER) applyBuffer(c, n.buffer(), target, true, null);
                DamageResult hit;
                if (common != null) {
                    hit = common;
                    c.actor.noteHit(target, hit.damage(), hit.crit());
                    target.setLastAttacker(c.actor);
                    HeroPassiveEngine.onAttacked(target);
                } else {
                    hit = damage(c, step.effects(), target, alive);
                    if (equalShare && c.actor != null) common = hit;
                }
                DamageApplication d = engine.applyDirectDamage(c.round, c.actor, target, hit.damage(), hit.crit(), c.rng, c.reactions,
                        c.actor != null, true, isTrue(step.effects()));
                target.layers().removeIf(l -> l.def != null && l.def.endsAfterHit());
                double drain = 0.0;
                for (Layer l : temporary) {
                    drain += l.stats.getOrDefault(Stat.LIFE_STEAL, 0.0);
                    c.actor.removeLayer(l);
                }
                if (drain > 0.0) heal(c, c.actor, d.totalHpDamage() * drain, c.reactions, " hút sát thương hồi ");
                for (Trigger t : triggers) if (t.on(41) && target.isAlive()) fire(c, t, target, null);
                total += d.primaryDamage();
                hp += d.primaryHpDamage();
                c.dealt += d.totalHpDamage();
                c.kills += d.secondaryKills();
                recipients = Math.max(recipients, d.recipients().size());
                for (CombatEngineService.DamageRecipient r : d.recipients()) {
                    if (!r.primary() && r.unit().isAlive()) c.counterDefenders.add(r.unit());
                }
                parts.add(d.primaryDamage());
                shown = shown == null ? hit : new DamageResult(hit.damage(), shown.crit() || hit.crit(), hit.counter());
            }
            if (shown == null) continue;
            if (!target.isAlive() && targets.size() == 1) used = beat;
            if (c.detonate && target.isAlive() && target.getCurseStackCount() > 0 && !c.detonations.containsKey(target)) {
                c.detonations.put(target, target.takeAllCurses());
            }
            StatusEffectType first = c.applied.stream().filter(java.util.Objects::nonNull).findFirst().orElse(null);
            String names = c.applied.stream().filter(java.util.Objects::nonNull).distinct().map(StatusEffectType::getDisplayName)
                    .collect(java.util.stream.Collectors.joining(", "));
            c.emitter.emit(target, BattleEventType.ACTIVE_SKILL, total, first, shown.crit(), shown.counter(),
                    " vào " + target.getTemplate().name() + " gây " + total + " ST" + (recipients > 1 ? " (đã chia sẻ sát thương)" : "")
                            + (parts.size() > 1 ? " (" + parts.size() + " hit)" : "") + (shown.crit() ? " [BẠO KÍCH!]" : "")
                            + (names.isEmpty() ? "" : " (+" + names + ")") + (c.blocked ? " [Miễn Nhiễm!]" : "")
                            + (c.buffBlocked ? BUFF_BLOCKED : ""),
                    parts.size() > 1 ? parts : List.of(), c.events);
            c.hits.add(new Hit(target, shown, total, hp));
            if (!target.isAlive()) killed.add(target);
        }
        if (c.actor != null && !dodged.isEmpty() && c.hits.isEmpty()) {
            // Mọi mục tiêu đều né: vẫn phải có lượt ra chiêu để diễn hoạt, nếu không màn hình chỉ hiện chữ né
            for (CombatUnit t : dodged) {
                c.emitter.emit(t, BattleEventType.ACTIVE_SKILL, 0L, null, false, false,
                        " vào " + t.getTemplate().name() + " nhưng bị né", List.of(), c.events);
            }
        }
        return used;
    }

    /** Buff chính xác "nhất định trúng" (TAB_Effect[108200], +200%) phải có trước lúc xét né của mục tiêu đầu tiên. */
    private void applySureHit(Cast c, List<Step> beats, List<Trigger> shared) {
        if (c.actor == null) return;
        List<Trigger> triggers = new ArrayList<>(shared);
        for (Step s : beats) triggers.addAll(s.triggers());
        for (Trigger t : triggers) {
            if (!t.on(2) || t.target() != 2 || t.cond() != 0 || t.odds() < 1.0) continue;
            for (Branch b : t.script().branches()) for (Step s : b.steps()) for (Node n : s.nodes()) {
                if (n.kind() == NodeKind.BUFFER && n.buffer().effect(31) != null) applyBuffer(c, n.buffer(), c.actor, true, null);
            }
        }
        c.applied = new ArrayList<>();
    }

    private static boolean isTrue(List<Effect> effects) { return effects.stream().allMatch(e -> e.type() == 41); }

    private DamageResult damage(Cast c, List<Effect> effects, CombatUnit target, long aliveTargets) {
        double mult = 0.0;
        double flat = 0.0;
        for (Effect e : effects) {
            if (e.type() == 0 || e.type() == 1) {
                double m = e.pct();
                if (e.cap().length > 3 && e.cap()[0] == 2 && e.cap()[2] == 0) {
                    // Sesshomaru: tỉ lệ HP đã mất của mục tiêu × phần vạn trong u_ParamVal2
                    m = (1.0 - (double) target.getCurrentHp() / Math.max(1L, target.getMaxHp())) * e.cap()[3] / 10000.0;
                } else if (e.capAtk() > 0.0) {
                    // "Tổng N% chia cho các mục tiêu, mỗi mục tiêu không quá M%"
                    m = Math.min(e.capAtk(), m / Math.max(1L, aliveTargets));
                }
                mult += m;
            } else if (e.type() == 41) {
                flat += ScriptBuffs.amount(e, c.source, target);
                // "Tiêu diệt" (boss Saitama, TAB_Effect[1008030] = 120% HP tối đa): khiên không đỡ được
                if (e.owner() == 2 && e.pct() >= 1.0) flat += target.getShield();
            }
        }
        double coef = c.coefficient * c.scale * (1.0 + target.getStat(Stat.COEF_TAKEN));
        if (c.actor == null) {
            double raw = mult > 0.0 ? CombatEngineService.computeDuelDamage(c.source.atk() * mult * coef, target) : 0.0;
            return new DamageResult(Math.max(1L, Math.round(raw + flat * c.scale * target.getDamageTakenMultiplier())), false, false);
        }
        if (mult <= 0.0) {
            c.actor.noteHit(target, Math.round(flat * coef), false);
            target.setLastAttacker(c.actor);
            return new DamageResult(Math.max(1L, Math.round(flat * coef)), false, false);
        }
        DamageResult r = engine.computeDamage(c.actor, target,
                mult * coef * StatCalculatorService.getSkillLevelMultiplier(c.actor.getSkillLevel()), false, c.rng);
        return flat <= 0.0 ? r : new DamageResult(r.damage() + Math.round(flat * coef), r.crit(), r.counter());
    }

    /** Trigger chạy trước khi tính sát thương của một mục tiêu. */
    private static boolean isBeforeHit(Trigger t) {
        // Shana 225151: {4,2,0,20} + điều kiện HP mục tiêu, mô tả là tăng ST lên chính mục tiêu đó
        return t.on(2) || t.on(4) && t.cond() == 8 && t.target() == 2;
    }

    /** Trigger {4,...} tự thêm một đòn cùng đích: Mikasa đủ 3 / 6 tầng ấn ký, Yhwach khi mục tiêu không mang ấn ký. */
    private static boolean isBonusHit(Trigger t, int op) {
        return t.on(4) && t.target() == 0 && (t.cond() == 13 || t.cond() == 10) && t.script().branches().size() == 1
                && t.script().branches().get(0).steps().stream().allMatch(s -> s.op() == op && isStrike(s));
    }

    private List<Step> bonusHits(Cast c, List<Trigger> triggers, int op, CombatUnit target) {
        List<Step> out = new ArrayList<>();
        for (Trigger t : triggers) {
            if (isBonusHit(t, op) && c.firedOnce.add(t) && holds(c, t, target)) {
                out.addAll(t.script().branches().get(0).steps());
            }
        }
        return out;
    }

    private void afterStrike(Cast c, List<Trigger> triggers, int op, List<CombatUnit> killed, List<Hit> hits) {
        CombatUnit actor = c.actor;
        if (actor != null) {
            for (Hit h : hits) {
                if (actor.isAlive()) engine.maybeTriggerSoulSever(c.round, actor, h.target(), c.rng, c.reactions);
                engine.maybeTriggerAidReviveBan(c.round, actor, h.target(), h.result().crit(), c.rng, c.reactions);
            }
        }
        // Cấm hồi sinh khi hạ gục phải có hiệu lực trước lúc xét hồi sinh
        for (Trigger t : triggers) {
            if (t.on(7) && t.target() == 1) for (CombatUnit k : killed) if (!k.isAlive()) fire(c, t, k, null);
        }
        if (!killed.isEmpty()) c.kills += engine.resolveBatchDefeats(c.round, killed, c.rng, c.events, c.reactions);
        for (Map.Entry<CombatUnit, List<CombatUnit.CurseStack>> e : c.detonations.entrySet()) {
            if (engine.burstCurses(c.round, e.getKey(), e.getValue(), true, c.rng, c.reactions)) c.kills++;
        }
        c.detonations.clear();
        for (Hit h : hits) {
            if (!h.target().isAlive()) continue;
            if (actor != null && actor.isAlive()) {
                c.counterDefenders.add(h.target());
                engine.applyOnHitTalents(c.round, actor, h.target(), h.damage(), c.rng, c.reactions);
                engine.burstTreasure(c.round, actor, h.target(), h.result().crit(), c.rng, c.reactions);
                engine.applyTransformOnHitEffects(c.round, actor, h.target(), h.result().crit(), c.rng, c.reactions);
            }
            engine.maybeTriggerHpThresholdTransform(c.round, h.target(), c.reactions);
        }
        flush(c);
        if (actor != null && !actor.isAlive()) return;
        boolean anyDead = killed.stream().anyMatch(k -> !k.isAlive());
        for (Trigger t : triggers) {
            if (t.on(7) && t.target() != 1 && anyDead && c.firedOnce.add(t)) {
                if (t.target() == 0) followUp(c, t);
                else fire(c, t, actor, null);
            }
        }
        for (Trigger t : triggers) {
            if (!t.on(4) || isBeforeHit(t) || isBonusHit(t, op)) continue;
            boolean each = t.event().length > 3 && t.event()[3] == 20 && t.target() == 1;
            if (each) {
                for (Hit h : hits) if (h.target().isAlive()) fire(c, t, h.target(), null);
            } else if (c.firedOnce.add(t)) {
                fire(c, t, hits.isEmpty() ? null : hits.get(0).target(), null);
            }
        }
        splash(c);
        flush(c);
    }

    /** Levi / Hades: hạ gục mục tiêu thì truy kích thêm một đòn, tối đa một lần. */
    private void followUp(Cast c, Trigger t) {
        for (Step s : t.script().branches().get(0).steps()) {
            for (Effect e : s.effects()) {
                CombatUnit next = targets(c, s.op()).stream().filter(CombatUnit::isAlive).findFirst().orElse(null);
                if (next == null || c.actor == null || !c.actor.isAlive()) return;
                engine.extraHit(c.round, c.actor, next, "Truy Kích", "[Truy kích]", e.pct() * c.scale / Math.max(0.01, c.actor.getRecastScale()),
                        c.foes, c.rng, c.events);
            }
        }
    }

    /** TAB_Effect Type 103 {n, %}: nhịp cuối lan sang n mục tiêu khác. */
    private void splash(Cast c) {
        if (c.actor == null || c.hits.isEmpty()) return;
        for (Layer l : List.copyOf(c.actor.layers())) {
            Effect e = l.def == null ? null : l.def.effect(103);
            if (e == null) continue;
            c.actor.removeLayer(l);
            CombatUnit main = c.hits.get(c.hits.size() - 1).target();
            long amount = Math.round(c.actor.averageCastDamage() * e.param(1) / 100.0);
            List<CombatUnit> others = c.foes.stream().filter(f -> f.isAlive() && f != main)
                    .sorted(Comparator.comparingInt((CombatUnit f) -> Math.abs(f.getColumn() - main.getColumn()) + Math.abs(f.getLane() - main.getLane())))
                    .limit(e.param(0)).toList();
            for (CombatUnit f : others) {
                if (amount > 0L && c.actor.isAlive()) {
                    engine.fixedReactionHit(c.round, c.actor, f, amount, "Trảm Lan", null, "💥 Sát thương lan", c.rng, c.reactions);
                }
            }
        }
    }

    // ==================== HỖ TRỢ ====================

    private void support(Cast c, Step step, List<CombatUnit> targets, List<BattleEventDto> out) {
        c.lastTargets = targets;
        List<Trigger> triggers = step.triggers();
        List<CombatUnit> reviving = new ArrayList<>();
        for (CombatUnit target : targets) {
            boolean revives = step.effects().stream().anyMatch(e -> e.type() == 96);
            if (!target.isAlive() && !revives) continue;
            c.applied = new ArrayList<>();
            c.blocked = false;
            c.buffBlocked = false;
            c.supported.add(target);
            BattleEventType kind = BattleEventType.BUFF;
            long amount = 0L;
            StringBuilder msg = new StringBuilder(" cho ").append(target.getTemplate().name());
            for (Node n : step.nodes()) {
                if (n.kind() == NodeKind.TRIGGER) continue;
                if (n.kind() == NodeKind.BUFFER) {
                    applyBuffer(c, n.buffer(), target, true, null);
                    continue;
                }
                Effect e = n.effect();
                switch (e.type()) {
                    case 2 -> {
                        for (Trigger t : triggers) if (t.on(21) && t.target() == 1) fire(c, t, target, null);
                        long healed = healRaw(c, target, healAmount(c, e, target));
                        kind = BattleEventType.HEAL;
                        amount += healed;
                        msg.append(target.hasStatus(StatusEffectType.HEAL_BLOCK) ? " [Cấm Trị Liệu!]" : " hồi " + healed + " HP");
                        target.layers().removeIf(l -> l.def != null && l.show == null && l.def.endsAfterAction() && target != c.actor);
                        for (Trigger t : triggers) if (t.on(27)) fire(c, t, target, null);
                    }
                    case 96 -> {
                        long hp = revive(c, target, e);
                        kind = BattleEventType.HEAL;
                        amount += hp;
                        msg.append(" hồi sinh với ").append(hp).append(" HP");
                        reviving.add(target);
                    }
                    default -> instant(c, e, target, triggers, msg);
                }
            }
            StatusEffectType first = c.applied.stream().filter(java.util.Objects::nonNull).findFirst().orElse(null);
            if (kind == BattleEventType.BUFF && amount == 0L && first == StatusEffectType.SHIELD) amount = target.getShield();
            for (StatusEffectType a : new LinkedHashSet<>(c.applied)) if (a != null) msg.append(" (+").append(a.getDisplayName()).append(')');
            if (c.blocked) msg.append(" [Miễn Nhiễm!]");
            if (c.buffBlocked) msg.append(BUFF_BLOCKED);
            // Buffer theo dõi ẩn (Madoka 445081) không có gì để hiện
            if (kind != BattleEventType.BUFF || !step.effects().isEmpty() || first != null || c.blocked || c.buffBlocked) {
                c.emitter.emit(target, kind, amount, first, false, false, msg.toString(), List.of(), out);
            }
        }
        for (CombatUnit u : reviving) {
            engine.startReviveAuras(c.round, u, c.reactions);
            engine.triggerGojoSixEyesChaseOnRevive(c.round, u, c.rng, c.reactions);
        }
        if (!reviving.isEmpty()) {
            // Orihime: hồi sinh thành công thì hồi sinh tiếp một đồng đội với lượng HP trong bảng
            for (Trigger t : triggers) if (t.on(21) && t.target() == 0) fire(c, t, reviving.get(0), null);
        }
    }

    private double healAmount(Cast c, Effect e, CombatUnit target) {
        double base = e.attr() == 0 ? c.dealt * e.pct() : ScriptBuffs.amount(e, c.source, target)
                * (c.actor == null ? 1.0 : StatCalculatorService.getSkillLevelMultiplier(c.actor.getSkillLevel()));
        double critMult = 1.0;
        if (c.actor != null && c.rng.nextDouble() < c.actor.getStat(Stat.HEAL_CRIT)) {
            critMult = Math.max(1.5, c.actor.getStat(Stat.HEAL_CRIT_DMG));
        }
        return base * ScriptBuffs.healFactor(c.source) * critMult * c.scale;
    }

    private long healRaw(Cast c, CombatUnit target, double amount) {
        boolean blocked = target.hasStatus(StatusEffectType.HEAL_BLOCK);
        long wanted = Math.round(amount);
        long healed = wanted > 0L ? target.heal(wanted) : 0L;
        c.healed |= wanted > 0L;
        if (c.actor != null && !blocked) TreasureSuitKit.onHeal(c.round, c.actor, target, wanted, c.rng, c.reactions);
        if (c.actor != null && wanted > 0L && c.actor.aidLevel(1407) > 0) target.cleanseRandomDebuffs(c.actor.aidLevel(1407), c.rng); // Thiên Sứ Mưa
        return healed;
    }

    private void heal(Cast c, CombatUnit target, double amount, List<BattleEventDto> out, String verb) {
        if (target == null || !target.isAlive() || amount < 1.0) return;
        long healed = healRaw(c, target, amount);
        if (healed > 0L) {
            c.emitter.emit(target, BattleEventType.HEAL, healed, null, false, false,
                    verb + healed + " HP cho " + target.getTemplate().name(), List.of(), out);
        }
    }

    private long revive(Cast c, CombatUnit target, Effect e) {
        c.healed = true;
        // ParamOper 4 (Rimuru 63501510): tối thiểu bằng % HP tối đa của người được hồi sinh
        double floor = e.cap().length > 3 && e.cap()[0] == 2 ? target.getMaxHp() * e.cap()[3] / 10000.0 : 1.0;
        return target.revive(Math.max(1L, Math.round(Math.max(floor, healAmount(c, e, target)))));
    }

    /** Effect tức thời ngoài sát thương / hồi HP: thanh tẩy, xóa buff, gỡ buffer theo loại, trảm sát. */
    private void instant(Cast c, Effect e, CombatUnit target, List<Trigger> triggers, StringBuilder msg) {
        switch (e.type()) {
            case 53 -> {
                int n = e.param(0) >= 99 || e.param(0) <= 0 ? 99 : e.param(0);
                int removed = target.cleanseDebuffs(n).size();
                if (msg != null && removed > 0) msg.append(" (Thanh Tẩy ").append(removed).append(" hiệu ứng xấu)");
                for (Trigger t : triggers) if (t.on(22)) fire(c, t, target, null);
            }
            case 54 -> {
                int n = e.param(0) >= 99 || e.param(0) <= 0 ? 99 : e.param(0);
                List<StatusEffectType> removed = target.dispelBuffs(n);
                if (msg != null && !removed.isEmpty()) msg.append(" [Giải Buff]");
                for (Trigger t : triggers) {
                    if (t.on(13)) for (int i = 0; i < removed.size() && target.isAlive(); i++) fire(c, t, target, null);
                }
            }
            case 52 -> {
                for (int i = 1; i < e.params().length; i++) {
                    int type = e.params()[i];
                    if (type == 48) {
                        // Kích nổ chỉ tính lời nguyền có từ trước đòn này
                        c.detonate = true;
                    } else {
                        target.removeType(type == 11512412 ? 75 : type);
                    }
                }
            }
            case 107 -> {
                double amount = Math.min(target.getMaxHp() * e.pct(), c.source.atk() * e.capAtk());
                if (c.actor != null && target.isAlive()) {
                    target.setLastAttacker(c.actor);
                    target.applyDamage(Math.max(1L, Math.round(amount)), true);
                    c.reactions.add(CombatEngineService.strikeEvent(c.round, c.actor, target, "Trảm Sát", Math.round(amount),
                            "🗡️ Trảm sát " + target.getTemplate().name() + " (" + Math.round(amount) + " ST)"));
                }
            }
            default -> { }
        }
    }

    // ==================== BUFFER CÓ TRIGGER TRÊN NGƯỜI ĐÁNH ====================

    /** Trigger {2} của buffer đang mang, chạy ngay trước khi tính một đòn bất kỳ của người mang. */
    void beforeHit(CombatUnit actor, CombatUnit target, Random rng) {
        List<Layer> carried = List.copyOf(actor.layers());
        for (Layer l : carried) {
            if (l.def == null || l.def.triggers().isEmpty()) continue;
            for (Trigger t : l.def.triggers()) {
                if (t.on(2) && t.target() != 0 && !addsDamage(t)) fire(quiet(actor, rng), t, target, null);
            }
        }
    }

    /** Hết hiệu lực các buffer "chỉ đòn này" trên mục tiêu; trả về sát thương kèm theo %HP của trigger {41,1}. */
    long afterHit(CombatUnit actor, CombatUnit target, Random rng) {
        target.layers().removeIf(l -> l.def != null && l.def.endsAfterHit());
        if (actor.layers().isEmpty()) return 0L;
        double extra = 0.0;
        for (Layer l : actor.layers()) {
            if (l.def == null) continue;
            for (Trigger t : l.def.triggers()) {
                boolean onHit = t.on(41) && actor.getAttackKind() != CombatUnit.AttackKind.NONE;
                if (!(onHit || t.on(2)) || t.target() != 1 || !addsDamage(t)) continue;
                Cast c = quiet(actor, rng);
                if (!holds(c, t, target) || !roll(c, chance(c, t, target))) continue;
                for (Branch b : t.script().branches()) for (Step s : b.steps()) for (Effect e : s.effects()) {
                    if (e.type() == 41) extra += ScriptBuffs.amount(e, Source.of(actor), target);
                }
            }
        }
        return Math.round(extra * actor.getRecastScale());
    }

    // ==================== THẺ TAROT, MÁY DẪN LỰC, THẾ THÂN ====================

    /** Đầu hiệp: gắn buffer nền của trang bị ở lần đầu ra sân, rồi chạy trigger {12}. Buff chỉ cập nhật HUD, hồi HP mới có sự kiện. */
    void roundStart(int round, List<CombatUnit> team, List<CombatUnit> foes, Random rng, List<BattleEventDto> events) {
        for (CombatUnit u : List.copyOf(team)) {
            if (!u.isAlive() || u.battleSkills().isEmpty()) continue;
            Cast c = carried(round, u, team, foes, rng, events);
            if (u.markBattleSkillsOpened()) {
                for (int id : u.battleSkills()) {
                    CombatScript.Skill skill = CombatScript.skill(id);
                    if (skill != null) run(c, CombatScript.program(skill.script()));
                }
            }
            fireCarried(c, 12, u);
        }
    }

    /** Sau một đòn chủ động: trigger bạo kích của thẻ tarot {4,k,1,1}; Thế Thân đánh thêm sau đánh thường {42,nhóm}. */
    void afterAttack(int round, CombatUnit actor, CombatUnit.AttackKind kind, List<CombatUnit> foes, Random rng, List<BattleEventDto> events) {
        if (!actor.isAlive() || actor.battleSkills().isEmpty()) return;
        Cast c = carried(round, actor, actor.getTeam(), foes, rng, events);
        if (actor.lastAttackCrit()) {
            for (Layer l : List.copyOf(actor.layers())) {
                if (l.def == null) continue;
                for (Trigger t : l.def.triggers()) {
                    if (t.on(4) && t.event().length > 2 && t.event()[2] == 1 && (t.event()[1] == 2) == actor.isMagicDamage()) fire(c, t, actor, null);
                }
            }
        }
        if (kind == CombatUnit.AttackKind.BASIC && !actor.hasStatus(StatusEffectType.SEAL)) {
            fireCarried(c, 42, actor);
            actor.layers().removeIf(l -> l.def != null && l.def.endsAfterAction());
        }
    }

    /** Máy Dẫn Lực {44,2,3}: sau khi hành động ở hiệp 2, hồi 3 lượt. */
    void afterTurn(int round, CombatUnit actor, List<CombatUnit> foes, Random rng, List<BattleEventDto> events) {
        if (!actor.isAlive() || actor.battleSkills().isEmpty()) return;
        fireCarried(carried(round, actor, actor.getTeam(), foes, rng, events), 44, actor);
        actor.layers().removeIf(l -> l.def != null && l.def.endsAfterAction());
    }

    private void fireCarried(Cast c, int event, CombatUnit unit) {
        Set<Layer> done = new HashSet<>();
        // Buffer vừa gắn có thể mang trigger cùng loại (Thế Thân 415120, 435130)
        for (boolean again = true; again; ) {
            again = false;
            for (Layer l : List.copyOf(unit.layers())) {
                if (l.def == null || !done.add(l)) continue;
                for (Trigger t : l.def.triggers()) {
                    if (!t.on(event) || !unit.isAlive()) continue;
                    if (event == 44 && (c.round < t.event()[1] || (c.round - t.event()[1]) % t.event()[2] != 0)) continue;
                    c.label = event == 12 ? "Thẻ Tarot" : event == 44 ? "Máy Dẫn Lực" : "Thế Thân";
                    fire(c, t, unit, null);
                    again = true;
                }
            }
        }
    }

    private Cast carried(int round, CombatUnit u, List<CombatUnit> team, List<CombatUnit> foes, Random rng, List<BattleEventDto> events) {
        Cast[] self = new Cast[1];
        Cast c = new Cast(round, Source.of(u), team, foes, rng, events, 1.0, (target, kind, amount, applied, crit, counter, msg, hits, out) -> {
            if (kind != BattleEventType.HEAL || amount <= 0L) return;
            events.add(new BattleEventDto(round, BattleEventType.HEAL, u.getUnitId(), target.getUnitId(), self[0].label, amount,
                    target.getShield(), target.getCurrentHp(), u.getSkill1Cd(), u.getSkill2Cd(), false, false, null,
                    target.activeStatusList(), u.activeStatusList(),
                    "💚 [" + self[0].label + "] hồi " + amount + " HP cho " + target.getTemplate().name()));
        });
        self[0] = c;
        c.reactions = events;
        return c;
    }

    /** Đòn của Thế Thân / Máy Dẫn Lực: tính như đòn của tướng nhưng không kéo theo phản kích, truy kích. */
    private void carriedStrike(Cast c, Step step) {
        CombatUnit actor = c.actor;
        List<CombatUnit> targets = targets(c, step.op());
        actor.endAttack();
        long dealt = 0L;
        for (CombatUnit t : targets) {
            if (!t.isAlive() || !actor.isAlive()) continue;
            for (Node n : step.nodes()) if (n.kind() == NodeKind.BUFFER) applyBuffer(c, n.buffer(), t, true, null);
            DamageResult hit = damage(c, step.effects(), t, targets.size());
            List<BattleEventDto> shared = new ArrayList<>(); // phần chia, phản ứng của người gánh: ghi ngay sau đòn gốc
            DamageApplication d = engine.applyDirectDamage(c.round, actor, t, hit.damage(), hit.crit(), c.rng, shared, false, true, isTrue(step.effects()));
            dealt += d.totalHpDamage();
            c.events.add(CombatEngineService.strikeEvent(c.round, actor, t, c.label, d.primaryDamage(),
                    "✴️ [" + c.label + "] của " + actor.getTemplate().name() + " gây " + d.primaryDamage() + " ST lên " + t.getTemplate().name()));
            c.events.addAll(shared);
            if (!t.isAlive()) engine.handleUnitDefeated(c.round, t, c.rng, c.events);
            else engine.maybeTriggerHpThresholdTransform(c.round, t, c.events);
        }
        engine.maybeTriggerLifeSteal(c.round, actor, dealt, c.events);
    }

    /** Thẻ Duel Disk, Tiếp Ứng, Linh Sủng: nguồn không phải tướng, tỉ lệ tính theo chỉ số của chính nguồn. */
    void castExternal(int round, Source source, String script, List<CombatUnit> allies, List<CombatUnit> foes, Random rng,
                      List<BattleEventDto> events, Emitter emitter) {
        Cast c = new Cast(round, source, allies, foes, rng, events, 1.0, emitter);
        Program program = CombatScript.program(script);
        int before = events.size();
        run(c, program);
        if (events.size() == before && !program.branches().isEmpty()) {
            // Không có gì để xóa hoặc bị miễn nhiễm: vẫn hiện lượt xuất chiêu
            targets(c, program.branches().get(0).steps().get(0).op()).stream().filter(CombatUnit::isAlive).findFirst()
                    .ifPresent(t -> emitter.emit(t, BattleEventType.BUFF, 0L, null, false, false,
                            " không gây thêm hiệu quả nào", null, events));
        }
    }

    /** Nội tại gắn bằng buffer theo dõi ẩn: chạy các trigger {12} (đầu hiệp) của nó, vd Naruto {@code $32?51518230}. */
    void roundStartPassive(int round, CombatUnit owner, String script, List<CombatUnit> allies, List<CombatUnit> foes, Random rng,
                           List<BattleEventDto> events, Emitter emitter) {
        Cast c = new Cast(round, Source.of(owner), allies, foes, rng, events, 1.0, emitter);
        for (Branch b : CombatScript.program(script).branches()) for (Step s : b.steps()) for (Node n : s.nodes()) {
            if (n.kind() != NodeKind.BUFFER) continue;
            for (Trigger t : n.buffer().triggers()) if (t.on(12)) fire(c, t, null, null);
        }
        flush(c);
    }

    /** Lượng HP {Bảo hộ} giữ lại khi tử vong, 0 nếu không mang (TAB_Buffer 1235110, trigger {1,1}). */
    static long protectedHp(CombatUnit unit) {
        for (Layer l : unit.layers()) {
            if (l.show != StatusEffectType.PROTECT) continue;
            for (Trigger t : l.def.triggers()) for (Branch b : t.script().branches()) for (Step s : b.steps()) {
                for (Effect e : s.effects()) if (e.type() == 96) return Math.max(1L, Math.round(unit.getMaxHp() * e.pct()));
            }
        }
        return 0L;
    }

    /** Trigger {16}: đồng đội tử vong (Madoka 445081 xét người đó có mang {Ấn Ký Linh Hồn} hay không). */
    void onAllyDeath(int round, CombatUnit dead, Random rng, List<BattleEventDto> out) {
        for (CombatUnit u : dead.getTeam()) {
            if (u == dead || !u.isAlive()) continue;
            for (Layer l : List.copyOf(u.layers())) {
                if (l.def == null) continue;
                for (Trigger t : l.def.triggers()) {
                    if (!t.on(16) || t.cond() == 2 && !dead.carriesType(t.condArgs()[0])) continue;
                    Cast c = new Cast(round, Source.of(u), u.getTeam(), u.getOpponents(), rng, out, 1.0, quiet(u, rng).emitter);
                    for (Branch b : t.script().branches()) for (Step s : b.steps()) support(c, s, targets(c, s.op()), out);
                    out.add(CombatEngineService.curseEvent(round, u, u, "Ấn Ký Linh Hồn", StatusEffectType.HEAL_OUT_UP,
                            "💠 " + u.getTemplate().name() + " tăng hiệu quả trị liệu"));
                }
            }
        }
    }

    private static boolean addsDamage(Trigger t) {
        return t.script().branches().stream().flatMap(b -> b.steps().stream()).flatMap(s -> s.effects().stream()).anyMatch(e -> e.type() == 41);
    }

    private Cast quiet(CombatUnit actor, Random rng) {
        return new Cast(0, Source.of(actor), actor.getTeam(), actor.getOpponents(), rng, new ArrayList<>(), 1.0,
                (target, kind, amount, applied, crit, counter, msg, hits, out) -> { });
    }

    // ==================== TRIGGER ====================

    private boolean holds(Cast c, Trigger t, CombatUnit target) {
        int[] a = t.condArgs();
        return switch (t.cond()) {
            case 0 -> true;
            case 1 -> target != null && target.carriesType(a[0]);
            case 2 -> c.actor != null && c.actor.carriesType(a[0]);
            case 3 -> target != null && role(a[0]) == target.getTemplate().role();
            case 7 -> c.source.spd() > 0 && target != null
                    && (a[1] == 0) == (target.getEffectiveSpd() < c.source.spd());
            case 8 -> target != null && hpHolds(target, a);
            case 9 -> c.actor != null && hpHolds(c.actor, a);
            case 10 -> target != null && !target.carriesType(a[0]);
            case 11 -> c.actor != null && !c.actor.carriesType(a[0]);
            case 13 -> c.actor != null && c.actor.stacksOf(a[0] == 11512412 ? 75 : a[0]) >= a[1];
            case 16 -> target != null && target.cleansableStacks() >= a[1];
            default -> false;
        };
    }

    private static boolean hpHolds(CombatUnit u, int[] a) {
        double pct = 100.0 * u.getCurrentHp() / Math.max(1L, u.getMaxHp());
        return a[1] == 1 ? pct < a[0] : pct > a[0];
    }

    private static HeroRole role(int code) {
        return switch (code) {
            case 1 -> HeroRole.DPS;
            case 2 -> HeroRole.CONTROL;
            case 3 -> HeroRole.TANK;
            default -> HeroRole.SUPPORT;
        };
    }

    /** Tỉ lệ: chỉ OddsType 1 chịu Khống Chế / Kháng Khống Chế; lần Liên Phát còn một nửa. */
    private double chance(Cast c, Trigger t, CombatUnit target) {
        double odds = t.odds();
        if (odds <= 0.0) return 0.0;
        boolean harmful = target != null && c.allies.stream().noneMatch(a -> a == target);
        if (harmful) {
            if (odds < 1.0) odds += c.debuffBonus;
            if (c.actor != null && inflicts(t, 21)) odds += HeroPassiveEngine.bleedChanceBonus(c.actor);
        }
        if (t.control() && target != c.actor) {
            odds += (c.actor == null ? 0.0 : c.actor.getEffectiveEffectHit()) - (target == null ? 0.0 : target.getEffectiveEffectResist());
        }
        return harmful ? Math.min(1.0, odds) * c.scale : odds;
    }

    private static boolean inflicts(Trigger t, int type) {
        return t.script().branches().stream().flatMap(b -> b.steps().stream()).flatMap(s -> s.nodes().stream())
                .anyMatch(n -> n.kind() == NodeKind.BUFFER && n.buffer().type() == type);
    }

    /**
     * @param temporary gom các lớp buff tự thân có điều kiện theo mục tiêu: chỉ có tác dụng với đòn đang đánh. null = giữ như bảng
     */
    private void fire(Cast c, Trigger t, CombatUnit target, List<Layer> temporary) {
        if (!holds(c, t, target)) return;
        if (t.target() == 0) {
            // Script tự chọn đích: một lần mỗi lần thi triển
            if (t.on(2) && !c.firedOnce.add(t)) return;
            for (Step s : t.script().branches().stream().flatMap(b -> b.steps().stream()).toList()) {
                if (c.label != null && isStrike(s)) {
                    if (roll(c, t.odds())) carriedStrike(c, s);
                    continue;
                }
                List<CombatUnit> targets = targets(c, s.op());
                List<CombatUnit> lucky = new ArrayList<>();
                for (CombatUnit u : targets) if (roll(c, chance(c, t, u))) lucky.add(u);
                List<CombatUnit> keep = c.lastTargets;
                List<StatusEffectType> applied = c.applied;
                support(c, s, lucky, c.reactions);
                c.applied = applied;
                c.lastTargets = keep;
            }
            return;
        }
        CombatUnit holder = t.target() == 2 ? c.actor : target;
        if (t.target() == 2 && holder != null && holder.getCastEffect() != null && holder.getCastEffect().noSelfStun && inflicts(t, 22)) return;
        if (holder == null || !roll(c, chance(c, t, holder))) return;
        for (Step s : t.script().branches().stream().flatMap(b -> b.steps().stream()).toList()) {
            for (Node n : s.nodes()) {
                if (n.kind() == NodeKind.BUFFER) {
                    applyBuffer(c, n.buffer(), holder, holder == target, t.cond() != 0 && t.target() == 2 ? temporary : null);
                } else if (n.kind() == NodeKind.EFFECT) {
                    Effect e = n.effect();
                    if (e.type() == 2) heal(c, holder, healAmount(c, e, holder), c.reactions, " hồi ");
                    else if (e.type() == 41 || e.type() == 0 || e.type() == 1) extraDamage(c, e, holder);
                    else instant(c, e, holder, List.of(), null);
                }
            }
        }
    }

    private static boolean roll(Cast c, double chance) { return chance >= 1.0 || c.rng.nextDouble() < chance; }

    /** Phần sát thương kèm thêm theo % HP: đánh thẳng, không bạo kích. */
    private void extraDamage(Cast c, Effect e, CombatUnit target) {
        long amount = Math.max(1L, Math.round(ScriptBuffs.amount(e, c.source, target) * c.scale * target.getDamageTakenMultiplier()));
        List<BattleEventDto> shared = new ArrayList<>();
        DamageApplication d = engine.applyDirectDamage(c.round, c.actor, target, amount, false, c.rng, shared, false, true, true);
        c.dealt += d.totalHpDamage();
        c.kills += d.secondaryKills();
        if (c.actor != null) {
            c.reactions.add(CombatEngineService.strikeEvent(c.round, c.actor, target, "Sát Thương Kèm Thêm", d.primaryDamage(),
                    "💢 " + target.getTemplate().name() + " chịu thêm " + d.primaryDamage() + " ST"));
        } else {
            c.emitter.emit(target, BattleEventType.ACTIVE_SKILL, d.primaryDamage(), null, false, false,
                    " gây thêm " + d.primaryDamage() + " ST cho " + target.getTemplate().name(), List.of(), c.reactions);
        }
        c.reactions.addAll(shared);
    }

    /** @param noted ghi vào sự kiện của mục tiêu đang xử lý; buff phụ của người thi triển thì phát sự kiện riêng */
    void applyBuffer(Cast c, Buffer b, CombatUnit holder, boolean noted, List<Layer> temporary) {
        StatusEffectType show = ScriptBuffs.show(b);
        boolean ok;
        if (b.type() == 39) {
            ok = c.actor != null && holder.applyProvoke(c.actor, b.rounds());
        } else if (b.type() == 48) {
            double pct = b.effect(49) == null ? OriginalHeroSkillAdapter.CURSE_ATK_PCT : b.effect(49).pct();
            double value = c.actor != null ? CombatEngineService.curseValue(c.actor, pct) : c.source.atk() * pct;
            ok = holder.applyStatus(StatusEffectType.CURSE, b.rounds(), value * c.scale, c.actor);
        } else if (show == StatusEffectType.CRIT_RES_DRAIN) {
            ok = holder.applyStatus(show, b.rounds(), b.effect(117).pct(), c.actor);
        } else {
            Effect cleanse = b.effect(53);
            if (cleanse != null) {
                instant(c, cleanse, holder, List.of(), null);
                c.applied.add(null);
                return;
            }
            Layer layer = ScriptBuffs.build(b, c.source, holder, c.scale, c.dealt);
            if (show == StatusEffectType.REVIVE_BAN) {
                holder.blockRevive(c.round + b.rounds() - 1);
                if (c.actor != null && !holder.isAlive()) { // Beerus: gắn lên mục tiêu vừa bị hạ
                    c.reactions.add(CombatEngineService.curseEvent(c.round, c.actor, holder, b.name(), show,
                            "💀 " + holder.getTemplate().name() + " không thể hồi sinh"));
                }
            }
            ok = holder.addLayer(layer);
            if (ok && temporary != null && b.endsAfterAction()) temporary.add(layer);
        }
        if (!ok) {
            if (b.flag() == 2 || show != null && !show.isBuff()) c.blocked = true;
            else c.buffBlocked = true;
        } else if (show != null) {
            if (noted) {
                c.applied.add(show);
            } else {
                c.emitter.emit(holder, BattleEventType.BUFF, 0L, show, false, false,
                        ": " + holder.getTemplate().name() + " nhận [" + show.getDisplayName() + "]", List.of(), c.reactions);
            }
        }
    }

    // ==================== MÃ CHỌN MỤC TIÊU ($op) ====================

    private List<CombatUnit> dead(Cast c) {
        return c.allies.stream().filter(a -> !a.isAlive() && !a.isSoulPending() && !a.isReviveBlocked(c.round) && !a.isSoulBanned()
                && c.allies.stream().noneMatch(o -> o != a && o.isAlive() && o.getSlotIndex() == a.getSlotIndex())).toList();
    }

    private static double hpRatio(CombatUnit u) { return (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp()); }

    private static List<CombatUnit> top(List<CombatUnit> pool, int n, Comparator<CombatUnit> order) {
        return pool.stream().sorted(order.thenComparingInt(CombatUnit::getSlotIndex)).limit(n).toList();
    }

    private static List<CombatUnit> random(Cast c, List<CombatUnit> pool, int n) {
        List<CombatUnit> copy = new ArrayList<>(pool);
        Collections.shuffle(copy, c.rng);
        return List.copyOf(copy.subList(0, Math.min(n, copy.size())));
    }

    /** Ưu tiên nhóm thỏa điều kiện, còn thiếu thì lấy ngẫu nhiên trong phần còn lại. */
    private static List<CombatUnit> prefer(Cast c, List<CombatUnit> pool, int n, java.util.function.Predicate<CombatUnit> wanted) {
        List<CombatUnit> out = new ArrayList<>(random(c, pool.stream().filter(wanted).toList(), n));
        if (out.size() < n) out.addAll(random(c, pool.stream().filter(wanted.negate()).toList(), n - out.size()));
        return out;
    }

    /** {Mệnh Lệnh Chiến Thuật} "Khóa": địch mang ấn luôn là một trong các mục tiêu. */
    List<CombatUnit> targets(Cast c, int op) {
        ExclusiveSkillCatalog.CastEffect fx = c.actor == null ? null : c.actor.getCastEffect();
        if (fx != null && fx.swapFrom == op) op = fx.swapTo;
        List<CombatUnit> chosen = chooseTargets(c, op);
        if (op == 89 || op == 116 || chosen.isEmpty() || c.foes.isEmpty() || !c.foes.contains(chosen.get(0))) return chosen;
        return CombatEngineService.includeTacticalMark(chosen, c.foes.stream().filter(CombatUnit::isAlive).toList());
    }

    private static List<CombatUnit> lane(Cast c, List<CombatUnit> foes) {
        return foes.isEmpty() ? List.of() : List.of(CombatEngineService.laneFirst(c.actor, foes));
    }

    private List<CombatUnit> chooseTargets(Cast c, int op) {
        List<CombatUnit> foes = c.foes.stream().filter(CombatUnit::isAlive).toList();
        List<CombatUnit> allies = c.allies.stream().filter(CombatUnit::isAlive).toList();
        Comparator<CombatUnit> atk = Comparator.comparingLong(CombatUnit::getEffectiveAtk).reversed();
        Comparator<CombatUnit> low = Comparator.comparingDouble(SkillScriptRunner::hpRatio);
        Comparator<CombatUnit> crit = Comparator.comparingDouble(CombatUnit::getEffectiveCritRate).reversed();
        List<CombatUnit> mates = allies.stream().filter(a -> a != c.actor).toList();
        CombatUnit provoker = c.actor == null ? null : CombatEngineService.provokerOf(c.actor, foes);
        if (provoker != null && Set.of(1, 2, 3, 7, 20, 24, 60, 65, 67, 73, 103).contains(op)) return List.of(provoker);
        return switch (op) {
            // Đối chiếu 53 biên bản trận gốc (mục 3bv): $1 hết hàng dọc của mình mới sang hàng bên, $2 hàng ngang đầu trước
            case 1 -> lane(c, foes);
            case 2 -> engine.resolveTargets(c.actor, SkillTargetType.FRONT_SINGLE, c.allies, c.foes, c.rng);
            case 73 -> prefer(c, foes, 1, f -> f.getTemplate().role() == HeroRole.DPS || f.getTemplate().role() == HeroRole.CONTROL);
            case 60 -> prefer(c, foes, 1, f -> f.getTemplate().role() == HeroRole.DPS);
            case 65 -> prefer(c, foes, 1, f -> f.getTemplate().role() == HeroRole.CONTROL);
            case 103 -> lane(c, foes.stream().anyMatch(f -> f.hasStatus(StatusEffectType.REISHI_MARK))
                    ? foes.stream().filter(f -> f.hasStatus(StatusEffectType.REISHI_MARK)).toList() : foes);
            case 3 -> engine.resolveTargets(c.actor, SkillTargetType.BACK_SINGLE, c.allies, c.foes, c.rng);
            case 4 -> engine.resolveTargets(c.actor, SkillTargetType.LANE_PIERCE, c.allies, c.foes, c.rng);
            case 5 -> engine.resolveTargets(c.actor, SkillTargetType.FRONT_ROW, c.allies, c.foes, c.rng);
            case 6 -> engine.resolveTargets(c.actor, SkillTargetType.BACK_ROW, c.allies, c.foes, c.rng);
            case 7 -> engine.resolveTargets(c.actor, SkillTargetType.FRONT_MID_SINGLE, c.allies, c.foes, c.rng);
            case 10 -> engine.resolveTargets(c.actor, SkillTargetType.FRONT_AND_MID, c.allies, c.foes, c.rng);
            case 12 -> engine.resolveTargets(c.actor, SkillTargetType.MID_BACK_RANDOM_2, c.allies, c.foes, c.rng);
            case 76 -> engine.resolveTargets(c.actor, SkillTargetType.MOST_CROWDED_ROW, c.allies, c.foes, c.rng);
            case 15 -> random(c, foes, 1);
            case 16 -> random(c, foes, 2);
            case 17 -> c.preferLosingHp ? prefer(c, foes, 3, HeroPassiveEngine::losingHp) : random(c, foes, 3);
            case 18 -> random(c, foes, 4);
            case 19 -> foes;
            case 20 -> top(foes, 1, atk);
            case 21 -> top(foes, 2, atk);
            case 22 -> top(foes, 3, atk);
            case 24 -> top(foes, 1, low);
            case 25 -> top(foes, 2, low);
            case 26 -> top(foes, 3, low);
            case 30 -> top(foes, 3, Comparator.comparingInt(CombatUnit::getEffectiveSpd).reversed());
            case 67 -> foes.stream().anyMatch(f -> f.getTemplate().role() == HeroRole.SUPPORT)
                    ? top(foes.stream().filter(f -> f.getTemplate().role() == HeroRole.SUPPORT).toList(), 1, atk) : top(foes, 1, atk);
            case 74 -> prefer(c, foes, 2, f -> f.getTemplate().role() == HeroRole.DPS || f.getTemplate().role() == HeroRole.CONTROL);
            case 87 -> prefer(c, foes, 2, f -> f.getTemplate().role() == HeroRole.DPS);
            case 113 -> prefer(c, foes, 2, f -> f.hasStatus(StatusEffectType.FREEZE));
            case 89 -> random(c, c.lastTargets.stream().filter(CombatUnit::isAlive).toList(), 1);
            case 32 -> c.actor != null && c.actor.isAlive() ? List.of(c.actor) : List.of();
            case 33 -> random(c, allies, 1);
            case 34 -> random(c, allies, 2);
            case 35 -> random(c, allies, 3);
            case 37 -> allies;
            case 38 -> mates.isEmpty() ? allies : top(mates, 1, atk);
            case 39 -> top(allies, 2, atk);
            case 40 -> top(allies, 3, atk);
            case 41 -> c.targetOverride == SkillTargetType.ALL_ALLIES ? allies : top(allies, 4, atk);
            case 42 -> top(allies, 1, low);
            case 43 -> top(allies, 2, low);
            case 45 -> top(allies, 4, low);
            case 44 -> top(allies, 3, low);
            case 47 -> mates.stream().filter(a -> a.getTemplate().faction() == Faction.DIVINE).toList();
            case 49 -> random(c, mates, 2);
            case 51 -> mates;
            case 52 -> top(mates, 1, low);
            case 58 -> withActor(c, top(mates, 1, Comparator.comparingInt(CombatUnit::getEffectiveSpd).reversed()));
            case 59, 75 -> dead(c).stream().limit(1).toList();
            case 77 -> allies.stream().filter(a -> a.getTemplate().role() == HeroRole.DPS).toList();
            case 81 -> {
                List<CombatUnit> back = engine.resolveTargets(c.actor, SkillTargetType.BACK_ROW_ALLIES, c.allies, c.foes, c.rng);
                yield top(back, 2, low);
            }
            case 96 -> {
                List<CombatUnit> stuck = allies.stream().filter(a -> a.actionBlocker() != null).toList();
                List<CombatUnit> out = new ArrayList<>(top(stuck, 4, low));
                for (CombatUnit a : top(allies, allies.size(), low)) if (out.size() < 4 && !out.contains(a)) out.add(a);
                yield out;
            }
            case 99 -> top(allies, 2, Comparator.comparingInt(CombatUnit::getEffectiveSpd));
            case 102 -> top(allies, 1, Comparator.comparingInt(CombatUnit::getEffectiveSpd));
            case 101 -> withActor(c, top(mates, 1, atk));
            case 111 -> engine.resolveTargets(c.actor, SkillTargetType.BACK_ROW_ALLIES, c.allies, c.foes, c.rng);
            case 112 -> allies.stream().filter(a -> a.getTemplate().faction() == Faction.DEMON).toList();
            case 115 -> mates.isEmpty() ? allies : top(mates, 1, crit);
            case 116 -> withActor(c, c.lastTargets.stream().filter(t -> t != c.actor && t.isAlive()).toList());
            case 117 -> top(allies, 3, crit);
            default -> throw new IllegalStateException("Chưa hỗ trợ mã chọn mục tiêu $" + op);
        };
    }

    private static List<CombatUnit> withActor(Cast c, List<CombatUnit> others) {
        List<CombatUnit> out = new ArrayList<>();
        if (c.actor != null && c.actor.isAlive()) out.add(c.actor);
        out.addAll(others);
        return out;
    }
}
