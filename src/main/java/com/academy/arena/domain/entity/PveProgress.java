package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.Faction;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.time.LocalDate;

@Entity
@Table(name = "pve_progress")
public class PveProgress {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private int highestTowerFloor;

    @Column(nullable = false)
    private int scienceTowerFloor;

    @Column(nullable = false)
    private int magicTowerFloor;

    @Column(nullable = false)
    private int combatTowerFloor;

    @Column(nullable = false)
    private int demonTowerFloor;

    @Column(nullable = false)
    private int divineTowerFloor;

    @Column(nullable = false)
    private LocalDate dailyResetDate;

    @Column(nullable = false)
    private int goldDungeonUsed;

    @Column(nullable = false)
    private int expDungeonUsed;

    @Column(nullable = false)
    private int stoneDungeonUsed;

    @Column(nullable = false)
    private int shardDungeonUsed;

    @Column(nullable = false)
    private int bossAttemptsUsed;

    @Column(nullable = false)
    private long dailyBossDamage;

    @Column(nullable = false)
    private long bestBossDamage;

    @Column(nullable = false, length = 100)
    private String claimedBossMilestones;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public PveProgress() {
    }

    public int getFactionFloor(Faction faction) {
        return switch (faction) {
            case SCIENCE -> scienceTowerFloor;
            case MAGIC -> magicTowerFloor;
            case COMBAT -> combatTowerFloor;
            case DEMON -> demonTowerFloor;
            case DIVINE -> divineTowerFloor;
            case CHAOS -> 0; // Hỗn Loạn không có Tháp hệ
        };
    }

    public void setFactionFloor(Faction faction, int floor) {
        switch (faction) {
            case SCIENCE -> scienceTowerFloor = floor;
            case MAGIC -> magicTowerFloor = floor;
            case COMBAT -> combatTowerFloor = floor;
            case DEMON -> demonTowerFloor = floor;
            case DIVINE -> divineTowerFloor = floor;
            case CHAOS -> { }
        }
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getPlayerId() {
        return playerId;
    }

    public void setPlayerId(Long playerId) {
        this.playerId = playerId;
    }

    public int getHighestTowerFloor() {
        return highestTowerFloor;
    }

    public void setHighestTowerFloor(int highestTowerFloor) {
        this.highestTowerFloor = highestTowerFloor;
    }

    public int getScienceTowerFloor() {
        return scienceTowerFloor;
    }

    public void setScienceTowerFloor(int scienceTowerFloor) {
        this.scienceTowerFloor = scienceTowerFloor;
    }

    public int getMagicTowerFloor() {
        return magicTowerFloor;
    }

    public void setMagicTowerFloor(int magicTowerFloor) {
        this.magicTowerFloor = magicTowerFloor;
    }

    public int getCombatTowerFloor() {
        return combatTowerFloor;
    }

    public void setCombatTowerFloor(int combatTowerFloor) {
        this.combatTowerFloor = combatTowerFloor;
    }

    public int getDemonTowerFloor() {
        return demonTowerFloor;
    }

    public void setDemonTowerFloor(int demonTowerFloor) {
        this.demonTowerFloor = demonTowerFloor;
    }

    public int getDivineTowerFloor() {
        return divineTowerFloor;
    }

    public void setDivineTowerFloor(int divineTowerFloor) {
        this.divineTowerFloor = divineTowerFloor;
    }

    public LocalDate getDailyResetDate() {
        return dailyResetDate;
    }

    public void setDailyResetDate(LocalDate dailyResetDate) {
        this.dailyResetDate = dailyResetDate;
    }

    public int getGoldDungeonUsed() {
        return goldDungeonUsed;
    }

    public void setGoldDungeonUsed(int goldDungeonUsed) {
        this.goldDungeonUsed = goldDungeonUsed;
    }

    public int getExpDungeonUsed() {
        return expDungeonUsed;
    }

    public void setExpDungeonUsed(int expDungeonUsed) {
        this.expDungeonUsed = expDungeonUsed;
    }

    public int getStoneDungeonUsed() {
        return stoneDungeonUsed;
    }

    public void setStoneDungeonUsed(int stoneDungeonUsed) {
        this.stoneDungeonUsed = stoneDungeonUsed;
    }

    public int getShardDungeonUsed() {
        return shardDungeonUsed;
    }

    public void setShardDungeonUsed(int shardDungeonUsed) {
        this.shardDungeonUsed = shardDungeonUsed;
    }

    public int getBossAttemptsUsed() {
        return bossAttemptsUsed;
    }

    public void setBossAttemptsUsed(int bossAttemptsUsed) {
        this.bossAttemptsUsed = bossAttemptsUsed;
    }

    public long getDailyBossDamage() {
        return dailyBossDamage;
    }

    public void setDailyBossDamage(long dailyBossDamage) {
        this.dailyBossDamage = dailyBossDamage;
    }

    public long getBestBossDamage() {
        return bestBossDamage;
    }

    public void setBestBossDamage(long bestBossDamage) {
        this.bestBossDamage = bestBossDamage;
    }

    public String getClaimedBossMilestones() {
        return claimedBossMilestones;
    }

    public void setClaimedBossMilestones(String claimedBossMilestones) {
        this.claimedBossMilestones = claimedBossMilestones;
    }

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
