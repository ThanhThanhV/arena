package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.EquipmentSetBonusDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Collection;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;

@Service
public class StatCalculatorService {

    public static final int MAX_TIER = 6;
    public static final int LEVELS_PER_TIER = 20;
    public static final int MAX_STARS = 20; // 1-5★ Sao Vàng, 6-10★ Sao Đỏ, 11-15★ Trăng Khuyết 1-5, 16-20★ Mặt Trời 1-5
    public static final int STAR_UP_SHARD_COST = 50;
    public static final int AWAKEN_FACTION_SHARD_COST = 30;
    public static final long MAX_SAFE_STAT = 1_000_000_000_000_000L;

    public static String formatStarLabel(int stars) {
        int s = Math.max(1, Math.min(MAX_STARS, stars));
        if (s >= 16) return "Mặt Trời " + (s - 15);
        if (s >= 11) return "Trăng Khuyết " + (s - 10);
        return s + "★";
    }

    public record EquipmentStatValues(int hp, int atk, int def, int spd, double critRate) {
    }

    public int getMaxLevelForTier(int tier) {
        return Math.min(MAX_TIER, Math.max(1, tier)) * LEVELS_PER_TIER;
    }

    public int getAwakeningMaxLevel(int stars) {
        return switch (Math.max(1, Math.min(MAX_STARS, stars))) {
            case 1, 2, 3 -> 80;
            case 4 -> 90;
            case 5 -> 100;
            case 6 -> 145;
            case 7 -> 160;
            case 8 -> 180;
            case 9 -> 205;
            case 10 -> 250;
            case 11 -> 270; // Trăng Khuyết 1
            case 12 -> 290; // Trăng Khuyết 2
            case 13 -> 310; // Trăng Khuyết 3
            case 14 -> 330; // Trăng Khuyết 4
            case 15 -> 350; // Trăng Khuyết 5
            case 16 -> 375; // Mặt Trời 1
            case 17 -> 400; // Mặt Trời 2
            case 18 -> 425; // Mặt Trời 3
            case 19 -> 450; // Mặt Trời 4
            default -> 500; // Mặt Trời 5 (20★)
        };
    }

    public int getMaxLevelForHero(int tier, int stars) {
        int tierCap = getMaxLevelForTier(tier);
        if (tier >= MAX_TIER) {
            return Math.max(tierCap, getAwakeningMaxLevel(stars));
        }
        return tierCap;
    }

    public int getSkillLevelForStars(int stars) {
        if (stars >= 20) return 9;
        if (stars >= 18) return 8;
        if (stars >= 16) return 7;
        if (stars >= 14) return 6;
        if (stars >= 12) return 5;
        if (stars >= 10) return 4;
        if (stars >= 8) return 3;
        if (stars >= 6) return 2;
        return 1;
    }

    public static double getSkillLevelMultiplier(int skillLevel) {
        return switch (Math.max(1, skillLevel)) {
            case 1 -> 1.00;
            case 2 -> 1.12;
            case 3 -> 1.25;
            case 4 -> 1.40;
            case 5 -> 1.55;
            case 6 -> 1.72;
            case 7 -> 1.90;
            case 8 -> 2.10;
            default -> 2.35;
        };
    }

    public int getAwakeningAtkBonusPct(int currentStars) {
        return switch (currentStars) {
            case 3 -> 15;
            case 4 -> 20;
            case 5 -> 40;
            case 6 -> 25;
            case 7 -> 30;
            case 8 -> 35;
            case 9 -> 45;
            case 10 -> 50; // 10★ -> Trăng Khuyết 1
            case 11 -> 35; // Trăng Khuyết 1 -> 2
            case 12 -> 38; // Trăng Khuyết 2 -> 3
            case 13 -> 42; // Trăng Khuyết 3 -> 4
            case 14 -> 48; // Trăng Khuyết 4 -> 5
            case 15 -> 60; // Trăng Khuyết 5 -> Mặt Trời 1
            case 16 -> 45; // Mặt Trời 1 -> 2
            case 17 -> 50; // Mặt Trời 2 -> 3
            case 18 -> 55; // Mặt Trời 3 -> 4
            case 19 -> 70; // Mặt Trời 4 -> 5
            default -> 0;
        };
    }

    public int getAwakeningHpBonusPct(int currentStars) {
        return switch (currentStars) {
            case 3 -> 18;
            case 4 -> 25;
            case 5 -> 50;
            case 6 -> 30;
            case 7 -> 35;
            case 8 -> 40;
            case 9 -> 55;
            case 10 -> 60; // 10★ -> Trăng Khuyết 1
            case 11 -> 42;
            case 12 -> 45;
            case 13 -> 50;
            case 14 -> 58;
            case 15 -> 72; // Trăng Khuyết 5 -> Mặt Trời 1
            case 16 -> 55;
            case 17 -> 60;
            case 18 -> 65;
            case 19 -> 85; // Mặt Trời 4 -> 5
            default -> 0;
        };
    }

    public int getAwakeningSelfCopiesNeeded(int currentStars) {
        if (currentStars >= 18) return 4;
        if (currentStars >= 13) return 3;
        if (currentStars >= 8) return 2;
        return 1;
    }

    public int getAwakeningFactionFoddersNeeded(int currentStars) {
        return switch (currentStars) {
            case 3, 4 -> 1;
            case 5 -> 3;
            case 6, 7 -> 2;
            case 8, 9 -> 3;
            case 10, 11, 12 -> 3; // Trăng Khuyết 1-3
            case 13, 14 -> 4;     // Trăng Khuyết 4-5
            case 15, 16, 17 -> 4; // Mặt Trời 1-3
            case 18, 19 -> 5;     // Mặt Trời 4-5
            default -> 1;
        };
    }

