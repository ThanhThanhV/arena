package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Lob;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

import java.time.LocalDate;

/**
 * Tiến độ PvE gốc: g_player.tower_process / tower_curr_count / tower_buy_count, mốc TAB_StageClear Type 2,
 * và netdata Phó bản ngày theo loại {difficulty, count đã dùng, buycount} (JSON).
 */
@Entity
@Table(name = "original_pve_states")
public class OriginalPveState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version = 0L;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "tower_floor", nullable = false)
    private int towerFloor;

    @Column(name = "tower_stage_clear_index", nullable = false)
    private int towerStageClearIndex;

    @Column(name = "tower_free_used", nullable = false)
    private int towerFreeUsed;

    @Column(name = "tower_buy_used", nullable = false)
    private int towerBuyUsed;

    @Column(name = "reset_date")
    private LocalDate resetDate;

    /** JSON {type: [maxDifficulty, freeUsed, buyUsed]}. */
    @Lob
    @Column(name = "instances", nullable = false)
    private String instances = "{}";

    @Column(name = "pur_layer", nullable = false, columnDefinition = "integer default 0")
    private int purLayer;

    /** Số lượt càn quét Cung Hades còn lại hôm nay (TowerPurgatoryCache.count). */
    @Column(name = "pur_count", nullable = false, columnDefinition = "integer default 0")
    private int purCount;

    /** Số lượt đã mua hôm nay. */
    @Column(name = "pur_bought", nullable = false, columnDefinition = "integer default 0")
    private int purBought;

    /** JSON {layer: sao cao nhất 1..3}. */
    @Lob
    @Column(name = "pur_stars")
    private String purStars = "{}";

    /** JSON {"1":[index...], "2":[index...]} — thưởng sao đã nhận (getid_1 / getid_2). */
    @Lob
    @Column(name = "pur_claimed")
    private String purClaimed = "{}";

    public int getPurLayer() { return purLayer; }
    public void setPurLayer(int v) { this.purLayer = v; }
    public int getPurCount() { return purCount; }
    public void setPurCount(int v) { this.purCount = v; }
    public int getPurBought() { return purBought; }
    public void setPurBought(int v) { this.purBought = v; }
    public String getPurStars() { return purStars; }
    public void setPurStars(String v) { this.purStars = v; }
    public String getPurClaimed() { return purClaimed; }
    public void setPurClaimed(String v) { this.purClaimed = v; }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getTowerFloor() { return towerFloor; }
    public void setTowerFloor(int towerFloor) { this.towerFloor = towerFloor; }
    public int getTowerStageClearIndex() { return towerStageClearIndex; }
    public void setTowerStageClearIndex(int v) { this.towerStageClearIndex = v; }
    public int getTowerFreeUsed() { return towerFreeUsed; }
    public void setTowerFreeUsed(int v) { this.towerFreeUsed = v; }
    public int getTowerBuyUsed() { return towerBuyUsed; }
    public void setTowerBuyUsed(int v) { this.towerBuyUsed = v; }
    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }
    public String getInstances() { return instances; }
    public void setInstances(String instances) { this.instances = instances; }
}
