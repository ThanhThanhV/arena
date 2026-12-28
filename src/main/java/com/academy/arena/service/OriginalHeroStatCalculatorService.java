package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalForgeCatalog;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroLiberationCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * GĐ 4.5 — Bộ tính chỉ số chuẩn APK cho 97 tướng gốc (OriginalHeroInstance).
 *
 * Công thức gốc đã xác minh khớp sai số d = 0 với TAB_StarModel (5★ → 13★):
 *   HP  = round(init[2] + ΣbrkFlat[2] + ΣesFlat[2] + level * (RacialLife  / 10000) * brkHpM  * esHpM)
 *   ATK = round(init[3] + ΣbrkFlat[3] + ΣesFlat[3] + level * (RacialAtt   / 10000) * brkAtkM * esAtkM)
 *   DEF = round(init[4] + ΣbrkFlat[4] + ΣesFlat[4] + level * (RacialDef   / 10000))
 *   SPD = round(init[5] + ΣbrkFlat[5] + ΣesFlat[5] + level * (RacialSpeed / 10000))
 *
 * Sau khi có chỉ số lõi theo cấp/sao/bậc, cộng dồn:
 *   1. Nội tại đã mở khóa (TAB_Skill.u_Attribute, type == 3)
 *   2. Trang bị canonical (TAB_Item 4001..4004 + cường hóa 5%/cấp)
 *   3. Công nghệ Guild, Ấn Ký, Thiên Phú, Bảo Khí, Duel Disk, Thần Khí, Trận Pháp & Hào Quang Hệ
 */
@Service
public class OriginalHeroStatCalculatorService {

    private static final double MULT_SCALE = 10_000.0;

    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final StatCalculatorService statCalc;
    private final OriginalHeroLiberationCatalog liberationCatalog;
    private OriginalForgeCatalog forgeCatalog;
    private OriginalC10Catalog c10Catalog;

    @Autowired(required = false)
    public void setC10Catalog(OriginalC10Catalog c10Catalog) {
        this.c10Catalog = c10Catalog;
    }

    private OriginalC10Catalog c10() {
        if (c10Catalog == null) c10Catalog = new OriginalC10Catalog(new com.fasterxml.jackson.databind.ObjectMapper());
        return c10Catalog;
    }

    /** Hiệu quả bộ 4 món trong trận (null nếu không có). */
    public TreasureSuitKit buildTreasureSuitKit(List<RelicInstance> relics) {
        return relics == null || relics.isEmpty() ? null : TreasureSuitKit.of(c10().treasureSkillIds(relics), c10());
    }

    @Autowired(required = false)
    public void setForgeCatalog(OriginalForgeCatalog forgeCatalog) {
        this.forgeCatalog = forgeCatalog;
    }

    public OriginalHeroStatCalculatorService(
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalEquipmentCatalog equipmentCatalog,
            StatCalculatorService statCalc) {
        this(progressionCatalog, equipmentCatalog, statCalc, null);
    }

    @Autowired
    public OriginalHeroStatCalculatorService(
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalEquipmentCatalog equipmentCatalog,
            StatCalculatorService statCalc,
            OriginalHeroLiberationCatalog liberationCatalog) {
        this.progressionCatalog = progressionCatalog;
        this.equipmentCatalog = equipmentCatalog;
        this.statCalc = statCalc;
        this.liberationCatalog = liberationCatalog;
    }

    /** Ánh xạ HeroRace chuẩn TAB_Hero APK (1=Phong/Khoa Học, 2=Thủy/Ma Pháp, 3=Hỏa/Chiến Đấu, 4=Quang/Thần Minh, 5=Ám/Ác Ma, 7=Hỗn Loạn). */
    public static Faction mapRaceToFaction(int race) {
        return switch (race) {
            case 1 -> Faction.SCIENCE;
            case 2 -> Faction.MAGIC;
            case 3 -> Faction.COMBAT;
            case 4 -> Faction.DIVINE;
            case 5 -> Faction.DEMON;
            case 6, 7 -> Faction.CHAOS;
            default -> Faction.CHAOS;
        };
    }

    /** Ánh xạ HeroType (1..4 trong TAB_Hero) → HeroRole chuẩn HVBV. */
    public static HeroRole mapHeroTypeToRole(int heroType) {
        return switch (heroType) {
            case 1 -> HeroRole.DPS;
            case 2 -> HeroRole.CONTROL;
            case 3 -> HeroRole.TANK;
            case 4 -> HeroRole.SUPPORT;
            default -> HeroRole.DPS;
        };
    }

