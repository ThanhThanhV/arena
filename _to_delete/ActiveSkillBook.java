package com.academy.arena.service;

import com.academy.arena.domain.catalog.ActiveSkillKit;
import com.academy.arena.domain.catalog.ActiveSkillKit.BoostType;
import com.academy.arena.domain.catalog.ActiveSkillKit.Cond;
import com.academy.arena.domain.catalog.ActiveSkillKit.Rider;
import com.academy.arena.domain.catalog.ActiveSkillKit.ShieldBase;
import com.academy.arena.domain.catalog.ActiveSkillKit.To;
import com.academy.arena.domain.catalog.ActiveSkillKit.When;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;

import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static com.academy.arena.domain.enums.StatusEffectType.*;

/**
 * Kỹ năng chủ động của tướng gốc, khai báo theo TAB_Skill.GroupID. Mọi tỉ lệ đọc từ s_Describe của cấp đang mở;
 * số không có trong mô tả (% mỗi lượt của Mất HP / Thiêu Đốt, % giảm tốc...) lấy từ TAB_Effect, ghi mã bên cạnh.
 * Cách chọn mục tiêu theo mã $ trong s_Script, đã đối chiếu với các report trận gốc (docs/BE_ORIGINAL_AUDIT.md mục 3bv).
 */
final class ActiveSkillBook {

    private ActiveSkillBook() { }

    private static final String P = "(\\d+(?:[.,]\\d+)?)\\s*%";
    private static final int ALL = 99;

    /** Bản nháp của một chiêu; mặc định sát thương là % đầu tiên sau chữ "gây / tạo", mục tiêu theo s_Script. */
    private static final class Draft {
        final ActiveSkillKit kit = new ActiveSkillKit();
        SkillTargetType target;
        double mult;
        int hits = 1;
        double heal;
        double healMaxHp;
        double lifeSteal;
        double trueHp;
        boolean split;
        boolean revive;
        Draft other;
        double otherChance;

        Draft(SkillTargetType target, double mult) {
            this.target = target;
            this.mult = mult;
        }

        /** Script dạng ~1(...)(...): mỗi lần tung chỉ rơi vào một nhánh. */
        Draft branch(Draft branch, double chance) {
            other = branch;
            otherChance = chance;
            return this;
        }

        SkillDefinition build(OriginalHeroSkillLevel s, String name, SkillDefinition.CurseSpec curse) {
            if (other != null) kit.alternative(other.build(s, name, curse), otherChance);
            Rider main = kit.riders().stream().filter(r -> r.to() == To.HIT).findFirst()
                    .orElse(kit.riders().isEmpty() ? null : kit.riders().get(0));
            // effectType / effectChance chỉ để tra cứu nhanh hiệu ứng chính; trong trận chạy theo kit
            return new SkillDefinition(name, s.description() == null ? "" : s.description(), target, mult, heal,
                    main == null ? null : main.type(), main == null ? 0.0 : Math.max(main.chance(), 0.0),
                    main == null ? 2 : main.turns(), main == null ? 0.0 : main.value(),
                    false, 0.0, 0.0, Math.max(1, s.startRound()), s.cooldown() > 0 ? s.cooldown() + 1 : 1,
                    false, false, false, hits, healMaxHp, split, revive, false, lifeSteal, target == SkillTargetType.SELF,
                    s.ignoreControl() > 0, trueHp, curse, kit);
        }
    }

    /** @param target mục tiêu suy ra từ mã $ của s_Script. Trả về null nếu nhóm này chưa khai báo ở đây. */
    static SkillDefinition compile(OriginalHeroSkillLevel s, SkillTargetType target, SkillDefinition.CurseSpec curse) {
        String d = s.description() == null ? "" : s.description().toLowerCase(Locale.ROOT);
        Draft k = draft((int) s.groupId(), s.level(), d, new Draft(target, s.hurtType() > 0 ? pct(d, "(?:gây|tạo)[^%]*?" + P) : 0.0));
        return k == null ? null : k.build(s, s.name() == null || s.name().isBlank() ? "Kỹ năng" : s.name(), curse);
    }

