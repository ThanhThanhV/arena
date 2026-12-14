package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleUnitSnapshotDto;
import com.academy.arena.dto.HeroStatsDto;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;

public class CombatUnit {

    public static class ActiveStatus {
        private int remainingTurns;
        private double value;
        private int stacks = 1;
        private boolean skipNextTick = false;

        public ActiveStatus(int remainingTurns, double value) {
            this(remainingTurns, value, false);
        }

        public ActiveStatus(int remainingTurns, double value, boolean skipNextTick) {
            this.remainingTurns = remainingTurns;
            this.value = value;
            this.stacks = 1;
            this.skipNextTick = skipNextTick;
        }

        public boolean consumeSkipNextTick() {
            if (skipNextTick) {
                skipNextTick = false;
                return true;
            }
            return false;
        }

        public int getRemainingTurns() {
            return remainingTurns;
        }

        public void setRemainingTurns(int remainingTurns) {
            this.remainingTurns = remainingTurns;
        }

        public double getValue() {
            return value;
        }

        public void setValue(double value) {
            this.value = value;
        }

        public int getStacks() {
            return stacks;
        }

        public void setStacks(int stacks) {
            this.stacks = Math.max(1, Math.min(3, stacks));
        }
    }

    private final String unitId;
    private final boolean playerSide;
    private final int slotIndex;
    private final HeroTemplate template;
    private final int level;
    private final boolean boss;

    private final long maxHp;
    private long currentHp;
    private final long baseAtk;
    private final long baseDef;
    private final int spd;
    private final double critRate;
    private final double critResist;
    private final double critDamage;
    private final double accuracy;
    private final double dodge;
    private final double armorPierce;
    private final double damageBonus;
    private final double damageReduction;
    private final double effectHit;
    private final double effectResist;
    private final double lifeSteal;
    private final double healBonus;
    private final boolean talentsAppliedToStats;
    private final boolean passive2Unlocked;
    private final int skillLevel;
    private int skill1Cd;
    private int skill2Cd;
    private int rampingAtkStacks;
    private double permanentAtkBonusPct;
    private long shield;

