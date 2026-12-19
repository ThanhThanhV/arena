package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.TalentCode;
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
@Table(name = "talent_items", indexes = @Index(name = "idx_talent_items_player", columnList = "player_id"))
public class TalentItemInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Enumerated(EnumType.STRING)
    @Column(name = "talent_code", nullable = false, length = 30)
    private TalentCode talentCode;

    @Column(nullable = false)
    private int grade; // 1 = Sơ cấp, 2 = Trung cấp, 3 = Cao cấp, 4 = Siêu cấp

    @Column(name = "equipped_hero_id")
    private Long equippedHeroId;

    @Column(name = "equipped_original_hero_instance_id")
    private Long equippedOriginalHeroInstanceId;

    @Column(name = "equipped_slot_index")
    private Integer equippedSlotIndex;

    public TalentItemInstance() {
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

    public TalentCode getTalentCode() {
        return talentCode;
    }

    public void setTalentCode(TalentCode talentCode) {
        this.talentCode = talentCode;
    }

    public int getGrade() {
        return grade;
    }

    public void setGrade(int grade) {
        this.grade = grade;
    }

    public Long getEquippedHeroId() {
        return equippedHeroId;
    }

    public void setEquippedHeroId(Long equippedHeroId) {
        this.equippedHeroId = equippedHeroId;
    }

    public Long getEquippedOriginalHeroInstanceId() {
        return equippedOriginalHeroInstanceId;
    }

    public void setEquippedOriginalHeroInstanceId(Long equippedOriginalHeroInstanceId) {
        this.equippedOriginalHeroInstanceId = equippedOriginalHeroInstanceId;
    }

    public Integer getEquippedSlotIndex() {
        return equippedSlotIndex;
    }

    public void setEquippedSlotIndex(Integer equippedSlotIndex) {
        this.equippedSlotIndex = equippedSlotIndex;
    }
}
