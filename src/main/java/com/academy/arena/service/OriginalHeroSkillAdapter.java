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
    private static final Pattern DAMAGE_PCT_PATTERN = Pattern.compile(
            "(?:gây[^.;]{0,70}?(\\d+(?:[.,]\\d+)?)\\s*%|(?:sát thương|s\\.thương|st)[^.;]{0,35}?(\\d+(?:[.,]\\d+)?)\\s*%)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern HEAL_ATK_PCT_PATTERN = Pattern.compile(
            "(?:hồi(?:\\s*phục)?\\s*(?:hp|máu)[^.;]{0,45}?(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:lực\\s*công|tấn\\s*công|công)|(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:lực\\s*công|tấn\\s*công|công)[^.;]{0,25}?hồi)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern HEAL_MAX_HP_PATTERN = Pattern.compile(
            "hồi(?:\\s*phục)?[^.;]{0,40}?(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:hp\\s*tối\\s*đa|sinh\\s*lực\\s*tối\\s*đa)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern SHIELD_PCT_PATTERN = Pattern.compile(
            "khiên[^.;]{0,55}?(\\d+(?:[.,]\\d+)?)\\s*%",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern SKILL_LIFESTEAL_PATTERN = Pattern.compile(
            "(?:hồi(?:\\s*phục)?[^.;]{0,35}?(\\d+(?:[.,]\\d+)?)\\s*%[^.;]{0,20}?(?:sát\\s*thương|s\\.thương|st)|dựa\\s*vào\\s*(\\d+(?:[.,]\\d+)?)\\s*%[^.;]{0,20}?(?:sát\\s*thương|s\\.thương|st)[^.;]{0,25}?hồi)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern COUNTER_CHANCE_PATTERN = Pattern.compile(
            "(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:tỉ\\s*lệ|tỷ\\s*lệ)?\\s*phản\\s*(?:kích|công)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern CHANCE_PCT_PATTERN = Pattern.compile(
            "(\\d+(?:[.,]\\d+)?)\\s*%\\s*(?:tỉ\\s*lệ|tỷ\\s*lệ|xác\\s*suất|kèm|gây)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern BUFF_POWER_PCT_PATTERN = Pattern.compile(
            "(?:tăng|giảm)\\s*(\\d+(?:[.,]\\d+)?)\\s*%",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);
    private static final Pattern ANY_PCT_PATTERN = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*%");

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
                }
                double dmgMult = 0.80;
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

        SkillTargetType targetType = resolveTargetType(script, lower, skill.hurtType());
        int firstCastRound = Math.max(1, skill.startRound());
        // TAB_Skill.CoolDown = số hiệp nghỉ giữa 2 lần tung chiêu (VD: CD=1 -> Hiệp 1 tung, Hiệp 2 nghỉ, Hiệp 3 tung lại;
        // CD=3 -> Hiệp 1 tung, Hiệp 2-4 nghỉ, Hiệp 5 tung lại). Trong CombatEngineService, tickCooldownsForNewRound()
        // giảm CD đi 1 vào đầu mỗi hiệp sau nên chu kỳ chính xác = CoolDown + 1 (nếu CoolDown > 0).
        int cooldown = skill.cooldown() > 0 ? skill.cooldown() + 1 : 1;

        // 1. Sát thương & số hit
        double multiplier = 0.0;
        int hitCount = 1;
        boolean splitsDamage = skill.hurtType() > 0
                && (lower.contains("phân chia") || lower.contains("chia đều")
                || (lower.contains("tổng s.thương") && (lower.contains("tất cả đơn vị") || lower.contains("toàn thể"))));
        if (skill.hurtType() > 0) {
            Matcher multi = MULTI_HIT_PATTERN.matcher(desc);
            if (multi.find()) {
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
            if (multiplier <= 0.0) {
                multiplier = 1.25 + Math.max(0, skill.level() - 1) * 0.15;
            }
            double maxCap = splitsDamage ? 6.50 : 4.50;
            multiplier = Math.max(0.30, Math.min(maxCap, multiplier));
        }

        // 2. Hồi máu (theo Công, theo % HP tối đa, hoặc hút máu % sát thương) & Hồi sinh đồng đội
        double healMultiplier = 0.0;
        double healMaxHpPct = 0.0;
        double skillLifeStealPct = 0.0;
        boolean healSelfOnly = lower.contains("hồi cho bản thân") || lower.contains("hồi hp cho bản thân");
        boolean revivesAlly = skill.hurtType() == 0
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
            Matcher atkHealM = HEAL_ATK_PCT_PATTERN.matcher(desc);
            if (atkHealM.find()) {
                String g = atkHealM.group(1) != null ? atkHealM.group(1) : atkHealM.group(2);
                healMultiplier = Math.min(3.50, parsePct(g));
            } else if (skill.hurtType() == 0 && healMaxHpPct <= 0.0 && isAllyTarget(targetType)) {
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
            if (mapped == null) continue;
            if (mapped == StatusEffectType.SHIELD) {
                hasShieldBuffer = true;
                if (entry.lastTime() > 0) effectDuration = Math.max(1, entry.lastTime());
                continue;
            }
            // Ưu tiên hiệu ứng khống chế / debuff khi đánh địch, hoặc buff khi hỗ trợ đồng minh
            if (effectType == null
                    || (skill.hurtType() > 0 && mapped.isCrowdControl() && !effectType.isCrowdControl())
                    || (skill.hurtType() == 0 && mapped.isBuff() && !effectType.isBuff())) {
                effectType = mapped;
                if (entry.lastTime() > 0) {
                    effectDuration = Math.max(1, Math.min(4, entry.lastTime()));
                }
            }
        }

        double effectChance = 0.0;
        double effectPower = 0.0;
        if (effectType != null) {
            effectChance = resolveEffectChance(desc, effectType);
            effectPower = resolveEffectPower(desc, effectType);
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
            if (isAllyTarget(targetType) && targetType != SkillTargetType.HIGHEST_ATK_ALLY) {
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
        boolean grantsTeamBuff = skill.hurtType() == 0 && effectType != null && effectType.isBuff()
                && (targetType == SkillTargetType.ALL_ALLIES
                || lower.contains("toàn thể phe ta")
                || lower.contains("toàn phe ta")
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
                healSelfOnly
        );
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
     * Ánh xạ chính xác 35 mã $op mục tiêu đã xác minh trên toàn bộ 97 tướng APK.
     */
    private static SkillTargetType resolveTargetType(String script, String lowerDesc, int hurtType) {
        Matcher m = OP_PATTERN.matcher(script);
        if (m.find()) {
            int op = Integer.parseInt(m.group(1));
            return switch (op) {
                case 1, 2, 60, 103 -> SkillTargetType.FRONT_SINGLE;
                case 3 -> SkillTargetType.BACK_SINGLE;
                case 4, 5 -> SkillTargetType.FRONT_ROW;
                case 6 -> SkillTargetType.BACK_ROW;
                case 7, 10, 76 -> SkillTargetType.FRONT_AND_MID;
                case 12, 87 -> SkillTargetType.RANDOM_2;
                case 16, 17, 18, 26, 30 -> SkillTargetType.RANDOM_3;
                case 19 -> SkillTargetType.ALL_ENEMIES;
                case 20, 67 -> SkillTargetType.HIGHEST_ATK_ENEMY;
                case 21 -> SkillTargetType.HIGHEST_ATK_ENEMIES_2;
                case 24 -> SkillTargetType.LOWEST_HP_ENEMY;
                case 32, 38, 115 -> SkillTargetType.HIGHEST_ATK_ALLY;
                case 35, 37, 39, 41, 58, 111 -> SkillTargetType.ALL_ALLIES;
                case 42, 59 -> SkillTargetType.LOWEST_HP_ALLY;
                case 44 -> SkillTargetType.LOWEST_HP_ALLIES_2;
                default -> fallbackTargetFromDesc(lowerDesc, hurtType);
            };
        }
        return fallbackTargetFromDesc(lowerDesc, hurtType);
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
        return targetType == SkillTargetType.ALL_ALLIES
                || targetType == SkillTargetType.LOWEST_HP_ALLY
                || targetType == SkillTargetType.LOWEST_HP_ALLIES_2
                || targetType == SkillTargetType.HIGHEST_ATK_ALLY;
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
        return effectType.isCrowdControl() ? 0.35 : 0.65;
    }

    private static double resolveEffectPower(String desc, StatusEffectType effectType) {
        if (effectType.isCrowdControl() || effectType == StatusEffectType.HEAL_BLOCK || effectType == StatusEffectType.IMMUNITY) {
            return 0.0;
        }
        if (effectType.isDamageOverTime()) {
            return 0.35; // 35% Công mỗi lượt theo quy ước DoT của CombatEngineService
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
