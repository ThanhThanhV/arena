package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

/** Chặng đang đi của một người chơi trong các chế độ có bản đồ (Xeno, Mê Cung, Bàn Cờ…); data là JSON do chế độ đó định nghĩa. */
@Entity
@Table(name = "original_mode_runs", uniqueConstraints = @UniqueConstraint(name = "uk_original_mode_run", columnNames = {"player_id", "mode"}))
public class OriginalModeRun {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false)
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "mode", nullable = false, length = 24)
    private String mode;

    /** Kỳ của chế độ (ngày đầu kỳ tính theo epoch day). */
    @Column(name = "period_day", nullable = false)
    private long periodDay;

    /** Thành tích dùng để xếp hạng, càng lớn càng cao. */
    @Column(name = "score", nullable = false)
    private long score;

    @Column(name = "score_at", nullable = false)
    private long scoreAt;

    /** Kỳ gần nhất đã phát thưởng hạng. */
    @Column(name = "settled_day")
    private Long settledDay;

    @Column(name = "data", nullable = false, columnDefinition = "LONGTEXT")
    private String data;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public String getMode() { return mode; }
    public void setMode(String mode) { this.mode = mode; }
    public long getPeriodDay() { return periodDay; }
    public void setPeriodDay(long periodDay) { this.periodDay = periodDay; }
    public long getScore() { return score; }
    public void setScore(long score) { this.score = score; }
    public long getScoreAt() { return scoreAt; }
    public void setScoreAt(long scoreAt) { this.scoreAt = scoreAt; }
    public Long getSettledDay() { return settledDay; }
    public void setSettledDay(Long settledDay) { this.settledDay = settledDay; }
    public String getData() { return data; }
    public void setData(String data) { this.data = data; }
}