    public long getAwakeningStoneCost(int currentStars) {
        return switch (currentStars) {
            case 10 -> 200L;   // 10★ -> Trăng Khuyết 1
            case 11 -> 300L;   // Trăng Khuyết 2
            case 12 -> 400L;   // Trăng Khuyết 3
            case 13 -> 500L;   // Trăng Khuyết 4
            case 14 -> 650L;   // Trăng Khuyết 5
            case 15 -> 900L;   // Trăng Khuyết 5 -> Mặt Trời 1
            case 16 -> 1_100L; // Mặt Trời 2
            case 17 -> 1_350L; // Mặt Trời 3
            case 18 -> 1_650L; // Mặt Trời 4
            case 19 -> 2_000L; // Mặt Trời 5
            default -> 0L;
        };
    }

    public HeroStatsDto computeHeroStats(HeroTemplate t, int level, int tier, int stars) {
        return computeHeroStatsWithEquipment(t, level, tier, stars, List.of());
    }

    public HeroStatsDto computeHeroStats(HeroTemplate t, HeroInstance hero) {
        return computeHeroStatsWithEquipment(t, hero.getLevel(), hero.getTier(), hero.getStars(), List.of());
    }

    public HeroStatsDto computeHeroStatsWithEquipment(HeroTemplate t, HeroInstance hero, List<EquipmentInstance> equippedItems) {
        return computeHeroStatsWithEquipment(t, hero.getLevel(), hero.getTier(), hero.getStars(), equippedItems);
    }

