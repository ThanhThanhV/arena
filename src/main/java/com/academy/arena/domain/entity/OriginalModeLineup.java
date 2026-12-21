package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.FormationPattern;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.Instant;
import java.util.Objects;

/**
 * Lưu đội hình gốc theo từng chế độ ({@code lineup_pb.LINEUPTYPE} != 1) để các chế độ
 * (Đấu Trường phòng thủ, Tháp, Phó bản, Mê Cung, Viễn Chinh…) lưu đội riêng mà không đè đội Ra Trận (loại 1).
 */
@Entity
@Table(
        name = "original_mode_lineups",
        uniqueConstraints = @UniqueConstraint(name = "uk_player_mode_lineup", columnNames = {"player_id", "lineup_type"})
)
public class OriginalModeLineup {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "lineup_type", nullable = false)
    private int lineupType;

    @Enumerated(EnumType.STRING)
    @Column(name = "formation_pattern", nullable = false, length = 40)
    private FormationPattern formationPattern = FormationPattern.APK_RING_WIND;

    @Column(name = "slot0_instance_id")
    private Long slot0InstanceId;

    @Column(name = "slot1_instance_id")
    private Long slot1InstanceId;

    @Column(name = "slot2_instance_id")
    private Long slot2InstanceId;

    @Column(name = "slot3_instance_id")
    private Long slot3InstanceId;

    @Column(name = "slot4_instance_id")
    private Long slot4InstanceId;

    /** Viện quân (tướng thứ 6 ngồi trên Chiến Xa) cho đội hình chế độ riêng. */
    @Column(name = "relief_instance_id")
    private Long reliefInstanceId;

    @Column(name = "updated_at")
    private Instant updatedAt;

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

    public int getLineupType() {
        return lineupType;
    }

    public void setLineupType(int lineupType) {
        this.lineupType = lineupType;
    }

    public FormationPattern getFormationPattern() {
        return formationPattern;
    }

    public void setFormationPattern(FormationPattern formationPattern) {
        this.formationPattern = formationPattern;
    }

    public Long getSlot0InstanceId() {
        return slot0InstanceId;
    }

    public void setSlot0InstanceId(Long slot0InstanceId) {
        this.slot0InstanceId = slot0InstanceId;
    }

    public Long getSlot1InstanceId() {
        return slot1InstanceId;
    }

    public void setSlot1InstanceId(Long slot1InstanceId) {
        this.slot1InstanceId = slot1InstanceId;
    }

    public Long getSlot2InstanceId() {
        return slot2InstanceId;
    }

    public void setSlot2InstanceId(Long slot2InstanceId) {
        this.slot2InstanceId = slot2InstanceId;
    }

    public Long getSlot3InstanceId() {
        return slot3InstanceId;
    }

    public void setSlot3InstanceId(Long slot3InstanceId) {
        this.slot3InstanceId = slot3InstanceId;
    }

    public Long getSlot4InstanceId() {
        return slot4InstanceId;
    }

    public void setSlot4InstanceId(Long slot4InstanceId) {
        this.slot4InstanceId = slot4InstanceId;
    }

    public Long getReliefInstanceId() {
        return reliefInstanceId;
    }

    public void setReliefInstanceId(Long reliefInstanceId) {
        this.reliefInstanceId = reliefInstanceId;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }

    public void setUpdatedAt(Instant updatedAt) {
        this.updatedAt = updatedAt;
    }

    public Long getSlotInstanceId(int slotIndex) {
        return switch (slotIndex) {
            case 0 -> slot0InstanceId;
            case 1 -> slot1InstanceId;
            case 2 -> slot2InstanceId;
            case 3 -> slot3InstanceId;
            case 4 -> slot4InstanceId;
            default -> null;
        };
    }

    public void setSlotInstanceId(int slotIndex, Long instanceId) {
        switch (slotIndex) {
            case 0 -> this.slot0InstanceId = instanceId;
            case 1 -> this.slot1InstanceId = instanceId;
            case 2 -> this.slot2InstanceId = instanceId;
            case 3 -> this.slot3InstanceId = instanceId;
            case 4 -> this.slot4InstanceId = instanceId;
            default -> throw new IllegalArgumentException("Vị trí ô đội hình không hợp lệ: " + slotIndex);
        }
    }

    public boolean hasAnyHero() {
        return slot0InstanceId != null || slot1InstanceId != null || slot2InstanceId != null
                || slot3InstanceId != null || slot4InstanceId != null;
    }

    public boolean clearHeroInstance(long instanceId) {
        boolean changed = false;
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            if (Objects.equals(getSlotInstanceId(i), instanceId)) {
                setSlotInstanceId(i, null);
                changed = true;
            }
        }
        if (Objects.equals(reliefInstanceId, instanceId)) {
            reliefInstanceId = null;
            changed = true;
        }
        return changed;
    }
}
