package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

@Entity
@Table(
    name = "formation_slots",
    uniqueConstraints = @UniqueConstraint(name = "uk_player_slot", columnNames = {"player_id", "slot_index"})
)
public class FormationSlot {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private Long playerId;

    @Column(nullable = false)
    private int slotIndex;

    private Long heroInstanceId;

    /** Canonical APK instance reference; mutually exclusive with the retired prototype instance reference. */
    @Column(name = "original_hero_instance_id")
    private Long originalHeroInstanceId;

    public FormationSlot() {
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

    public int getSlotIndex() {
        return slotIndex;
    }

    public void setSlotIndex(int slotIndex) {
        this.slotIndex = slotIndex;
    }

    public Long getHeroInstanceId() {
        return heroInstanceId;
    }

    public void setHeroInstanceId(Long heroInstanceId) {
        this.heroInstanceId = heroInstanceId;
    }

    public Long getOriginalHeroInstanceId() {
        return originalHeroInstanceId;
    }

    public void setOriginalHeroInstanceId(Long originalHeroInstanceId) {
        this.originalHeroInstanceId = originalHeroInstanceId;
    }
}
