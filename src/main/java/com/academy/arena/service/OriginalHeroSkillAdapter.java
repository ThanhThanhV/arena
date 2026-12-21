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

    /**
     * Belldandy — Ánh Sáng Thiên Giới (TAB_Skill 4450631..4450638): từ Lv2 "Sau khi Kết Giới mất đi,
     * tất cả đội hồi HP bằng X% lực công" (82% → 118%). Đọc thẳng X từ mô tả của cấp đang mở.
     */
    public double buildSoulBarrierExpireHealPct(OriginalHeroCombatProfileService.CombatProfileDto profile) {
        if (profile == null || profile.skills() == null) return 0.0;
        return profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.groupId() == 445063L && slot.sourceSkill() != null)
                .max(java.util.Comparator.comparingInt(slot -> slot.sourceSkill().level()))
                .map(slot -> parseSoulBarrierExpireHealPct(slot.sourceSkill().description()))
                .orElse(0.0);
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
        int level = profile.skills().stream()
                .filter(slot -> slot.unlocked() && slot.groupId() == 435134L && slot.sourceSkill() != null)
                .mapToInt(slot -> slot.sourceSkill().level()).max().orElse(0);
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
            double[] curseChance = {0.30, 0.40, 0.50, 0.52, 0.54, 0.56, 0.58, 0.60};
            SkillDefinition kaioken = new SkillDefinition(
                    "Kaioken Kamehameha",
                    "Gây sát thương vật lý cực mạnh xuyên 1 hàng dọc địch, không CD, tăng tỉ lệ Lời Nguyền.",
                    SkillTargetType.LANE_PIERCE,
                    kameMult[lv1 - 1], 0.0,
                    StatusEffectType.CURSE, curseChance[lv1 - 1], 2, 0.22,
                    false, 0.0, 0.0,
                    1, 1,
                    false, false, false, 1,
                    0.0, true, false, false, 0.0, false
            );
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
            double[] saoBangMult = {1.45, 1.63, 1.85, 1.91, 1.96, 2.02, 2.08, 2.14}; // 105..174% ST vật lý + 40% ST thực
            double[] saoBangBurn = {0.50, 0.65, 0.80, 0.80, 0.80, 0.80, 0.80, 0.80};
            double[] biNganMult = {3.10, 3.65, 4.30, 4.47, 4.64, 4.81, 4.98, 5.16};
            SkillDefinition saoBangDen = new SkillDefinition(
                    "Sao Băng Đen",
                    "Chém 2 lần (ST vật lý + ST thực) lên 3 mục tiêu phe địch, không CD, tỉ lệ cao kèm Thiêu Đốt.",
                    SkillTargetType.RANDOM_3,
                    saoBangMult[lv1 - 1], 0.0,
                    StatusEffectType.BURN, saoBangBurn[lv1 - 1], 2, 0.22,
                    false, 0.0, 0.0,
                    1, 1,
                    false, false, false, 2,
                    0.0, false, false, false, 0.0, false
            );
            SkillDefinition tramMaBiNgan = new SkillDefinition(
                    "Trảm Ma Vô Hạn-Bỉ Ngạn",
                    "Gây 5 lần sát thương vật lý lên mục tiêu HP thấp nhất phe địch, 100% kèm Thiêu Đốt.",
                    SkillTargetType.LOWEST_HP_ENEMY,
                    biNganMult[lv3 - 1], 0.0,
                    StatusEffectType.BURN, 1.00, 2, 0.25,
                    false, 0.0, 0.0,
                    2, 4,
                    false, false, false, 5,
                    0.0, false, false, false, 0.0, false
            );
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
                    0.20,
                    true,
                    0.25,
                    saoBangDen,
                    u3 ? tramMaBiNgan : null,
                    0.0, 0.0, 0.0, 0.0,
                    u4
            );
        }

        if (hid == 52513L) {
            // Orochi — TAB_Skill[5251341..5251348], [5251351..5251358], [5251371..5251378]
            double[] shieldAtk = {0.80, 1.20, 1.40, 1.45, 1.51, 1.56, 1.62, 1.68};
            double[] drAfter = {0.10, 0.10, 0.15, 0.156, 0.162, 0.168, 0.174, 0.18};
            double[] magicAfter = {0.00, 0.05, 0.10, 0.104, 0.108, 0.112, 0.116, 0.12};
            double[] magicBefore = {0.10, 0.15, 0.20, 0.208, 0.216, 0.224, 0.232, 0.24};
            double[] s1Mult = {1.05, 1.25, 1.50, 1.56, 1.62, 1.68, 1.74, 1.80};
            double[] s1Chance = {0.40, 0.60, 0.80, 0.80, 0.80, 0.80, 0.80, 0.80};
            double[] s3Mult = {1.04, 1.25, 1.50, 1.56, 1.62, 1.68, 1.74, 1.80};
            double[] s3Ls = {0.15, 0.20, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25};
            SkillDefinition thanChiKinh = new SkillDefinition(
                    "Thần Chỉ Kính",
                    "Gây sát thương ma pháp cho 3 mục tiêu phe địch, tỉ lệ kèm Lời Nguyền và Mê Hoặc.",
                    SkillTargetType.RANDOM_3,
                    s1Mult[lv1 - 1], 0.0,
                    StatusEffectType.STUN, Math.min(0.40, s1Chance[lv1 - 1] * 0.5), 2, 0.0,
                    false, 0.0, 0.0,
                    1, 2,
                    false, false, false, 1,
                    0.0, false, false, false, 0.0, false
            );
            SkillDefinition thienChiTaiQuyet = new SkillDefinition(
                    "Thiên Chi Tài Quyết",
                    "Gây sát thương ma pháp lên toàn thể địch, kèm Lời Nguyền và hút HP.",
                    SkillTargetType.ALL_ENEMIES,
                    s3Mult[lv3 - 1], 0.0,
                    StatusEffectType.CURSE, 0.85, 2, 0.22,
                    false, 0.0, 0.0,
                    2, 4,
                    false, false, false, 1,
                    0.0, false, false, false, s3Ls[lv3 - 1], false
            );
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
        double[] critResDown = {0.01, 0.02, 0.03, 0.03, 0.03, 0.03, 0.03, 0.03};
        double[] detonateHp = {0.02, 0.03, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05};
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
                u4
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
            double maxCap = splitsDamage ? 9.00 : 5.50;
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
            if (mapped == null) continue;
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
        // Fallback cho Rimuru 635011 Lv.1 (Choáng 30%) & Sasuke 535163 (Lời nguyền 100%)
        if (skill.groupId() == 635011L && skill.level() == 1 && effectType == null) {
            effectType = StatusEffectType.STUN;
            effectDuration = 2;
        }
        if (selfMaxHpTrueDamagePct > 0.0 && effectType == null && lower.contains("lời nguyền")) {
            effectType = StatusEffectType.CURSE;
            effectDuration = 2;
        }

        double effectChance = 0.0;
        double effectPower = 0.0;
        if (effectType != null) {
            boolean soulBarrier = buffers.stream().anyMatch(b -> b.id() >= 44506310L && b.id() <= 44506380L && b.id() % 10L == 0L);
            effectChance = soulBarrier ? 1.0 : ((skill.groupId() == 635011L && skill.level() == 1)
                    ? 0.30 : (selfMaxHpTrueDamagePct > 0.0 ? 1.0 : resolveEffectChance(desc, effectType)));
            effectPower = resolveEffectPower(desc, effectType);
            if (soulBarrier) {
                Matcher drMatcher = Pattern.compile("tăng\\s*(\\d+(?:[.,]\\d+)?)\\s*%\\s*miễn\\s*s\\.?thương\\s*ma\\s*pháp").matcher(lower);
                if (drMatcher.find()) effectPower = parsePct(drMatcher.group(1));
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
                selfMaxHpTrueDamagePct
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
            case 1, 2, 60, 103 -> SkillTargetType.FRONT_SINGLE;
            case 3 -> SkillTargetType.BACK_SINGLE;
            case 4, 5 -> SkillTargetType.FRONT_ROW;
            case 6 -> SkillTargetType.BACK_ROW;
            case 7 -> SkillTargetType.FRONT_MID_SINGLE;
            case 10 -> SkillTargetType.FRONT_AND_MID;
            case 76 -> SkillTargetType.MOST_CROWDED_ROW;
            case 12 -> SkillTargetType.MID_BACK_RANDOM_2;
            case 16, 87 -> SkillTargetType.RANDOM_2;
            case 17 -> SkillTargetType.RANDOM_3;
            case 18 -> SkillTargetType.RANDOM_4;
            case 19 -> SkillTargetType.ALL_ENEMIES;
            case 20, 67 -> SkillTargetType.HIGHEST_ATK_ENEMY;
            case 21 -> SkillTargetType.HIGHEST_ATK_ENEMIES_2;
            case 22 -> SkillTargetType.HIGHEST_ATK_ENEMIES_3;
            case 24 -> SkillTargetType.LOWEST_HP_ENEMY;
            case 26 -> SkillTargetType.LOWEST_HP_ENEMIES_3;
            case 30 -> SkillTargetType.HIGHEST_SPD_ENEMIES_3;
            case 32 -> SkillTargetType.SELF;
            case 35 -> SkillTargetType.RANDOM_ALLIES_3;
            case 37, 41, 51, 58 -> SkillTargetType.ALL_ALLIES;
            case 38, 115, 116 -> SkillTargetType.HIGHEST_ATK_ALLY;
            case 39, 40 -> SkillTargetType.HIGHEST_ATK_ALLIES_2;
            case 42, 43, 59 -> SkillTargetType.LOWEST_HP_ALLY;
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
        return targetType == SkillTargetType.SELF
                || targetType == SkillTargetType.ALL_ALLIES
                || targetType == SkillTargetType.BACK_ROW_ALLIES
                || targetType == SkillTargetType.RANDOM_ALLIES_3
                || targetType == SkillTargetType.LOWEST_HP_ALLY
                || targetType == SkillTargetType.LOWEST_HP_ALLIES_2
                || targetType == SkillTargetType.LOWEST_HP_ALLIES_3
                || targetType == SkillTargetType.HIGHEST_ATK_ALLY
                || targetType == SkillTargetType.HIGHEST_ATK_ALLIES_2;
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
