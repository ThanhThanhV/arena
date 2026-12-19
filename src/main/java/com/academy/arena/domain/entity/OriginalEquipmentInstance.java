package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

/**
 * Bản thể trang bị gốc APK lưu đúng TAB_Item.configId (69 cấu hình loại 4001..4004)
 * và liên kết canonical với OriginalHeroInstance + slotIndex (0..3 theo TAB_Hero.u_Equip).
 */
@Entity
@Table(name = "original_equipment_instances", indexes = @Index(name = "idx_original_equipment_instances_player", columnList = "player_id"))
public class OriginalEquipmentInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version = 0L;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "config_id", nullable = false)
    private int configId;

    @Column(name = "enhance_level", nullable = false)
    private int enhanceLevel = 0;

    @Column(name = "equipped_original_hero_instance_id")
    private Long equippedOriginalHeroInstanceId;

    @Column(name = "equipped_slot_index")
    private Integer equippedSlotIndex;

    public OriginalEquipmentInstance() {
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getVersion() { return version; }
    public void setVersion(Long version) { this.version = version; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getConfigId() { return configId; }
    public void setConfigId(int configId) { this.configId = configId; }
    public int getEnhanceLevel() { return enhanceLevel; }
    public void setEnhanceLevel(int enhanceLevel) { this.enhanceLevel = enhanceLevel; }
    public Long getEquippedOriginalHeroInstanceId() { return equippedOriginalHeroInstanceId; }
    public void setEquippedOriginalHeroInstanceId(Long equippedOriginalHeroInstanceId) { this.equippedOriginalHeroInstanceId = equippedOriginalHeroInstanceId; }
    public Integer getEquippedSlotIndex() { return equippedSlotIndex; }
    public void setEquippedSlotIndex(Integer equippedSlotIndex) { this.equippedSlotIndex = equippedSlotIndex; }
}
