package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** G11 — Trạng thái Hảo Cảm Anh Hùng & Mị Lực người chơi (favour_pb). */
@Entity
@Table(name = "original_favor_states")
public class OriginalFavorState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "total_charm", nullable = false)
    private long totalCharm = 0L;

    @Column(name = "player_favor_level", nullable = false)
    private int playerFavorLevel = 0;

    @Column(name = "starter_gifts_granted", nullable = false)
    private boolean starterGiftsGranted = false;

    @Column(name = "hero_favor_json", columnDefinition = "TEXT")
    private String heroFavorJson = "{}";

    public OriginalFavorState() { }

    public OriginalFavorState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public long getTotalCharm() { return totalCharm; }
    public void setTotalCharm(long totalCharm) { this.totalCharm = totalCharm; }
    public int getPlayerFavorLevel() { return playerFavorLevel; }
    public void setPlayerFavorLevel(int playerFavorLevel) { this.playerFavorLevel = playerFavorLevel; }
    public boolean isStarterGiftsGranted() { return starterGiftsGranted; }
    public void setStarterGiftsGranted(boolean starterGiftsGranted) { this.starterGiftsGranted = starterGiftsGranted; }
    public String getHeroFavorJson() { return heroFavorJson; }
    public void setHeroFavorJson(String heroFavorJson) { this.heroFavorJson = heroFavorJson; }
}
