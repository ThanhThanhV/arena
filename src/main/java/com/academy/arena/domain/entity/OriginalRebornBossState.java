package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Boss Edo Tensei đang đứng ở một ô, cả server đánh chung một thanh HP. */
@Entity
@Table(name = "original_reborn_bosses")
public class OriginalRebornBossState {

    @Id
    @Column(name = "slot")
    private Integer slot;

    @Column(name = "boss_id", nullable = false)
    private int bossId;

    /** Ngày của kỳ 18 giờ mà Boss thuộc về. */
    @Column(name = "period_day", nullable = false)
    private long periodDay;

    @Column(name = "hp", nullable = false)
    private long hp;

    @Column(name = "died_at", nullable = false)
    private long diedAt;

    /** JSON: id người chơi → tổng sát thương và lúc đạt. */
    @Column(name = "hurts", nullable = false, columnDefinition = "LONGTEXT")
    private String hurts = "{}";

    protected OriginalRebornBossState() { }

    public OriginalRebornBossState(int slot) { this.slot = slot; }

    public Integer getSlot() { return slot; }
    public int getBossId() { return bossId; }
    public void setBossId(int bossId) { this.bossId = bossId; }
    public long getPeriodDay() { return periodDay; }
    public void setPeriodDay(long periodDay) { this.periodDay = periodDay; }
    public long getHp() { return hp; }
    public void setHp(long hp) { this.hp = hp; }
    public long getDiedAt() { return diedAt; }
    public void setDiedAt(long diedAt) { this.diedAt = diedAt; }
    public String getHurts() { return hurts; }
    public void setHurts(String hurts) { this.hurts = hurts; }
}
