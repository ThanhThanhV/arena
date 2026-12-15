package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.DuelMonsterCode;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

@Entity
@Table(name = "duel_disk_profiles")
public class DuelDiskProfile {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(nullable = false)
    private int level = 1;

    @Column(nullable = false)
    private int tier = 1;

    @Enumerated(EnumType.STRING)
    @Column(name = "slot0_monster", length = 30)
    private DuelMonsterCode slot0Monster;

    @Enumerated(EnumType.STRING)
    @Column(name = "slot1_monster", length = 30)
    private DuelMonsterCode slot1Monster;

    @Enumerated(EnumType.STRING)
    @Column(name = "slot2_monster", length = 30)
    private DuelMonsterCode slot2Monster;

    @Enumerated(EnumType.STRING)
    @Column(name = "slot3_monster", length = 30)
    private DuelMonsterCode slot3Monster;

    public DuelDiskProfile() {
    }

    public DuelMonsterCode getSlot(int idx) {
        return switch (idx) {
            case 0 -> slot0Monster;
            case 1 -> slot1Monster;
            case 2 -> slot2Monster;
            case 3 -> slot3Monster;
            default -> null;
        };
    }

    public void setSlot(int idx, DuelMonsterCode code) {
        switch (idx) {
            case 0 -> this.slot0Monster = code;
            case 1 -> this.slot1Monster = code;
            case 2 -> this.slot2Monster = code;
            case 3 -> this.slot3Monster = code;
            default -> { }
        }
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

    public int getLevel() {
        return level;
    }

    public void setLevel(int level) {
        this.level = level;
    }

    public int getTier() {
        return tier;
    }

    public void setTier(int tier) {
        this.tier = tier;
    }

    public DuelMonsterCode getSlot0Monster() {
        return slot0Monster;
    }

    public void setSlot0Monster(DuelMonsterCode slot0Monster) {
        this.slot0Monster = slot0Monster;
    }

    public DuelMonsterCode getSlot1Monster() {
        return slot1Monster;
    }

    public void setSlot1Monster(DuelMonsterCode slot1Monster) {
        this.slot1Monster = slot1Monster;
    }

    public DuelMonsterCode getSlot2Monster() {
        return slot2Monster;
    }

    public void setSlot2Monster(DuelMonsterCode slot2Monster) {
        this.slot2Monster = slot2Monster;
    }

    public DuelMonsterCode getSlot3Monster() {
        return slot3Monster;
    }

    public void setSlot3Monster(DuelMonsterCode slot3Monster) {
        this.slot3Monster = slot3Monster;
    }
}