    /**
     * Tính chỉ số gốc thuần (chưa gồm nội tại kỹ năng & trang bị) theo đúng công thức server APK.
     * Trả về bản đồ attributeId -> giá trị (2=HP, 3=ATK, 4=DEF, 5=SPD, 102..112=chỉ số mở rộng).
     */
    public Map<Integer, Long> computeRawBaseAttributes(
            OriginalHeroBaseProfile base,
            int level,
            int stars,
            int breakthroughLevel) {
        int safeLevel = Math.max(1, level);
        int safeBreak = Math.max(0, breakthroughLevel);

        Map<Integer, Long> init = base.initialAttributes();
        Map<Integer, Long> brkFlat = new LinkedHashMap<>();
        Map<Integer, Long> esFlat = new LinkedHashMap<>();

        double brkHpMult = 1.0;
        double brkAtkMult = 1.0;
        double esHpMult = 1.0;
        double esAtkMult = 1.0;

        JsonNode heroProg = progressionCatalog.getHero(base.originalHeroId());

        // Cộng dồn AdditionalAttributes của TAB_BreakThrough từ bậc 0 .. safeBreak,
        // và lấy hệ số lifeMultiple / attackMultiple của đúng bậc safeBreak.
        for (JsonNode row : heroProg.path("breakthroughs")) {
            JsonNode values = row.path("values");
            if (!values.isArray() || values.size() != 8) continue;
            int rowLv = values.get(1).asInt(-1);
            if (rowLv < 0 || rowLv > safeBreak) continue;
            addAttributePairs(brkFlat, values.get(5));
            if (rowLv == safeBreak) {
                long lm = values.get(3).asLong(0L);
                long am = values.get(4).asLong(0L);
                if (lm > 0L) brkHpMult = lm / MULT_SCALE;
                if (am > 0L) brkAtkMult = am / MULT_SCALE;
            }
        }

        // Cộng dồn attributes của TAB_ElevateStar cho các mốc sao <= stars,
        // và lấy hệ số racialLifeMultiple / racialAttackMultiple trực tiếp của mốc stars (không cộng dồn).
        for (JsonNode row : heroProg.path("starProgression")) {
            JsonNode values = row.path("values");
            if (!values.isArray() || values.size() != 16) continue;
            int rowStar = values.get(1).asInt(-1);
            if (rowStar <= 0 || rowStar > stars) continue;
            addAttributePairs(esFlat, values.get(4));
            if (rowStar == stars) {
                long rlm = values.get(2).asLong(0L);
                long ram = values.get(3).asLong(0L);
                if (rlm > 0L) esHpMult = rlm / MULT_SCALE;
                if (ram > 0L) esAtkMult = ram / MULT_SCALE;
            }
        }

        long hp = Math.max(1L, Math.round(
                init.getOrDefault(2, 0L)
                        + brkFlat.getOrDefault(2, 0L) + brkFlat.getOrDefault(6, 0L)
                        + esFlat.getOrDefault(2, 0L) + esFlat.getOrDefault(6, 0L)
                        + safeLevel * (base.racialLife() / MULT_SCALE) * brkHpMult * esHpMult));
        long atk = Math.max(1L, Math.round(
                init.getOrDefault(3, 0L)
                        + brkFlat.getOrDefault(3, 0L) + brkFlat.getOrDefault(7, 0L)
                        + esFlat.getOrDefault(3, 0L) + esFlat.getOrDefault(7, 0L)
                        + safeLevel * (base.racialAttack() / MULT_SCALE) * brkAtkMult * esAtkMult));
        long def = Math.max(0L, Math.round(
                init.getOrDefault(4, 0L)
                        + brkFlat.getOrDefault(4, 0L) + brkFlat.getOrDefault(8, 0L)
                        + esFlat.getOrDefault(4, 0L) + esFlat.getOrDefault(8, 0L)
                        + safeLevel * (base.racialDefense() / MULT_SCALE)));
        long spd = Math.max(1L, Math.round(
                init.getOrDefault(5, 0L)
                        + brkFlat.getOrDefault(5, 0L) + brkFlat.getOrDefault(9, 0L)
                        + esFlat.getOrDefault(5, 0L) + esFlat.getOrDefault(9, 0L)
                        + safeLevel * (base.racialSpeed() / MULT_SCALE)));

        Map<Integer, Long> result = new LinkedHashMap<>();
        result.put(2, hp);
        result.put(3, atk);
        result.put(4, def);
        result.put(5, spd);

        // Chép các thuộc tính phụ khác (102..112, 10..17...) nếu có trong init / brkFlat / esFlat
        copyExtraAttributes(result, init);
        copyExtraAttributes(result, brkFlat);
        copyExtraAttributes(result, esFlat);
        return result;
    }