    /** Số lượt trong mô tả dùng thẳng ở đây; TAB_Buffer.LastTime của vài buffer ghi khác thì theo mô tả (Q30). */
    private static Draft draft(int group, int level, String d, Draft k) {
        ActiveSkillKit kit = k.kit;
        switch (group) {
            // ---- Hệ 1 ----
            case 112021 -> hit(kit, SPD_DOWN, pct(d, P + " tỷ lệ kèm"), 0.10, 2); // TAB_Effect[11202111]
            case 114071 -> hit(kit, DEF_DOWN, pct(d, P + " kèm trạng thái"), 0.20, 2); // [11407131]
            case 114073 -> {
                k.lifeSteal = pct(d, "hồi cho bản thân " + P);
                kit.boost(BoostType.CRIT, pct(d, "có thêm " + P + " bạo kích"));
            }
            case 115123 -> { // Mikasa: 3 nhịp, cứ 3 tầng ấn ký thêm 1 nhịp
                k.hits = 3;
                k.mult *= 3;
                kit.mikasaMarks().boost(BoostType.ACCURACY, pct(d, P + " chính xác"));
            }
            case 115131 -> kit.chase(d.contains("truy kích") ? 0.50 : 0.0); // [11513181] = nửa hệ số của chiêu
            case 115133 -> hit(kit, HEAL_REDUCE, 1.0, pct(d, "giảm " + P + " hiệu quả được trị liệu"), 2);
            case 115141 -> {
                hit(kit, SILENCE, pct(d, P + " tỉ lệ kèm"), 0.0, 1);
                kit.boost(BoostType.DAMAGE, pct(d, "pháp sư, sát thương tăng " + P), when(When.MAGE));
            }
            case 115143 -> kit.boost(BoostType.DAMAGE, pct(d, "sát thương tăng " + P), below(pct(d, "hp thấp hơn " + P)))
                    .killHeal(pct(d, "hồi hp bằng " + P));
            case 125151 -> {
                hit(kit, HEAL_BLOCK, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
                kit.boost(BoostType.CRIT_DAMAGE, pct(d, "lần tấn công này tăng " + P));
            }
            case 125153 -> kit.boost(BoostType.DAMAGE, pct(d, "phải chịu tăng " + P), when(When.SLOWER));
            case 125161 -> hit(kit, STUN, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
            case 125163 -> kit.boost(BoostType.DAMAGE, pct(d, "tấn công này tăng " + P), when(When.STUNNED));
            case 131011 -> hit(kit, BURN, pct(d, P + " kèm sát thương"), 0.15, 2); // [13101111]
            case 133031 -> hit(kit, ATK_DOWN, 1.0, pct(d, "giảm " + P + " tấn công"), 2);
            case 134051 -> hit(kit, PROVOKED, pct(d, P + " kèm trạng thái"), 0.0, 1);
            case 134053 -> {
                k.target = SkillTargetType.SELF_AND_FASTEST_ALLY;
                kit.shield(To.HIT, ShieldBase.ATK, pct(d, "hấp thu " + P), 2);
            }
            case 135091 -> kit.rider(new Rider(To.HIT, PROVOKED, pct(d, P + " tỉ lệ kèm"), 0.0, 0.0, 1,
                    when(When.SLOWER), pct(d, "tăng thành " + P), false, 1, false));
            case 135093 -> kit.grant(To.SELF, DAMAGE_REDUCTION, pct(d, "tăng " + P + " miễn"), 2);
            case 144041, 444033 -> k.heal = pct(d, "hồi hp bằng " + P);
            case 444031 -> k.heal = pct(d, "hồi hp bằng " + P);
            case 144043, 245101 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " tấn công"), 2);
            }
            case 144061 -> kit.grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " lực công"), 2);
            case 144063 -> hit(kit, STUN, pct(d, P + " kèm trạng thái"), 0.0, 1);
            case 145101, 445073 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " lực công"), 2);
            }
            case 145103 -> revive(k, pct(d, "hồi hp bằng " + P), pct(d, "thì hồi hp bằng " + P), 1);
            case 145111 -> kit.heal(To.LOWEST_HP_ALLY, pct(d, "hồi hp bằng " + P))
                    .grant(To.RANDOM_OTHER_ALLIES_2, SPD_UP, num(d, "tăng (\\d+) điểm"), 2)
                    .grant(To.RANDOM_OTHER_ALLIES_2, ATK_UP, pct(d, "tăng " + P + " tấn công"), 1);
            case 145113 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.grant(To.OTHER_ALLIES, SPD_UP, num(d, "tăng (\\d+) điểm"), 1)
                        .grant(To.OTHER_ALLIES, ATK_UP, pct(d, "(?:tăng|và) " + P + " tấn công"), 1);
            }
            // ---- Hệ 2 ----
            case 212021 -> hit(kit, BURN, pct(d, P + " kèm"), 0.15, 2); // [21202111]
            case 215121 -> kit.boost(BoostType.PIERCE, pct(d, "bỏ qua " + P))
                    .grant(To.SELF, ATK_UP, pct(d, "tăng " + P + " lực công"), 3)
                    .grant(To.SELF, CRIT_DMG_UP, pct(d, "và " + P + " bạo thương"), 3);
            case 215123 -> hit(kit, CRIT_DOWN, pct(d, P + " tỉ lệ giảm"), pct(d, "tỉ lệ giảm " + P), 2);
            case 221011, 311011, 322021, 414031 -> { }
            case 223041 -> hit(kit, DEF_DOWN, pct(d, P + " kèm trạng thái"), 0.20, 2); // [22304111]
            case 224041 -> hit(kit, SPD_DOWN, pct(d, P + " kèm trạng thái"), 0.10, 2); // [22404111]
            case 224043 -> hit(kit, STUN, pct(d, P + " kèm trạng thái"), 0.0, 1);
            case 224071 -> hit(kit, STUN, pct(d, "có " + P + " tỉ lệ kèm"), 0.0, 2); // chữ "Lời nguyền" chép nhầm, xem 3aw
            case 225131 -> {
                hit(kit, REVIVE_BAN, pct(d, P + " tỉ lệ kèm"), 0.0, 3);
                double cut = pct(d, "giảm " + P + " hiệu quả trị liệu");
                kit.rider(new Rider(To.HIT, HEAL_REDUCE, 0.0, cut, 0.0, 3, when(When.SUPPORT), cut > 0.0 ? 1.0 : 0.0, false, 1, false));
            }
            case 225133 -> hit(kit, FREEZE, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
            case 225141 -> hit(kit, SPD_DOWN, pct(d, P + " tỉ lệ kèm"), 0.15, 2); // [22514181]
            case 225143 -> {
                hit(kit, FREEZE, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
                kit.boost(BoostType.CRIT, pct(d, "thêm " + P + " tỉ lệ bạo kích"), when(When.SLOWED));
            }
            case 225151 -> {
                hit(kit, CRIT_DOWN, pct(d, P + " tỉ lệ giảm"), pct(d, "tỉ lệ giảm " + P), 2);
                kit.boost(BoostType.DAMAGE, pct(d, "tăng " + P + " s"), above(pct(d, "hp trên " + P)));
            }
            case 225153 -> {
                hit(kit, FREEZE, pct(d, P + " kèm cho mục tiêu"), 0.0, 2);
                kit.shield(To.SELF, ShieldBase.DAMAGE_DEALT, pct(d, "khiên bằng " + P), 2);
            }
            case 234051 -> {
                k.hits = 3;
                k.mult = pct(d, "tổng cộng gây ra " + P);
                hit(kit, STUN, pct(d, P + " kèm trạng thái"), 0.0, 2);
            }
            case 234053 -> {
                k.target = SkillTargetType.SELF;
                kit.grant(To.SELF, DAMAGE_REDUCTION, pct(d, "tăng " + P + " miễn"), 2)
                        .grant(To.FRONT_ROW_ALLIES, CTRL_RES_UP, pct(d, "tăng " + P + " kháng"), 2);
            }
            case 235081 -> {
                hit(kit, PROVOKED, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
                k.lifeSteal = pct(d, "hút hp bằng " + P);
            }
            case 235083 -> kit.grant(To.SELF, DAMAGE_REDUCTION, pct(d, "tăng " + P + " miễn"), 3)
                    .grant(To.SELF, CTRL_RES_UP, pct(d, "và " + P + " kháng"), 3);
            case 235091 -> kit.rider(new Rider(To.HIT, STUN, pct(d, P + " tỉ lệ kèm"), 0.0, 0.0, 1,
                    when(When.FIGHTER), pct(d, "chiến binh là " + P), false, 1, false));
            case 235093 -> kit.guard(pct(d, "gánh " + P), 2).cleanse(To.HIT, 1.0, ALL)
                    .grant(To.HIT_AND_SELF, DAMAGE_REDUCTION, pct(d, "tăng " + P + " miễn"), 2)
                    .grant(To.HIT_AND_SELF, CTRL_RES_UP, pct(d, "và " + P + " kháng"), 2);
            // Lina: mô tả bị chép nhầm câu của Sailor Moon; s_Script $1 và src/datai đều là 1 địch phía trước
            case 244061 -> hit(kit, STUN, pct(d, P + " kèm hiệu quả"), 0.0, 2);
            case 244063 -> hit(kit, BLEED, pct(d, P + " kèm hiệu quả"), 0.15, 2); // [24406311]
            case 245103 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.cleanse(To.HIT, pct(d, P + " tỉ lệ thanh tẩy"), (int) num(d, "thanh tẩy (\\d+) trạng thái"));
            }
            case 245111 -> kit.cleanse(To.HIT, 1.0, d.contains("mọi trạng thái") ? ALL : (int) num(d, "thanh tẩy (\\d+) trạng thái"))
                    .grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " lực công"), 2);
            case 245113 -> revive(k, pct(d, "hồi hp bằng " + P), pct(d, "được hồi hp bằng " + P), 1);
            // ---- Hệ 3 ----
            case 314061 -> kit.boost(BoostType.CRIT, pct(d, "tỉ lệ bạo kích tăng " + P), when(When.LOSING_HP));
            case 314063 -> hit(kit, BLEED, pct(d, P + " kèm trạng thái"), 0.20, 2); // [31406311]
            case 315101 -> kit.steal(pct(d, "hút " + P), 2);
            case 315103 -> {
                hit(kit, BLEED, pct(d, P + " tỉ lệ kèm \\{mất"), 0.20, 2); // [31510311]
                hit(kit, CHARM, pct(d, P + " tỉ lệ kèm \\{mê"), 0.0, 2);
            }
            case 315111 -> {
                k.target = SkillTargetType.HIGHEST_ATK_SUPPORT_FIRST;
                hit(kit, STUN, pct(d, P + " tỉ lệ gây"), 0.0, 1);
            }
            case 315113 -> kit.boost(BoostType.DAMAGE, pct(d, "sát thương tăng " + P), when(When.SUPPORT));
            case 315121 -> hit(kit, DEF_DOWN, pct(d, P + " kèm trạng thái"), 0.20, 2); // [31512131]
            case 315123 -> kit.boost(BoostType.CRIT, pct(d, "lần này tăng " + P), when(When.ARMOR_BROKEN)).exhaust(1.0, 1);
            case 315131 -> {
                hit(kit, BLEED, pct(d, P + " kèm trạng thái"), 0.20, 2); // [31513132]
                k.lifeSteal = pct(d, "hồi phục hp bằng " + P);
                kit.lifeStealWhen(when(When.SLOWER));
            }
            case 315133 -> kit.grant(To.SELF, DODGE_UP, pct(d, "bản thân " + P + " né"), 2)
                    .boost(BoostType.CRIT, pct(d, "bạo kích tăng " + P), when(When.LOSING_HP));
            case 315141 -> {
                hit(kit, BLEED, pct(d, P + " kèm trạng thái"), 0.20, 3); // [31514181]
                kit.maxHpHit(pct(d, "sát thương bằng " + P + " giới hạn"), 10.0, when(When.TANK));
            }
            case 315143 -> {
                kit.boost(BoostType.FORCE_CRIT, 1.0, when(When.LOSING_HP))
                        .boost(BoostType.CRIT_DAMAGE, pct(d, "tăng bản thân " + P));
                k.lifeSteal = pct(d, "hồi phục hp bằng " + P);
            }
            case 315171 -> {
                k.target = SkillTargetType.RANDOM_2_FIGHTER_FIRST;
                kit.rider(new Rider(To.HIT, BLEED, pct(d, P + " tỷ lệ kèm"), 0.15, 0.0, 2, Cond.ALWAYS, 0.0, false, 1, true)); // [31517111]
            }
            case 315173 -> {
                k.hits = 2;
                k.mult *= 2;
                kit.boost(BoostType.DAMAGE, pct(d, "sát thương lần này tăng " + P), when(When.LOSING_HP));
                if (d.contains("kèm 2 tầng")) { // [31517333]
                    kit.rider(new Rider(To.HIT, BLEED, 0.0, 0.15, 0.0, 2, when(When.NOT_LOSING_HP), 1.0, false, 2, false));
                }
            }
            case 324041 -> hit(kit, BLEED, pct(d, P + " kèm"), 0.15, 2); // [32404111]
            case 324043 -> kit.grant(To.SELF, CRIT_UP, pct(d, "bản thân " + P + " bạo kích"), 2);
            case 324071 -> kit.boost(BoostType.CRIT_DAMAGE, pct(d, "lần này tăng " + P), when(When.LOSING_HP));
            case 324073 -> hit(kit, BLEED, pct(d, P + " kèm sát thương"), 0.20, 2); // [32407311]
            case 325151, 325161 -> hit(kit, BLEED, pct(d, P + " kèm trạng thái"), 0.15, 2); // [32515181], [32516181]
            case 325153 -> kit.boost(BoostType.CRIT_DAMAGE, pct(d, "bạo kích st tăng " + P), when(When.LOSING_HP));
            case 325163 -> {
                k.target = SkillTargetType.RANDOM_3_LOSING_HP_FIRST;
                hit(kit, BLIND, pct(d, P + " kèm trạng thái"), 0.10, 1); // [32516381]
            }
            case 333031 -> hit(kit, BLEED, pct(d, P + " kèm trạng thái"), 0.15, 2); // [33303111]
            case 334051 -> {
                hit(kit, SILENCE, pct(d, P + " tỉ lệ kèm"), 0.0, 1);
                kit.rider(new Rider(To.HIT, BLEED, 0.0, 0.20, 0.0, 2, Cond.ALWAYS, 0.0, true, 1, false)); // [33405112]
            }
            case 334053 -> kit.grant(To.SELF, DAMAGE_REDUCTION, pct(d, "tăng " + P + " miễn"), 2)
                    .grant(To.SELF, FIRE_SHIELD, 0.20, 2); // [33405311]
            case 335081 -> { // hai nhánh script 50 / 50
                hit(kit, BLEED, pct(d, P + " tỉ lệ kèm"), 0.15, 2); // [33508181]
                Draft other = new Draft(k.target, pct(d, "hoặc gây " + P));
                other.kit.heal(To.SELF, pct(d, "hồi hp bằng " + P));
                return k.branch(other, 0.50);
            }
            case 345091 -> {
                hit(kit, GUARD_DOWN, pct(d, P + " tỉ lệ khiến"), pct(d, "phải chịu tăng " + P), 2);
                kit.dispel(pct(d, P + " tỉ lệ thanh tẩy một"), 1);
            }
            case 345093 -> kit.grant(To.HIT, FIRE_SHIELD, pct(d, "phản đòn " + P), 3);
            // ---- Hệ 4 ----
            case 413011 -> kit.boost(BoostType.DAMAGE, pct(d, "st tăng " + P), below(pct(d, "hp mục tiêu < " + P)));
            case 414033, 415113 -> kit.exhaust(1.0, 1);
            case 415111 -> hit(kit, BLEED, pct(d, P + " tỉ lệ kèm"), 0.20, 2); // [41511181]
            case 415141 -> kit.grant(To.ALL_ALLIES, THRONE_BLESS, pct(d, P + " bạo kích cho tank"), 2).ridersFirst();
            case 415143 -> kit.boost(BoostType.DAMAGE, pct(d, "tăng sát thương " + P), when(When.GUARDIAN));
            case 415181 -> kit.rider(new Rider(To.HIT, RUBBER, pct(d, P + " kèm"), pct(d, "buff sát thương giảm " + P),
                    pct(d, "miễn vật lý giảm " + P), 2, Cond.ALWAYS, 0.0, false, 1, false));
            case 415183 -> {
                k.target = SkillTargetType.ALL_ENEMIES;
                k.split = true;
                kit.splitCap(4.0).maxHpHit(pct(d, "sát thương bằng " + P + " giới hạn"), 2.0, when(When.DEBUFFED));
            }
            case 424021 -> hit(kit, DEF_DOWN, pct(d, P + " tỉ lệ kèm"), 0.20, 2); // [42402111]
            case 424023 -> hit(kit, CHARM, pct(d, P + " kèm trạng thái"), 0.0, 2);
            case 425021 -> {
                hit(kit, MAGIC_GUARD_DOWN, 1.0, pct(d, "\\{tăng " + P), 2);
                double king = pct(d, "phản đòn " + P); // [42502181], [42502182]: miễn ST và phản đòn cùng một mức
                kit.grant(To.SELF, DAMAGE_REDUCTION, king, 2).grant(To.SELF, FIRE_SHIELD, king, 2);
            }
            case 425023 -> {
                k.target = SkillTargetType.ALL_ENEMIES;
                k.split = true;
                kit.splitCap(4.0);
                hit(kit, BLIND, pct(d, P + " kèm hiệu quả"), 0.10, 2); // [42502381]
            }
            case 425091 -> hit(kit, ATK_DOWN, pct(d, "có " + P + " tỉ lệ giảm"), pct(d, "cho mục tiêu " + P), 2);
            case 425093 -> kit.dispel(pct(d, "có " + P + " tỉ lệ thanh tẩy"), ALL)
                    .maxHpHitPerDispel(pct(d, "sát thương bằng " + P + " giới hạn"), 2.0);
            case 425151 -> hit(kit, GEASS, d.contains("% kèm {geass") ? pct(d, P + " kèm \\{geass") : 1.0, pct(d, "của mục tiêu tăng " + P), 2);
            case 425153 -> kit.grant(To.LOWEST_HP_ENEMY, TACTICAL_MARK, pct(d, "tăng " + P + " sát thương phải chịu"), 2);
            case 435011 -> {
                hit(kit, PROVOKED, pct(d, "có " + P + " kèm"), 0.0, 2);
                kit.grant(To.SELF, DAMAGE_REDUCTION, pct(d, "bản thân " + P + " miễn"), 2);
            }
            case 435131 -> { // cùng một lần gieo tỉ lệ
                hit(kit, DEF_DOWN, pct(d, "có " + P + " tỉ lệ kèm"), pct(d, "tỉ lệ kèm " + P), 2);
                kit.rider(new Rider(To.HIT, ATK_DOWN, 0.0, pct(d, "giảm " + P + " tấn công"), 0.0, 2, when(When.ATTACKER), 0.0, true, 1, false))
                        .rider(new Rider(To.HIT, GUARD_DOWN, 0.0, pct(d, "giảm " + P + " miễn"), 0.0, 2, when(When.GUARDIAN), 0.0, true, 1, false));
            }
            case 435133 -> {
                k.healMaxHp = pct(d, "hồi(?: phục)? hp bằng " + P);
                if (d.contains("thanh tẩy tất cả")) kit.cleanse(To.SELF, 1.0, ALL);
                kit.grant(To.SELF, REGEN, pct(d, "khi bắt đầu lượt, hồi(?: phục)? hp bằng " + P), 2);
            }
            case 435171 -> {
                k.target = SkillTargetType.HIGHEST_CRIT_ALLY;
                kit.guard(pct(d, "gánh vác " + P), 3).shield(To.HIT_AND_SELF, ShieldBase.SELF_MAX_HP, pct(d, "khiên bằng " + P), 3);
            }
            case 444011 -> hit(kit, ATK_DOWN, 1.0, pct(d, "giảm " + P + " tấn công"), 2);
            case 444013 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.cleanse(To.HIT, pct(d, "có " + P + " thanh tẩy"), ALL);
            }
            case 445061 -> {
                k.target = SkillTargetType.HIGHEST_ATK_ALLIES_4;
                double crit = pct(d, "tỉ lệ bạo tăng thành " + P);
                kit.cleanse(To.HIT, 1.0, d.contains("thanh tẩy tất cả") ? ALL : (int) num(d, "thanh tẩy (\\d+) hiệu quả"))
                        .grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " lực công"), 2)
                        .rider(new Rider(To.HIT, CRIT_UP, 0.0, crit, 0.0, 2, when(When.FIGHTER), crit > 0.0 ? 1.0 : 0.0, false, 1, false));
            }
            case 445071 -> hit(kit, DEF_DOWN, pct(d, "có " + P + " tỉ lệ kèm"), pct(d, "phá giáp\\} " + P), 2);
            case 445081 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.rider(new Rider(To.HIT, SOUL_MARK, 1.0, pct(d, "được tăng " + P + " miễn"), pct(d, P + " hiệu quả được trị liệu"),
                        2, Cond.ALWAYS, 0.0, false, 1, false)).soulHeal(pct(d, "tử vong, tăng " + P));
            }
            case 445083 -> revive(k, pct(d, "hồi hp bằng " + P), pct(d, "tử vong, hồi hp bằng " + P), 1);
            case 445161 -> {
                hit(kit, GUARD_DOWN, 1.0, pct(d, "kèm thêm " + P), 2);
                kit.heal(To.LOWEST_HP_ALLIES_3, pct(d, "hồi phục hp bằng " + P))
                        .grant(To.TOP_ATK_ALLY, CRIT_UP, pct(d, "tăng " + P + " bạo kích"), 2);
            }
            case 445163 -> revive(k, pct(d, "hồi sinh hp bằng " + P), pct(d, "hồi phục hp bằng " + P), 2);
            // ---- Hệ 5 ----
            case 513011 -> hit(kit, POISON, 1.0, 10.0, 2); // [51301111]: 5% HP tối đa, không quá 1000% công
            case 515021 -> split(k, d);
            case 515071 -> {
                if (d.contains("{thiêu đốt}")) hit(kit, BURN, 1.0, 0.10, 2); // [51507181]
            }
            case 515073 -> kit.exhaust(pct(d, "có " + P + " tỉ lệ rơi"), 1).chase(d.contains("truy kích") ? 0.50 : 0.0); // [51507381]
            case 515081 -> hit(kit, STUN, pct(d, P + " kèm trạng thái"), 0.0, 2);
            case 515083 -> kit.boost(BoostType.DAMAGE, pct(d, "sát thương tăng " + P), when(When.STUNNED))
                    .killBansRevive(d.contains("không thể hồi sinh"));
            case 515091 -> {
                hit(kit, YOKAI_MARK, pct(d, "có " + P + " kèm"), pct(d, "sát thương vật lý giảm " + P), 2);
                kit.boost(BoostType.DAMAGE_PER_DEBUFF, pct(d, "sát thương kỹ năng tăng " + P));
            }
            case 515093 -> kit.lostHpHit(pct(d, "\\*" + P)).execute(pct(d, "thấp hơn " + P), 4.0);
            case 515121 -> hit(kit, SILENCE, pct(d, "có " + P + " tỉ lệ khiến"), 0.0, 2);
            case 515123 -> k.lifeSteal = pct(d, "dựa vào " + P);
            case 515151 -> kit.maxHpHit(pct(d, "sát thương bằng " + P + " giới hạn"), 2.0, when(When.GUARDIAN));
            case 515153 -> {
                k.mult = pct(d, "tạo " + P);
                kit.boost(BoostType.CRIT, pct(d, "tăng " + P + " bạo kích"));
            }
            case 515191 -> hit(kit, BURN, pct(d, P + " kèm thiêu"), 0.15, 2); // [51519111]
            case 515193 -> {
                k.hits = 3;
                k.mult = pct(d, "tổng " + P);
                kit.rider(new Rider(To.HIT, BURN, pct(d, "đều có " + P), 0.15, 0.0, 2, Cond.ALWAYS, 0.0, false, 3, false)); // [51519313]
            }
            case 524031 -> hit(kit, POISON, pct(d, P + " kèm"), 10.0, 2); // [52403111]
            case 524041 -> {
                hit(kit, BLEED, pct(d, P + " tạo"), 0.15, 2); // [52404111]
                kit.rider(new Rider(To.HIT, HEAL_BLOCK, 0.0, 0.0, 0.0, 2, Cond.ALWAYS, 0.0, true, 1, false));
            }
            case 524043 -> kit.maxHpHit(pct(d, "sát thương bằng " + P + " hp tối đa"), 20.0, Cond.ALWAYS)
                    .rider(new Rider(To.HIT, HEAL_BLOCK, 0.0, 0.0, 0.0, 2, when(When.LOSING_HP), 1.0, false, 1, false));
            case 525011 -> hit(kit, MAGIC_GUARD_DOWN, pct(d, "và " + P + " kèm"), pct(d, "ma pháp giảm " + P), 2);
            case 525013 -> hit(kit, STUN, pct(d, P + " tỉ lệ kèm"), 0.0, 1);
            case 525101 -> hit(kit, BURN, pct(d, P + " tỉ lệ kèm"), 0.10, 2); // [52510131]
            case 525103 -> {
                double stun = pct(d, P + " tỉ lệ kèm");
                kit.rider(new Rider(To.HIT, STUN, stun, 0.0, 0.0, 2, when(When.BURNING), stun + pct(d, "\\{choáng\\} tăng " + P), false, 1, false));
            }
            case 525131 -> kit.maxHpHit(pct(d, "sát thương thực bằng " + P), 3.0, Cond.ALWAYS);
            case 525133 -> kit.boost(BoostType.CRIT, pct(d, "tăng " + P + " tỉ lệ bạo kích"));
            case 534021 -> hit(kit, BLEED, pct(d, P + " kèm"), 0.15, 1); // [53402111]
            case 534023 -> hit(kit, STUN, pct(d, P + " kèm"), 0.0, 1);
            case 535051 -> kit.grant(To.SELF, DAMAGE_REDUCTION, pct(d, "tăng " + P + " miễn"), 2);
            case 535053 -> hit(kit, STUN, level == 1 ? 0.0 : pct(d, P + " tỉ lệ làm choáng"), 0.0, 2); // Lv.1 không có, xem 3aw
            case 535161 -> hit(kit, SILENCE, pct(d, "có " + P), 0.0, 2);
            case 535163 -> {
                k.trueHp = pct(d, "sát thương thực bằng " + P);
                if (d.contains("2 mục tiêu tốc độ thấp nhất")) kit.cleanseControl(To.SLOWEST_ALLIES_2);
                else if (d.contains("1 mục tiêu tốc độ thấp nhất")) kit.cleanseControl(To.SLOWEST_ALLY);
            }
            case 544011 -> hit(kit, FREEZE, pct(d, P + " kèm"), 0.0, 2);
            case 545061 -> kit.shield(To.LOWEST_HP_ALLIES_3, ShieldBase.DAMAGE_DEALT, pct(d, "dựa vào " + P), 2);
            case 545063 -> { // 6 nhánh tấn công trọng số 10, 1 nhánh chúc phúc trọng số 60
                hit(kit, HEAL_REDUCE, 1.0, pct(d, "giảm trị liệu " + P), 2);
                hit(kit, BLIND, 1.0, pct(d, "giảm chính xác " + P), 2);
                hit(kit, ATK_DOWN, 1.0, pct(d, "giảm công " + P), 2);
                hit(kit, POISON, 1.0, 10.0, 2); // [54506384]
                kit.randomRiders(2);
                Draft bless = new Draft(SkillTargetType.ALL_ALLIES, 0.0);
                bless.healMaxHp = pct(d, "toàn thể phe ta " + P);
                bless.kit.healCap(10.0).grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " tấn công"), 2);
                return k.branch(bless, 0.50);
            }
            case 545141 -> {
                k.heal = pct(d, "hồi hp bằng " + P);
                kit.grant(To.HIT, ATK_UP, pct(d, "tăng " + P + " lực công"), 2)
                        .grant(To.HIT, CRIT_UP, pct(d, "và " + P + " tỉ lệ bạo kích"), 2)
                        .grant(To.DEMON_ALLIES, CRIT_UP, pct(d, "kèm " + P + " tỉ lệ bạo kích"), 2);
            }
            case 545143 -> kit.shield(To.HIT, ShieldBase.ATK, pct(d, "khiên bằng " + P), 2);
            case 545181 -> kit.rider(new Rider(To.HIT, DEF_DOWN, pct(d, P + " kèm"), pct(d, "kèm " + P), 0.0, 3,
                    Cond.ALWAYS, 0.0, false, 1, true));
            case 545183 -> {
                k.heal = pct(d, "hp bằng " + P);
                kit.rider(new Rider(To.HIT, WITCH_BLESS, 1.0, pct(d, P + " bạo kích"), pct(d, "tăng " + P + " kháng bạo"), 2,
                        Cond.ALWAYS, 0.0, false, 1, false));
                if (d.contains("{trúng độc}")) kit.rider(To.RANDOM_ENEMIES_3, POISON, 1.0, 4.0, 3); // [54518333]: không quá 400% công
            }
            // ---- Hệ 6 ----
            case 635011 -> {
                boolean wrongText = level == 1; // Lv.1 chép nhầm câu của Duel Disk, TAB_Effect[63501110]: 181%, Choáng 30%
                if (wrongText) k.mult = 1.81;
                double stun = wrongText ? 0.30 : pct(d, P + " tỷ lệ kèm");
                kit.rider(new Rider(To.HIT, STUN, stun, 0.0, 0.0, 2, when(When.ATTACKER), stun + pct(d, "tỷ lệ tăng " + P), false, 1, false));
            }
            case 635013 -> {
                hit(kit, CRIT_DOWN, pct(d, P + " giảm"), pct(d, "giảm " + P + " bạo kích"), 2);
                kit.boost(BoostType.PIERCE, pct(d, "bỏ qua " + P + " thủ"), above(pct(d, "hp mục tiêu >" + P)));
            }
            case 645021 -> kit.cleanse(To.TOP_ATK_ALLIES_3, 1.0, ALL)
                    .grant(To.TOP_ATK_ALLIES_3, AMENOMINAKA, 2.0, 1) // TAB_EffectShow[115]: miễn dịch 2 lần debuff
                    .grant(To.TOP_ATK_ALLIES_3, ATK_UP, pct(d, "tăng thêm " + P + " công"), 2)
                    .grant(To.TOP_ATK_ALLIES_3, CRIT_UP, pct(d, "công, " + P + " bạo kích"), 2);
            case 645023 -> revive(k, pct(d, "hồi sinh hp bằng " + P), pct(d, "hồi phục hp bằng " + P), 1);
            // ---- Boss phó bản cấp 165 và boss riêng (TAB_Monster), không thuộc 97 tướng ----
            case 10001 -> { }
            case 10003 -> hit(kit, ATK_DOWN, 1.0, pct(d, "giảm " + P + " tấn công"), 2);
            case 12003 -> hit(kit, BLEED, 1.0, 0.10, 2); // [1200312]
            case 1151431 -> { // [1008030] Type 41: 120% HP tối đa của mục tiêu = tiêu diệt
                k.mult = 1.0;
                kit.lostHpHit(1.0).execute(1.20, Double.MAX_VALUE);
            }
            case 5150731 -> kit.lostHpHit(1.0).execute(1.20, Double.MAX_VALUE) // [1008130]
                    .chase(0.50).exhaust(pct(d, "có " + P + " tỉ lệ rơi"), 1);
            case 1350911 -> hit(kit, PROVOKED, pct(d, P + " tỉ lệ kèm"), 0.0, 1);
            case 2251431 -> {
                hit(kit, FREEZE, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
                kit.boost(BoostType.CRIT, pct(d, "có thêm " + P + " tỉ lệ bạo kích"), when(When.SLOWED));
            }
            case 2251611 -> hit(kit, FREEZE, pct(d, P + " tỉ lệ kèm"), 0.0, 2);
            case 2251631 -> hit(kit, FREEZE, pct(d, P + " tỉ lệ kèm"), 0.0, 1);
            case 2451131 -> revive(k, pct(d, "hồi hp bằng " + P), 3.56, ALL); // [24511335]
            case 4450831 -> revive(k, pct(d, "tử vong bằng " + P), 2.30, ALL); // [44508335]
            case 3251531 -> kit.grant(To.SELF, DAMAGE_REDUCTION, 0.80, 3); // [1009030]
            case 5150831 -> kit.boost(BoostType.DAMAGE, pct(d, "sát thương tăng " + P), when(When.STUNNED))
                    .killBansRevive(true).grant(To.SELF, DAMAGE_REDUCTION, 0.80, 3); // [1009030]
            case 4251031 -> hit(kit, STUN, pct(d, "có " + P + " tỉ lệ kèm"), 0.0, 2);
            case 4450711 -> hit(kit, STUN, pct(d, P + " kèm trạng thái"), 0.0, 2);
            case 5150911 -> {
                hit(kit, YOKAI_MARK, pct(d, "có " + P + " tỉ lệ kèm"), pct(d, "giảm " + P + " miễn"), 10);
                kit.boost(BoostType.DAMAGE_PER_DEBUFF, pct(d, "kỹ năng tăng " + P));
            }
            case 5350531 -> hit(kit, STUN, pct(d, "có " + P + " tỉ lệ làm choáng"), 0.0, 2);
            case 6150311 -> kit.rider(new Rider(To.HIT, REISHI_MARK, pct(d, "có " + P + " duy trì"),
                    pct(d, "giảm " + P + " tấn công"), 0.0, 2, Cond.ALWAYS, 0.0, false, 1, true));
            default -> { return null; }
        }
        return k;
    }

    // ---- viết tắt ----

    private static void hit(ActiveSkillKit kit, StatusEffectType type, double chance, double value, int turns) {
        kit.rider(To.HIT, type, chance, value, turns);
    }

    /** ^1($59...)(...): có đồng đội tử vong thì hồi sinh, không thì trị liệu {@code count} đồng đội HP thấp nhất. */
    private static void revive(Draft k, double reviveHeal, double elseHeal, int count) {
        k.target = SkillTargetType.LOWEST_HP_ALLY;
        k.revive = true;
        k.heal = reviveHeal;
        k.kit.reviveElse(elseHeal, count);
    }

    /** Kamehameha ($1 + TAB_Effect Type 101): tổng ST chia đều cho cả hàng dọc, mỗi mục tiêu có trần. */
    private static void split(Draft k, String d) {
        k.target = SkillTargetType.LANE_PIERCE;
        k.split = true;
        k.kit.splitCap(pct(d, "không vượt quá " + P));
    }

    private static Cond when(When w) { return new Cond(w, 0.0); }

    private static Cond below(double hpPct) { return new Cond(When.HP_BELOW, hpPct); }

    private static Cond above(double hpPct) { return new Cond(When.HP_ABOVE, hpPct); }

    private static double pct(String text, String regex) { return num(text, regex) / 100.0; }

    private static double num(String text, String regex) {
        Matcher m = Pattern.compile(regex).matcher(text);
        return m.find() ? Double.parseDouble(m.group(1).replace(',', '.')) : 0.0;
    }
}
