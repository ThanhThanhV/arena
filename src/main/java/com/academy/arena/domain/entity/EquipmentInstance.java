package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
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
@Table(name = "equipment_instances", indexes = @Index(name = "idx_equipment_instances_player", columnList = "player_id"))
public class EquipmentInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private Long playerId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private EquipmentSlotType slotType;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private EquipmentSetType setType;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private EquipmentGrade grade;

    @Column(nullable = false)
    private int enhanceLevel;

    @Column
    private Long equippedHeroId;

    public EquipmentInstance() {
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

    public EquipmentSlotType getSlotType() {
        return slotType;
    }

    public void setSlotType(EquipmentSlotType slotType) {
        this.slotType = slotType;
    }

    public EquipmentSetType getSetType() {
        return setType;
    }

    public void setSetType(EquipmentSetType setType) {
        this.setType = setType;
    }

    public EquipmentGrade getGrade() {
        return grade;
    }

    public void setGrade(EquipmentGrade grade) {
        this.grade = grade;
    }

    public int getEnhanceLevel() {
        return enhanceLevel;
    }

    public void setEnhanceLevel(int enhanceLevel) {
        this.enhanceLevel = enhanceLevel;
    }

    public Long getEquippedHeroId() {
        return equippedHeroId;
    }

    public void setEquippedHeroId(Long equippedHeroId) {
        this.equippedHeroId = equippedHeroId;
    }
}
