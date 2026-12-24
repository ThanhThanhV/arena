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

/** Tiến độ Thế Giới Hỗn Loạn của người chơi: tầng trong tuần, tầng cao nhất từng đạt, lượt trong ngày. */
@Entity
@Table(name = "original_chaos_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_chaos_player", columnNames = "player_id"),
        indexes = @Index(name = "ix_original_chaos_week", columnList = "week_start"))
public class OriginalChaosState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false)
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "reset_date")
    private LocalDate resetDate;

    /** Lượt khiêu chiến còn lại hôm nay, dùng chung cho 5 thế giới. */
    @Column(name = "free_count", nullable = false)
    private int freeCount;

    @Column(name = "buy_count", nullable = false)
    private int buyCount;

    /** Thứ Hai của tuần đang tính. */
    @Column(name = "week_start", nullable = false)
    private LocalDate weekStart;

    /** 5 số cách nhau bởi dấu phẩy: tầng đã vượt trong tuần của từng thế giới. */
    @Column(name = "levels", nullable = false, length = 40)
    private String levels = "0,0,0,0,0";

    /** 5 số: tầng cao nhất từng đạt, không cài lại. */
    @Column(name = "max_levels", nullable = false, length = 40)
    private String maxLevels = "0,0,0,0,0";

    /** Tổng số ải vượt lần đầu trong tuần (càn quét không tính), dùng xếp hạng. */
    @Column(name = "week_clears", nullable = false)
    private int weekClears;

    /** Thời điểm đạt weekClears hiện tại, để phân hạng khi bằng nhau. */
    @Column(name = "last_clear_at", nullable = false)
    private long lastClearAt;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }
    public int getFreeCount() { return freeCount; }
    public void setFreeCount(int freeCount) { this.freeCount = freeCount; }
    public int getBuyCount() { return buyCount; }
    public void setBuyCount(int buyCount) { this.buyCount = buyCount; }
    public LocalDate getWeekStart() { return weekStart; }
    public void setWeekStart(LocalDate weekStart) { this.weekStart = weekStart; }
    public int getWeekClears() { return weekClears; }
    public void setWeekClears(int weekClears) { this.weekClears = weekClears; }
    public long getLastClearAt() { return lastClearAt; }
    public void setLastClearAt(long lastClearAt) { this.lastClearAt = lastClearAt; }

    public int level(int race) { return Integer.parseInt(levels.split(",")[race - 1]); }
    public int maxLevel(int race) { return Integer.parseInt(maxLevels.split(",")[race - 1]); }

    public void setLevel(int race, int level) {
        levels = with(levels, race, level);
        if (level > maxLevel(race)) maxLevels = with(maxLevels, race, level);
    }

    public void clearLevels() { levels = "0,0,0,0,0"; }

    private static String with(String csv, int race, int value) {
        String[] a = csv.split(",");
        a[race - 1] = String.valueOf(value);
        return String.join(",", a);
    }
}
