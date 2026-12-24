package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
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
@Table(name = "sigils", indexes = @Index(name = "idx_sigils_player", columnList = "player_id"))
public class SigilInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Enumerated(EnumType.STRING)
    @Column(name = "sigil_type", nullable = false, length = 20)
    private SigilType sigilType;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private SigilGrade grade;

    @Enumerated(EnumType.STRING)
    @Column(name = "skill1_code", nullable = false, length = 30)
    private TalentCode skill1Code;

    @Column(name = "skill1_grade", nullable = false)
    private int skill1Grade;

    @Enumerated(EnumType.STRING)
    @Column(name = "skill2_code", length = 30)
    private TalentCode skill2Code;

    @Column(name = "skill2_grade")
    private Integer skill2Grade;

    @Column(name = "equipped_hero_id")
    private Long equippedHeroId;

    @Column(name = "equipped_original_hero_instance_id")
    private Long equippedOriginalHeroInstanceId;

    @Column(name = "equipped_slot_index")
    private Integer equippedSlotIndex;

    @Column(name = "reforge_pity")
    private Integer reforgePity = 0;

    @Enumerated(EnumType.STRING)
    @Column(name = "pending_sigil_type", length = 20)
    private SigilType pendingSigilType;

    @Enumerated(EnumType.STRING)
    @Column(name = "pending_skill1_code", length = 30)
    private TalentCode pendingSkill1Code;

    @Column(name = "pending_skill1_grade")
    private Integer pendingSkill1Grade;

    @Enumerated(EnumType.STRING)
    @Column(name = "pending_skill2_code", length = 30)
    private TalentCode pendingSkill2Code;

    @Column(name = "pending_skill2_grade")
    private Integer pendingSkill2Grade;

    @Column(name = "original_item_id")
    private Integer originalItemId;

    @Column(name = "refine_level")
    private Integer refineLevel = 0;

    /** TAB_RuneRefine[2]: thuộc tính % nhận được ở cấp 2 (10, 11, 12, 109). */
    @Column(name = "refine_attr")
    private Integer refineAttr;

    public SigilInstance() {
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

    public SigilType getSigilType() {
        return sigilType;
    }

    public void setSigilType(SigilType sigilType) {
        this.sigilType = sigilType;
    }

    public SigilGrade getGrade() {
        return grade;
    }

    public void setGrade(SigilGrade grade) {
        this.grade = grade;
    }

    public TalentCode getSkill1Code() {
        return skill1Code;
    }

    public void setSkill1Code(TalentCode skill1Code) {
        this.skill1Code = skill1Code;
    }

    public int getSkill1Grade() {
        return skill1Grade;
    }

    public void setSkill1Grade(int skill1Grade) {
        this.skill1Grade = skill1Grade;
    }

    public TalentCode getSkill2Code() {
        return skill2Code;
    }

    public void setSkill2Code(TalentCode skill2Code) {
        this.skill2Code = skill2Code;
    }

    public Integer getSkill2Grade() {
        return skill2Grade;
    }

    public void setSkill2Grade(Integer skill2Grade) {
        this.skill2Grade = skill2Grade;
    }

    public Long getEquippedHeroId() {
        return equippedHeroId;
    }

    public void setEquippedHeroId(Long equippedHeroId) {
        this.equippedHeroId = equippedHeroId;
    }

    public Integer getEquippedSlotIndex() {
        return equippedSlotIndex;
    }

    public void setEquippedSlotIndex(Integer equippedSlotIndex) {
        this.equippedSlotIndex = equippedSlotIndex;
    }

    public int getReforgePity() {
        return reforgePity == null ? 0 : reforgePity;
    }

    public void setReforgePity(int reforgePity) {
        this.reforgePity = Math.max(0, reforgePity);
    }

    public SigilType getPendingSigilType() {
        return pendingSigilType;
    }

    public void setPendingSigilType(SigilType pendingSigilType) {
        this.pendingSigilType = pendingSigilType;
    }

    public TalentCode getPendingSkill1Code() {
        return pendingSkill1Code;
    }

    public void setPendingSkill1Code(TalentCode pendingSkill1Code) {
        this.pendingSkill1Code = pendingSkill1Code;
    }

    public Integer getPendingSkill1Grade() {
        return pendingSkill1Grade;
    }

    public void setPendingSkill1Grade(Integer pendingSkill1Grade) {
        this.pendingSkill1Grade = pendingSkill1Grade;
    }

    public TalentCode getPendingSkill2Code() {
        return pendingSkill2Code;
    }

    public void setPendingSkill2Code(TalentCode pendingSkill2Code) {
        this.pendingSkill2Code = pendingSkill2Code;
    }

    public Integer getPendingSkill2Grade() {
        return pendingSkill2Grade;
    }

    public void setPendingSkill2Grade(Integer pendingSkill2Grade) {
        this.pendingSkill2Grade = pendingSkill2Grade;
    }

    public Long getEquippedOriginalHeroInstanceId() {
        return equippedOriginalHeroInstanceId;
    }

    public void setEquippedOriginalHeroInstanceId(Long equippedOriginalHeroInstanceId) {
        this.equippedOriginalHeroInstanceId = equippedOriginalHeroInstanceId;
    }

    public boolean hasPendingReforge() {
        return pendingSigilType != null && pendingSkill1Code != null && pendingSkill1Grade != null;
    }

    public void clearPendingReforge() {
        this.pendingSigilType = null;
        this.pendingSkill1Code = null;
        this.pendingSkill1Grade = null;
        this.pendingSkill2Code = null;
        this.pendingSkill2Grade = null;
    }

    public Integer getOriginalItemId() {
        return originalItemId;
    }

    public void setOriginalItemId(Integer originalItemId) {
        this.originalItemId = originalItemId;
    }

    public Integer getRefineAttr() {
        return refineAttr;
    }

    public void setRefineAttr(Integer refineAttr) {
        this.refineAttr = refineAttr;
    }

    public int getRefineLevel() {
        return refineLevel == null ? 0 : refineLevel;
    }

    public void setRefineLevel(Integer refineLevel) {
        this.refineLevel = refineLevel == null ? 0 : refineLevel;
    }
}