    /**
     * Tính chỉ số cơ sở + nội tại kỹ năng + trang bị canonical (chưa gồm aura đội hình/trận pháp).
     * Dùng cho màn hình UIMyHero và làm nền cho bước lắp vào đội hình chiến đấu.
     */
    public HeroStatsDto computeHeroStats(
            OriginalHeroCombatProfileService.CombatProfileDto profile,
            List<OriginalEquipmentInstance> equipments,
            List<TalentItemInstance> talents,
            List<SigilInstance> sigils,
            List<RelicInstance> relics,
            int guildTechLevel) {
        HeroStatsDto base = computeCoreWithPassivesAndEquipment(profile, equipments);
        HeroRole role = mapHeroTypeToRole(profile.base().type());
        if (guildTechLevel > 0) {
            base = statCalc.applyGuildTech(base, role, guildTechLevel);
        }
        base = statCalc.applyTalentsAndSigils(base, talents, sigils);
        base = applyC10Bonuses(base, sigils);
        if (relics != null && !relics.isEmpty()) {
            base = applyOriginalAttrMap(base, c10().treasureAttrMap(relics), OriginalHeroSkillAdapter.isMagicHero(profile));
        }
        return base;
    }

    /**
     * C10 — Chỉ số Tinh Luyện Ấn Ký (TAB_RuneRefine Lv.1..3, xem SigilRefine)
     * vào HeroStatsDto & combatPower. Bảo Khí tính riêng bằng OriginalC10Catalog.treasureAttrMap.
     */
    private HeroStatsDto applyC10Bonuses(HeroStatsDto s, List<SigilInstance> sigils) {
        long hpAdd = 0L;
        long atkAdd = 0L;
        long defAdd = 0L;
        int spdAdd = 0;
        double hpPct = 0.0;
        double atkPct = 0.0;
        double defPct = 0.0;
        double critRateAdd = 0.0;
        double critResAdd = 0.0;
        double critDmgAdd = 0.0;
        double accAdd = 0.0;
        double dodgeAdd = 0.0;
        double dmgBonusAdd = 0.0;
        double dmgRedAdd = 0.0;
        double effHitAdd = 0.0;
        double effResAdd = 0.0;
        double healAdd = 0.0;

        if (sigils != null) {
            for (SigilInstance sg : sigils) {
                int lv = sg == null || sg.getSigilType() == null ? 0 : sg.getRefineLevel();
                if (lv >= 1) {
                    // UITipsRunes.lua: v.value = p[2] — thay trị số dòng phẳng sẵn có chứ không cộng cả bốn dòng
                    long gain = SigilRefine.FLAT_VALUES.get(SigilRefine.flatAttr(sg.getSigilType())) - SigilRefine.oldFlat(sg);
                    switch (SigilRefine.flatAttr(sg.getSigilType())) {
                        case 6 -> hpAdd += gain;
                        case 7 -> atkAdd += gain;
                        case 8 -> defAdd += gain;
                        default -> spdAdd += (int) gain;
                    }
                }
                if (lv >= 2) {
                    // Đúng một dòng % ngẫu nhiên theo trọng số
                    switch (SigilRefine.percentAttr(sg)) {
                        case 10 -> hpPct += 0.05;
                        case 11 -> atkPct += 0.03;
                        case 12 -> defPct += 0.05;
                        default -> dmgBonusAdd += 0.05;
                    }
                }
            }
        }
        if (hpAdd == 0L && atkAdd == 0L && defAdd == 0L && spdAdd == 0
                && hpPct == 0.0 && atkPct == 0.0 && defPct == 0.0
                && critRateAdd == 0.0 && critResAdd == 0.0 && critDmgAdd == 0.0
                && accAdd == 0.0 && dodgeAdd == 0.0
                && dmgBonusAdd == 0.0 && dmgRedAdd == 0.0
                && effHitAdd == 0.0 && effResAdd == 0.0 && healAdd == 0.0) {
            return s;
        }
        long preservedExtra = Math.max(0L, s.combatPower()
                - statCalc.computeCombatPower(s.hp(), s.atk(), s.def(), s.spd(), s.critRate()));
        long newHp = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round((s.hp() + hpAdd) * (1.0 + hpPct))));
        long newAtk = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round((s.atk() + atkAdd) * (1.0 + atkPct))));
        long newDef = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(0L, Math.round((s.def() + defAdd) * (1.0 + defPct))));
        int newSpd = Math.max(1, s.spd() + spdAdd);
        double newCrit = s.critRate() + critRateAdd; // trần áp sau khi trừ kháng bạo (QUY ƯỚC Q83)
        long secondaryPower = Math.max(0L, Math.round(
                (critResAdd + critDmgAdd + accAdd + dodgeAdd + dmgBonusAdd + dmgRedAdd + effHitAdd + effResAdd + healAdd) * 6000.0));
        long newPower = Math.min(StatCalculatorService.MAX_SAFE_STAT,
                statCalc.computeCombatPower(newHp, newAtk, newDef, newSpd, newCrit) + preservedExtra + secondaryPower);
        return new HeroStatsDto(
                newHp, newAtk, newDef, newSpd, newCrit,
                Math.min(0.60, s.critResist() + critResAdd),
                Math.min(3.50, s.critDamage() + critDmgAdd),
                Math.min(1.80, s.accuracy() + accAdd),
                Math.min(0.60, s.dodge() + dodgeAdd),
                s.armorPierce(),
                Math.min(1.20, s.damageBonus() + dmgBonusAdd),
                Math.min(0.60, s.damageReduction() + dmgRedAdd),
                Math.min(0.95, s.effectHit() + effHitAdd),
                Math.min(0.85, s.effectResist() + effResAdd),
                s.lifeSteal(),
                Math.min(1.00, s.healBonus() + healAdd),
                Math.max(s.combatPower(), newPower)
        ).withExtra(s.extra());
    }

    /**
     * Cộng trọn bộ bản đồ thuộc tính chuẩn TAB_Attribute (phẳng + % + chỉ số phụ 102..126) vào HeroStatsDto.
     * Dùng chung cho Thần Khí, Tiếp Ứng, Thánh Văn, 6 hệ thống mở rộng tướng (E7/E6/E5/E3) để không bỏ sót chỉ số nào.
     */
    public HeroStatsDto applyOriginalAttrMap(HeroStatsDto s, Map<Integer, Long> attrs, Boolean magicHero) {
        if (s == null || attrs == null || attrs.isEmpty()) {
            return s;
        }
        long hpAdd = attrs.getOrDefault(2, 0L) + attrs.getOrDefault(6, 0L)
                + attrs.getOrDefault(18, 0L) + attrs.getOrDefault(22, 0L);
        long atkAdd = attrs.getOrDefault(3, 0L) + attrs.getOrDefault(7, 0L)
                + attrs.getOrDefault(19, 0L) + attrs.getOrDefault(23, 0L);
        long defAdd = attrs.getOrDefault(4, 0L) + attrs.getOrDefault(8, 0L)
                + attrs.getOrDefault(20, 0L) + attrs.getOrDefault(24, 0L);
        int spdAdd = (int) (attrs.getOrDefault(5, 0L) + attrs.getOrDefault(9, 0L)
                + attrs.getOrDefault(21, 0L) + attrs.getOrDefault(25, 0L));

        double hpPct = attrs.getOrDefault(10, 0L) / MULT_SCALE;
        double atkPct = attrs.getOrDefault(11, 0L) / MULT_SCALE;
        double defPct = attrs.getOrDefault(12, 0L) / MULT_SCALE;
        double spdPct = attrs.getOrDefault(13, 0L) / MULT_SCALE;

        long physOrMagDmg = magicHero == null
                ? Math.max(attrs.getOrDefault(14, 0L), attrs.getOrDefault(15, 0L))
                : (magicHero ? attrs.getOrDefault(15, 0L) : attrs.getOrDefault(14, 0L));

        // 16, 17, 112, 120..127 nằm riêng trong HeroStatsDto.Extra; lực chiến vẫn tính như cũ
        double separate = (Math.max(attrs.getOrDefault(16, 0L), attrs.getOrDefault(17, 0L)) + attrs.getOrDefault(112, 0L)
                + java.util.stream.IntStream.rangeClosed(120, 126).mapToLong(i -> attrs.getOrDefault(i, 0L)).sum()) / MULT_SCALE;
        HeroStatsDto.Extra extra = s.extra().plus(i -> attrs.getOrDefault(i, 0L));

        double critRateAdd = attrs.getOrDefault(102, 0L) / MULT_SCALE;
        double critResAdd = attrs.getOrDefault(103, 0L) / MULT_SCALE;
        double dodgeAdd = attrs.getOrDefault(104, 0L) / MULT_SCALE;
        double accAdd = attrs.getOrDefault(105, 0L) / MULT_SCALE;
        double critDmgAdd = attrs.getOrDefault(106, 0L) / MULT_SCALE;
        double effHitAdd = attrs.getOrDefault(107, 0L) / MULT_SCALE;
        double effResAdd = attrs.getOrDefault(108, 0L) / MULT_SCALE;
        double dmgBonusAdd = (attrs.getOrDefault(109, 0L) + physOrMagDmg) / MULT_SCALE;
        double dmgRedAdd = attrs.getOrDefault(110, 0L) / MULT_SCALE;
        double healAdd = attrs.getOrDefault(111, 0L) / MULT_SCALE;

        if (hpAdd == 0L && atkAdd == 0L && defAdd == 0L && spdAdd == 0
                && hpPct == 0.0 && atkPct == 0.0 && defPct == 0.0 && spdPct == 0.0
                && critRateAdd == 0.0 && critResAdd == 0.0 && critDmgAdd == 0.0
                && accAdd == 0.0 && dodgeAdd == 0.0
                && dmgBonusAdd == 0.0 && dmgRedAdd == 0.0
                && effHitAdd == 0.0 && effResAdd == 0.0 && healAdd == 0.0 && separate == 0.0) {
            return s.withExtra(extra);
        }

        long preservedExtra = Math.max(0L, s.combatPower()
                - statCalc.computeCombatPower(s.hp(), s.atk(), s.def(), s.spd(), s.critRate()));
        long newHp = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round(s.hp() * (1.0 + hpPct)) + hpAdd));
        long newAtk = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round(s.atk() * (1.0 + atkPct)) + atkAdd));
        long newDef = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(0L, Math.round(s.def() * (1.0 + defPct)) + defAdd));
        int newSpd = (int) Math.max(1L, Math.round(s.spd() * (1.0 + spdPct)) + spdAdd);
        double newCrit = Math.max(0.0, s.critRate() + critRateAdd);
        long secondaryPower = Math.max(0L, Math.round(
                (critResAdd + critDmgAdd + accAdd + dodgeAdd + dmgBonusAdd + dmgRedAdd + effHitAdd + effResAdd + healAdd + separate) * 6000.0));
        long newPower = Math.min(StatCalculatorService.MAX_SAFE_STAT,
                statCalc.computeCombatPower(newHp, newAtk, newDef, newSpd, newCrit) + preservedExtra + secondaryPower);
        return new HeroStatsDto(
                newHp, newAtk, newDef, newSpd, newCrit,
                Math.max(0.0, Math.min(0.60, s.critResist() + critResAdd)),
                Math.max(1.20, Math.min(3.50, s.critDamage() + critDmgAdd)),
                Math.max(0.50, Math.min(1.80, s.accuracy() + accAdd)),
                Math.max(0.0, Math.min(0.60, s.dodge() + dodgeAdd)),
                s.armorPierce(),
                Math.max(0.0, Math.min(1.20, s.damageBonus() + dmgBonusAdd)),
                Math.max(0.0, Math.min(0.60, s.damageReduction() + dmgRedAdd)),
                Math.max(0.0, Math.min(0.95, s.effectHit() + effHitAdd)),
                Math.max(0.0, Math.min(0.85, s.effectResist() + effResAdd)),
                s.lifeSteal(),
                Math.max(0.0, Math.min(1.00, s.healBonus() + healAdd)),
                Math.max(s.combatPower(), newPower)
        ).withExtra(extra);
    }

    /**
     * Tính chỉ số chiến đấu hoàn chỉnh (gồm cả Duel Disk, Thần Khí, Trận Pháp & Hào Quang Hệ).
     */
    public HeroStatsDto computeFullCombatStats(
            OriginalHeroCombatProfileService.CombatProfileDto profile,
            List<OriginalEquipmentInstance> equipments,
            List<TalentItemInstance> talents,
            List<SigilInstance> sigils,
            List<RelicInstance> relics,
            int guildTechLevel,
            DuelDiskService.DuelDiskFlatAura duelDiskAura,
            CombatEngineService.ArtifactCombatSpec artifactSpec,
            int gridCell,
            FormationPattern pattern,
            FactionAuraDto aura) {
        HeroStatsDto stats = computeHeroStats(profile, equipments, talents, sigils, relics, guildTechLevel);
        if (duelDiskAura != null) {
            stats = statCalc.applyDuelDiskAura(stats, duelDiskAura);
        }
        return finishStats(stats, artifactSpec, gridCell, pattern, aura);
    }

    /** Bước cuối: nội tại Thần Khí, vị trí đứng và hào quang hệ. */
    public HeroStatsDto finishStats(HeroStatsDto stats, CombatEngineService.ArtifactCombatSpec artifactSpec, int gridCell, FormationPattern pattern, FactionAuraDto aura) {
        if (artifactSpec != null) stats = statCalc.applyArtifactPassive(stats, artifactSpec.definition(), artifactSpec.level());
        return statCalc.applyFormationAndAura(stats, gridCell, pattern, aura);
    }

    /** Tính lõi chỉ số từ bảng APK + nội tại đã mở khóa + trang bị canonical TAB_Item. */
    public HeroStatsDto computeCoreWithPassivesAndEquipment(
            OriginalHeroCombatProfileService.CombatProfileDto profile,
            List<OriginalEquipmentInstance> equipments) {
        OriginalHeroBaseProfile base = profile.base();
        final Map<Integer, Long> raw;
        if (profile.starProgression() == null && profile.breakthroughData() == null) {
            // Fallback an toàn cho unit test mock không nạp đủ progression tables
            raw = new LinkedHashMap<>(base.initialAttributes());
            raw.putIfAbsent(2, Math.max(1L, base.racialLife() / 10_000L));
            raw.putIfAbsent(3, Math.max(1L, base.racialAttack() / 10_000L));
            raw.putIfAbsent(4, Math.max(0L, base.racialDefense() / 10_000L));
            raw.putIfAbsent(5, Math.max(1L, base.racialSpeed() / 10_000L));
        } else {
            raw = computeRawBaseAttributes(base, profile.level(), profile.stars(), profile.breakthrough());
        }

        double hpBase = raw.getOrDefault(2, 1L);
        double atkBase = raw.getOrDefault(3, 1L);
        double defBase = raw.getOrDefault(4, 0L);
        double spdBase = raw.getOrDefault(5, 1L);

        double hpPct = raw.getOrDefault(10, 0L) / MULT_SCALE;
        double atkPct = raw.getOrDefault(11, 0L) / MULT_SCALE;
        double defPct = raw.getOrDefault(12, 0L) / MULT_SCALE;
        double spdPct = raw.getOrDefault(13, 0L) / MULT_SCALE;

        double critRate = raw.getOrDefault(102, 0L) / MULT_SCALE;
        double critResist = raw.getOrDefault(103, 0L) / MULT_SCALE;
        double dodge = raw.getOrDefault(104, 0L) / MULT_SCALE;
        double accuracy = raw.getOrDefault(105, 10_000L) / MULT_SCALE;
        double critDamage = raw.getOrDefault(106, 15_000L) / MULT_SCALE;
        double effectHit = raw.getOrDefault(107, 0L) / MULT_SCALE;
        double effectResist = raw.getOrDefault(108, 0L) / MULT_SCALE;
        double damageBonus = (raw.getOrDefault(109, 0L) + Math.max(raw.getOrDefault(14, 0L), raw.getOrDefault(15, 0L))) / MULT_SCALE;
        double damageReduction = raw.getOrDefault(110, 0L) / MULT_SCALE;
        double healBonus = raw.getOrDefault(111, 0L) / MULT_SCALE;
        double armorPierce = 0.0;
        double lifeSteal = 0.0;
        long skillFightAdd = 0L;

        // 1. Áp dụng thuộc tính tĩnh của kỹ năng nội tại đã mở khóa (TAB_Skill.u_Attribute)
        Map<Integer, Double> bonusAttr = new LinkedHashMap<>();
        if (profile.skills() != null) {
            for (var slot : profile.skills()) {
                if (!slot.unlocked() || slot.sourceSkill() == null) continue;
                OriginalHeroSkillLevel sk = slot.sourceSkill();
                skillFightAdd += Math.max(0, sk.fightAdd());
                if (sk.type() == 3 && sk.attributes() != null && sk.attributes().isArray()) {
                    for (JsonNode pair : sk.attributes()) {
                        if (pair.isArray() && pair.size() >= 2) {
                            bonusAttr.merge(pair.get(0).asInt(), pair.get(1).asDouble(), Double::sum);
                        }
                    }
                }
            }
        }

        // 2. Áp dụng trang bị canonical TAB_Item (4001..4004) + hệ số cường hóa 5%/cấp + Hiệu ứng bộ trang bị TAB_EquipSuite (2/3/4 món)
        if (equipments != null && !equipments.isEmpty() && equipmentCatalog != null) {
            List<OriginalEquipmentCatalog.EquipmentItem> wornDefs = new java.util.ArrayList<>(equipments.size());
            for (OriginalEquipmentInstance eq : equipments) {
                if (eq == null) continue;
                OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
                wornDefs.add(def);
                double enhanceScale = 1.0 + Math.max(0, eq.getEnhanceLevel()) * 0.05;
                for (OriginalEquipmentCatalog.Attribute attr : def.attributes()) {
                    bonusAttr.merge(attr.attributeId(), attr.value() * enhanceScale, Double::sum);
                }
            }
            for (OriginalEquipmentCatalog.ActiveSuiteLine suite : OriginalEquipmentCatalog.computeActiveSuiteLines(wornDefs)) {
                bonusAttr.merge(suite.attrId(), (double) suite.valueBps(), Double::sum);
            }
        }

        // 3. Áp dụng Giải Phóng (TAB_HeroLiberation: 13★ Hồn Hỏa → 14★ Linh Nguyệt → 15★ Thánh Nhật)
        if (liberationCatalog != null && profile.stars() >= 13
                && (profile.stars() >= 14 || (profile.liberationFireMask() & 0b1111) != 0)) {
            OriginalHeroLiberationCatalog.LiberationStatBonus libBonus = liberationCatalog.computeBonus(
                    profile.originalHeroId(), profile.stars(), profile.liberationFireMask());
            hpPct += libBonus.hpGrowthBonus();
            atkPct += libBonus.atkGrowthBonus();
            libBonus.flatAttributes().forEach((k, v) -> bonusAttr.merge(k, (double) v, Double::sum));
        }

        // 3b. F12 — Áp dụng Tư Thế Giải Phóng đã chọn ở 18★+ Linh Nguyệt / 23★ Thánh Nhật (HERO_STAR_SHAPE: 30111..30422)
        if (profile.stars() >= 18) {
            Integer shapeId = profile.selectedLiberationShapeId();
            if (shapeId == null && profile.starProgression() != null && profile.starProgression().runes() != null
                    && profile.starProgression().runes().isArray() && !profile.starProgression().runes().isEmpty()) {
                int first = profile.starProgression().runes().get(0).asInt(0);
                if (first > 0) shapeId = first;
            }
            if (shapeId != null && shapeId > 0) {
                OriginalHeroLiberationCatalog.LiberationShapeDef shape = OriginalHeroLiberationCatalog.getShape(shapeId);
                atkPct += shape.atkBonus();
                damageBonus += shape.dmgBonus();
                damageReduction += shape.dmgReduction();
                effectResist += shape.effectResist();
                if (shape.abnormalDef() > 0) {
                    bonusAttr.merge(127, (double) shape.abnormalDef(), Double::sum);
                }
                skillFightAdd += 10_000L + shape.abnormalDef() * 15L;
            }
        }

        // 4. Áp dụng thuộc tính mở ô Phụ Linh (TAB_ForgeOpen.u_ClearAttr: +500 HP, +200 Công, +1% Công/HP mỗi ô đã mở)
        if (forgeCatalog != null && profile.soulHoles() != null) {
            for (int pos = 1; pos <= Math.min(4, profile.soulHoles().size()); pos++) {
                Integer holeLv = profile.soulHoles().get(pos - 1);
                if (holeLv == null || holeLv < 0) continue;
                OriginalForgeCatalog.ForgeOpenRule openRule = forgeCatalog.getOpenRule(base.race(), pos);
                for (int[] pair : openRule.clearAttrs()) {
                    bonusAttr.merge(pair[0], (double) pair[1], Double::sum);
                }
            }
        }

        hpBase += bonusAttr.getOrDefault(2, 0.0) + bonusAttr.getOrDefault(6, 0.0) + bonusAttr.getOrDefault(18, 0.0);
        atkBase += bonusAttr.getOrDefault(3, 0.0) + bonusAttr.getOrDefault(7, 0.0) + bonusAttr.getOrDefault(19, 0.0);
        defBase += bonusAttr.getOrDefault(4, 0.0) + bonusAttr.getOrDefault(8, 0.0) + bonusAttr.getOrDefault(20, 0.0);
        spdBase += bonusAttr.getOrDefault(5, 0.0) + bonusAttr.getOrDefault(9, 0.0) + bonusAttr.getOrDefault(21, 0.0);

        hpPct += bonusAttr.getOrDefault(10, 0.0) / MULT_SCALE;
        atkPct += bonusAttr.getOrDefault(11, 0.0) / MULT_SCALE;
        defPct += bonusAttr.getOrDefault(12, 0.0) / MULT_SCALE;
        spdPct += bonusAttr.getOrDefault(13, 0.0) / MULT_SCALE;

        critRate += bonusAttr.getOrDefault(102, 0.0) / MULT_SCALE;
        critResist += bonusAttr.getOrDefault(103, 0.0) / MULT_SCALE;
        dodge += bonusAttr.getOrDefault(104, 0.0) / MULT_SCALE;
        accuracy += bonusAttr.getOrDefault(105, 0.0) / MULT_SCALE;
        critDamage += bonusAttr.getOrDefault(106, 0.0) / MULT_SCALE;
        effectHit += bonusAttr.getOrDefault(107, 0.0) / MULT_SCALE;
        effectResist += bonusAttr.getOrDefault(108, 0.0) / MULT_SCALE;
        damageBonus += (bonusAttr.getOrDefault(109, 0.0)
                + Math.max(bonusAttr.getOrDefault(14, 0.0), bonusAttr.getOrDefault(15, 0.0))) / MULT_SCALE;
        damageReduction += bonusAttr.getOrDefault(110, 0.0) / MULT_SCALE;
        healBonus += bonusAttr.getOrDefault(111, 0.0) / MULT_SCALE;

        long finalHp = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round(hpBase * (1.0 + hpPct))));
        long finalAtk = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round(atkBase * (1.0 + atkPct))));
        long finalDef = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(0L, Math.round(defBase * (1.0 + defPct))));
        int finalSpd = (int) Math.max(1L, Math.round(spdBase * (1.0 + spdPct)));
        double finalCrit = Math.max(0.0, critRate);

        long power = Math.min(StatCalculatorService.MAX_SAFE_STAT,
                statCalc.computeCombatPower(finalHp, finalAtk, finalDef, finalSpd, finalCrit) + skillFightAdd);

        return new HeroStatsDto(
                finalHp,
                finalAtk,
                finalDef,
                finalSpd,
                finalCrit,
                Math.max(0.0, Math.min(0.60, critResist)),
                Math.max(1.20, Math.min(3.50, critDamage)),
                Math.max(0.50, Math.min(1.80, accuracy)),
                Math.max(0.0, Math.min(0.60, dodge)),
                Math.max(0.0, Math.min(0.80, armorPierce)),
                Math.max(0.0, Math.min(1.20, damageBonus)),
                Math.max(0.0, Math.min(0.60, damageReduction)),
                Math.max(0.0, Math.min(0.95, effectHit)),
                Math.max(0.0, Math.min(0.85, effectResist)),
                Math.max(0.0, Math.min(0.50, lifeSteal)),
                Math.max(0.0, Math.min(1.00, healBonus)),
                power
        )
                .withExtra(HeroStatsDto.Extra.NONE.plus(i -> raw.getOrDefault(i, 0L) + bonusAttr.getOrDefault(i, 0.0)));
    }

    private static void addAttributePairs(Map<Integer, Long> target, JsonNode pairs) {
        if (pairs == null || !pairs.isArray()) return;
        for (JsonNode pair : pairs) {
            if (pair.isArray() && pair.size() >= 2) {
                target.merge(pair.get(0).asInt(), pair.get(1).asLong(), Long::sum);
            }
        }
    }

    private static void copyExtraAttributes(Map<Integer, Long> target, Map<Integer, Long> source) {
        for (Map.Entry<Integer, Long> entry : source.entrySet()) {
            int id = entry.getKey();
            if (id >= 2 && id <= 9) continue;
            target.merge(id, entry.getValue(), Long::sum);
        }
    }
}
