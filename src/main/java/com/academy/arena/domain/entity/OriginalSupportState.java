package com.academy.arena.domain.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Collectors;

/**
 * G5 — Trạng thái Hệ thống Tiếp Ứng gốc ({@code hearten_pb}) của mỗi người chơi.
 */
@Entity
@Table(name = "original_support_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_support_player", columnNames = "player_id"))
public class OriginalSupportState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    /** JSON map: {"101":{"lv":1,"exp":0,"sealCount":0,"skillLv":1,"refineLv":0}, ...} */
    @Column(name = "heartens_json", nullable = false, columnDefinition = "TEXT")
    private String heartensJson = "{}";

    /** JSON map: {"1":0,"2":0,"3":0,"4":0} (bậc hiện tại của 4 Linh Thú Thanh Long / Bạch Hổ / Chu Tước / Huyền Vũ). */
    @Column(name = "equips_json", nullable = false, length = 256)
    private String equipsJson = "{\"1\":0,\"2\":0,\"3\":0,\"4\":0}";

    /** ID nhân vật Tiếp Ứng đang xuất chiến (0 = không chọn, 101..110). */
    @Column(name = "deployed_hearten_id", nullable = false)
    private int deployedHeartenId = 101;

    /** Điểm tâm tình hẹn ngẫu nhiên hiện tại (tối đa theo VIP0 = 5, hồi 1 điểm / 3 giờ). */
    @Column(name = "free_count", nullable = false)
    private int freeCount = 5;

    @Column(name = "last_free_regen_at")
    private Instant lastFreeRegenAt;

    @Column(name = "daily_box_date")
    private LocalDate dailyBoxDate;

    /** F30 — Chiến Xa (SUPPORTVEHICLE): cấp cường hóa (0..110), bậc cải tạo (0..10), điểm may mắn tích lũy (bps). */
    @Column(name = "vehicle_streng_level")
    private Integer vehicleStrengLevel = 0;

    @Column(name = "vehicle_reform_level")
    private Integer vehicleReformLevel = 0;

    @Column(name = "vehicle_reform_luck")
    private Integer vehicleReformLuck = 0;

    /** Viện quân (tướng thứ 6 ngồi trên Chiến Xa) cho đội hình chính (lineupType = 1). */
    @Column(name = "relief_original_hero_instance_id")
    private Long reliefOriginalHeroInstanceId;

    /** Nhiệm vụ mở khóa Viện Quân đã nhận thưởng (TAB_SupportTask), cách nhau dấu phẩy. */
    @Column(name = "relief_tasks_claimed", length = 64)
    private String reliefTasksClaimed;

    @Column(name = "relief_unlocked")
    private Boolean reliefUnlocked;

    /** Trạng thái ban đầu của người chơi mới: có sẵn Tiếp Ứng 101. */
    public static OriginalSupportState starter(Long playerId) {
        OriginalSupportState st = new OriginalSupportState(playerId);
        st.heartensJson = "{\"101\":{\"lv\":1,\"exp\":0,\"sealCount\":0,\"skillLv\":1,\"refineLv\":0}}";
        st.lastFreeRegenAt = Instant.now();
        return st;
    }

    public OriginalSupportState() {
    }

    public OriginalSupportState(Long playerId) {
        this.playerId = playerId;
        this.lastFreeRegenAt = Instant.now();
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public String getHeartensJson() { return heartensJson; }
    public void setHeartensJson(String heartensJson) { this.heartensJson = heartensJson; }
    public String getEquipsJson() { return equipsJson; }
    public void setEquipsJson(String equipsJson) { this.equipsJson = equipsJson; }
    public int getDeployedHeartenId() { return deployedHeartenId; }
    public void setDeployedHeartenId(int deployedHeartenId) { this.deployedHeartenId = deployedHeartenId; }
    public int getFreeCount() { return freeCount; }
    public void setFreeCount(int freeCount) { this.freeCount = freeCount; }
    public Instant getLastFreeRegenAt() { return lastFreeRegenAt; }
    public void setLastFreeRegenAt(Instant lastFreeRegenAt) { this.lastFreeRegenAt = lastFreeRegenAt; }
    public LocalDate getDailyBoxDate() { return dailyBoxDate; }
    public void setDailyBoxDate(LocalDate dailyBoxDate) { this.dailyBoxDate = dailyBoxDate; }
    public int getVehicleStrengLevel() { return vehicleStrengLevel == null ? 0 : vehicleStrengLevel; }
    public void setVehicleStrengLevel(int vehicleStrengLevel) { this.vehicleStrengLevel = vehicleStrengLevel; }
    public int getVehicleReformLevel() { return vehicleReformLevel == null ? 0 : vehicleReformLevel; }
    public void setVehicleReformLevel(int vehicleReformLevel) { this.vehicleReformLevel = vehicleReformLevel; }
    public int getVehicleReformLuck() { return vehicleReformLuck == null ? 0 : vehicleReformLuck; }
    public void setVehicleReformLuck(int vehicleReformLuck) { this.vehicleReformLuck = vehicleReformLuck; }
    public Long getReliefOriginalHeroInstanceId() { return reliefOriginalHeroInstanceId; }
    public void setReliefOriginalHeroInstanceId(Long reliefOriginalHeroInstanceId) {
        if (isReliefUnlocked()) unlockRelief(); // tài khoản cũ: ghi lại trước khi tướng Viện Quân bị rút
        this.reliefOriginalHeroInstanceId = reliefOriginalHeroInstanceId;
    }

    /** Tài khoản đã dùng Viện Quân / Chiến Xa trước khi có nhiệm vụ mở khóa thì coi như đã mở (QUY ƯỚC Q65). */
    public boolean isReliefUnlocked() {
        return Boolean.TRUE.equals(reliefUnlocked)
                || reliefOriginalHeroInstanceId != null || getVehicleStrengLevel() > 0 || getVehicleReformLevel() > 0;
    }

    public void unlockRelief() { this.reliefUnlocked = true; }

    public Set<Integer> reliefTasksClaimed() {
        Set<Integer> out = new TreeSet<>();
        if (reliefTasksClaimed != null && !reliefTasksClaimed.isBlank()) {
            for (String id : reliefTasksClaimed.split(",")) out.add(Integer.parseInt(id));
        }
        return out;
    }

    public void setReliefTasksClaimed(Set<Integer> ids) {
        this.reliefTasksClaimed = ids.stream().map(String::valueOf).collect(Collectors.joining(","));
    }
}
