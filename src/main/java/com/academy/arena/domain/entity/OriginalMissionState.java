package com.academy.arena.domain.entity;

import com.academy.arena.util.GameTime;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

/** Trạng thái nhiệm vụ gốc (mission_pb) của từng người chơi. */
@Entity
@Table(name = "original_mission_states")
public class OriginalMissionState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "daily_reset_date")
    private LocalDate dailyResetDate;

    @Column(name = "daily_enliven", nullable = false)
    private int dailyEnliven;

    @Column(name = "daily_counters_json", length = 1000)
    private String dailyCountersJson;

    @Column(name = "lifetime_counters_json", length = 2000)
    private String lifetimeCountersJson;

    @Column(name = "daily_claimed_ids", length = 300)
    private String dailyClaimedIds;

    @Column(name = "daily_active_claimed_ids", length = 100)
    private String dailyActiveClaimedIds;

    @Column(name = "claimed_achievement_ids", length = 3000)
    private String claimedAchievementIds;

    @Column(name = "claimed_main_task_ids", length = 1000)
    private String claimedMainTaskIds;

    public OriginalMissionState() {
    }

    public OriginalMissionState(Long playerId) {
        this.playerId = playerId;
        this.dailyResetDate = GameTime.today();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public LocalDate getDailyResetDate() { return dailyResetDate; }
    public void setDailyResetDate(LocalDate dailyResetDate) { this.dailyResetDate = dailyResetDate; }
    public int getDailyEnliven() { return dailyEnliven; }
    public void setDailyEnliven(int dailyEnliven) { this.dailyEnliven = dailyEnliven; }
    public String getDailyCountersJson() { return dailyCountersJson; }
    public void setDailyCountersJson(String dailyCountersJson) { this.dailyCountersJson = dailyCountersJson; }
    public String getLifetimeCountersJson() { return lifetimeCountersJson; }
    public void setLifetimeCountersJson(String lifetimeCountersJson) { this.lifetimeCountersJson = lifetimeCountersJson; }
    public String getDailyClaimedIds() { return dailyClaimedIds; }
    public void setDailyClaimedIds(String dailyClaimedIds) { this.dailyClaimedIds = dailyClaimedIds; }
    public String getDailyActiveClaimedIds() { return dailyActiveClaimedIds; }
    public void setDailyActiveClaimedIds(String dailyActiveClaimedIds) { this.dailyActiveClaimedIds = dailyActiveClaimedIds; }
    public String getClaimedAchievementIds() { return claimedAchievementIds; }
    public void setClaimedAchievementIds(String claimedAchievementIds) { this.claimedAchievementIds = claimedAchievementIds; }
    public String getClaimedMainTaskIds() { return claimedMainTaskIds; }
    public void setClaimedMainTaskIds(String claimedMainTaskIds) { this.claimedMainTaskIds = claimedMainTaskIds; }
}