    public HeroStatsDto computeHeroStatsWithEquipment(HeroTemplate t, int level, int tier, int stars,
                                                      List<EquipmentInstance> equippedItems) {
        double levelFactor = 1.0 + (level - 1) * 0.085;
        double tierFactor = 1.0 + (tier - 1) * 0.22;
        int baseStars = t.rarity().getBaseStars();
        double starAtkMult = 1.0;
        double starHpMult = 1.0;
        for (int s = baseStars; s < stars; s++) {
            starAtkMult += getAwakeningAtkBonusPct(s) / 100.0;
            starHpMult += getAwakeningHpBonusPct(s) / 100.0;
        }
        double rarityMult = t.rarity().getStatMultiplier();

        double baseScale = levelFactor * tierFactor * rarityMult;

        double hp = t.baseHp() * baseScale * starHpMult;
        double atk = t.baseAtk() * baseScale * starAtkMult;
        double def = t.baseDef() * baseScale * ((starAtkMult + starHpMult) / 2.0);
        int spd = t.baseSpd() + (tier - 1) * 4 + (level - 1) / 4;
        double crit = t.baseCritRate();

        // Role baseline extended Học Viện Bá Vương combat attributes
        double critResist;
        double critDamage;
        double accuracy;
        double dodge;
        double armorPierce;
        double damageBonus;
        double damageReduction;
        double effectHit;
        double effectResist;
        double lifeSteal = 0.0;
        double healBonus;

        switch (t.role()) {
            case TANK -> {
                critResist = 0.08;
                critDamage = 1.50;
                accuracy = 1.00;
                dodge = 0.04;
                armorPierce = 0.00;
                damageBonus = 0.00;
                damageReduction = 0.08;
                effectHit = 0.04;
                effectResist = 0.10;
                healBonus = 0.00;
            }
            case DPS -> {
                critResist = 0.02;
                critDamage = 1.60;
                accuracy = 1.05;
                dodge = 0.06;
                armorPierce = 0.06;
                damageBonus = 0.06;
                damageReduction = 0.00;
                effectHit = 0.02;
                effectResist = 0.04;
                healBonus = 0.00;
            }
            case CONTROL -> {
                critResist = 0.04;
                critDamage = 1.50;
                accuracy = 1.04;
                dodge = 0.05;
                armorPierce = 0.04;
                damageBonus = 0.03;
                damageReduction = 0.02;
                effectHit = 0.12;
                effectResist = 0.08;
                healBonus = 0.00;
            }
            default -> { // SUPPORT
                critResist = 0.06;
                critDamage = 1.50;
                accuracy = 1.00;
                dodge = 0.05;
                armorPierce = 0.00;
                damageBonus = 0.00;
                damageReduction = 0.04;
                effectHit = 0.04;
                effectResist = 0.12;
                healBonus = 0.12;
            }
        }

        // Tier & Star progression for extended attributes
        int tierSteps = Math.max(0, tier - 1);
        int starSteps = Math.max(0, stars - baseStars);
        int moonSteps = Math.max(0, Math.min(5, stars - 10));
        int sunSteps = Math.max(0, Math.min(5, stars - 15));
        damageBonus += tierSteps * 0.01 + starSteps * 0.015 + sunSteps * 0.02;
        damageReduction += tierSteps * 0.008 + moonSteps * 0.015 + sunSteps * 0.02;
        armorPierce += moonSteps * 0.015 + sunSteps * 0.015;
        critDamage += starSteps * 0.015 + moonSteps * 0.02 + sunSteps * 0.025;
        critResist += sunSteps * 0.02;
        effectResist += starSteps * 0.01 + moonSteps * 0.01 + sunSteps * 0.015;
        if (t.role() == HeroRole.TANK || t.role() == HeroRole.SUPPORT) {
            effectResist += tierSteps * 0.01;
        } else {
            accuracy += tierSteps * 0.01 + moonSteps * 0.01;
        }

        if (tier >= 2) {
            hp *= (1.0 + t.passiveHpPct());
            atk *= (1.0 + t.passiveAtkPct());
            def *= (1.0 + t.passiveDefPct());
            spd += t.passiveSpdFlat();
            crit += t.passiveCritFlat();
        }

        // Flat equipment bonuses
        if (equippedItems != null && !equippedItems.isEmpty()) {
            for (EquipmentInstance eq : equippedItems) {
                EquipmentStatValues ev = computeEquipmentStats(eq);
                hp += ev.hp();
                atk += ev.atk();
                def += ev.def();
                spd += ev.spd();
                crit += ev.critRate();
                double gMult = eq.getGrade().getStatMultiplier();
                switch (eq.getSlotType()) {
                    case WEAPON -> {
                        armorPierce += 0.015 * gMult;
                        accuracy += 0.015 * gMult;
                    }
                    case ARMOR -> {
                        damageReduction += 0.015 * gMult;
                        critResist += 0.015 * gMult;
                    }
                    case BOOTS -> dodge += 0.012 * gMult;
                    case ACCESSORY -> {
                        effectHit += 0.015 * gMult;
                        effectResist += 0.015 * gMult;
                    }
                }
            }
            // Set bonuses (2pc & 4pc)
            double setHpPct = 0.0;
            double setAtkPct = 0.0;
            double setDefPct = 0.0;
            int setSpdFlat = 0;
            double setCritFlat = 0.0;

            for (EquipmentSetBonusDto bonus : computeActiveSetBonuses(equippedItems)) {
                if (!bonus.twoPieceActive()) continue;
                switch (bonus.setType()) {
                    case VALOR -> {
                        setAtkPct += 0.10;
                        if (bonus.fourPieceActive()) {
                            setCritFlat += 0.12;
                            critDamage += 0.15;
                        }
                    }
                    case GUARDIAN -> {
                        setHpPct += 0.12;
                        if (bonus.fourPieceActive()) {
                            setDefPct += 0.18;
                            damageReduction += 0.06;
                            critResist += 0.08;
                        }
                    }
                    case TEMPEST -> {
                        setSpdFlat += 10;
                        if (bonus.fourPieceActive()) {
                            setAtkPct += 0.10;
                            setSpdFlat += 10;
                            dodge += 0.06;
                            accuracy += 0.06;
                        }
                    }
                    case ARCANE -> {
                        setAtkPct += 0.08;
                        setHpPct += 0.08;
                        if (bonus.fourPieceActive()) {
                            setAtkPct += 0.14;
                            setCritFlat += 0.08;
                            effectHit += 0.08;
                            damageBonus += 0.08;
                        }
                    }
                }
            }
            hp *= (1.0 + setHpPct);
            atk *= (1.0 + setAtkPct);
            def *= (1.0 + setDefPct);
            spd += setSpdFlat;
            crit += setCritFlat;
        }

        long finalHp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(hp)));
        long finalAtk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(atk)));
        long finalDef = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(def)));
        double finalCrit = crit; // không chặn trần trước khi trừ kháng bạo (QUY ƯỚC Q83)

        long power = computeCombatPower(finalHp, finalAtk, finalDef, spd, finalCrit);
        return new HeroStatsDto(
                finalHp, finalAtk, finalDef, spd, finalCrit,
                Math.min(0.60, critResist),
                Math.min(3.00, critDamage),
                Math.min(1.60, accuracy),
                Math.min(0.40, dodge),
                Math.min(0.65, armorPierce),
                Math.min(0.80, damageBonus),
                Math.min(0.55, damageReduction),
                Math.min(0.80, effectHit),
                Math.min(0.80, effectResist),
                Math.min(0.50, lifeSteal),
                Math.min(0.80, healBonus),
                power
        );
    }

    public long computeCombatPower(long hp, long atk, long def, int spd, double critRate) {
        return Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(hp * 0.18 + atk * 2.2 + def * 1.4 + spd * 3.0 + critRate * 500.0)));
    }

    public EquipmentStatValues computeEquipmentStats(EquipmentInstance eq) {
        double gradeMult = eq.getGrade().getStatMultiplier();
        double enhanceFactor = 1.0 + eq.getEnhanceLevel() * 0.10;
        double mult = gradeMult * enhanceFactor;

        return switch (eq.getSlotType()) {
            case WEAPON -> new EquipmentStatValues(
                    0,
                    (int) Math.round(95 * mult),
                    0,
                    0,
                    0.02 * gradeMult
            );
            case ARMOR -> new EquipmentStatValues(
                    (int) Math.round(520 * mult),
                    0,
                    (int) Math.round(48 * mult),
                    0,
                    0.0
            );
            case BOOTS -> new EquipmentStatValues(
                    (int) Math.round(280 * mult),
                    0,
                    0,
                    (int) Math.round(8 * gradeMult + eq.getEnhanceLevel() * 0.6),
                    0.0
            );
            case ACCESSORY -> new EquipmentStatValues(
                    (int) Math.round(220 * mult),
                    (int) Math.round(55 * mult),
                    0,
                    0,
                    0.03 * gradeMult
            );
        };
    }

    public List<EquipmentSetBonusDto> computeActiveSetBonuses(List<EquipmentInstance> equippedItems) {
        if (equippedItems == null || equippedItems.isEmpty()) {
            return List.of();
        }
        Map<EquipmentSetType, Integer> counts = new EnumMap<>(EquipmentSetType.class);
        for (EquipmentInstance eq : equippedItems) {
            counts.merge(eq.getSetType(), 1, Integer::sum);
        }
        List<EquipmentSetBonusDto> result = new ArrayList<>();
        for (Map.Entry<EquipmentSetType, Integer> entry : counts.entrySet()) {
            int c = entry.getValue();
            if (c >= 2) {
                EquipmentSetType st = entry.getKey();
                result.add(new EquipmentSetBonusDto(
                        st, st.getDisplayName(), c, true, c >= 4,
                        st.getTwoPieceDesc(), st.getFourPieceDesc()
                ));
            }
        }
        return result;
    }

    public HeroStatsDto applyArtifactPassive(HeroStatsDto stats, ArtifactDefinition def, int level) {
        if (def == null || level <= 0) {
            return stats;
        }
        double scale = 1.0 + (level - 1) * 0.08;
        long preservedExtra = Math.max(0L, stats.combatPower()
                - computeCombatPower(stats.hp(), stats.atk(), stats.def(), stats.spd(), stats.critRate()));
        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.hp() * (1.0 + def.passiveHpPct() * scale))));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.atk() * (1.0 + def.passiveAtkPct() * scale))));
        int spd = stats.spd() + (int) Math.round(def.passiveSpdFlat() * scale);
        long power = Math.min(MAX_SAFE_STAT, computeCombatPower(hp, atk, stats.def(), spd, stats.critRate()) + preservedExtra);
        return stats.withCoreStats(hp, atk, stats.def(), spd, stats.critRate(), power);
    }

    public HeroStatsDto applyGuildTech(HeroStatsDto stats, HeroRole role, int techLevel) {
        if (role == null || techLevel <= 0) {
            return stats;
        }
        int lv = Math.min(20, techLevel);
        double hpMult = 1.0;
        double atkMult = 1.0;
        double defMult = 1.0;
        int spdFlat = 0;
        double critFlat = 0.0;
        double critResist = stats.critResist();
        double critDamage = stats.critDamage();
        double armorPierce = stats.armorPierce();
        double damageReduction = stats.damageReduction();
        double effectHit = stats.effectHit();
        double effectResist = stats.effectResist();
        double healBonus = stats.healBonus();
        switch (role) {
            case TANK -> {
                hpMult += 0.02 * lv;
                defMult += 0.02 * lv;
                damageReduction = Math.min(0.55, damageReduction + 0.005 * lv);
                critResist = Math.min(0.60, critResist + 0.005 * lv);
            }
            case DPS -> {
                atkMult += 0.02 * lv;
                critFlat += 0.005 * lv;
                critDamage = Math.min(3.00, critDamage + 0.008 * lv);
                armorPierce = Math.min(0.65, armorPierce + 0.004 * lv);
            }
            case CONTROL -> {
                hpMult += 0.015 * lv;
                atkMult += 0.015 * lv;
                spdFlat += lv;
                effectHit = Math.min(0.80, effectHit + 0.006 * lv);
                effectResist = Math.min(0.80, effectResist + 0.005 * lv);
            }
            case SUPPORT -> {
                hpMult += 0.02 * lv;
                atkMult += 0.015 * lv;
                spdFlat += lv;
                healBonus = Math.min(0.80, healBonus + 0.008 * lv);
                effectResist = Math.min(0.80, effectResist + 0.005 * lv);
            }
        }
        long preservedExtra = Math.max(0L, stats.combatPower()
                - computeCombatPower(stats.hp(), stats.atk(), stats.def(), stats.spd(), stats.critRate()));
        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.hp() * hpMult)));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.atk() * atkMult)));
        long def = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(stats.def() * defMult)));
        int spd = stats.spd() + spdFlat;
        double crit = stats.critRate() + critFlat;
        long power = Math.min(MAX_SAFE_STAT, computeCombatPower(hp, atk, def, spd, crit) + preservedExtra);
        return new HeroStatsDto(
                hp, atk, def, spd, crit,
                critResist, critDamage, stats.accuracy(), stats.dodge(), armorPierce,
                stats.damageBonus(), damageReduction, effectHit, effectResist, stats.lifeSteal(), healBonus,
                power
        ).withExtra(stats.extra());
    }

    public HeroStatsDto applyTalents(HeroStatsDto stats, List<TalentItemInstance> talents) {
        return applyTalentsAndSigils(stats, talents, List.of());
    }

    public static Map<TalentCode, Integer> mergeTalentAndSigilSkills(List<TalentItemInstance> talents,
                                                                     List<SigilInstance> sigils) {
        Map<TalentCode, Integer> bestByCode = new EnumMap<>(TalentCode.class);
        if (talents != null) {
            for (TalentItemInstance t : talents) {
                if (t == null || t.getTalentCode() == null) continue;
                bestByCode.merge(t.getTalentCode(), Math.max(1, Math.min(TalentCode.MAX_GRADE, t.getGrade())), Math::max);
            }
        }
        if (sigils != null) {
            for (SigilInstance s : sigils) {
                if (s == null) continue;
                // TAB_RuneRefine Lv.3 đã cộng bậc vào skill1Grade / skill2Grade lúc tinh luyện
                if (s.getSkill1Code() != null) {
                    bestByCode.merge(s.getSkill1Code(), Math.max(1, Math.min(TalentCode.MAX_GRADE, s.getSkill1Grade())), Math::max);
                }
                if (s.getSkill2Code() != null && s.getSkill2Grade() != null) {
                    bestByCode.merge(s.getSkill2Code(), Math.max(1, Math.min(TalentCode.MAX_GRADE, s.getSkill2Grade())), Math::max);
                }
            }
        }
        return bestByCode;
    }

    /**
     * Bảng thuộc tính chi tiết: cộng phần Miễn vật lý (Thiết Giáp, 16), Miễn ma pháp (Ma Miễn, 17), Phòng ST khác thường
     * (Dị Phòng, 127) mà trong trận tính riêng từ thiên phú. Chỉ dùng để hiển thị, không đưa vào trận kẻo tính hai lần.
     */
    public static HeroStatsDto withDisplayedGuards(HeroStatsDto stats, Map<TalentCode, Integer> skills) {
        return stats.withExtra(stats.extra().plus(id -> switch (id) {
            case 16 -> primaryOf(skills, TalentCode.IRON_WALL) * 10_000.0;
            case 17 -> primaryOf(skills, TalentCode.MAGIC_WARD) * 10_000.0;
            case 127 -> primaryOf(skills, TalentCode.ODD_GUARD);
            default -> 0.0;
        }));
    }

    public HeroStatsDto applyTalentsAndSigils(HeroStatsDto stats,
                                              List<TalentItemInstance> talents,
                                              List<SigilInstance> sigils) {
        if ((talents == null || talents.isEmpty()) && (sigils == null || sigils.isEmpty())) {
            return stats;
        }
        Map<TalentCode, Integer> bestByCode = mergeTalentAndSigilSkills(talents, sigils);

        double hpMult = 1.0;
        long hpFlat = 0L;
        double atkMult = 1.0;
        long atkFlat = 0L;
        double defMult = 1.0;
        int spdFlat = 0;
        double critFlat = 0.0;
        double critResist = stats.critResist();
        double critDamage = stats.critDamage();
        double accuracy = stats.accuracy();
        double dodge = stats.dodge();
        double armorPierce = stats.armorPierce();
        double damageBonus = stats.damageBonus();
        double damageReduction = stats.damageReduction();
        double effectHit = stats.effectHit();
        double effectResist = stats.effectResist();
        double lifeSteal = stats.lifeSteal();
        double healBonus = stats.healBonus();
        long extraPower = 0L;

        // 1. Base stat bonuses from equipped Sigils (Ấn Ký)
        if (sigils != null) {
            for (SigilInstance s : sigils) {
                if (s == null || s.getSigilType() == null || s.getGrade() == null) continue;
                double m = s.getGrade().getStatMultiplier();
                switch (s.getSigilType()) {
                    case LIFE -> {
                        hpMult += 0.04 * m;
                        hpFlat += Math.round(450 * m);
                    }
                    case ATTACK -> {
                        atkMult += 0.04 * m;
                        atkFlat += Math.round(95 * m);
                    }
                    case SPEED -> {
                        spdFlat += (int) Math.round(10 * m);
                        hpMult += 0.025 * m;
                    }
                    case CRIT -> {
                        critFlat += 0.03 * m;
                        critDamage = Math.min(3.40, critDamage + 0.06 * m);
                    }
                    case GUARD -> {
                        defMult += 0.05 * m;
                        damageReduction = Math.min(0.60, damageReduction + 0.025 * m);
                    }
                    case CONTROL -> {
                        effectHit = Math.min(0.95, effectHit + 0.04 * m);
                        effectResist = Math.min(0.85, effectResist + 0.04 * m);
                    }
                }
                extraPower += Math.round(280 * m);
            }
        }

        // 2. Merged passive skills from Talents + Sigils (highest grade wins per TalentCode)
        // Chỉ cộng các chỉ số vô điều kiện. Thiên phú phụ thuộc loại sát thương / tình huống
        // (Hấp Thu, Tham Lam, Thần Lực/Ma Lực %ST, Thiết Giáp, Ma Miễn...) tính trong CombatUnit / CombatEngine.
        double spdMult = 1.0;
        for (Map.Entry<TalentCode, Integer> entry : bestByCode.entrySet()) {
            TalentCode code = entry.getKey();
            int grade = entry.getValue();
            double p = code.getPrimaryValue(grade);
            switch (code) {
                case SWIFT_WIND -> {
                    spdMult += p;
                    spdFlat += (int) Math.round(code.getSecondaryValue(grade));
                }
                case FURY_CRIT -> critFlat += p;
                case BRUTAL_CRIT -> critDamage = Math.min(3.40, critDamage + p);
                case ARMOR_PIERCE -> armorPierce = Math.min(0.75, armorPierce + p);
                case EAGLE_EYE -> accuracy = Math.min(1.80, accuracy + p);
                case CRIT_WARD -> critResist = Math.min(0.60, critResist + p);
                case PHANTOM_STEP -> dodge = Math.min(0.40, dodge + p);
                case IRON_WILL -> effectResist = Math.min(0.85, effectResist + p);
                case CONTROL_HIT -> effectHit = Math.min(0.95, effectHit + p);
                case SACRED_MEND -> healBonus = Math.min(1.00, healBonus + p);
                case DAMAGE_AMP, ARCANE_POWER -> atkFlat += Math.round(code.getSecondaryValue(grade));
                default -> {
                }
            }
            extraPower += gradePowerBonus(grade);
        }

        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.hp() * hpMult) + hpFlat));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.atk() * atkMult) + atkFlat));
        long def = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(stats.def() * defMult)));
        int spd = (int) Math.max(1L, Math.round(stats.spd() * Math.max(0.3, spdMult)) + spdFlat);
        double crit = stats.critRate() + critFlat;
        long baseBefore = computeCombatPower(stats.hp(), stats.atk(), stats.def(), stats.spd(), stats.critRate());
        long preservedExtra = Math.max(0L, stats.combatPower() - baseBefore);
        long power = Math.min(MAX_SAFE_STAT, computeCombatPower(hp, atk, def, spd, crit) + preservedExtra + extraPower);
        return new HeroStatsDto(
                hp, atk, def, spd, crit,
                critResist, critDamage, accuracy, dodge, armorPierce,
                damageBonus, damageReduction, effectHit, effectResist, lifeSteal, healBonus,
                power
        ).withExtra(stats.extra());
    }

    /**
     * Thiên phú cộng % HP / Công / Tốc "trong chiến đấu" (Thần Xá, Xua Hồn IV, Chậm Chạp, Kiên Cường): TAB_Skill không có
     * thuộc tính, TAB_Effect tính trên chỉ số tổng → gọi SAU mọi nguồn chỉ số khác, không đổi chỉ số màn tướng và lực chiến.
     *
     * @param ignoreSluggishSlow Chậm Chạp vẫn cộng HP nhưng không trừ tốc độ (Vũ Khí Độc Quyền Thor / Asuka Bậc 4)
     */
    public static HeroStatsDto applyInBattleTalents(HeroStatsDto s, Map<TalentCode, Integer> skills, boolean ignoreSluggishSlow) {
        int sluggish = skills.getOrDefault(TalentCode.SLUGGISH, 0);
        double hpMult = 1.0 + primaryOf(skills, TalentCode.SLUGGISH) + primaryOf(skills, TalentCode.TENACITY);
        int banish = skills.getOrDefault(TalentCode.SOUL_BANISH, 0);
        double atkMult = 1.0 + primaryOf(skills, TalentCode.DIVINE_PARDON)
                + (banish > 0 ? TalentCode.SOUL_BANISH.getSecondaryValue(banish) : 0.0);
        double spdMult = sluggish > 0 && !ignoreSluggishSlow ? 1.0 - TalentCode.SLUGGISH.getSecondaryValue(sluggish) : 1.0;
        if (hpMult == 1.0 && atkMult == 1.0 && spdMult == 1.0) {
            return s;
        }
        return new HeroStatsDto(Math.min(MAX_SAFE_STAT, Math.round(s.hp() * hpMult)), Math.min(MAX_SAFE_STAT, Math.round(s.atk() * atkMult)),
                s.def(), (int) Math.max(1L, Math.round(s.spd() * spdMult)), s.critRate(),
                s.critResist(), s.critDamage(), s.accuracy(), s.dodge(), s.armorPierce(),
                s.damageBonus(), s.damageReduction(), s.effectHit(), s.effectResist(), s.lifeSteal(), s.healBonus(),
                s.combatPower()).withExtra(s.extra());
    }

    private static double primaryOf(Map<TalentCode, Integer> skills, TalentCode code) {
        int grade = skills.getOrDefault(code, 0);
        return grade > 0 ? code.getPrimaryValue(grade) : 0.0;
    }

    public HeroStatsDto applyRelics(HeroStatsDto stats, List<RelicInstance> relics) {
        if (relics == null || relics.isEmpty()) {
            return stats;
        }
        long preservedExtra = Math.max(0L, stats.combatPower()
                - computeCombatPower(stats.hp(), stats.atk(), stats.def(), stats.spd(), stats.critRate()));

        double hpMult = 1.0;
        long hpFlat = 0L;
        double atkMult = 1.0;
        long atkFlat = 0L;
        double defMult = 1.0;
        int spdFlat = 0;
        double critFlat = 0.0;
        double critResist = stats.critResist();
        double critDamage = stats.critDamage();
        double accuracy = stats.accuracy();
        double dodge = stats.dodge();
        double armorPierce = stats.armorPierce();
        double damageBonus = stats.damageBonus();
        double damageReduction = stats.damageReduction();
        double effectHit = stats.effectHit();
        double effectResist = stats.effectResist();
        double lifeSteal = stats.lifeSteal();
        double healBonus = stats.healBonus();
        long extraPower = preservedExtra;

        Map<RelicSetType, Integer> setCounts = new EnumMap<>(RelicSetType.class);
        for (RelicInstance r : relics) {
            if (r == null || r.getSlotType() == null || r.getGrade() == null) continue;
            double m = RelicService.computeScale(r);
            switch (r.getSlotType()) {
                case CROWN -> {
                    hpMult += 0.035 * m;
                    hpFlat += Math.round(420 * m);
                }
                case CHALICE -> {
                    atkMult += 0.035 * m;
                    atkFlat += Math.round(92 * m);
                }
                case TOME -> {
                    defMult += 0.04 * m;
                    critFlat += Math.min(0.28, 0.02 * m);
                }
                case PENDANT -> {
                    spdFlat += (int) Math.round(6 * m);
                    damageReduction = Math.min(0.60, damageReduction + Math.min(0.22, 0.018 * m));
                }
            }
            extraPower += Math.round(240 * m);
            if (r.getSetType() != null) {
                setCounts.merge(r.getSetType(), 1, Integer::sum);
            }
        }

        // 2-piece & 4-piece Bảo Khí Set Bonuses
        for (Map.Entry<RelicSetType, Integer> entry : setCounts.entrySet()) {
            RelicSetType st = entry.getKey();
            int cnt = entry.getValue();
            if (cnt >= 2) {
                switch (st) {
                    case CRIMSON_FLAME -> {
                        atkMult += 0.10;
                        critFlat += 0.06;
                    }
                    case VOID_AEGIS -> {
                        hpMult += 0.12;
                        defMult += 0.10;
                    }
                    case STORM_TEMPEST -> {
                        spdFlat += 18;
                        atkMult += 0.08;
                    }
                    case CELESTIAL_GRACE -> {
                        hpMult += 0.10;
                        healBonus = Math.min(1.00, healBonus + 0.10);
                    }
                }
                extraPower += 650L;
            }
            if (cnt >= 4) {
                switch (st) {
                    case CRIMSON_FLAME -> {
                        critDamage = Math.min(3.40, critDamage + 0.18);
                        damageBonus = Math.min(0.90, damageBonus + 0.10);
                    }
                    case VOID_AEGIS -> {
                        damageReduction = Math.min(0.60, damageReduction + 0.12);
                        critResist = Math.min(0.60, critResist + 0.12);
                    }
                    case STORM_TEMPEST -> {
                        armorPierce = Math.min(0.75, armorPierce + 0.12);
                        effectHit = Math.min(0.95, effectHit + 0.10);
                    }
                    case CELESTIAL_GRACE -> {
                        effectResist = Math.min(0.85, effectResist + 0.12);
                        dodge = Math.min(0.40, dodge + 0.08);
                        damageReduction = Math.min(0.60, damageReduction + 0.08);
                    }
                }
                extraPower += 1400L;
            }
        }

        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.hp() * hpMult) + hpFlat));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.atk() * atkMult) + atkFlat));
        long def = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(stats.def() * defMult)));
        int spd = stats.spd() + spdFlat;
        double crit = stats.critRate() + critFlat;
        long power = Math.min(MAX_SAFE_STAT, computeCombatPower(hp, atk, def, spd, crit) + extraPower);
        return new HeroStatsDto(
                hp, atk, def, spd, crit,
                critResist, critDamage, accuracy, dodge, armorPierce,
                damageBonus, damageReduction, effectHit, effectResist, lifeSteal, healBonus,
                power
        ).withExtra(stats.extra());
    }

    public HeroStatsDto applyDuelDiskAura(HeroStatsDto stats, DuelDiskService.DuelDiskFlatAura aura) {
        if (aura == null || (aura.hp() == 0 && aura.atk() == 0 && aura.def() == 0 && aura.spd() == 0 && aura.extraPower() == 0)) {
            return stats;
        }
        long preservedExtra = Math.max(0L, stats.combatPower()
                - computeCombatPower(stats.hp(), stats.atk(), stats.def(), stats.spd(), stats.critRate()));
        long hp = Math.min(MAX_SAFE_STAT, stats.hp() + aura.hp());
        long atk = Math.min(MAX_SAFE_STAT, stats.atk() + aura.atk());
        long def = Math.min(MAX_SAFE_STAT, stats.def() + aura.def());
        int spd = stats.spd() + aura.spd();
        long power = Math.min(MAX_SAFE_STAT, computeCombatPower(hp, atk, def, spd, stats.critRate()) + preservedExtra + aura.extraPower());
        return new HeroStatsDto(
                hp, atk, def, spd, stats.critRate(),
                stats.critResist(), stats.critDamage(), stats.accuracy(), stats.dodge(), stats.armorPierce(),
                stats.damageBonus(), stats.damageReduction(), stats.effectHit(), stats.effectResist(),
                stats.lifeSteal(), stats.healBonus(),
                power
        ).withExtra(stats.extra());
    }

    private long gradePowerBonus(int grade) {
        return switch (grade) {
            case 1 -> 220L;
            case 2 -> 480L;
            case 3 -> 850L;
            case 4 -> 1400L;
            default -> 220L;
        };
    }

    public long getEquipmentEnhanceGoldCost(EquipmentGrade grade, int currentEnhanceLevel) {
        return 150L * grade.getTier() * (currentEnhanceLevel + 1);
    }

    public long getEquipmentForgeGoldCost(EquipmentGrade currentGrade) {
        return 1500L * currentGrade.getTier() * currentGrade.getTier();
    }

    public long calculateEquipmentEnhanceInvestment(EquipmentGrade grade, int enhanceLevel) {
        long gold = 0L;
        for (int lv = 0; lv < enhanceLevel; lv++) {
            gold += getEquipmentEnhanceGoldCost(grade, lv);
        }
        return gold;
    }

    public long getLevelUpGoldCost(int currentLevel) {
        return 120L + (long) currentLevel * 45L;
    }

    public long getLevelUpExpCost(int currentLevel) {
        return 80L + (long) currentLevel * 35L;
    }

    public long getBreakthroughGoldCost(int currentTier) {
        return 1200L * currentTier * currentTier;
    }

    public long getBreakthroughStoneCost(int currentTier) {
        return 50L * currentTier;
    }

    public long getStarUpGoldCost(int currentStars) {
        if (currentStars >= 15) {
            return 8_000L * (currentStars - 10);
        }
        if (currentStars >= 10) {
            return 4_000L * (currentStars - 7);
        }
        return 1_500L * Math.max(1, currentStars);
    }

    public record InvestmentRefund(long gold, long heroExp, long breakthroughStones) {
    }

    public InvestmentRefund calculateTotalInvestment(int currentLevel, int currentTier) {
        long gold = 0;
        long exp = 0;
        long stones = 0;
        for (int lv = 1; lv < currentLevel; lv++) {
            gold += getLevelUpGoldCost(lv);
            exp += getLevelUpExpCost(lv);
        }
        for (int tr = 1; tr < currentTier; tr++) {
            gold += getBreakthroughGoldCost(tr);
            stones += getBreakthroughStoneCost(tr);
        }
        return new InvestmentRefund(gold, exp, stones);
    }

    // Hào Quang Hệ chuẩn 100% TAB_ArrangmentAtt.lua gốc Học Viện Bá Vương:
    //  - Khoa Học(1) / Ma Pháp(2) / Chiến Đấu(3): từ 2 tướng (7/5, 11/8, 16/12, 22/16 + mốc 5 cộng thêm chỉ số riêng 3%).
    //  - Thần Minh(4) / Ác Ma(5): từ 1 tướng (6/4, 10/7, 15/11, 22/15, 30/20 + mốc 5 cộng thêm 3%).
    //  - Hòa Hợp (Group 6, Priority 2): đủ 5 hệ chính (1..5) → HP+17%, Công+12% (ghi đè buff Thần/Ma).
    //  - Hỗn Loạn(7): từ 1 tướng (9/6, 17/11, 23/16, 29/21, 36/26 + Kháng khống chế 2%..5%). Không tính vào Hòa Hợp.
    private static final double[][] TRIAD_AURA = { {0, 0}, {0, 0}, {0.07, 0.05}, {0.11, 0.08}, {0.16, 0.12}, {0.22, 0.16} };
    private static final double[][] DUAL_AURA = { {0, 0}, {0.06, 0.04}, {0.10, 0.07}, {0.15, 0.11}, {0.22, 0.15}, {0.30, 0.20} };
    private static final double HARMONY_HP = 0.17;
    private static final double HARMONY_ATK = 0.12;
    private static final double[][] CHAOS_AURA = { {0, 0}, {0.09, 0.06}, {0.17, 0.11}, {0.23, 0.16}, {0.29, 0.21}, {0.36, 0.26} };
    private static final double FULL_FACTION_BONUS = 0.03;

    public FactionAuraDto computeFactionAura(Collection<Faction> factions) {
        if (factions == null || factions.isEmpty()) {
            return new FactionAuraDto("Chưa kích hoạt", "Xếp tướng vào đội hình để kích hoạt Hào Quang hệ.", 0.0, 0.0, 0.0);
        }
        Map<Faction, Integer> counts = new EnumMap<>(Faction.class);
        for (Faction f : factions) {
            if (f != null) {
                counts.merge(f, 1, Integer::sum);
            }
        }
        long coreDistinct = counts.keySet().stream().filter(Faction::isCore).count();
        if (coreDistinct >= 5) {
            return new FactionAuraDto("Hòa Hợp", "Đủ 5 hệ: HP +" + pct(HARMONY_HP) + ", Công +" + pct(HARMONY_ATK)
                    + " (không kích hoạt buff Ác Ma / Thần Minh)", HARMONY_ATK, HARMONY_HP, 0.0);
        }
        double hp = 0.0;
        double atk = 0.0;
        double spd = 0.0;
        List<String> parts = new ArrayList<>();
        for (Map.Entry<Faction, Integer> e : counts.entrySet()) {
            Faction f = e.getKey();
            int n = Math.min(5, e.getValue());
            boolean dual = f == Faction.DEMON || f == Faction.DIVINE;
            double[] tier = f == Faction.CHAOS ? CHAOS_AURA[n] : dual ? DUAL_AURA[n] : TRIAD_AURA[n];
            if (tier[0] <= 0.0 && tier[1] <= 0.0) {
                continue;
            }
            hp += tier[0];
            atk += tier[1];
            String extra = "";
            if (n >= 5) {
                switch (f) {
                    case SCIENCE, CHAOS -> { spd += FULL_FACTION_BONUS; extra = ", Tốc +3%"; }
                    case MAGIC, DEMON -> { atk += FULL_FACTION_BONUS; extra = ", Công thêm +3%"; }
                    case COMBAT, DIVINE -> { hp += FULL_FACTION_BONUS; extra = ", HP thêm +3%"; }
                }
            }
            parts.add(f.getDisplayName() + " ×" + n + ": HP +" + pct(tier[0]) + ", Công +" + pct(tier[1]) + extra);
        }
        if (parts.isEmpty()) {
            return new FactionAuraDto("Đội Hình Tự Do", "Cần ≥2 tướng cùng hệ (Khoa Học/Ma Pháp/Chiến Đấu), 1 tướng Ác Ma/Thần Minh, hoặc đủ 5 hệ.", 0.0, 0.0, 0.0);
        }
        String name = parts.size() == 1 ? "Sức Mạnh " + parts.get(0).substring(0, parts.get(0).indexOf(" ×")) : "Hào Quang " + parts.size() + " Hệ";
        String desc = "Tổng: HP +" + pct(hp) + ", Công +" + pct(atk) + (spd > 0 ? ", Tốc +" + pct(spd) : "")
                + " (" + String.join(" · ", parts) + ")";
        return new FactionAuraDto(name, desc, atk, hp, spd);
    }

    private static String pct(double v) {
        return Math.round(v * 100) + "%";
    }

    public HeroStatsDto applyFormationAndAura(HeroStatsDto base, int gridCell, FormationPattern pattern, FactionAuraDto aura) {
        int col = Math.max(0, Math.min(2, gridCell / 3)); // 0=Front, 1=Mid, 2=Back
        double patHp = switch (col) {
            case 0 -> pattern.getFrontHpPct();
            case 1 -> pattern.getMidHpPct();
            default -> 0.0;
        };
        double patAtk = switch (col) {
            case 0 -> pattern.getFrontAtkPct();
            case 1 -> pattern.getMidAtkPct();
            default -> pattern.getBackAtkPct();
        };
        double patDef = (col == 0) ? pattern.getFrontDefPct() : 0.0;
        double patSpd = switch (col) {
            case 0 -> pattern.getFrontSpdPct();
            case 1 -> pattern.getMidSpdPct();
            default -> pattern.getBackSpdPct();
        };

        double hpMult = 1.0 + aura.hpBonusPct() + patHp;
        double atkMult = 1.0 + aura.atkBonusPct() + patAtk;
        double defMult = 1.0 + patDef;
        double spdMult = 1.0 + aura.spdBonusPct() + patSpd;

        long preservedExtra = Math.max(0L, base.combatPower()
                - computeCombatPower(base.hp(), base.atk(), base.def(), base.spd(), base.critRate()));
        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(base.hp() * hpMult)));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(base.atk() * atkMult)));
        long def = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(base.def() * defMult)));
        int spd = (int) Math.round(base.spd() * spdMult);
        long power = Math.min(MAX_SAFE_STAT, computeCombatPower(hp, atk, def, spd, base.critRate()) + preservedExtra);
        return base.withCoreStats(hp, atk, def, spd, base.critRate(), power);
    }
}
