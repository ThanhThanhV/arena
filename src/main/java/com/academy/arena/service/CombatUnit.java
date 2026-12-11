package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.StatusEffectType;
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

        public ActiveStatus(int remainingTurns, double value) {
            this.remainingTurns = remainingTurns;
            this.value = value;
            this.stacks = 1;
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
    private final boolean passive2Unlocked;
    private int skill1Cd;
    private int skill2Cd;
    private int rampingAtkStacks;
    private double permanentAtkBonusPct;
    private long shield;

    private final Map<StatusEffectType, ActiveStatus> statuses = new EnumMap<>(StatusEffectType.class);

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, boolean boss, HeroStatsDto stats) {
        this(unitId, playerSide, slotIndex, template, level, (level >= 15 || boss) ? 2 : 1, boss, stats);
    }

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, int tier, boolean boss, HeroStatsDto stats) {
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
        this.passive2Unlocked = tier >= 2;
        this.skill1Cd = 0;
        this.skill2Cd = 0;
        this.rampingAtkStacks = 0;
        this.permanentAtkBonusPct = 0.0;
        this.shield = 0;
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

    public double getDamageTakenMultiplier() {
        return hasStatus(StatusEffectType.FREEZE) ? 1.15 : 1.0;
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
        this.shield = Math.max(this.shield, amount);
        statuses.put(StatusEffectType.SHIELD, new ActiveStatus(duration, amount));
    }

    public boolean applyStatus(StatusEffectType type, int duration, double value) {
        if (type == null) {
            return false;
        }
        if (!type.isBuff() && hasStatus(StatusEffectType.IMMUNITY)) {
            return false;
        }
        if (type == StatusEffectType.SHIELD) {
            applyShield(Math.round(value), duration);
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
        statuses.put(type, new ActiveStatus(duration, value));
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

    public int getRampingAtkStacks() {
        return rampingAtkStacks;
    }

    public long getShield() {
        return shield;
    }
}
