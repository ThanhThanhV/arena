package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.DuelMonsterCode;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

@Entity
@Table(name = "duel_monsters", indexes = @Index(name = "idx_duel_monsters_player", columnList = "player_id"))
public class DuelMonsterInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Enumerated(EnumType.STRING)
    @Column(name = "monster_code", nullable = false, length = 30)
    private DuelMonsterCode monsterCode;

    @Column(nullable = false)
    private boolean unlocked = false;

    @Column(nullable = false)
    private int stars = 1;

    @Column(nullable = false)
    private int shards = 0;

    public DuelMonsterInstance() {
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getPlayerId() {
        return playerId;
    }

    public void setPlayerId(Long playerId) {
        this.playerId = playerId;
    }

    public DuelMonsterCode getMonsterCode() {
        return monsterCode;
    }

    public void setMonsterCode(DuelMonsterCode monsterCode) {
        this.monsterCode = monsterCode;
    }

    public boolean isUnlocked() {
        return unlocked;
    }

    public void setUnlocked(boolean unlocked) {
        this.unlocked = unlocked;
    }

    public int getStars() {
        return stars;
    }

    public void setStars(int stars) {
        this.stars = stars;
    }

    public int getShards() {
        return shards;
    }

    public void setShards(int shards) {
        this.shards = shards;
    }
}
