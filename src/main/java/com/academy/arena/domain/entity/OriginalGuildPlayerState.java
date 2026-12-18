package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.time.LocalDate;

/** Tiến trình Bang Hội gốc theo từng người chơi (C9: Sôi nổi, Xây dựng, PB Guild, Thủ Lĩnh, Lì xì). */
@Entity
@Table(name = "original_guild_player_states")
public class OriginalGuildPlayerState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private int activePoints = 0;

    @Column(nullable = false)
    private int claimedActiveLevel = 0;

    @Column
    private LocalDate dailyDate;

    @Column(columnDefinition = "TEXT")
    private String missionProgressJson = "{}";

    @Column(columnDefinition = "TEXT")
    private String missionClaimedJson = "[]";

    @Column(nullable = false)
    private boolean buildUsedToday = false;

    @Column(nullable = false)
    private int copyAttemptsUsedToday = 0;

    @Column(nullable = false)
    private long copyDamageToday = 0L;

    @Column(nullable = false)
    private int bossAttemptsUsedToday = 0;

    @Column(nullable = false)
    private long bossDamageToday = 0L;

    @Column(columnDefinition = "TEXT")
    private String bossRewardClaimedJson = "[]";

    @Column(nullable = false)
    private int redSentToday = 0;

    @Column(columnDefinition = "TEXT")
    private String redClaimedIdsJson = "[]";

    @Version
    private Long version;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getActivePoints() { return activePoints; }
    public void setActivePoints(int activePoints) { this.activePoints = activePoints; }
    public int getClaimedActiveLevel() { return claimedActiveLevel; }
    public void setClaimedActiveLevel(int claimedActiveLevel) { this.claimedActiveLevel = claimedActiveLevel; }
    public LocalDate getDailyDate() { return dailyDate; }
    public void setDailyDate(LocalDate dailyDate) { this.dailyDate = dailyDate; }
    public String getMissionProgressJson() { return missionProgressJson; }
    public void setMissionProgressJson(String missionProgressJson) { this.missionProgressJson = missionProgressJson; }
    public String getMissionClaimedJson() { return missionClaimedJson; }
    public void setMissionClaimedJson(String missionClaimedJson) { this.missionClaimedJson = missionClaimedJson; }
    public boolean isBuildUsedToday() { return buildUsedToday; }
    public void setBuildUsedToday(boolean buildUsedToday) { this.buildUsedToday = buildUsedToday; }
    public int getCopyAttemptsUsedToday() { return copyAttemptsUsedToday; }
    public void setCopyAttemptsUsedToday(int copyAttemptsUsedToday) { this.copyAttemptsUsedToday = copyAttemptsUsedToday; }
    public long getCopyDamageToday() { return copyDamageToday; }
    public void setCopyDamageToday(long copyDamageToday) { this.copyDamageToday = copyDamageToday; }
    public int getBossAttemptsUsedToday() { return bossAttemptsUsedToday; }
    public void setBossAttemptsUsedToday(int bossAttemptsUsedToday) { this.bossAttemptsUsedToday = bossAttemptsUsedToday; }
    public long getBossDamageToday() { return bossDamageToday; }
    public void setBossDamageToday(long bossDamageToday) { this.bossDamageToday = bossDamageToday; }
    public String getBossRewardClaimedJson() { return bossRewardClaimedJson; }
    public void setBossRewardClaimedJson(String bossRewardClaimedJson) { this.bossRewardClaimedJson = bossRewardClaimedJson; }
    public int getRedSentToday() { return redSentToday; }
    public void setRedSentToday(int redSentToday) { this.redSentToday = redSentToday; }
    public String getRedClaimedIdsJson() { return redClaimedIdsJson; }
    public void setRedClaimedIdsJson(String redClaimedIdsJson) { this.redClaimedIdsJson = redClaimedIdsJson; }
}
