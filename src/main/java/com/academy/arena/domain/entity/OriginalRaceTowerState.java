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
 * Trạng thái Tháp Hệ gốc (racetower_pb / TAB_RaceTowerOpen / TAB_ClimbTower Type 2..6).
 * Bảng mới độc lập — an toàn với spring.jpa.hibernate.ddl-auto=update.
 */
@Entity
@Table(name = "original_race_tower_states")
public class OriginalRaceTowerState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "reset_date")
    private LocalDate resetDate;

    /** JSON map raceType (2..6) -> tầng cao nhất đã vượt (0..1000). */
    @Column(name = "floors_json", nullable = false, length = 300)
    private String floorsJson = "{}";

    /** JSON map raceType (2..6) -> số tầng đã vượt trong ngày hôm nay (giới hạn LevelLimit = 15). */
    @Column(name = "today_used_json", nullable = false, length = 300)
    private String todayUsedJson = "{}";

    /** JSON map raceType (2..6) -> rewardIndex cuối cùng đã nhận trong TAB_StageClear (Type 12..16). */
    @Column(name = "stage_clear_json", nullable = false, length = 300)
    private String stageClearJson = "{}";

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public OriginalRaceTowerState() {
    }

    public OriginalRaceTowerState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }

    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }

    public String getFloorsJson() { return floorsJson == null ? "{}" : floorsJson; }
    public void setFloorsJson(String floorsJson) { this.floorsJson = floorsJson == null ? "{}" : floorsJson; }

    public String getTodayUsedJson() { return todayUsedJson == null ? "{}" : todayUsedJson; }
    public void setTodayUsedJson(String todayUsedJson) { this.todayUsedJson = todayUsedJson == null ? "{}" : todayUsedJson; }

    public String getStageClearJson() { return stageClearJson == null ? "{}" : stageClearJson; }
    public void setStageClearJson(String stageClearJson) { this.stageClearJson = stageClearJson == null ? "{}" : stageClearJson; }

    public long getVersion() { return version; }
    public void setVersion(long version) { this.version = version; }
}
