package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

/** E2 — Trạng thái Thánh Đường / Thánh Văn gốc (hallow_pb / UIMyHeroSacristy) theo người chơi. */
@Entity
@Table(name = "original_hallows_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_hallows_player", columnNames = "player_id"))
public class OriginalHallowsState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "entries_json", nullable = false, columnDefinition = "TEXT")
    private String entriesJson = "{}";

    @Column(name = "claimed_missions_json", nullable = false, columnDefinition = "TEXT")
    private String claimedMissionsJson = "[]";

    public OriginalHallowsState() {
    }

    public OriginalHallowsState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public Long getVersion() { return version; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public String getEntriesJson() { return entriesJson; }
    public void setEntriesJson(String entriesJson) { this.entriesJson = entriesJson; }
    public String getClaimedMissionsJson() { return claimedMissionsJson; }
    public void setClaimedMissionsJson(String claimedMissionsJson) { this.claimedMissionsJson = claimedMissionsJson; }
}
