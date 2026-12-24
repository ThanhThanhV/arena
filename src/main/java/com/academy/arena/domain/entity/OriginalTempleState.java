package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Thời điểm thua gần nhất ở Thánh Điện, để tính 20 phút chờ. */
@Entity
@Table(name = "original_temple_states")
public class OriginalTempleState {

    @Id
    @Column(name = "player_id")
    private Long playerId;

    @Column(name = "failed_at", nullable = false)
    private long failedAt;

    protected OriginalTempleState() { }

    public OriginalTempleState(Long playerId) { this.playerId = playerId; }

    public Long getPlayerId() { return playerId; }
    public long getFailedAt() { return failedAt; }
    public void setFailedAt(long failedAt) { this.failedAt = failedAt; }
}
