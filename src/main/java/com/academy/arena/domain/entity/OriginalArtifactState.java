package com.academy.arena.domain.entity;

import jakarta.persistence.*;

/** Trạng thái hệ thống Thần Khí gốc (artifact_pb) theo từng người chơi. */
@Entity
@Table(name = "original_artifact_states", indexes = @Index(name = "idx_orig_art_player", columnList = "player_id", unique = true))
public class OriginalArtifactState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "equipped_artifact_id", nullable = false)
    private int equippedArtifactId = 1;

    @Column(name = "artifacts_json", columnDefinition = "TEXT")
    private String artifactsJson;

    @Column(name = "wish_json", columnDefinition = "TEXT")
    private String wishJson;

    /** Ảo Hóa đã mở và đang mang (OriginalArtifactSkinService); null với tài khoản chưa dùng. */
    @Column(name = "skins_json", columnDefinition = "TEXT")
    private String skinsJson;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getEquippedArtifactId() { return equippedArtifactId; }
    public void setEquippedArtifactId(int equippedArtifactId) { this.equippedArtifactId = equippedArtifactId; }
    public String getArtifactsJson() { return artifactsJson; }
    public void setArtifactsJson(String artifactsJson) { this.artifactsJson = artifactsJson; }
    public String getSkinsJson() { return skinsJson; }
    public void setSkinsJson(String skinsJson) { this.skinsJson = skinsJson; }
    public String getWishJson() { return wishJson; }
    public void setWishJson(String wishJson) { this.wishJson = wishJson; }
}
