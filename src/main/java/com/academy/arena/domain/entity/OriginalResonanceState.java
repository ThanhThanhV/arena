package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/**
 * F20 — Trạng thái Tháp Cộng Hưởng mở rộng theo APK gốc:
 * Tăng Biên Độ Cộng Hưởng (340..440), hồi chiêu 24h từng ô sau khi tháo chủ động,
 * và toàn bộ 6 nhóm × 3 ô Kế Thừa Trang Bị (UIResonance Tab 2, Luật 108).
 */
@Entity
@Table(name = "original_resonance_states")
public class OriginalResonanceState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "amplified", nullable = false)
    private boolean amplified;

    @Column(name = "amplified_level", nullable = false)
    private int amplifiedLevel;

    /** JSON map: {"0": 1734620000, ...} — thời điểm hết CD (epoch seconds) cho từng slotIndex. */
    @Column(name = "slot_cooldowns_json", nullable = false, columnDefinition = "TEXT")
    private String slotCooldownsJson = "{}";

    /** JSON lưu 6 nhóm Kế Thừa Trang Bị (parentHeroInstanceId + 3 child slots & cờ bật/tắt Ấn/Thiên Phú/Bảo Khí). */
    @Column(name = "equip_inheritance_json", nullable = false, columnDefinition = "TEXT")
    private String equipInheritanceJson = "{}";

    /** Số ô có sẵn trước khi mở thêm bằng Đá Cộng Hưởng; null = tài khoản cũ được mở sẵn 6 ô. */
    @Column(name = "base_slots")
    private Integer baseSlots;

    /** JSON: anh hùng 12★+ từng ở trong Tháp sau khi Tăng Biên Độ; null = chưa ghi lần nào. */
    @Column(name = "tower_history_json", columnDefinition = "TEXT")
    private String towerHistoryJson;

    public OriginalResonanceState() {
    }

    public OriginalResonanceState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }

    public boolean isAmplified() { return amplified; }
    public void setAmplified(boolean amplified) { this.amplified = amplified; }

    public int getAmplifiedLevel() { return amplifiedLevel; }
    public void setAmplifiedLevel(int amplifiedLevel) { this.amplifiedLevel = Math.max(0, amplifiedLevel); }

    public String getSlotCooldownsJson() { return slotCooldownsJson; }
    public void setSlotCooldownsJson(String slotCooldownsJson) {
        this.slotCooldownsJson = (slotCooldownsJson == null || slotCooldownsJson.isBlank()) ? "{}" : slotCooldownsJson;
    }

    public String getEquipInheritanceJson() { return equipInheritanceJson; }
    public void setEquipInheritanceJson(String equipInheritanceJson) {
        this.equipInheritanceJson = (equipInheritanceJson == null || equipInheritanceJson.isBlank()) ? "{}" : equipInheritanceJson;
    }

    public Integer getBaseSlots() { return baseSlots; }
    public void setBaseSlots(Integer baseSlots) { this.baseSlots = baseSlots; }

    public String getTowerHistoryJson() { return towerHistoryJson; }
    public void setTowerHistoryJson(String towerHistoryJson) { this.towerHistoryJson = towerHistoryJson; }
}
