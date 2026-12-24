package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

import java.time.LocalDate;

/** Khiêu Chiến Giới Hạn của một người chơi: kỷ lục, chặng đang đi và phần thưởng ngày. */
@Entity
@Table(name = "original_trial_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_trial_player", columnNames = "player_id"),
        indexes = @Index(name = "ix_original_trial_day", columnList = "play_day"))
public class OriginalTrialState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false)
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "play_day", nullable = false)
    private LocalDate playDay;

    /** Ải cao nhất từng vượt. */
    @Column(name = "max_level", nullable = false)
    private int maxLevel;

    @Column(name = "record_at", nullable = false)
    private long recordAt;

    /** Ải khởi điểm hôm nay. */
    @Column(name = "start_level", nullable = false)
    private int startLevel = 1;

    /** Ải cao nhất đã cộng thưởng ngày hôm nay. */
    @Column(name = "reward_level", nullable = false)
    private int rewardLevel;

    /** Hôm nay có đánh hay không, dùng để phát thưởng hạng. */
    @Column(name = "played", nullable = false)
    private boolean played;

    /** Số mốc thưởng vượt lần đầu đã nhận. */
    @Column(name = "first_index", nullable = false)
    private int firstIndex;

    // ---- chặng đang đi
    @Column(name = "active", nullable = false)
    private boolean active;

    /** Ải kế tiếp của chặng. */
    @Column(name = "next_level", nullable = false)
    private int nextLevel = 1;

    @Column(name = "buffs", length = 4000)
    private String buffs;

    /** Các buff đang chờ chọn; rỗng = được đánh tiếp. */
    @Column(name = "choices", length = 120)
    private String choices;

    @Column(name = "team_json", length = 2000)
    private String teamJson;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long v) { playerId = v; }
    public LocalDate getPlayDay() { return playDay; }
    public void setPlayDay(LocalDate v) { playDay = v; }
    public int getMaxLevel() { return maxLevel; }
    public void setMaxLevel(int v) { maxLevel = v; }
    public long getRecordAt() { return recordAt; }
    public void setRecordAt(long v) { recordAt = v; }
    public int getStartLevel() { return startLevel; }
    public void setStartLevel(int v) { startLevel = v; }
    public int getRewardLevel() { return rewardLevel; }
    public void setRewardLevel(int v) { rewardLevel = v; }
    public boolean isPlayed() { return played; }
    public void setPlayed(boolean v) { played = v; }
    public int getFirstIndex() { return firstIndex; }
    public void setFirstIndex(int v) { firstIndex = v; }
    public boolean isActive() { return active; }
    public void setActive(boolean v) { active = v; }
    public int getNextLevel() { return nextLevel; }
    public void setNextLevel(int v) { nextLevel = v; }
    public String getBuffs() { return buffs; }
    public void setBuffs(String v) { buffs = v; }
    public String getChoices() { return choices; }
    public void setChoices(String v) { choices = v; }
    public String getTeamJson() { return teamJson; }
    public void setTeamJson(String v) { teamJson = v; }
}
