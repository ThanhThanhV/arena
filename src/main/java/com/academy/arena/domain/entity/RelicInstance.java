package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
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
@Table(name = "relics", indexes = @Index(name = "idx_relics_player", columnList = "player_id"))
public class RelicInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Enumerated(EnumType.STRING)
    @Column(name = "slot_type", nullable = false, length = 20)
    private RelicSlotType slotType;

    @Enumerated(EnumType.STRING)
    @Column(name = "set_type", nullable = false, length = 25)
    private RelicSetType setType;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private RelicGrade grade;

    @Column(nullable = false)
    private int stars = 1;

    @Column(name = "enhance_level", nullable = false)
    private int enhanceLevel = 0;

    @Column(name = "equipped_hero_id")
    private Long equippedHeroId;

    @Column(name = "equipped_original_hero_instance_id")
    private Long equippedOriginalHeroInstanceId;

    @Column(name = "original_config_id")
    private Integer originalConfigId;

    @Column(name = "sub_stat_type")
    private Integer subStatType;

    @Column(name = "sub_stat_value")
    private Integer subStatValue;

    @Column(name = "pending_sub_stat_type")
    private Integer pendingSubStatType;

    @Column(name = "pending_sub_stat_value")
    private Integer pendingSubStatValue;

    @Column(name = "wash_count", nullable = false, columnDefinition = "int default 0")
    private int washCount = 0;

    /** Các dòng thuộc tính ngẫu nhiên gốc, dạng "id:trị số:số lần tẩy;..." (id = TAB_TreasureRandomAtt). null = Bảo Khí cũ, xem OriginalC10Catalog.propsOf. */
    @Column(name = "props", length = 120)
    private String props;

    /** Kết quả tẩy luyện chờ lưu, cùng định dạng với {@link #props}. */
    @Column(name = "pending_props", length = 120)
    private String pendingProps;

    public RelicInstance() {
    }

    public String getProps() {
        return props;
    }

    public void setProps(String props) {
        this.props = props;
    }

    public String getPendingProps() {
        return pendingProps;
    }

    public void setPendingProps(String pendingProps) {
        this.pendingProps = pendingProps;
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

    public RelicSlotType getSlotType() {
        return slotType;
    }

    public void setSlotType(RelicSlotType slotType) {
        this.slotType = slotType;
    }

    public RelicSetType getSetType() {
        return setType;
    }

    public void setSetType(RelicSetType setType) {
        this.setType = setType;
    }

    public RelicGrade getGrade() {
        return grade;
    }

    public void setGrade(RelicGrade grade) {
        this.grade = grade;
    }

    public int getStars() {
        return stars;
    }

    public void setStars(int stars) {
        this.stars = stars;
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

    public Long getEquippedOriginalHeroInstanceId() {
        return equippedOriginalHeroInstanceId;
    }

    public void setEquippedOriginalHeroInstanceId(Long equippedOriginalHeroInstanceId) {
        this.equippedOriginalHeroInstanceId = equippedOriginalHeroInstanceId;
    }

    public Integer getOriginalConfigId() {
        return originalConfigId;
    }

    public void setOriginalConfigId(Integer originalConfigId) {
        this.originalConfigId = originalConfigId;
    }

    public Integer getSubStatType() {
        return subStatType;
    }

    public void setSubStatType(Integer subStatType) {
        this.subStatType = subStatType;
    }

    public Integer getSubStatValue() {
        return subStatValue;
    }

    public void setSubStatValue(Integer subStatValue) {
        this.subStatValue = subStatValue;
    }

    public Integer getPendingSubStatType() {
        return pendingSubStatType;
    }

    public void setPendingSubStatType(Integer pendingSubStatType) {
        this.pendingSubStatType = pendingSubStatType;
    }

    public Integer getPendingSubStatValue() {
        return pendingSubStatValue;
    }

    public void setPendingSubStatValue(Integer pendingSubStatValue) {
        this.pendingSubStatValue = pendingSubStatValue;
    }

    public int getWashCount() {
        return washCount;
    }

    public void setWashCount(int washCount) {
        this.washCount = washCount;
    }
}
