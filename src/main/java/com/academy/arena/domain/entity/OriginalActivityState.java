package com.academy.arena.domain.entity;

import com.academy.arena.util.GameTime;
import jakarta.persistence.*;

import java.time.LocalDate;

/**
 * Trạng thái Hoạt Động & Huy Hiệu Thợ Săn gốc theo người chơi (C13 + C11):
 * - Huy Hiệu Thợ Săn (TAB_MainQuest 1..32 + TAB_MainQuestAdv)
 * - Quà Đăng Nhập 8 Ngày (TAB_ActivityEightdays)
 * - Chiến Lệnh gốc (UIActivityFund, 30 bậc Thường + Cao Cấp)
 */
@Entity
@Table(name = "original_activity_states", indexes = @Index(name = "idx_orig_act_player", columnList = "player_id", unique = true))
public class OriginalActivityState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "hunter_level", nullable = false)
    private int hunterLevel = 1;

    @Column(name = "claimed_hunter_missions_json", columnDefinition = "TEXT")
    private String claimedHunterMissionsJson = "[]";

    @Column(name = "eight_days_start_date")
    private LocalDate eightDaysStartDate;

    @Column(name = "claimed_eight_days_json", length = 200)
    private String claimedEightDaysJson = "[]";

    @Column(name = "war_pass_exp", nullable = false)
    private int warPassExp = 0;

    @Column(name = "war_pass_elite_unlocked", nullable = false)
    private boolean warPassEliteUnlocked = false;

    @Column(name = "claimed_war_pass_free_json", length = 500)
    private String claimedWarPassFreeJson = "[]";

    @Column(name = "claimed_war_pass_elite_json", length = 500)
    private String claimedWarPassEliteJson = "[]";

    @Column(name = "fund_state_json", columnDefinition = "TEXT")
    private String fundStateJson = "{}";

    public OriginalActivityState() { }

    public OriginalActivityState(Long playerId) {
        this.playerId = playerId;
        this.eightDaysStartDate = GameTime.today();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getHunterLevel() { return hunterLevel; }
    public void setHunterLevel(int hunterLevel) { this.hunterLevel = hunterLevel; }
    public String getClaimedHunterMissionsJson() { return claimedHunterMissionsJson; }
    public void setClaimedHunterMissionsJson(String claimedHunterMissionsJson) { this.claimedHunterMissionsJson = claimedHunterMissionsJson; }
    public LocalDate getEightDaysStartDate() { return eightDaysStartDate; }
    public void setEightDaysStartDate(LocalDate eightDaysStartDate) { this.eightDaysStartDate = eightDaysStartDate; }
    public String getClaimedEightDaysJson() { return claimedEightDaysJson; }
    public void setClaimedEightDaysJson(String claimedEightDaysJson) { this.claimedEightDaysJson = claimedEightDaysJson; }
    public int getWarPassExp() { return warPassExp; }
    public void setWarPassExp(int warPassExp) { this.warPassExp = warPassExp; }
    public boolean isWarPassEliteUnlocked() { return warPassEliteUnlocked; }
    public void setWarPassEliteUnlocked(boolean warPassEliteUnlocked) { this.warPassEliteUnlocked = warPassEliteUnlocked; }
    public String getClaimedWarPassFreeJson() { return claimedWarPassFreeJson; }
    public void setClaimedWarPassFreeJson(String claimedWarPassFreeJson) { this.claimedWarPassFreeJson = claimedWarPassFreeJson; }
    public String getClaimedWarPassEliteJson() { return claimedWarPassEliteJson; }
    public void setClaimedWarPassEliteJson(String claimedWarPassEliteJson) { this.claimedWarPassEliteJson = claimedWarPassEliteJson; }
    public String getFundStateJson() { return fundStateJson; }
    public void setFundStateJson(String fundStateJson) { this.fundStateJson = fundStateJson; }
}
