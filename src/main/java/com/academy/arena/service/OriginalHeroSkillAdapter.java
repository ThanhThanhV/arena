package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalBufferCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.CombatPassiveType;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * GĐ 4.6 — Bộ chuyển dịch kỹ năng canonical từ bảng gốc TAB_Skill + TAB_Buffer sang SkillDefinition
 * chạy trực tiếp trong CombatEngineService (áp dụng chung cho toàn bộ 97 tướng APK, không hardcode từng tướng).
 *
 * Nguồn dữ liệu đã xác minh từ APK:
 *  - TAB_Skill.s_Script: mã $op quyết định mục tiêu (35 mã mục tiêu đã kiểm chứng), #id / ?id / &id trỏ TAB_Buffer.
 *  - TAB_Skill.StartRound & CoolRound: lượt xuất chiêu đầu tiên và hồi chiêu chuẩn xác.
 *  - TAB_Skill.HurtType: 1 = Vật lý, 2 = Ma pháp, 0 = Hỗ trợ/Buff/Hồi máu.
 *  - TAB_Buffer: Flag, Type, LastTime, s_Show quyết định hiệu ứng trạng thái và số lượt duy trì.
 *  - TAB_Skill.s_Describe (đúng cấp kỹ năng đã mở khóa): cung cấp % hệ số sát thương / hồi máu / xác suất.
 */
@Service
public class OriginalHeroSkillAdapter {

