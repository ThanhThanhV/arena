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

        public ActiveStatus(int remainingTurns, double value) {
            this.remainingTurns = remainingTurns;
            this.value = value;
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
    }

    private final String unitId;
    private final boolean playerSide;
    private final int slotIndex;
    private final HeroTemplate template;
    private final int level;
    private final boolean boss;

    private final int maxHp;
    private int currentHp;
    private final int baseAtk;
    private final int baseDef;
    private final int spd;
    private final double critRate;
    private int rage;
    private int shield;

    private final Map<StatusEffectType, ActiveStatus> statuses = new EnumMap<>(StatusEffectType.class);

    public CombatUnit(String unitId, boolean playerSide, int slotIndex, HeroTemplate template,
                      int level, boolean boss, HeroStatsDto stats) {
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
        this.rage = 50; // Start at 50 rage so Ultimates fire fast by round 2!
        this.shield = 0;
    }

    public boolean isAlive() {
        return currentHp > 0;
    }

    public boolean isFrontRow() {
        return slotIndex >= 0 && slotIndex <= 2;
    }

    public int getEffectiveAtk() {
        ActiveStatus atkUp = statuses.get(StatusEffectType.ATK_UP);
        double mult = atkUp != null ? (1.0 + atkUp.getValue()) : 1.0;
        return (int) Math.round(baseAtk * mult);
    }

    public int getEffectiveDef() {
        ActiveStatus defDown = statuses.get(StatusEffectType.DEF_DOWN);
        double mult = defDown != null ? Math.max(0.2, 1.0 - defDown.getValue()) : 1.0;
        return (int) Math.round(baseDef * mult);
    }

    public void addRage(int delta) {
        this.rage = Math.max(0, Math.min(100, this.rage + delta));
    }

    public void resetRage() {
        this.rage = 0;
    }

    public int applyDamage(int rawDamage) {
        int remaining = Math.max(1, rawDamage);
        if (shield > 0) {
            int absorbed = Math.min(shield, remaining);
            shield -= absorbed;
            remaining -= absorbed;
            if (shield == 0) {
                statuses.remove(StatusEffectType.SHIELD);
            }
        }
        int hpLoss = Math.min(currentHp, remaining);
        currentHp -= hpLoss;
        return Math.max(1, rawDamage);
    }

    public int heal(int amount) {
        if (!isAlive()) {
            return 0;
        }
        int gained = Math.min(maxHp - currentHp, Math.max(0, amount));
        currentHp += gained;
        return gained;
    }

    public void applyShield(int amount, int duration) {
        this.shield = Math.max(this.shield, amount);
        statuses.put(StatusEffectType.SHIELD, new ActiveStatus(duration, amount));
    }

    public void applyStatus(StatusEffectType type, int duration, double value) {
        if (type == StatusEffectType.SHIELD) {
            applyShield((int) Math.round(value), duration);
            return;
        }
        statuses.put(type, new ActiveStatus(duration, value));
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
                rage,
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

    public int getMaxHp() {
        return maxHp;
    }

    public int getCurrentHp() {
        return currentHp;
    }

    public int getBaseAtk() {
        return baseAtk;
    }

    public int getBaseDef() {
        return baseDef;
    }

    public int getSpd() {
        return spd;
    }

    public double getCritRate() {
        return critRate;
    }

    public int getRage() {
        return rage;
    }

    public int getShield() {
        return shield;
    }
}
