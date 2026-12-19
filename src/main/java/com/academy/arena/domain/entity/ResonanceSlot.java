package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

/** Ô Cộng Hưởng (UIResonance): đồng bộ cấp tướng gốc theo cấp thấp nhất của 6 trụ Cộng Hưởng. */
@Entity
@Table(name = "resonance_slots", indexes = @Index(name = "idx_resonance_slots_player", columnList = "player_id"))
public class ResonanceSlot {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "slot_index", nullable = false)
    private int slotIndex;

    @Column(name = "original_hero_instance_id", nullable = false)
    private Long originalHeroInstanceId;

    @Column(name = "saved_base_level", nullable = false)
    private int savedBaseLevel;

    @Column(name = "saved_base_breakthrough", nullable = false)
    private int savedBaseBreakthrough;

    public ResonanceSlot() {
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getSlotIndex() { return slotIndex; }
    public void setSlotIndex(int slotIndex) { this.slotIndex = slotIndex; }
    public Long getOriginalHeroInstanceId() { return originalHeroInstanceId; }
    public void setOriginalHeroInstanceId(Long originalHeroInstanceId) { this.originalHeroInstanceId = originalHeroInstanceId; }
    public int getSavedBaseLevel() { return savedBaseLevel; }
    public void setSavedBaseLevel(int savedBaseLevel) { this.savedBaseLevel = savedBaseLevel; }
    public int getSavedBaseBreakthrough() { return savedBaseBreakthrough; }
    public void setSavedBaseBreakthrough(int savedBaseBreakthrough) { this.savedBaseBreakthrough = savedBaseBreakthrough; }
}