    private static final Pattern OP_PATTERN = Pattern.compile("\\$(\\d+)");
    private static final Pattern ID_PATTERN = Pattern.compile("(\\d{5,})");
    private static final Pattern MULTI_HIT_PATTERN = Pattern.compile("(\\d+)\\s*lần\\s*(\\d+(?:[.,]\\d+)?)\\s*%", Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern MULTI_HIT_X_PATTERN = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*%\\s*[x×]\\s*(\\d+)", Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern MULTI_HIT_TOTAL_PATTERN = Pattern.compile("(\\d+)\\s*lần\\s*tổng\\s*(\\d+(?:[.,]\\d+)?)\\s*%", Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern DAMAGE_PCT_PATTERN = Pattern.compile(
            "(?:(?:gây|tạo)[^.;]{0,70}?(\\d+(?:[.,]\\d+)?)\\s*%|(?:sát thương|s\\.thương|st)[^.;]{0,35}?(\\d+(?:[.,]\\d+)?)\\s*%)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern SELF_MAX_HP_TRUE_DMG_PATTERN = Pattern.compile(
            "sát\\s*thương\\s*thực[^.;]{0,40}?(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:giới\\s*hạn\\s*hp|hp\\s*tối\\s*đa)\\s*(?:của\\s*)?bản\\s*thân",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern HEAL_ATK_PCT_PATTERN = Pattern.compile(
            "(?:hồi(?:\\s*phục)?\\s*(?:hp|máu)[^.;]{0,45}?(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:lực\\s*công|tấn\\s*công|công)|(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:lực\\s*công|tấn\\s*công|công)[^.;]{0,25}?hồi)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern HEAL_MAX_HP_PATTERN = Pattern.compile(
            "hồi(?:\\s*phục)?[^.;]{0,40}?(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:hp\\s*tối\\s*đa|sinh\\s*lực\\s*tối\\s*đa)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern HEAL_SELF_HP_PATTERN = Pattern.compile(
            "hồi hp bằng tối đa (\\d+(?:[.,]\\d+)?)\\s*% hp bản thân");
    private static final Pattern SHIELD_PCT_PATTERN = Pattern.compile(
            "khiên[^.;]{0,55}?(\\d+(?:[.,]\\d+)?)\\s*%",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern SKILL_LIFESTEAL_PATTERN = Pattern.compile(
            "(?:hồi(?:\\s*phục)?[^.;]{0,35}?(\\d+(?:[.,]\\d+)?)\\s*%[^.;]{0,20}?(?:sát\\s*thương|s\\.thương|st)|dựa\\s*vào\\s*(\\d+(?:[.,]\\d+)?)\\s*%[^.;]{0,20}?(?:sát\\s*thương|s\\.thương|st)[^.;]{0,25}?hồi)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern COUNTER_CHANCE_PATTERN = Pattern.compile(
            "(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:tỉ\\s*lệ|tỷ\\s*lệ|sẽ)?\\s*phản\\s*(?:kích|công)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern CHANCE_PCT_PATTERN = Pattern.compile(
            "(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:tỉ\\s*lệ|tỷ\\s*lệ|xác\\s*suất|kèm|gây)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern BUFF_POWER_PCT_PATTERN = Pattern.compile(
            "(?:tăng|giảm)\\s*(\\d+(?:[.,]\\d+)?)\\s*%",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern ANY_PCT_PATTERN = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*%");

    /** TAB_EffectShow[23] = "Lời nguyền". */
    private static final int EFFECT_SHOW_CURSE = 23;
    /** TAB_EffectShow[6] = "Trầm mặc". */
    private static final int EFFECT_SHOW_SILENCE = 6;
    /** 30% lực công (TAB_EffectShow[23], TAB_Effect.u_ParamVal1). Meliodas cũng 30% theo mô tả kỹ năng (Q29). */
    static final double CURSE_ATK_PCT = 0.30;
    private static final Pattern CURSE_ATTACH_PATTERN = Pattern.compile(
            "(?:(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:(?:tỉ|tỷ) lệ )?)?(?:gây|kèm|tăng|thêm)(?:(?!(?:tỉ|tỷ) lệ)[^%,.;]){0,30}?\\{?lời nguyền");
    private static final Pattern DEBUFF_LAYER_PATTERN = Pattern.compile(
            "cứ có 1 tầng[^%]*?tăng (\\d+)% hệ số kỹ năng, tối đa (\\d+)%");
    private static final Pattern CURSE_SURGE_PATTERN = Pattern.compile(
            "kỹ năng có (\\d+)% (?:tỉ|tỷ) lệ phát động[^%]*? x(\\d+(?:[.,]\\d+)?), kèm (?:tỉ|tỷ) lệ \\{lời nguyền\\} tăng (\\d+)%");
    private static final Pattern SCRIPT_SECOND_WEIGHT_PATTERN = Pattern.compile("_\\d+\\)\\([^)]*_(\\d+)\\)");

    public record CompiledKit(
            String normalAttackName,
            SkillDefinition activeSkill1,
            SkillDefinition ultimateSkill,
            String passiveName,
            String passiveDesc,
            boolean magicDamage,
            CombatPassiveType combatPassiveType,
            String passive2Name,
            String passive2Desc,
            double passive2Value,
            double passiveCounterChance
    ) {
        public CompiledKit(
                String normalAttackName,
                SkillDefinition activeSkill1,
                SkillDefinition ultimateSkill,
                String passiveName,
                String passiveDesc,
                boolean magicDamage
        ) {
            this(normalAttackName, activeSkill1, ultimateSkill, passiveName, passiveDesc, magicDamage,
                    null, "", "", 0.0, 0.50);
        }
    }

    private final OriginalBufferCatalog bufferCatalog;

    public OriginalHeroSkillAdapter(OriginalBufferCatalog bufferCatalog) {
        this.bufferCatalog = bufferCatalog;
    }

    public CompiledKit compile(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        String normalName = (profile.normalAttack() == null || profile.normalAttack().name().isBlank())
                ? "Đánh thường"
                : profile.normalAttack().name();

        List<OriginalHeroSkillLevel> activeSkills = new ArrayList<>();
        List<OriginalHeroSkillLevel> passiveSkills = new ArrayList<>();

        if (profile.skills() != null) {
            for (var slot : profile.skills()) {
                if (!slot.unlocked() || slot.sourceSkill() == null) continue;
                OriginalHeroSkillLevel sk = slot.sourceSkill();
                if (sk.type() == 2) {
                    activeSkills.add(sk);
                } else if (sk.type() == 3) {
                    passiveSkills.add(sk);
                }
            }
        }

        // Sắp xếp kỹ năng chủ động theo đúng vị trí (slot 1 / startRound 1 trước, slot 3 / startRound 2 sau)
        activeSkills.sort(Comparator
                .comparingInt(OriginalHeroSkillLevel::startRound)
                .thenComparingInt(OriginalHeroSkillLevel::position)
                .thenComparingLong(OriginalHeroSkillLevel::groupId));

        boolean isMagic = resolveMagicDamage(profile, activeSkills);

        SkillDefinition skill1 = activeSkills.size() >= 1
                ? compileActiveSkill(activeSkills.get(0))
                : unavailableSkill();
        SkillDefinition skill2 = activeSkills.size() >= 2
                ? compileActiveSkill(activeSkills.get(1))
                : unavailableSkill();

        String passiveName = passiveSkills.isEmpty() ? "" : passiveSkills.get(0).name();
        String passiveDesc = passiveSkills.stream()
                .map(s -> s.name() + ": " + s.description())
                .reduce((a, b) -> a + " | " + b)
                .orElse("");

        CompiledPassive cp = (profile.originalHeroId() == 52517L)
                ? CompiledPassive.NONE
                : compileCombatPassive(passiveSkills);

        return new CompiledKit(normalName, skill1, skill2, passiveName, passiveDesc, isMagic,
                cp.type(), cp.name(), cp.desc(), cp.value(), cp.counterChance());
    }

    private record CompiledPassive(CombatPassiveType type, String name, String desc, double value, double counterChance) {
        static final CompiledPassive NONE = new CompiledPassive(null, "", "", 0.0, 0.50);
    }

    /** Biên dịch kỹ năng bị động chiến đấu (TAB_Skill type=3 có script kích hoạt) cho 95 tướng canonical. */
    private static CompiledPassive compileCombatPassive(List<OriginalHeroSkillLevel> passives) {
        if (passives == null || passives.isEmpty()) {
            return CompiledPassive.NONE;
        }
        for (OriginalHeroSkillLevel sk : passives) {
            // Ainz 525114 chỉ tăng ST lời nguyền (CurseKitSpec), không phải tăng ST lên mục tiêu có debuff
            if (sk.groupId() == 525114L) continue;
            // Nội tại đã làm riêng (Saber 435032, DIO 625044, Hiei 325164...) không được nhận diện lại theo từ khóa
            if (HeroPassiveKit.handles(sk.groupId())) continue;
            // Asta 515194: +10% ST lên mục tiêu Thiêu Đốt đã tính trong TransformKit
            if (sk.groupId() == 515194L) continue;
            String desc = sk.description() == null ? "" : sk.description();
            String lower = desc.toLowerCase(Locale.ROOT);
            String name = (sk.name() == null || sk.name().isBlank()) ? "Nội tại" : sk.name();

            // 1. Phản kích khi bị tấn công (Jotaro, Saber, Titania...)
            if ((lower.contains("bị tấn công") || lower.contains("chịu tấn công"))
                    && (lower.contains("phản kích") || lower.contains("phản công"))) {
                double chance = 0.50;
                Matcher cm = COUNTER_CHANCE_PATTERN.matcher(desc);
                if (cm.find()) {
                    double p = parsePct(cm.group(1));
                    if (p >= 0.15 && p <= 1.0) chance = p;
                } else if (lower.contains("chắn chắn") || lower.contains("chắc chắn")) {
                    chance = 1.0;
                }
                double dmgMult = sk.groupId() == 235082L ? 1.00 : 0.80; // Titania: mô tả không ghi hệ số, TAB_Effect 23508210 = 100%
                Matcher dm = DAMAGE_PCT_PATTERN.matcher(desc);
                if (dm.find()) {
                    String g = dm.group(1) != null ? dm.group(1) : dm.group(2);
                    double v = parsePct(g);
                    if (v >= 0.30 && v <= 2.0) dmgMult = v;
                } else {
                    Matcher atkM = Pattern.compile("bằng\\s*(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:lực\\s*công|tấn\\s*công|công)",
                            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE).matcher(desc);
                    if (atkM.find()) {
                        double v = parsePct(atkM.group(1));
                        if (v >= 0.30 && v <= 2.0) dmgMult = v;
                    }
                }
                return new CompiledPassive(CombatPassiveType.COUNTER_ATTACK, name, desc, dmgMult, chance);
            }

            // 2. Tạo Khiên đầu lượt (Valkyrie...)
            if (lower.contains("bắt đầu mỗi lượt") && lower.contains("khiên")) {
                double shieldVal = 0.12;
                Matcher sm = SHIELD_PCT_PATTERN.matcher(desc);
                if (sm.find()) {
                    double v = parsePct(sm.group(1));
                    if (v >= 0.05 && v <= 0.35) shieldVal = v;
                }
                boolean teamShield = lower.contains("phe ta") || lower.contains("đồng đội") || lower.contains("đơn vị hp thấp nhất");
                return new CompiledPassive(
                        teamShield ? CombatPassiveType.START_ROUND_TEAM_SHIELD : CombatPassiveType.START_ROUND_SELF_SHIELD,
                        name, desc, shieldVal, 0.50);
            }

            // 3. Tăng sát thương lên mục tiêu đang có debuff (Asuna, Kakashi, Killua, Asta...)
            if ((lower.contains("mất hp") || lower.contains("choáng") || lower.contains("thiêu đốt")
                    || lower.contains("trúng độc") || lower.contains("debuff") || lower.contains("trạng thái xấu"))
                    && (lower.contains("sát thương") || lower.contains("s.thương")) && lower.contains("tăng")) {
                double bonus = 0.15;
                Matcher bm = Pattern.compile("tăng\\s*(\\d+(?:[.,]\\d+)?)\\s*%").matcher(desc);
                if (bm.find()) {
                    double v = parsePct(bm.group(1));
                    if (v >= 0.03 && v <= 0.50) bonus = v;
                }
                return new CompiledPassive(CombatPassiveType.BONUS_VS_DEBUFFED, name, desc, bonus, 0.50);
            }

            // 4. Kết liễu / tăng ST lên mục tiêu thấp máu (Marisa, Kenshiro, Beerus...)
            if ((lower.contains("hp thấp hơn 50%") || lower.contains("đánh bại đối thủ") || lower.contains("kích sát"))
                    && (lower.contains("sát thương") || lower.contains("hồi phục hp"))) {
                double bonus = 0.15;
                Matcher bm = Pattern.compile("tăng\\s*(\\d+(?:[.,]\\d+)?)\\s*%").matcher(desc);
                if (bm.find()) {
                    double v = parsePct(bm.group(1));
                    if (v >= 0.05 && v <= 0.45) bonus = v;
                }
                return new CompiledPassive(CombatPassiveType.EXECUTE_FINISHER, name, desc, bonus, 0.50);
            }

            // 5. Tích tầng tăng Công sau khi ra tay (Ichigo, Mikasa, Ayanami Rei...)
            if ((lower.contains("ra tay") || lower.contains("mỗi lần tấn công") || lower.contains("mỗi khi bị tấn công"))
                    && (lower.contains("tăng") && (lower.contains("lực công") || lower.contains("tấn công")))) {
                double perStack = 0.05;
                Matcher bm = Pattern.compile("tăng\\s*(\\d+(?:[.,]\\d+)?)\\s*%").matcher(desc);
                if (bm.find()) {
                    double v = parsePct(bm.group(1));
                    if (v >= 0.01 && v <= 0.15) perStack = v;
                }
                return new CompiledPassive(CombatPassiveType.RAMPING_ATK_ON_CAST, name, desc, perStack, 0.50);
            }

            // 6. Hồi HP đồng đội (Tsunade...)
            if ((lower.contains("hồi hp cho toàn thể phe ta") || lower.contains("hồi phục hp") && lower.contains("phe ta"))
                    && !lower.contains("tử vong")) {
                return new CompiledPassive(CombatPassiveType.POST_SKILL_HEAL_LOWEST, name, desc, 0.35, 0.50);
            }
        }
        return CompiledPassive.NONE;
    }

    /**
     * Xây dựng bộ quy tắc nguyên bản APK cho Gojo Satoru (52517):
     * - 525171 (Thuật thức Phản Chuyển-Hách): 10 hiệp đầu không hành động, nhưng mỗi khi địch hành động phản kích 97%–168% công ma pháp; từ hiệp 11 đánh thường 50% công ma pháp.
     * - 525173 (Lục Nhãn): đầu trận +5 tầng miễn sát thương 3%–6% (4 hiệp, không thể thanh tẩy); khi địch tử vong +6%–12% công (tối đa 3 tầng); khi địch hồi sinh truy sát 10%–20% ma pháp.
     * - 525174 (Triển khai Khoảng Trống Vô Tận): đầu trận mở lĩnh vực lên toàn bộ địch, tăng 15%–30% sát thương gây lên địch trong lĩnh vực.
     */
    public CombatUnit.GojoKitSpec buildGojoKit(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.originalHeroId() != 52517L) {
            return null;
        }
        double[] redTable = {0.97, 1.17, 1.40, 1.45, 1.51, 1.57, 1.62, 1.68};
        double[] drTable = {0.03, 0.04, 0.05, 0.052, 0.054, 0.056, 0.058, 0.06};
        double[] atkKillTable = {0.06, 0.08, 0.10, 0.104, 0.108, 0.112, 0.116, 0.12};
        double[] chaseTable = {0.10, 0.15, 0.20, 0.20, 0.20, 0.20, 0.20, 0.20};
        double[] domainTable = {0.15, 0.20, 0.25, 0.26, 0.27, 0.28, 0.29, 0.30};

        int lv1 = 1;
        boolean sixEyes = false;
        int lv3 = 1;
        boolean domain = false;
        int lv4 = 1;
        if (profile.skills() != null) {
            for (var slot : profile.skills()) {
                if (!slot.unlocked() || slot.sourceSkill() == null) continue;
                int lv = Math.max(1, Math.min(8, slot.sourceSkill().level()));
                long gid = slot.groupId();
                if (gid == 525171L) lv1 = lv;
                else if (gid == 525173L) { sixEyes = true; lv3 = lv; }
                else if (gid == 525174L) { domain = true; lv4 = lv; }
            }
        }
        return new CombatUnit.GojoKitSpec(
                redTable[lv1 - 1],
                0.50,
                sixEyes,
                drTable[lv3 - 1],
                atkKillTable[lv3 - 1],
                chaseTable[lv3 - 1],
                domain,
                domainTable[lv4 - 1]
        );
    }

    /**
     * Belldandy — Ánh Sáng Thiên Giới (TAB_Skill 4450631..4450638): từ Lv2 "Sau khi Kết Giới mất đi,
     * tất cả đội hồi HP bằng X% lực công" (82% → 118%). Đọc thẳng X từ mô tả của cấp đang mở.
     */
    public double buildSoulBarrierExpireHealPct(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.skills() == null) return 0.0;
        return buildSoulBarrierExpireHealPct(profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.sourceSkill() != null)
                .map(slot -> slot.sourceSkill()).toList());
    }

