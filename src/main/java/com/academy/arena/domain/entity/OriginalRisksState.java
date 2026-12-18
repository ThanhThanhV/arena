package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

import java.time.LocalDate;

/**
 * C8 — Trạng thái Thám Hiểm / Phái Cử (UIRisks / adventure_pb) của từng người chơi.
 */
@Entity
@Table(name = "original_risks_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_risks_player", columnNames = "player_id"))
public class OriginalRisksState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "daily_reset_date")
    private LocalDate dailyResetDate;

    @Column(name = "free_refresh_used_today", nullable = false, columnDefinition = "int default 0")
    private int freeRefreshUsedToday;

    @Column(name = "paid_refresh_used_today", nullable = false, columnDefinition = "int default 0")
    private int paidRefreshUsedToday;

    @Column(name = "total_completed", nullable = false, columnDefinition = "int default 0")
    private int totalCompleted;

    @Column(name = "next_slot_seq", nullable = false, columnDefinition = "int default 1")
    private int nextSlotSeq = 1;

    @Column(name = "missions_json", nullable = false, columnDefinition = "TEXT")
    private String missionsJson = "[]";

    public OriginalRisksState() {
    }

    public OriginalRisksState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public Long getVersion() { return version; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public LocalDate getDailyResetDate() { return dailyResetDate; }
    public void setDailyResetDate(LocalDate dailyResetDate) { this.dailyResetDate = dailyResetDate; }
    public int getFreeRefreshUsedToday() { return freeRefreshUsedToday; }
    public void setFreeRefreshUsedToday(int freeRefreshUsedToday) { this.freeRefreshUsedToday = freeRefreshUsedToday; }
    public int getPaidRefreshUsedToday() { return paidRefreshUsedToday; }
    public void setPaidRefreshUsedToday(int paidRefreshUsedToday) { this.paidRefreshUsedToday = paidRefreshUsedToday; }
    public int getTotalCompleted() { return totalCompleted; }
    public void setTotalCompleted(int totalCompleted) { this.totalCompleted = totalCompleted; }
    public int getNextSlotSeq() { return nextSlotSeq; }
    public void setNextSlotSeq(int nextSlotSeq) { this.nextSlotSeq = nextSlotSeq; }
    public String getMissionsJson() { return missionsJson; }
    public void setMissionsJson(String missionsJson) { this.missionsJson = missionsJson; }
}