    private final Map<StatusEffectType, ActiveStatus> statuses = new EnumMap<>(StatusEffectType.class);
    private final Map<TalentCode, Integer> talents = new EnumMap<>(TalentCode.class);
    private boolean resurrectionUsed = false;

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, boolean boss, HeroStatsDto stats) {
        this(unitId, playerSide, slotIndex, template, level, (level >= 15 || boss) ? 2 : 1, boss, stats, Map.of());
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, boolean boss, HeroStatsDto stats) {
        this(unitId, playerSide, slotIndex, template, level, tier, boss, stats, Map.of());
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents) {
        this(unitId, playerSide, slotIndex, template, level, tier, 1, boss, stats, unitTalents);
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, int skillLevel, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents) {
        this(unitId, playerSide, slotIndex, template, level, tier, skillLevel, boss, stats, unitTalents, false);
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, int skillLevel, boolean boss, HeroStatsDto stats,
                      Map<TalentCode, Integer> unitTalents, boolean talentsAppliedToStats) {
        this.unitId = unitId;
        this.playerSide = playerSide;
        this.slotIndex = slotIndex;
        this.template = template;
        this.level = level;
        this.boss = boss;
        this.maxHp = stats.hp();
        this.currentHp = stats.hp();
        this.baseAtk = stats.atk();
        this.baseDef = stats.def();
        this.spd = stats.spd();
        this.critRate = stats.critRate();
        this.critResist = stats.critResist();
        this.critDamage = stats.critDamage() > 0 ? stats.critDamage() : 1.50;
        this.accuracy = stats.accuracy() > 0 ? stats.accuracy() : 1.00;
        this.dodge = stats.dodge();
        this.armorPierce = stats.armorPierce();
        this.damageBonus = stats.damageBonus();
        this.damageReduction = stats.damageReduction();
        this.effectHit = stats.effectHit();
        this.effectResist = stats.effectResist();
        this.lifeSteal = stats.lifeSteal();
        this.healBonus = stats.healBonus();
        this.talentsAppliedToStats = talentsAppliedToStats;
        this.passive2Unlocked = tier >= 2;
        this.skillLevel = Math.max(1, skillLevel);
        this.skill1Cd = 0;
        this.skill2Cd = 0;
        this.rampingAtkStacks = 0;
        this.permanentAtkBonusPct = 0.0;
        this.shield = 0;
        if (unitTalents != null && !unitTalents.isEmpty()) {
            this.talents.putAll(unitTalents);
        }
    }

    public boolean isAlive() {
        return currentHp > 0;
    }

    public int getColumn() {
        return Math.max(0, Math.min(2, slotIndex / 3));
    }

    public int getLane() {
        return ((slotIndex % 3) + 3) % 3; // 0 = Top, 1 = Mid, 2 = Bottom
    }

    public boolean isFrontRow() {
        return getColumn() == 0;
    }

    public boolean isBackRow() {
        return getColumn() == 2;
    }

    public long getEffectiveAtk() {
        ActiveStatus atkUp = statuses.get(StatusEffectType.ATK_UP);
        ActiveStatus atkDown = statuses.get(StatusEffectType.ATK_DOWN);
        double upMult = atkUp != null ? (1.0 + atkUp.getValue()) : 1.0;
        double downMult = atkDown != null ? Math.max(0.3, 1.0 - atkDown.getValue()) : 1.0;
        double mult = upMult * downMult * (1.0 + permanentAtkBonusPct);
        return Math.round(baseAtk * mult);
    }

    public long getEffectiveDef() {
        ActiveStatus defUp = statuses.get(StatusEffectType.DEF_UP);
        ActiveStatus defDown = statuses.get(StatusEffectType.DEF_DOWN);
        double upMult = defUp != null ? (1.0 + defUp.getValue()) : 1.0;
        double downMult = defDown != null ? Math.max(0.2, 1.0 - defDown.getValue()) : 1.0;
        return Math.round(baseDef * upMult * downMult);
    }

    public int getEffectiveSpd() {
        ActiveStatus spdUp = statuses.get(StatusEffectType.SPD_UP);
        ActiveStatus spdDown = statuses.get(StatusEffectType.SPD_DOWN);
        double upMult = spdUp != null ? (1.0 + spdUp.getValue()) : 1.0;
        double downMult = spdDown != null ? Math.max(0.3, 1.0 - spdDown.getValue()) : 1.0;
        return (int) Math.max(1L, Math.round(spd * upMult * downMult));
    }

    public double getEffectiveCritRate() {
        ActiveStatus critUp = statuses.get(StatusEffectType.CRIT_UP);
        return Math.min(0.95, critRate + (critUp != null ? critUp.getValue() : 0.0));
    }

    public double getEffectiveCritResist() {
        double val = critResist;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.CRIT_WARD);
            if (g > 0) val += TalentCode.CRIT_WARD.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(0.60, val));
    }

    public double getEffectiveCritDamage() {
        double val = critDamage;
        if (!talentsAppliedToStats) {
            int brutalGrade = getTalentGrade(TalentCode.BRUTAL_CRIT);
            if (brutalGrade > 0) {
                val += TalentCode.BRUTAL_CRIT.getPrimaryValue(brutalGrade);
            }
        }
        return Math.max(1.20, Math.min(3.50, val));
    }

    public double getEffectiveAccuracy() {
        double val = accuracy;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.EAGLE_EYE);
            if (g > 0) val += TalentCode.EAGLE_EYE.getPrimaryValue(g);
        }
        return Math.max(0.50, Math.min(1.80, val));
    }

    public double getEffectiveDodge() {
        double val = dodge;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.PHANTOM_STEP);
            if (g > 0) val += TalentCode.PHANTOM_STEP.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(0.40, val));
    }

    public double getEffectiveArmorPierce() {
        double val = armorPierce;
        if (!talentsAppliedToStats) {
            int pierceGrade = getTalentGrade(TalentCode.ARMOR_PIERCE);
            if (pierceGrade > 0) {
                val += TalentCode.ARMOR_PIERCE.getPrimaryValue(pierceGrade);
            }
        }
        return Math.max(0.0, Math.min(0.80, val));
    }

    public double getEffectiveDamageBonus() {
        double val = damageBonus;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.DAMAGE_AMP);
            if (g > 0) val += TalentCode.DAMAGE_AMP.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(1.00, val));
    }

    public double getEffectiveEffectHit() {
        double val = effectHit;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.SOUL_FOCUS);
            if (g > 0) val += TalentCode.SOUL_FOCUS.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(1.00, val));
    }

    public double getEffectiveEffectResist() {
        double val = effectResist;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.IRON_WILL);
            if (g > 0) val += TalentCode.IRON_WILL.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(0.85, val));
    }

    public double getEffectiveLifeSteal() {
        double val = lifeSteal;
        if (!talentsAppliedToStats) {
            int lsGrade = getTalentGrade(TalentCode.LIFE_STEAL);
            if (lsGrade > 0) {
                val += TalentCode.LIFE_STEAL.getPrimaryValue(lsGrade);
            }
        }
        return Math.max(0.0, Math.min(0.65, val));
    }

    public double getEffectiveHealBonus() {
        double val = healBonus;
        if (!talentsAppliedToStats) {
            int g = getTalentGrade(TalentCode.SACRED_MEND);
            if (g > 0) val += TalentCode.SACRED_MEND.getPrimaryValue(g);
        }
        return Math.max(0.0, Math.min(1.00, val));
    }

    public double getDamageTakenMultiplier() {
        return hasStatus(StatusEffectType.FREEZE) ? 1.15 : 1.0;
    }

    public double getDirectDamageReductionMultiplier() {
        double dr = damageReduction;
        if (!talentsAppliedToStats) {
            int ironWallGrade = getTalentGrade(TalentCode.IRON_WALL);
            if (ironWallGrade > 0) {
                dr += TalentCode.IRON_WALL.getPrimaryValue(ironWallGrade);
            }
        }
        return Math.max(0.40, 1.0 - Math.min(0.60, dr));
    }

    public int getTalentGrade(TalentCode code) {
        return code == null ? 0 : talents.getOrDefault(code, 0);
    }

    public boolean hasTalent(TalentCode code) {
        return getTalentGrade(code) > 0;
    }

    public boolean isResurrectionUsed() {
        return resurrectionUsed;
    }

    public void markResurrectionUsed() {
        this.resurrectionUsed = true;
    }

    public long revive(long hpAmount) {
        this.currentHp = Math.min(maxHp, Math.max(1L, hpAmount));
        cleanseDebuffs(10);
        return this.currentHp;
    }

    public void tickCooldownsForNewRound() {
        this.skill1Cd = Math.max(0, this.skill1Cd - 1);
        this.skill2Cd = Math.max(0, this.skill2Cd - 1);
    }

    public void reduceCooldowns(int delta) {
        if (delta <= 0) {
            return;
        }
        this.skill1Cd = Math.max(0, this.skill1Cd - delta);
        this.skill2Cd = Math.max(0, this.skill2Cd - delta);
    }

    public boolean addRampingAtkBonus(double pctPerStack) {
        if (rampingAtkStacks >= 5) {
            return false;
        }
        rampingAtkStacks++;
        permanentAtkBonusPct += pctPerStack;
        return true;
    }

    public boolean hasAnyDebuff() {
        return statuses.keySet().stream().anyMatch(t -> !t.isBuff());
    }

    public long applyDamage(long rawDamage) {
        long remaining = Math.max(1L, rawDamage);
        if (shield > 0L) {
            long absorbed = Math.min(shield, remaining);
            shield -= absorbed;
            remaining -= absorbed;
            if (shield == 0L) {
                statuses.remove(StatusEffectType.SHIELD);
            }
        }
        long hpLoss = Math.min(currentHp, remaining);
        currentHp -= hpLoss;
        return Math.max(1L, rawDamage);
    }

    public long heal(long amount) {
        if (!isAlive() || hasStatus(StatusEffectType.HEAL_BLOCK)) {
            return 0L;
        }
        long gained = Math.min(maxHp - currentHp, Math.max(0L, amount));
        currentHp += gained;
        return gained;
    }

    public void applyShield(long amount, int duration) {
        applyShield(amount, duration, false);
    }

    public void applyShield(long amount, int duration, boolean skipNextTick) {
        this.shield = Math.max(this.shield, amount);
        statuses.put(StatusEffectType.SHIELD, new ActiveStatus(duration, amount, skipNextTick));
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value) {
        return applyStatus(type, duration, value, false);
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value, boolean skipNextTick) {
        if (type == null) {
            return false;
        }
        if (!type.isBuff() && hasStatus(StatusEffectType.IMMUNITY)) {
            return false;
        }
        if (type == StatusEffectType.SHIELD) {
            applyShield(Math.round(value), duration, skipNextTick);
            return true;
        }
        if (type.isDamageOverTime()) {
            ActiveStatus cur = statuses.get(type);
            if (cur != null) {
                cur.setStacks(cur.getStacks() + 1);
                cur.setRemainingTurns(Math.max(cur.getRemainingTurns(), duration));
                cur.setValue(Math.max(cur.getValue(), value));
                return true;
            }
        }
        statuses.put(type, new ActiveStatus(duration, value, skipNextTick));
        return true;
    }

    public List<StatusEffectType> cleanseDebuffs(int maxCount) {
        if (maxCount <= 0) {
            return List.of();
        }
        List<StatusEffectType> removed = new ArrayList<>();
        List<StatusEffectType> debuffs = statuses.keySet().stream()
                .filter(t -> !t.isBuff())
                .sorted((a, b) -> Boolean.compare(b.isCrowdControl(), a.isCrowdControl()))
                .toList();
        for (StatusEffectType t : debuffs) {
            if (removed.size() >= maxCount) {
                break;
            }
            statuses.remove(t);
            removed.add(t);
        }
        return removed;
    }

    public List<StatusEffectType> dispelBuffs(int maxCount) {
        if (maxCount <= 0) {
            return List.of();
        }
        List<StatusEffectType> removed = new ArrayList<>();
        List<StatusEffectType> buffs = statuses.keySet().stream()
                .filter(StatusEffectType::isBuff)
                .toList();
        for (StatusEffectType t : buffs) {
            if (removed.size() >= maxCount) {
                break;
            }
            statuses.remove(t);
            if (t == StatusEffectType.SHIELD) {
                this.shield = 0L;
            }
            removed.add(t);
        }
        return removed;
    }

    public boolean hasStatus(StatusEffectType type) {
        return statuses.containsKey(type);
    }

    public ActiveStatus getStatus(StatusEffectType type) {
        return statuses.get(type);
    }

    public void tickStatusesEndOfTurn() {
        List<StatusEffectType> expired = new ArrayList<>();
        for (Map.Entry<StatusEffectType, ActiveStatus> entry : statuses.entrySet()) {
            if (entry.getValue().consumeSkipNextTick()) {
                continue;
            }
            int next = entry.getValue().getRemainingTurns() - 1;
            if (next <= 0) {
                expired.add(entry.getKey());
            } else {
                entry.getValue().setRemainingTurns(next);
            }
        }
        for (StatusEffectType t : expired) {
            statuses.remove(t);
            if (t == StatusEffectType.SHIELD) {
                shield = 0;
            }
        }
    }

    public List<StatusEffectType> activeStatusList() {
        return new ArrayList<>(statuses.keySet());
    }

    public BattleUnitSnapshotDto toSnapshot() {
        return new BattleUnitSnapshotDto(
                unitId,
                playerSide,
                slotIndex,
                template.code(),
                template.name(),
                template.faction(),
                template.faction().getColorHex(),
                template.role(),
                template.rarity(),
                level,
                boss,
                maxHp,
                currentHp,
                baseAtk,
                baseDef,
                spd,
                skill1Cd,
                skill2Cd,
                shield,
                template.assetKey(),
                template.primaryColor(),
                template.accentColor()
        );
    }

    public String getUnitId() {
        return unitId;
    }

    public boolean isPlayerSide() {
        return playerSide;
    }

    public int getSlotIndex() {
        return slotIndex;
    }

    public HeroTemplate getTemplate() {
        return template;
    }

    public int getLevel() {
        return level;
    }

    public boolean isBoss() {
        return boss;
    }

    public long getMaxHp() {
        return maxHp;
    }

    public long getCurrentHp() {
        return currentHp;
    }

    public long getBaseAtk() {
        return baseAtk;
    }

    public long getBaseDef() {
        return baseDef;
    }

    public int getSpd() {
        return spd;
    }

    public double getCritRate() {
        return critRate;
    }

    public int getSkill1Cd() {
        return skill1Cd;
    }

    public void setSkill1Cd(int skill1Cd) {
        this.skill1Cd = Math.max(0, skill1Cd);
    }

    public int getSkill2Cd() {
        return skill2Cd;
    }

    public void setSkill2Cd(int skill2Cd) {
        this.skill2Cd = Math.max(0, skill2Cd);
    }

    public boolean isPassive2Unlocked() {
        return passive2Unlocked;
    }

    public int getSkillLevel() {
        return skillLevel;
    }

    public int getRampingAtkStacks() {
        return rampingAtkStacks;
    }

    public long getShield() {
        return shield;
    }
}