    public double buildSoulBarrierExpireHealPct(List<OriginalHeroSkillLevel> skills) {
        return skills.stream().filter(s -> s != null && s.groupId() == 445063L)
                .max(java.util.Comparator.comparingInt(OriginalHeroSkillLevel::level))
                .map(s -> parseSoulBarrierExpireHealPct(s.description()))
                .orElse(0.0);
    }

    /** Mikasa 115121 {Bình tĩnh}: "tăng X% bạo kích và Y% miễn S.Thương" — Y nằm ở effectPower, X đọc ở đây. */
    static double parseCalmCrit(String desc) {
        return desc == null ? 0.0 : firstPct(desc.toLowerCase(Locale.ROOT), "tăng (\\d+(?:[.,]\\d+)?)\\s*% bạo kích");
    }

    public static double parseSoulBarrierExpireHealPct(String desc) {
        if (desc == null) return 0.0;
        Matcher m = Pattern.compile("kết giới mất đi[^%]*?hồi\\s*hp\\s*bằng\\s*(\\d+(?:[.,]\\d+)?)\\s*%\\s*lực\\s*công",
                Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE).matcher(desc.toLowerCase(Locale.ROOT));
        return m.find() ? Double.parseDouble(m.group(1).replace(',', '.')) / 100.0 : 0.0;
    }

