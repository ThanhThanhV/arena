package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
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
    public static final int MAX_STARS = 10;
    public static final int STAR_UP_SHARD_COST = 50;
    public static final long MAX_SAFE_STAT = 1_000_000_000_000_000L;

    public record EquipmentStatValues(int hp, int atk, int def, int spd, double critRate) {
    }

    public int getMaxLevelForTier(int tier) {
        return Math.min(MAX_TIER, Math.max(1, tier)) * LEVELS_PER_TIER;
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
        double starFactor = 1.0 + Math.max(0, stars - t.rarity().getBaseStars()) * 0.14;
        double rarityMult = t.rarity().getStatMultiplier();

        double scale = levelFactor * tierFactor * starFactor * rarityMult;

        double hp = t.baseHp() * scale;
        double atk = t.baseAtk() * scale;
        double def = t.baseDef() * scale;
        int spd = t.baseSpd() + (tier - 1) * 4 + (level - 1) / 4;
        double crit = t.baseCritRate();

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
                        if (bonus.fourPieceActive()) setCritFlat += 0.12;
                    }
                    case GUARDIAN -> {
                        setHpPct += 0.12;
                        if (bonus.fourPieceActive()) setDefPct += 0.18;
                    }
                    case TEMPEST -> {
                        setSpdFlat += 10;
                        if (bonus.fourPieceActive()) {
                            setAtkPct += 0.10;
                            setSpdFlat += 10;
                        }
                    }
                    case ARCANE -> {
                        setAtkPct += 0.08;
                        setHpPct += 0.08;
                        if (bonus.fourPieceActive()) {
                            setAtkPct += 0.14;
                            setCritFlat += 0.08;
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
        double finalCrit = Math.min(0.85, crit);

        long power = computeCombatPower(finalHp, finalAtk, finalDef, spd, finalCrit);
        return new HeroStatsDto(finalHp, finalAtk, finalDef, spd, finalCrit, power);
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
        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.hp() * (1.0 + def.passiveHpPct() * scale))));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.atk() * (1.0 + def.passiveAtkPct() * scale))));
        int spd = stats.spd() + (int) Math.round(def.passiveSpdFlat() * scale);
        long power = computeCombatPower(hp, atk, stats.def(), spd, stats.critRate());
        return new HeroStatsDto(hp, atk, stats.def(), spd, stats.critRate(), power);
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
        switch (role) {
            case TANK -> {
                hpMult += 0.02 * lv;
                defMult += 0.02 * lv;
            }
            case DPS -> {
                atkMult += 0.02 * lv;
                critFlat += 0.005 * lv;
            }
            case CONTROL -> {
                hpMult += 0.015 * lv;
                atkMult += 0.015 * lv;
                spdFlat += lv;
            }
            case SUPPORT -> {
                hpMult += 0.02 * lv;
                atkMult += 0.015 * lv;
                spdFlat += lv;
            }
        }
        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.hp() * hpMult)));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(stats.atk() * atkMult)));
        long def = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(stats.def() * defMult)));
        int spd = stats.spd() + spdFlat;
        double crit = Math.min(0.95, stats.critRate() + critFlat);
        long power = computeCombatPower(hp, atk, def, spd, crit);
        return new HeroStatsDto(hp, atk, def, spd, crit, power);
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
        return 1500L * Math.max(1, currentStars);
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

    public FactionAuraDto computeFactionAura(Collection<Faction> factions) {
        if (factions == null || factions.isEmpty()) {
            return new FactionAuraDto("Chưa kích hoạt", "Xếp tướng vào đội hình để kích hoạt Hào Quang hệ.", 0.0, 0.0, 0.0);
        }
        Map<Faction, Integer> counts = new EnumMap<>(Faction.class);
        for (Faction f : factions) {
            counts.merge(f, 1, Integer::sum);
        }
        if (counts.size() >= 5) {
            return new FactionAuraDto("Ngũ Hệ Hợp Nhất", "5 hệ khác nhau: +15% Công, +15% HP, +8% Tốc", 0.15, 0.15, 0.08);
        }
        List<Integer> sorted = counts.values().stream().sorted((a, b) -> Integer.compare(b, a)).toList();
        int maxCount = sorted.get(0);
        int secondCount = sorted.size() > 1 ? sorted.get(1) : 0;

        if (maxCount >= 5) {
            return new FactionAuraDto("Thuần Hệ Tối Thượng", "5 tướng cùng hệ: +20% Công, +20% HP", 0.20, 0.20, 0.0);
        }
        if (maxCount >= 4) {
            return new FactionAuraDto("Cộng Hưởng Hệ (" + maxCount + ")", maxCount + " tướng cùng hệ: +12% Công, +12% HP", 0.12, 0.12, 0.0);
        }
        if (maxCount == 3 && secondCount >= 2) {
            return new FactionAuraDto("Song Hệ Liên Kết (3+2)", "3+2 cùng hệ: +12% Công, +10% HP", 0.12, 0.10, 0.0);
        }
        if (maxCount == 3) {
            return new FactionAuraDto("Tam Hệ Tương Trợ", "3 tướng cùng hệ: +8% Công, +8% HP", 0.08, 0.08, 0.0);
        }
        if (maxCount == 2 && secondCount >= 2) {
            return new FactionAuraDto("Song Đôi Cân Bằng", "2 cặp cùng hệ: +5% Công, +5% HP", 0.05, 0.05, 0.0);
        }
        return new FactionAuraDto("Đội Hình Tự Do", "Cần ≥3 tướng cùng hệ hoặc 5 hệ khác nhau để kích hoạt Aura.", 0.0, 0.0, 0.0);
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

        long hp = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(base.hp() * hpMult)));
        long atk = Math.min(MAX_SAFE_STAT, Math.max(1L, Math.round(base.atk() * atkMult)));
        long def = Math.min(MAX_SAFE_STAT, Math.max(0L, Math.round(base.def() * defMult)));
        int spd = (int) Math.round(base.spd() * spdMult);
        long power = computeCombatPower(hp, atk, def, spd, base.critRate());
        return new HeroStatsDto(hp, atk, def, spd, base.critRate(), power);
    }
}
