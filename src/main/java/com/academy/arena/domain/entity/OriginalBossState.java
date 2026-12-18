package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.time.LocalDate;

/**
 * Trạng thái Săn Boss gốc (Tấn Công Thứ Nguyên / boss_pb, TAB_BossLevel, TAB_BossLevelReward).
 * Bảng mới độc lập — an toàn với spring.jpa.hibernate.ddl-auto=update.
 */
@Entity
@Table(name = "original_boss_states")
public class OriginalBossState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "reset_date")
    private LocalDate resetDate;

    /** Số lượt khiêu chiến còn lại trong ngày (mặc định = TAB_Vip[10051] = 2; mua lượt cộng thêm 1). */
    @Column(name = "attempts_left", nullable = false)
    private int attemptsLeft = 2;

    /** Số lần mua thêm lượt trong ngày (giới hạn = TAB_Vip[10052] = 2). */
    @Column(name = "buy_used", nullable = false)
    private int buyUsed = 0;

    /** Tổng sát thương gây lên Boss trong ngày. */
    @Column(name = "daily_damage", nullable = false)
    private long dailyDamage = 0L;

    /** Kỷ lục sát thương cao nhất trong 1 trận (không reset ngày). */
    @Column(name = "best_damage", nullable = false)
    private long bestDamage = 0L;

    /** Các mốc damageThreshold trong TAB_BossLevelReward đã nhận hôm nay, phân tách dấu phẩy. */
    @Column(name = "claimed_milestones", nullable = false, length = 300)
    private String claimedMilestones = "";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public OriginalBossState() {
    }

    public OriginalBossState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }

    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }

    public int getAttemptsLeft() { return attemptsLeft; }
    public void setAttemptsLeft(int attemptsLeft) { this.attemptsLeft = attemptsLeft; }

    public int getBuyUsed() { return buyUsed; }
    public void setBuyUsed(int buyUsed) { this.buyUsed = buyUsed; }

    public long getDailyDamage() { return dailyDamage; }
    public void setDailyDamage(long dailyDamage) { this.dailyDamage = dailyDamage; }

    public long getBestDamage() { return bestDamage; }
    public void setBestDamage(long bestDamage) { this.bestDamage = bestDamage; }

    public String getClaimedMilestones() { return claimedMilestones == null ? "" : claimedMilestones; }
    public void setClaimedMilestones(String claimedMilestones) {
        this.claimedMilestones = claimedMilestones == null ? "" : claimedMilestones;
    }

    public long getVersion() { return version; }
    public void setVersion(long version) { this.version = version; }
}