    /**
     * Thor (43513), TAB_Skill 4351341..4351348. Lv1-2 bảo hộ 1 đồng minh hàng sau,
     * Lv3-8 bảo hộ 2; hấp thu 50%, tăng miễn sát thương cho mục tiêu từ Lv2 và cho Thor từ Lv4.
     */
    public CombatUnit.ThorAssistSpec buildThorAssistSpec(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.originalHeroId() != 43513L || profile.skills() == null) return null;
        return buildThorAssistSpec(profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.sourceSkill() != null)
                .map(slot -> slot.sourceSkill()).toList());
    }

    public CombatUnit.ThorAssistSpec buildThorAssistSpec(List<OriginalHeroSkillLevel> skills) {
        int level = skills.stream().filter(s -> s != null && s.groupId() == 435134L)
                .mapToInt(OriginalHeroSkillLevel::level).max().orElse(0);
        if (level <= 0) return null;
        level = Math.max(1, Math.min(8, level));
        double[] allyDr = {0.0, 0.10, 0.20, 0.208, 0.216, 0.224, 0.232, 0.24};
        double[] selfDr = {0.0, 0.0, 0.0, 0.01, 0.02, 0.03, 0.04, 0.05};
        return new CombatUnit.ThorAssistSpec(level >= 3 ? 2 : 1, allyDr[level - 1], selfDr[level - 1]);
    }

    /**
     * Xây dựng bộ quy tắc Biến Hình chuẩn APK (GameConst.BUFFER.TYPE_108, Hero.lua:2268-2360)
     * cho đủ 4 tướng biến hình trong toàn bộ APK:
     * - 51502 Songoku: Super Saiyan (TAB_Skill 515023x / 515025x, Spine sanim_5150211 / sanim_5150211_1)
     * - 51519 Asta: Đồng Hóa Ác Ma (TAB_Skill 515192x / 515195x / 515197x, Spine sanim_5151911)
     * - 52513 Orochi: Chuyển đổi Trước/Sau biến hình (TAB_Skill 525134x / 525135x / 525137x, Spine sanim_5251311 / sanim_5251311_1)
     * - 43517 Asuka Langley: Bạo tẩu (TAB_Skill 435173x, cường hóa đánh thường 3 mục tiêu + Ấn Ký Sứ Đồ)
     */
    public CombatUnit.TransformKitSpec buildTransformKit(OriginalHeroCombatProfileService.CombatProfileDto profile, String baseAssetKey) {
        if (profile == null) {
            return null;
        }
        long hid = profile.originalHeroId();
        if (hid != 51502L && hid != 51519L && hid != 52513L && hid != 43517L) {
            return null;
        }
        int lv1 = 1;
        int lv2 = 1;
        int lv3 = 1;
        int lv4 = 1;
        boolean u2 = false;
        boolean u3 = false;
        boolean u4 = false;
        if (profile.skills() != null) {
            for (var slot : profile.skills()) {
                if (!slot.unlocked() || slot.sourceSkill() == null) continue;
                int lv = Math.max(1, Math.min(8, slot.sourceSkill().level()));
                long gid = slot.groupId();
                if (gid == hid * 10 + 1) lv1 = lv;
                else if (gid == hid * 10 + 2) { u2 = true; lv2 = lv; }
                else if (gid == hid * 10 + 3) { u3 = true; lv3 = lv; }
                else if (gid == hid * 10 + 4) { u4 = true; lv4 = lv; }
            }
        }
        return buildTransformKitInternal(hid, baseAssetKey, lv1, u2, lv2, u3, lv3, u4, lv4);
    }

    /** Dựng TransformKit cho quái/boss PvE nếu mô hình khớp 1 trong 4 tướng biến hình APK. */
    public CombatUnit.TransformKitSpec buildTransformKitForHeroId(long hid, int star, String baseAssetKey) {
        if (hid != 51502L && hid != 51519L && hid != 52513L && hid != 43517L) {
            return null;
        }
        int lv = star >= 10 ? 3 : (star >= 6 ? 2 : 1);
        return buildTransformKitInternal(hid, baseAssetKey, lv, true, lv, star >= 5, lv, star >= 6, lv);
    }

    private CombatUnit.TransformKitSpec buildTransformKitInternal(
            long hid, String baseAssetKey,
            int lv1, boolean u2, int lv2, boolean u3, int lv3, boolean u4, int lv4
    ) {
        String baseKey = (baseAssetKey == null || baseAssetKey.isBlank()) ? ("sanim_" + hid + "1") : baseAssetKey;
        String skinSuffix = "";
        int usIdx = baseKey.indexOf('_', "sanim_".length());
        if (usIdx > 0) {
            skinSuffix = baseKey.substring(usIdx);
        }

        if (hid == 51502L) {
            // Songoku — TAB_Skill[5150231..5150238] & TAB_Skill[5150251..5150258]
            double[] healPct = {0.20, 0.20, 0.20, 0.208, 0.216, 0.224, 0.232, 0.24};
            double[] atkPct = {0.15, 0.15, 0.30, 0.312, 0.324, 0.336, 0.348, 0.36};
            double[] drPct = {0.10, 0.10, 0.20, 0.208, 0.216, 0.224, 0.232, 0.24};
            double[] dmgPct = {0.05, 0.05, 0.15, 0.156, 0.162, 0.168, 0.174, 0.18};
            double[] kameMult = {3.22, 3.85, 4.51, 4.69, 4.87, 5.05, 5.23, 5.41};
            // 515023: "có thêm 10% tỉ lệ lời nguyền" so với Kamehameha cùng cấp (20%..48%)
            double[] curseChance = {0.30, 0.40, 0.50, 0.516, 0.532, 0.548, 0.564, 0.58};
            SkillDefinition kaioken = new SkillDefinition(
                    "Kaioken Kamehameha",
                    CombatScript.skill(515025, lv1).describe(),
                    SkillTargetType.LANE_PIERCE,
                    kameMult[lv1 - 1], 0.0,
                    null, 0.0, 2, 0.0,
                    false, 0.0, 0.0,
                    1, 1,
                    false, false, false, 1,
                    0.0, true, false, false, 0.0, false
            ).withCurse(SkillDefinition.CurseSpec.attach(CURSE_ATK_PCT, curseChance[lv1 - 1])).withScript(CombatScript.skill(515025, lv1).script());
            String targetModel = "sanim_5150211" + skinSuffix;
            return new CombatUnit.TransformKitSpec(
                    CombatUnit.TransformKind.GOKU_SUPER_SAIYAN,
                    u3,
                    "Super Saiyan",
                    baseKey,
                    targetModel,
                    0.50,
                    4,
                    healPct[lv3 - 1],
                    0.0,
                    atkPct[lv3 - 1],
                    dmgPct[lv3 - 1],
                    0.0,
                    drPct[lv3 - 1],
                    0.0,
                    true,
                    0.0,
                    kaioken,
                    null,
                    0.0, 0.0, 0.0, 0.0,
                    u4
            );
        }

        if (hid == 51519L) {
            // Asta — TAB_Skill[5151921..5151928], [5151951..5151958], [5151971..5151978]
            double[] saoBangMult = {1.05, 1.23, 1.45, 1.51, 1.56, 1.62, 1.68, 1.74};
            double[] saoBangBurn = {0.50, 0.65, 0.80, 0.83, 0.86, 0.90, 0.93, 0.96};
            double[] biNganMult = {3.10, 3.65, 4.30, 4.47, 4.64, 4.82, 4.99, 5.16};
            double[] lifeSteal = {0.10, 0.15, 0.20, 0.20, 0.20, 0.20, 0.20, 0.20};
            double[] reviveHp = {0.15, 0.20, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25};
            double[] burnDamage = {0.03, 0.07, 0.10, 0.11, 0.12, 0.13, 0.14, 0.15};
            double[] critAtk = {0.01, 0.02, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04};
            double[] critDamage = {0.02, 0.04, 0.06, 0.06, 0.06, 0.06, 0.06, 0.06};
            // Thiêu Đốt 15% lực công mỗi tầng: TAB_Effect[51519511], [51519711]
            SkillDefinition saoBangDen = new SkillDefinition(
                    "Sao Băng Đen",
                    "Gây ST vật lý rồi ST thực bằng 40% công lên 3 địch có HP thấp nhất, không CD, mỗi lần đánh có tỉ lệ kèm Thiêu Đốt.",
                    SkillTargetType.LOWEST_HP_ENEMIES_3,
                    saoBangMult[lv1 - 1], 0.0,
                    StatusEffectType.BURN, saoBangBurn[lv1 - 1], 2, 0.15,
                    false, 0.0, 0.0,
                    1, 1,
                    false, false, false, 1,
                    0.0, false, false, false, 0.0, false
            ).withScript(CombatScript.skill(515195, lv1).script());
            SkillDefinition tramMaBiNgan = new SkillDefinition(
                    "Trảm Ma Vô Hạn-Bỉ Ngạn",
                    "Gây 5 lần sát thương vật lý lên mục tiêu HP thấp nhất phe địch, 100% kèm Thiêu Đốt.",
                    SkillTargetType.LOWEST_HP_ENEMY,
                    biNganMult[lv3 - 1], 0.0,
                    StatusEffectType.BURN, 1.00, 2, 0.15,
                    false, 0.0, 0.0,
                    2, 4,
                    false, false, false, 5,
                    0.0, false, false, false, 0.0, false
            ).withScript(CombatScript.skill(515197, lv3).script());
            String targetModel = "sanim_5151911" + skinSuffix;
            return new CombatUnit.TransformKitSpec(
                    CombatUnit.TransformKind.ASTA_DEVIL_UNION,
                    u2,
                    "Đồng Hóa Ác Ma",
                    baseKey,
                    targetModel,
                    0.80,
                    4,
                    0.0,
                    0.0,
                    0.0,
                    0.0,
                    0.0,
                    0.0,
                    lifeSteal[lv2 - 1],
                    true,
                    reviveHp[lv2 - 1],
                    saoBangDen,
                    u3 ? tramMaBiNgan : null,
                    0.0, 0.0, 0.0, 0.0,
                    u4,
                    new CombatUnit.TransformPassive(burnDamage[lv4 - 1], critAtk[lv4 - 1], critDamage[lv4 - 1],
                            0.0, 0.0, 0.0)
            );
        }

        if (hid == 52513L) {
            // Orochi — TAB_Skill[5251341..5251348], [5251351..5251358], [5251371..5251378]
            double[] shieldAtk = {0.80, 1.20, 1.40, 1.45, 1.51, 1.56, 1.62, 1.68};
            double[] drAfter = {0.10, 0.10, 0.15, 0.156, 0.162, 0.168, 0.174, 0.18};
            double[] magicAfter = {0.00, 0.05, 0.10, 0.104, 0.108, 0.112, 0.116, 0.12};
            double[] magicBefore = {0.10, 0.15, 0.20, 0.208, 0.216, 0.224, 0.232, 0.24};
            double[] s1Mult = {1.05, 1.25, 1.50, 1.56, 1.62, 1.68, 1.74, 1.80};
            double[] s1Chance = {0.40, 0.60, 0.80, 0.83, 0.86, 0.90, 0.93, 0.96};
            double[] s1Charm = {0.20, 0.30, 0.40, 0.40, 0.40, 0.40, 0.40, 0.40};
            double[] s3Mult = {1.04, 1.25, 1.50, 1.56, 1.62, 1.68, 1.74, 1.80};
            double[] s3Ls = {0.15, 0.20, 0.25, 0.26, 0.27, 0.28, 0.29, 0.30};
            SkillDefinition thanChiKinh = new SkillDefinition(
                    "Thần Chỉ Kính",
                    "Gây sát thương ma pháp cho 3 mục tiêu có HP thấp nhất phe địch, tỉ lệ kèm Lời Nguyền và Mê Hoặc.",
                    SkillTargetType.LOWEST_HP_ENEMIES_3,
                    s1Mult[lv1 - 1], 0.0,
                    StatusEffectType.CHARM, s1Charm[lv1 - 1], 2, 0.0,
                    false, 0.0, 0.0,
                    1, 2,
                    false, false, false, 1,
                    0.0, false, false, false, 0.0, false
            ).withCurse(SkillDefinition.CurseSpec.attach(CURSE_ATK_PCT, s1Chance[lv1 - 1])).withScript(CombatScript.skill(525135, lv1).script());
            SkillDefinition thienChiTaiQuyet = new SkillDefinition(
                    "Thiên Chi Tài Quyết",
                    "Gây sát thương ma pháp lên toàn thể địch, kèm Lời Nguyền và hút HP.",
                    SkillTargetType.ALL_ENEMIES,
                    s3Mult[lv3 - 1], 0.0,
                    null, 0.0, 2, 0.0,
                    false, 0.0, 0.0,
                    2, 4,
                    false, false, false, 1,
                    0.0, false, false, false, s3Ls[lv3 - 1], false
            ).withCurse(new SkillDefinition.CurseSpec(List.of(1.0), CURSE_ATK_PCT, 2,
                    true, lv3 >= 2 ? 0.10 : 0.0, 0.40, false, 0.0, 1.0, 0.0)).withScript(CombatScript.skill(525137, lv3).script());
            String targetModel = "sanim_5251311" + skinSuffix;
            return new CombatUnit.TransformKitSpec(
                    CombatUnit.TransformKind.OROCHI_DUAL_FORM,
                    u4,
                    "Sau khi biến hình",
                    baseKey,
                    targetModel,
                    0.40,
                    1,
                    0.0,
                    shieldAtk[lv4 - 1],
                    0.0,
                    magicAfter[lv4 - 1],
                    magicBefore[lv4 - 1],
                    drAfter[lv4 - 1],
                    0.0,
                    false,
                    0.0,
                    thanChiKinh,
                    u3 ? thienChiTaiQuyet : null,
                    0.0, 0.0, 0.0, 0.0,
                    u4
            );
        }

        // Asuka Langley (43517) — TAB_Skill[4351731..4351738]: Bạo tẩu
        double[] asukaMult = {0.60, 0.80, 1.00, 1.04, 1.08, 1.12, 1.16, 1.20};
        double[] markChance = {0.40, 0.50, 0.60, 0.60, 0.60, 0.60, 0.60, 0.60};
        double[] critResDown = {0.01, 0.02, 0.03, 0.03, 0.03, 0.03, 0.03, 0.04};
        double[] detonateHp = {0.02, 0.03, 0.05, 0.06, 0.06, 0.07, 0.07, 0.08};
        // TAB_Skill[4351741..4351748]: Sứ Đồ Hóa (bị tấn công thì gắn ấn ký; phần Phòng ST khác thường của cả đội nằm ở HeroPassiveEngine)
        double[] counterMark = {0.40, 0.50, 0.60, 0.62, 0.65, 0.67, 0.70, 0.72};
        return new CombatUnit.TransformKitSpec(
                CombatUnit.TransformKind.ASUKA_BERSERK,
                u3,
                "Bạo tẩu",
                baseKey,
                baseKey,
                1.0,
                99,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                false, 0.0,
                null, null,
                asukaMult[lv3 - 1],
                markChance[lv3 - 1],
                critResDown[lv3 - 1],
                detonateHp[lv3 - 1],
                u4,
                new CombatUnit.TransformPassive(0.0, 0.0, 0.0, counterMark[lv4 - 1], critResDown[lv4 - 1],
                        detonateHp[lv4 - 1])
        );
    }

    public static SkillDefinition unavailableSkill() {
        return new SkillDefinition(
                "Chưa mở khóa", "Kỹ năng chưa mở ở cấp sao hiện tại.",
                SkillTargetType.FRONT_SINGLE, 0.0, 0.0, null, 0.0, 0, 0.0,
                false, 0.0, 0.0, Integer.MAX_VALUE, 1,
                false, false, false, 1
        );
    }

    public SkillDefinition compileActiveSkill(OriginalHeroSkillLevel skill) {
        String name = (skill.name() == null || skill.name().isBlank()) ? "Kỹ năng" : skill.name();
        String desc = skill.description() == null ? "" : skill.description();
        String lower = desc.toLowerCase(Locale.ROOT);
        String script = skill.script() == null ? "" : skill.script();

        boolean ignoreControl = skill.ignoreControl() > 0 || lower.contains("bỏ qua khống chế");
        double selfMaxHpTrueDamagePct = 0.0;
        Matcher trueHpM = SELF_MAX_HP_TRUE_DMG_PATTERN.matcher(desc);
        if (trueHpM.find()) {
            selfMaxHpTrueDamagePct = Math.max(0.03, Math.min(0.40, parsePct(trueHpM.group(1))));
        }
        boolean isOffensiveSkill = skill.hurtType() > 0 || selfMaxHpTrueDamagePct > 0.0;

        SkillTargetType targetType = resolveTargetType(script, lower, isOffensiveSkill ? Math.max(1, skill.hurtType()) : 0);
        int firstCastRound = Math.max(1, skill.startRound());
        // TAB_Skill.CoolDown = số hiệp nghỉ giữa 2 lần tung chiêu (VD: CD=1 -> Hiệp 1 tung, Hiệp 2 nghỉ, Hiệp 3 tung lại;
        // CD=3 -> Hiệp 1 tung, Hiệp 2-4 nghỉ, Hiệp 5 tung lại). Trong CombatEngineService, tickCooldownsForNewRound()
        // giảm CD đi 1 vào đầu mỗi hiệp sau nên chu kỳ chính xác = CoolDown + 1 (nếu CoolDown > 0).
        int cooldown = skill.cooldown() > 0 ? skill.cooldown() + 1 : 1;

        // Kamehameha: script ghi $1 nhưng biên bản gốc chia sát thương cho cả hàng dọc của mục tiêu
        if (targetType == SkillTargetType.LANE_SINGLE && lower.contains("mỗi mục tiêu không vượt quá")) targetType = SkillTargetType.LANE_PIERCE;

        // 1. Sát thương & số hit
        double multiplier = 0.0;
        int hitCount = 1;
        boolean splitsDamage = skill.hurtType() > 0
                && (lower.contains("phân chia") || lower.contains("chia đều")
                || (lower.contains("tổng s.thương") && (lower.contains("tất cả đơn vị") || lower.contains("toàn thể"))));
        if (splitsDamage && (lower.contains("tất cả đơn vị địch cùng chịu") || lower.contains("toàn thể mục tiêu địch"))) {
            // Enuma Elish (Gilgamesh 425023) & Thương Viên Thần Cao Su (Luffy 415183): chia tổng ST lên toàn bộ địch (max 4x Công/đơn vị)
            targetType = SkillTargetType.ALL_ENEMIES;
        }
        if (skill.hurtType() > 0) {
            Matcher multiTotal = MULTI_HIT_TOTAL_PATTERN.matcher(desc);
            Matcher multiX = MULTI_HIT_X_PATTERN.matcher(desc);
            Matcher multi = MULTI_HIT_PATTERN.matcher(desc);
            if (multiTotal.find()) {
                // VD: Asta 515193 "3 lần tổng 310% ST vật lý" -> 3 hit, tổng hệ số 3.10
                hitCount = Math.max(1, Math.min(8, Integer.parseInt(multiTotal.group(1))));
                multiplier = parsePct(multiTotal.group(2));
            } else if (multiX.find()) {
                // VD: Kirito 315173 "124% x2 sát thương" -> 2 hit, tổng hệ số 2.48
                hitCount = Math.max(1, Math.min(8, Integer.parseInt(multiX.group(2))));
                multiplier = parsePct(multiX.group(1)) * hitCount;
            } else if (multi.find()) {
                hitCount = Math.max(1, Math.min(8, Integer.parseInt(multi.group(1))));
                // Tổng hệ số sát thương = số đòn * % mỗi đòn (VD: Mikasa 3 lần 106% = 318% chia 3 hit)
                multiplier = parsePct(multi.group(2)) * hitCount;
            } else {
                Matcher dmg = DAMAGE_PCT_PATTERN.matcher(desc);
                if (dmg.find()) {
                    String g = dmg.group(1) != null ? dmg.group(1) : dmg.group(2);
                    multiplier = parsePct(g);
                } else {
                    Matcher any = ANY_PCT_PATTERN.matcher(desc);
                    if (any.find()) {
                        multiplier = parsePct(any.group(1));
                    }
                }
            }
            // Vá lỗi typo mô tả APK trên Rimuru 635011 Lv.1 (bản gốc chép nhầm text Duel Disk 30%, Lv.2=217%, Lv.3=260% + Choáng)
            if (skill.groupId() == 635011L && skill.level() == 1 && lower.contains("duel disk")) {
                multiplier = 1.81;
            }
            if (multiplier <= 0.0) {
                multiplier = 1.25 + Math.max(0, skill.level() - 1) * 0.15;
            }
            double maxCap = splitsDamage ? 12.00 : 5.50; // Enuma Elish Lv.8 = 902%
            multiplier = Math.max(0.30, Math.min(maxCap, multiplier));
        }

        // 2. Hồi máu (theo Công, theo % HP tối đa, hoặc hút máu % sát thương) & Hồi sinh đồng đội
        double healMultiplier = 0.0;
        double healMaxHpPct = 0.0;
        double skillLifeStealPct = 0.0;
        boolean healSelfOnly = lower.contains("hồi cho bản thân")
                || lower.contains("hồi hp cho bản thân")
                || lower.contains("hp bản thân")
                || targetType == SkillTargetType.SELF;
        boolean revivesAlly = skill.hurtType() == 0
                && selfMaxHpTrueDamagePct <= 0.0
                && lower.contains("hồi sinh")
                && !lower.contains("cấm hồi sinh");
        if (lower.contains("hồi") && (lower.contains("hp") || lower.contains("máu") || lower.contains("sinh lực") || lower.contains("trị liệu"))) {
            Matcher lsM = SKILL_LIFESTEAL_PATTERN.matcher(desc);
            if (skill.hurtType() > 0 && lsM.find()) {
                String g = lsM.group(1) != null ? lsM.group(1) : lsM.group(2);
                skillLifeStealPct = Math.max(0.05, Math.min(0.80, parsePct(g)));
            }
            Matcher maxHpM = HEAL_MAX_HP_PATTERN.matcher(desc);
            if (maxHpM.find()) {
                healMaxHpPct = Math.min(0.80, parsePct(maxHpM.group(1)));
            }
            Matcher selfHpM = HEAL_SELF_HP_PATTERN.matcher(lower);
            if (healMaxHpPct <= 0.0 && skill.hurtType() > 0 && selfHpM.find()) {
                // Ainz 525113: "đồng thời hồi HP bằng tối đa 10%..18% HP bản thân" (TAB_Effect 52511312)
                healMaxHpPct = Math.min(0.80, parsePct(selfHpM.group(1)));
            }
            Matcher atkHealM = HEAL_ATK_PCT_PATTERN.matcher(desc);
            if (atkHealM.find()) {
                String g = atkHealM.group(1) != null ? atkHealM.group(1) : atkHealM.group(2);
                healMultiplier = Math.min(3.50, parsePct(g));
            } else if (skill.hurtType() == 0 && selfMaxHpTrueDamagePct <= 0.0 && healMaxHpPct <= 0.0 && isAllyTarget(targetType)) {
                Matcher any = ANY_PCT_PATTERN.matcher(desc);
                if (any.find()) {
                    healMultiplier = Math.max(0.50, Math.min(3.00, parsePct(any.group(1))));
                }
            }
        }

        // 3. Giải mã hiệu ứng trạng thái từ TAB_Buffer qua các ID trong s_Script
        List<OriginalBufferCatalog.BufferEntry> buffers = resolveBuffersFromScript(script);
        StatusEffectType effectType = null;
        int effectDuration = 2;
        boolean hasShieldBuffer = false;
        for (OriginalBufferCatalog.BufferEntry entry : buffers) {
            StatusEffectType mapped = OriginalBufferCatalog.mapToStatusEffect(entry);
            // Lời nguyền đi qua CurseSpec để không tranh chỗ với khống chế / buff đi kèm (Menethil, Sasuke, Meliodas)
            if (mapped == null || mapped == StatusEffectType.CURSE) continue;
            // Excalibur: buffer Type 43 chỉ là "tăng ST lên mục tiêu Cảm Điện" (SkillExtraKit), không phải buff Tăng Công
            if (skill.groupId() == 435031L && mapped == StatusEffectType.ATK_UP) continue;
            if (mapped == StatusEffectType.SHIELD) {
                hasShieldBuffer = true;
                if (entry.lastTime() > 0) effectDuration = Math.max(1, entry.lastTime());
                continue;
            }
            // Ưu tiên hiệu ứng khống chế / debuff khi đánh địch, hoặc buff khi hỗ trợ đồng minh
            if (effectType == null
                    || (isOffensiveSkill && mapped.isCrowdControl() && !effectType.isCrowdControl())
                    || (!isOffensiveSkill && mapped.isBuff() && !effectType.isBuff())) {
                effectType = mapped;
                if (entry.lastTime() > 0) {
                    effectDuration = Math.max(1, Math.min(4, entry.lastTime()));
                }
            }
        }
        // Fallback cho Rimuru 635011 Lv.1 (Choáng 30%)
        if (skill.groupId() == 635011L && skill.level() == 1 && effectType == null) {
            effectType = StatusEffectType.STUN;
            effectDuration = 2;
        }

        SkillDefinition.CurseSpec curse = compileCurseSpec(skill, lower, script);
        if (curse != null && effectType == null) {
            // Sasuke 5351612..18 trỏ tới buffer không có trong TAB_Buffer → lấy khống chế đi kèm từ u_EffectShow
            for (var id : skill.effectShow()) {
                if (id.asInt() == EFFECT_SHOW_SILENCE) effectType = StatusEffectType.SILENCE;
            }
        }

        double effectChance = 0.0;
        double effectPower = 0.0;
        if (effectType != null) {
            boolean soulBarrier = buffers.stream().anyMatch(b -> b.id() >= 44506310L && b.id() <= 44506380L && b.id() % 10L == 0L);
            effectChance = soulBarrier ? 1.0 : ((skill.groupId() == 635011L && skill.level() == 1)
                    ? 0.30 : (selfMaxHpTrueDamagePct > 0.0 ? 1.0
                    : (curse != null ? resolveChanceNextToEffect(lower, effectType) : resolveEffectChance(desc, effectType))));
            effectPower = resolveEffectPower(desc, effectType);
            if (soulBarrier) {
                Matcher drMatcher = Pattern.compile("tăng\\s*(\\d+(?:[.,]\\d+)?)\\s*%\\s*miễn\\s*s\\.?thương\\s*ma\\s*pháp").matcher(lower);
                if (drMatcher.find()) effectPower = parsePct(drMatcher.group(1));
                healMultiplier = 0.0; // chỉ hồi khi Kết Giới mất đi (buildSoulBarrierExpireHealPct)
            }
        }

        // 4. Khiên / Thanh tẩy / Xua tan / Buff đội
        boolean grantsTeamShield = false;
        double teamShieldMult = 0.0;
        double selfShieldMult = 0.0;
        boolean shieldScalesWithHp = false;
        if (hasShieldBuffer || lower.contains("khiên")) {
            shieldScalesWithHp = lower.contains("khiên") && (lower.contains("hp tối đa") || lower.contains("giới hạn hp") || lower.contains("sinh lực"));
            double shieldMult = shieldScalesWithHp ? 0.15 : 1.00;
            Matcher shM = SHIELD_PCT_PATTERN.matcher(desc);
            if (shM.find()) {
                double parsed = parsePct(shM.group(1));
                shieldMult = shieldScalesWithHp
                        ? Math.max(0.05, Math.min(0.80, parsed))
                        : Math.max(0.40, Math.min(2.50, parsed));
            }
            if (isAllyTarget(targetType) && targetType != SkillTargetType.HIGHEST_ATK_ALLY && targetType != SkillTargetType.SELF) {
                grantsTeamShield = true;
                teamShieldMult = shieldMult;
            } else {
                selfShieldMult = shieldMult;
            }
        }

        // Loại bỏ cụm "không thể thanh tẩy" / "không bị thanh tẩy" trước khi nhận diện kỹ năng thanh tẩy đồng đội
        String cleanDesc = lower
                .replace("không thể thanh tẩy", "")
                .replace("ko thể thanh tẩy", "")
                .replace("không bị thanh tẩy", "")
                .replace("có thể thanh tẩy", "");
        boolean cleansesAllies = cleanDesc.contains("thanh tẩy")
                || cleanDesc.contains("xóa hiệu quả bất lợi")
                || cleanDesc.contains("xóa debuff")
                || cleanDesc.contains("giải trừ hiệu quả bất lợi");
        boolean dispelsEnemies = lower.contains("xua tan")
                || lower.contains("xóa buff")
                || lower.contains("xóa hiệu quả có lợi")
                || lower.contains("tước bỏ");
        boolean grantsTeamBuff = (!isOffensiveSkill || hasAllyOperatorInScript(script))
                && effectType != null && effectType.isBuff()
                && (targetType == SkillTargetType.ALL_ALLIES
                || lower.contains("toàn thể phe ta")
                || lower.contains("toàn phe ta")
                || lower.contains("mọi mục tiêu phe ta")
                || lower.contains("đồng đội"));

        return new SkillDefinition(
                name,
                desc,
                targetType,
                multiplier,
                healMultiplier,
                effectType,
                effectChance,
                effectDuration,
                effectPower,
                grantsTeamShield,
                teamShieldMult,
                selfShieldMult,
                firstCastRound,
                cooldown,
                cleansesAllies,
                dispelsEnemies,
                grantsTeamBuff,
                hitCount,
                healMaxHpPct,
                splitsDamage,
                revivesAlly,
                shieldScalesWithHp,
                skillLifeStealPct,
                healSelfOnly,
                ignoreControl,
                selfMaxHpTrueDamagePct,
                curse,
                script
        );
    }

    /**
     * Cơ chế {Lời nguyền} của một dòng TAB_Skill. Nhận diện bằng u_EffectShow có 23 (TAB_EffectShow[23] = Lời nguyền);
     * xác suất từng tầng đọc từ s_Describe vì TAB_Effect.EffectOdds của mọi dòng lời nguyền đều là 100.
     */
    static SkillDefinition.CurseSpec compileCurseSpec(OriginalHeroSkillLevel skill, String lower, String script) {
        boolean attaches = false;
        for (var id : skill.effectShow()) {
            attaches |= id.asInt() == EFFECT_SHOW_CURSE;
        }
        boolean detonates = lower.contains("lời nguyền bộc phát ngay");
        if (!attaches && !detonates) {
            return null;
        }
        int surgeAt = lower.indexOf("; kỹ năng có");
        String main = surgeAt >= 0 ? lower.substring(0, surgeAt) : lower;
        List<Double> chances = new ArrayList<>();
        if (attaches) {
            if (skill.groupId() == 535053L && skill.level() == 1) {
                // s_Describe Lv.1 chép nhầm hệ số ST (71%) vào tỉ lệ lời nguyền; src/datai ghi đúng 40% và Lv.1 không có Choáng.
                chances.add(0.40);
            } else {
                Matcher m = CURSE_ATTACH_PATTERN.matcher(main);
                while (m.find()) {
                    chances.add(m.group(1) == null ? 1.0 : parsePct(m.group(1)));
                }
                if (chances.isEmpty()) chances.add(1.0);
            }
        }
        double layerBonus = 0.0;
        double layerCap = 0.0;
        Matcher layer = DEBUFF_LAYER_PATTERN.matcher(main);
        if (layer.find()) {
            layerBonus = parsePct(layer.group(1));
            layerCap = parsePct(layer.group(2));
        }
        double surgeChance = 0.0;
        double surgeMult = 1.0;
        double surgeCurse = 0.0;
        Matcher surge = CURSE_SURGE_PATTERN.matcher(lower);
        if (surge.find()) {
            // s_Script "(..._70)(..._30)": trọng số thực thi; mô tả Lv.2 ghi 20% nhưng script vẫn là 30.
            Matcher weight = SCRIPT_SECOND_WEIGHT_PATTERN.matcher(script);
            surgeChance = weight.find() ? parsePct(weight.group(1)) : parsePct(surge.group(1));
            surgeMult = Double.parseDouble(surge.group(2).replace(',', '.'));
            surgeCurse = Math.min(1.0, parsePct(surge.group(3)));
        }
        return new SkillDefinition.CurseSpec(chances,
                CURSE_ATK_PCT, 2,
                lower.contains("nếu đơn vị mang hiệu quả debuff"), layerBonus, layerCap,
                detonates, surgeChance, surgeMult, surgeCurse);
    }

    /** Nội tại dạng buff riêng của tướng (Sasuke, Gilgamesh, Tohka, Yhwach...); null nếu không có. */
    public HeroPassiveKit buildPassiveKit(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.skills() == null) return null;
        List<OriginalHeroSkillLevel> skills = new ArrayList<>(profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.sourceSkill() != null)
                .map(OriginalHeroCombatProfileService.SkillSlotDto::sourceSkill)
                .toList());
        skills.add(profile.normalAttack());
        return HeroPassiveKit.of(skills);
    }

    public CombatUnit.CurseKitSpec buildCurseKit(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.skills() == null) return null;
        return buildCurseKit(profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.sourceSkill() != null)
                .map(OriginalHeroCombatProfileService.SkillSlotDto::sourceSkill)
                .toList());
    }

    /** Nội tại {Lời nguyền}, số liệu đọc thẳng từ s_Describe của cấp đang mở. Trả về null nếu tướng không có. */
    public CombatUnit.CurseKitSpec buildCurseKit(List<OriginalHeroSkillLevel> skills) {
        for (OriginalHeroSkillLevel sk : skills) {
            if (sk == null || sk.type() != 3) continue;
            String d = sk.description() == null ? "" : sk.description().toLowerCase(Locale.ROOT);
            CombatUnit.CurseKitSpec kit = switch ((int) sk.groupId()) {
                case 515024 -> new CombatUnit.CurseKitSpec(0, 0, 0, 0, 0, false, 0,
                        firstPct(d, "(\\d+(?:[.,]\\d+)?)\\s*% tỉ lệ chuyển hóa"), 0, false);
                case 525014 -> new CombatUnit.CurseKitSpec(
                        firstPct(d, "(\\d+(?:[.,]\\d+)?)\\s*% tỉ lệ kèm trạng thái"), CURSE_ATK_PCT,
                        firstPct(d, "s\\.thương tăng (\\d+(?:[.,]\\d+)?)\\s*%"), 0, 0, false, 0, 0, 0, false);
                case 525114 -> new CombatUnit.CurseKitSpec(0, 0, 0,
                        firstPct(d, "lời nguyền bằng (\\d+(?:[.,]\\d+)?)\\s*% lực công"),
                        firstInt(d, "xóa ngẫu nhiên (\\d+) trạng thái debuff cho bản thân"),
                        d.contains("làm nổ tất cả lời nguyền"), 0, 0, 0, false);
                case 535054 -> new CombatUnit.CurseKitSpec(0, 0, 0, 0, 0, false,
                        firstPct(d, "(\\d+(?:[.,]\\d+)?)\\s*% tỉ lệ kèm trạng thái"), 0, 0, false);
                case 545144 -> new CombatUnit.CurseKitSpec(0, 0, 0, 0, 0, false, 0, 0,
                        d.contains("tất cả đồng đội") ? 99 : firstInt(d, "(\\d+) đồng đội ngẫu nhiên"),
                        d.contains("đối với tất cả kẻ địch"));
                default -> null;
            };
            if (kit != null) return kit;
        }
        return null;
    }

    public SkillExtraKit buildSkillExtras(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.skills() == null) return null;
        return buildSkillExtras(profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.sourceSkill() != null)
                .map(OriginalHeroCombatProfileService.SkillSlotDto::sourceSkill)
                .toList());
    }

    /** Hiệu ứng nền của Saber, Esdese, Mikoto, Ishtar, Yhwach, DIO; số liệu đọc từ s_Describe của cấp đang mở. */
    public SkillExtraKit buildSkillExtras(List<OriginalHeroSkillLevel> skills) {
        SkillExtraKit.Slot s1 = SkillExtraKit.Slot.NONE;
        SkillExtraKit.Slot ult = SkillExtraKit.Slot.NONE;
        SkillExtraKit.HitEffect seal = null;
        double airChance = 0.0, airMult = 0.0, frozenBonus = 0.0, openingSlow = 0.0, provokedCounter = 0.0;
        boolean found = false;
        final String num = "(\\d+(?:[.,]\\d+)?)\\s*%";
        for (OriginalHeroSkillLevel sk : skills) {
            if (sk == null) continue;
            String d = sk.description() == null ? "" : sk.description().toLowerCase(Locale.ROOT);
            boolean known = true;
            switch ((int) sk.groupId()) {
                case 435031 -> s1 = new SkillExtraKit.Slot(List.of(), firstPct(d, "bỏ qua " + num + " phòng thủ"), null,
                        StatusEffectType.SHOCK, firstPct(d, "\\{cảm điện\\}[^%]*?" + num), false, false);
                case 435033 -> {
                    airChance = firstPct(d, "có " + num + " tỉ lệ kèm tấn công thêm");
                    airMult = firstPct(d, "sát thương bằng " + num);
                }
                case 225161 -> {
                    List<SkillExtraKit.HitEffect> list = new ArrayList<>();
                    list.add(SkillExtraKit.HitEffect.of(StatusEffectType.SPD_DOWN, firstPct(d, num + " tỉ lệ kèm"),
                            firstPct(d, num + " giảm tốc"), 2));
                    double atkDown = firstPct(d, "giảm " + num + " tấn công");
                    if (atkDown > 0.0) {
                        list.add(new SkillExtraKit.HitEffect(StatusEffectType.ATK_DOWN, 0.0, atkDown, 2, null, 0.0, true));
                    }
                    s1 = SkillExtraKit.Slot.effects(list);
                }
                case 225163 -> {
                    double chance = firstPct(d, num + " tỉ lệ kèm \\{giam cầm\\}");
                    double slowed = firstPct(d, "tỉ lệ giam cầm tăng " + num);
                    ult = SkillExtraKit.Slot.effects(List.of(new SkillExtraKit.HitEffect(StatusEffectType.FREEZE, chance, 0.0, 2,
                            StatusEffectType.SPD_DOWN, chance + slowed, false)));
                }
                case 225164 -> {
                    openingSlow = firstPct(d, "giảm " + num + " tốc độ");
                    frozenBonus = firstPct(d, "sát thương tăng " + num);
                }
                case 425101 -> s1 = SkillExtraKit.Slot.effects(List.of(SkillExtraKit.HitEffect.of(StatusEffectType.SHOCK,
                        firstPct(d, "có " + num + " tỉ lệ kèm trạng thái \\{cảm điện\\}"), SHOCK_ATK_PCT, 3)));
                case 425103 -> ult = SkillExtraKit.Slot.effects(List.of(new SkillExtraKit.HitEffect(StatusEffectType.STUN,
                        firstPct(d, "không ở trạng thái \\{cảm điện\\} có " + num), 0.0, 2,
                        StatusEffectType.SHOCK, firstPct(d, "đang ở trạng thái \\{cảm điện\\} có " + num), false)));
                case 425104 -> seal = SkillExtraKit.HitEffect.of(StatusEffectType.SEAL, firstPct(d, "có " + num + " tỉ lệ"), 0.0, 2);
                case 415121 -> s1 = SkillExtraKit.Slot.effects(List.of(SkillExtraKit.HitEffect.of(StatusEffectType.PHYS_GUARD_DOWN,
                        firstPct(d, num + " tỉ lệ tăng"), firstPct(d, "tỉ lệ tăng " + num), 4)));
                case 415123 -> ult = SkillExtraKit.Slot.effects(List.of(SkillExtraKit.HitEffect.of(StatusEffectType.CRIT_RES_DRAIN,
                        firstPct(d, num + " tỉ lệ hấp thu"), Math.max(0.01, firstPct(d, "tỉ lệ hấp thu " + num)), 99)));
                case 615031 -> s1 = SkillExtraKit.Slot.effects(List.of(SkillExtraKit.HitEffect.of(StatusEffectType.REISHI_MARK,
                        firstPct(d, "có " + num + " duy trì"), firstPct(d, "giảm " + num + " tấn công"), 2)));
                case 615033 -> ult = new SkillExtraKit.Slot(List.of(), firstPct(d, "bỏ qua " + num + " phòng ngự"),
                        StatusEffectType.REISHI_MARK, null, 0.0, true, d.contains("cấm hồi sinh"));
                case 625041 -> {
                    s1 = SkillExtraKit.Slot.effects(List.of(SkillExtraKit.HitEffect.of(StatusEffectType.PROVOKED,
                            firstPct(d, "có " + num + " tỉ lệ khiêu khích"), 0.0, 1)));
                    provokedCounter = firstPct(d, "bằng " + num + " giới hạn hp bản thân");
                }
                case 625043 -> ult = SkillExtraKit.Slot.effects(List.of(SkillExtraKit.HitEffect.of(StatusEffectType.TIME_STOP,
                        firstPct(d, num + " tỉ lệ kèm trạng thái \\{dừng thời gian\\}"), 0.0, 1)));
                default -> known = false;
            }
            found |= known;
        }
        if (!found) return null;
        if (seal != null) {
            List<SkillExtraKit.HitEffect> withSeal = new ArrayList<>(ult.effects());
            withSeal.add(seal);
            ult = SkillExtraKit.Slot.effects(withSeal);
        }
        return new SkillExtraKit(s1, ult, airChance, airMult, frozenBonus, openingSlow, provokedCounter);
    }

    /** TAB_Effect[42510111]: mỗi đòn trúng mục tiêu Cảm Điện thêm ST bằng 15% Công của người gây. */
    static final double SHOCK_ATK_PCT = 0.15;

    private static double firstPct(String text, String regex) {
        Matcher m = Pattern.compile(regex).matcher(text);
        return m.find() ? parsePct(m.group(1)) : 0.0;
    }

    private static int firstInt(String text, String regex) {
        Matcher m = Pattern.compile(regex).matcher(text);
        return m.find() ? Integer.parseInt(m.group(1)) : 0;
    }

    /** Kỹ năng vừa lời nguyền vừa khống chế: lấy đúng % đứng ngay trước tên khống chế thay vì % đầu tiên trong mô tả. */
    private static double resolveChanceNextToEffect(String lower, StatusEffectType effectType) {
        String keyword = switch (effectType) {
            case STUN -> "choáng";
            case SILENCE -> "trầm mặc";
            default -> null;
        };
        double chance = keyword == null ? 0.0
                : firstPct(lower, "(\\d+(?:[.,]\\d+)?)\\s*%[^%,.;]{0,40}?" + keyword);
        return chance > 0.0 ? chance : resolveEffectChance(lower, effectType);
    }

    private List<OriginalBufferCatalog.BufferEntry> resolveBuffersFromScript(String script) {
        if (script == null || script.isBlank() || bufferCatalog == null) {
            return List.of();
        }
        Set<Long> visited = new LinkedHashSet<>();
        List<OriginalBufferCatalog.BufferEntry> result = new ArrayList<>();
        collectIds(script, visited, result, 2);
        return result;
    }

    private void collectIds(String script, Set<Long> visited, List<OriginalBufferCatalog.BufferEntry> result, int depth) {
        if (depth <= 0 || script == null || script.isBlank()) return;
        Matcher m = ID_PATTERN.matcher(script);
        while (m.find()) {
            long id = Long.parseLong(m.group(1));
            if (!visited.add(id)) continue;
            bufferCatalog.find(id).ifPresent(entry -> {
                result.add(entry);
                if (entry.script() != null && !entry.script().isBlank()) {
                    collectIds(entry.script(), visited, result, depth - 1);
                }
            });
        }
    }

    /**
     * Ánh xạ chính xác toàn bộ 40 mã $op mục tiêu đã kiểm chứng trên 97 tướng APK.
     * Với kỹ năng tấn công có nhiều $op (VD: Tohka ($37|?...)($19#...) hoặc Iori ($32?...)($22#...)),
     * ưu tiên chọn $op đánh địch thay vì $op tự buff/hỗ trợ đứng trước!
     */
    private static SkillTargetType resolveTargetType(String script, String lowerDesc, int hurtType) {
        List<Integer> ops = new ArrayList<>();
        Matcher m = OP_PATTERN.matcher(script);
        while (m.find()) {
            ops.add(Integer.parseInt(m.group(1)));
        }
        if (!ops.isEmpty()) {
            if (hurtType > 0) {
                for (int op : ops) {
                    SkillTargetType mapped = mapOperatorToTarget(op);
                    if (mapped != null && !isAllyTarget(mapped)) {
                        return mapped;
                    }
                }
            }
            for (int op : ops) {
                SkillTargetType mapped = mapOperatorToTarget(op);
                if (mapped != null) {
                    return mapped;
                }
            }
        }
        return fallbackTargetFromDesc(lowerDesc, hurtType);
    }

    private static SkillTargetType mapOperatorToTarget(int op) {
        return switch (op) {
            case 1, 103 -> SkillTargetType.LANE_SINGLE;
            case 2 -> SkillTargetType.FRONT_SINGLE;
            case 60 -> SkillTargetType.ANY_FIGHTER_FIRST;
            case 73 -> SkillTargetType.ANY_FIGHTER_MAGE_FIRST;
            case 74 -> SkillTargetType.RANDOM_2_FIGHTER_MAGE_FIRST;
            case 3 -> SkillTargetType.BACK_SINGLE;
            case 4 -> SkillTargetType.LANE_PIERCE;
            case 5 -> SkillTargetType.FRONT_ROW;
            case 6 -> SkillTargetType.BACK_ROW;
            case 7 -> SkillTargetType.FRONT_MID_SINGLE;
            case 10 -> SkillTargetType.FRONT_AND_MID;
            case 76 -> SkillTargetType.MOST_CROWDED_ROW;
            case 12 -> SkillTargetType.MID_BACK_RANDOM_2;
            case 16 -> SkillTargetType.RANDOM_2;
            case 87 -> SkillTargetType.RANDOM_2_FIGHTER_FIRST;
            case 17 -> SkillTargetType.RANDOM_3;
            case 18 -> SkillTargetType.RANDOM_4;
            case 19 -> SkillTargetType.ALL_ENEMIES;
            case 20 -> SkillTargetType.HIGHEST_ATK_ENEMY;
            case 67 -> SkillTargetType.HIGHEST_ATK_SUPPORT_FIRST;
            case 21 -> SkillTargetType.HIGHEST_ATK_ENEMIES_2;
            case 22 -> SkillTargetType.HIGHEST_ATK_ENEMIES_3;
            case 24 -> SkillTargetType.LOWEST_HP_ENEMY;
            case 26 -> SkillTargetType.LOWEST_HP_ENEMIES_3;
            case 30 -> SkillTargetType.HIGHEST_SPD_ENEMIES_3;
            case 32 -> SkillTargetType.SELF;
            case 35 -> SkillTargetType.RANDOM_ALLIES_3;
            case 37, 51 -> SkillTargetType.ALL_ALLIES;
            case 38 -> SkillTargetType.HIGHEST_ATK_ALLY;
            case 115, 116 -> SkillTargetType.HIGHEST_CRIT_ALLY;
            case 58 -> SkillTargetType.SELF_AND_FASTEST_ALLY;
            case 39 -> SkillTargetType.HIGHEST_ATK_ALLIES_2;
            case 40 -> SkillTargetType.HIGHEST_ATK_ALLIES_3;
            case 41 -> SkillTargetType.HIGHEST_ATK_ALLIES_4;
            case 42, 59 -> SkillTargetType.LOWEST_HP_ALLY;
            case 43 -> SkillTargetType.LOWEST_HP_ALLIES_2;
            case 44 -> SkillTargetType.LOWEST_HP_ALLIES_3;
            case 111 -> SkillTargetType.BACK_ROW_ALLIES;
            default -> null;
        };
    }

    private static boolean hasAllyOperatorInScript(String script) {
        if (script == null || script.isBlank()) return false;
        Matcher m = OP_PATTERN.matcher(script);
        while (m.find()) {
            SkillTargetType t = mapOperatorToTarget(Integer.parseInt(m.group(1)));
            if (t != null && isAllyTarget(t)) return true;
        }
        return false;
    }

    private static SkillTargetType fallbackTargetFromDesc(String lower, int hurtType) {
        if (hurtType == 0) {
            if (lower.contains("toàn thể phe ta") || lower.contains("toàn phe ta") || lower.contains("toàn đội")) {
                return SkillTargetType.ALL_ALLIES;
            }
            if (lower.contains("hp thấp nhất")) {
                return lower.contains("2") || lower.contains("3") ? SkillTargetType.LOWEST_HP_ALLIES_2 : SkillTargetType.LOWEST_HP_ALLY;
            }
            if (lower.contains("tấn công cao nhất") || lower.contains("lực công cao nhất")) {
                return SkillTargetType.HIGHEST_ATK_ALLY;
            }
            return SkillTargetType.ALL_ALLIES;
        }
        if (lower.contains("toàn thể địch") || lower.contains("toàn phe địch") || lower.contains("toàn bộ địch")) {
            return SkillTargetType.ALL_ENEMIES;
        }
        if (lower.contains("hp thấp nhất")) return SkillTargetType.LOWEST_HP_ENEMY;
        if (lower.contains("tấn công cao nhất")) {
            return lower.contains("2") ? SkillTargetType.HIGHEST_ATK_ENEMIES_2 : SkillTargetType.HIGHEST_ATK_ENEMY;
        }
        if (lower.contains("hàng trước và giữa") || lower.contains("hàng giữa và trước")) return SkillTargetType.FRONT_AND_MID;
        if (lower.contains("hàng trước")) return SkillTargetType.FRONT_ROW;
        if (lower.contains("hàng sau")) return SkillTargetType.BACK_ROW;
        return SkillTargetType.FRONT_SINGLE;
    }

    private static boolean isAllyTarget(SkillTargetType targetType) {
        return targetType.isAlly();
    }

    private static double resolveEffectChance(String desc, StatusEffectType effectType) {
        if (effectType.isBuff()) {
            return 1.0;
        }
        Matcher m = CHANCE_PCT_PATTERN.matcher(desc);
        if (m.find()) {
            double p = parsePct(m.group(1));
            if (p > 0.0 && p <= 1.0) {
                return Math.max(0.15, p);
            }
        }
        if (effectType == StatusEffectType.MAGIC_GUARD_DOWN) {
            return 1.0; // Gilgamesh 425021: mô tả không ghi tỉ lệ
        }
        return effectType.isCrowdControl() ? 0.35 : 0.65;
    }

    private static double resolveEffectPower(String desc, StatusEffectType effectType) {
        if (effectType.isCrowdControl() || effectType == StatusEffectType.HEAL_BLOCK || effectType == StatusEffectType.IMMUNITY) {
            return 0.0;
        }
        if (effectType.isDamageOverTime()) {
            return 0.35; // 35% Công mỗi lượt theo quy ước DoT của CombatEngineService
        }
        if (effectType == StatusEffectType.DAMAGE_REDUCTION || effectType == StatusEffectType.CALM) {
            double dr = firstPct(desc.toLowerCase(Locale.ROOT), "(\\d+(?:[.,]\\d+)?)\\s*%\\s*miễn s(?:át thương|\\.thương)");
            if (dr > 0.0) return dr;
        }
        Matcher m = BUFF_POWER_PCT_PATTERN.matcher(desc);
        if (m.find()) {
            double val = parsePct(m.group(1));
            if (val >= 0.05 && val <= 0.60) {
                return val;
            }
        }
        return 0.20;
    }

    /** Tướng gây sát thương ma pháp hay vật lý, để chọn đúng "ST vật lý" / "ST ma pháp" của Bảo Khí. */
    static boolean isMagicHero(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        return resolveMagicDamage(profile, profile.skills() == null ? List.of() : profile.skills().stream()
                .filter(sl -> sl.unlocked() && sl.sourceSkill() != null && sl.sourceSkill().type() == 2).map(OriginalHeroCombatProfileService.SkillSlotDto::sourceSkill).toList());
    }

    private static boolean resolveMagicDamage(
            OriginalHeroCombatProfileService.CombatProfileDto profile,
            List<OriginalHeroSkillLevel> activeSkills) {
        int magicCount = 0;
        int physCount = 0;
        for (OriginalHeroSkillLevel sk : activeSkills) {
            if (sk.hurtType() == 2) magicCount++;
            else if (sk.hurtType() == 1) physCount++;
        }
        if (magicCount != physCount) {
            return magicCount > physCount;
        }
        if (profile.normalAttack() != null) {
            if (profile.normalAttack().hurtType() == 2) return true;
            if (profile.normalAttack().hurtType() == 1) return false;
        }
        int heroType = profile.base().type();
        return heroType == 2 || heroType == 4; // Pháp Sư / Hỗ Trợ
    }

    private static double parsePct(String raw) {
        if (raw == null || raw.isBlank()) return 0.0;
        try {
            return Double.parseDouble(raw.replace(',', '.')) / 100.0;
        } catch (NumberFormatException ex) {
            return 0.0;
        }
    }
}
