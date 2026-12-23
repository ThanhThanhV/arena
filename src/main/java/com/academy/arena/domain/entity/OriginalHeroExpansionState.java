package com.academy.arena.domain.entity;

import jakarta.persistence.*;

/**
 * Trạng thái 6 hệ thống mở rộng trên từng bản thể Anh Hùng gốc (E7/E6/E5/E3):
 * - E7a Vũ Khí Độc Quyền (exclusive)
 * - E7b Bổ Hoàn Nhân Loại (aid)
 * - E7c Tùy Tùng / Quan Vị Tòng Giả (follower)
 * - E6 Stand / Thế Thân (stand)
 * - E5 Máy Dẫn Lực (orbment)
 * - E3 Totem / Thẻ Bài (totem)
 */
@Entity
@Table(name = "original_hero_expansion_states",
       indexes = {
           @Index(name = "idx_ohes_player", columnList = "player_id"),
           @Index(name = "idx_ohes_hero", columnList = "hero_instance_id", unique = true)
       })
public class OriginalHeroExpansionState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "hero_instance_id", nullable = false, unique = true)
    private Long heroInstanceId;

    // E7a — Exclusive Weapon
    @Column(name = "exclusive_activated", nullable = false)
    private boolean exclusiveActivated;

    @Column(name = "exclusive_level", nullable = false)
    private int exclusiveLevel = 1;

    @Column(name = "exclusive_grade", nullable = false)
    private int exclusiveGrade;

    // E7b — AidProject
    @Column(name = "aid_tree", nullable = false)
    private int aidTree = 1;

    @Column(name = "aid_star_id", nullable = false)
    private int aidStarId;

    /** aid_skill_index gốc: {"mốc nút": thứ tự kỹ năng đã chọn, từ 1}. */
    @Column(name = "aid_skills_json", length = 255)
    private String aidSkillsJson;

    // E7c — Follower
    @Column(name = "follower_grade", nullable = false)
    private int followerGrade;

    @Column(name = "follower_stats_json", length = 2000)
    private String followerStatsJson = "[]";

    @Column(name = "follower_pending_json", length = 2000)
    private String followerPendingJson = "[]";

    // E6 — Stand
    @Column(name = "stand_activated", nullable = false)
    private boolean standActivated;

    @Column(name = "stand_level", nullable = false)
    private int standLevel;

    @Column(name = "stand_grade", nullable = false)
    private int standGrade;

    @Column(name = "stand_hp_bonus", nullable = false)
    private long standHpBonus;

    @Column(name = "stand_atk_bonus", nullable = false)
    private long standAtkBonus;

    @Column(name = "stand_crit_res_bonus", nullable = false)
    private long standCritResBonus;

    // E5 — Orbment (Máy Dẫn Lực)
    @Column(name = "orbment_id", nullable = false)
    private int orbmentId;

    @Column(name = "orbment_star", nullable = false)
    private int orbmentStar = 1;

    @Column(name = "orbment_gems_json", length = 512)
    private String orbmentGemsJson = "{}";

    // E3 — Totem
    @Column(name = "totem_id", nullable = false)
    private int totemId;

    @Column(name = "totem_level", nullable = false)
    private int totemLevel = 1;

    @Column(name = "totem_grade", nullable = false)
    private int totemGrade = 1;

    public OriginalHeroExpansionState() {}

    public OriginalHeroExpansionState(Long playerId, Long heroInstanceId) {
        this.playerId = playerId;
        this.heroInstanceId = heroInstanceId;
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public Long getHeroInstanceId() { return heroInstanceId; }
    public void setHeroInstanceId(Long heroInstanceId) { this.heroInstanceId = heroInstanceId; }

    public boolean isExclusiveActivated() { return exclusiveActivated; }
    public void setExclusiveActivated(boolean exclusiveActivated) { this.exclusiveActivated = exclusiveActivated; }
    public int getExclusiveLevel() { return exclusiveLevel; }
    public void setExclusiveLevel(int exclusiveLevel) { this.exclusiveLevel = exclusiveLevel; }
    public int getExclusiveGrade() { return exclusiveGrade; }
    public void setExclusiveGrade(int exclusiveGrade) { this.exclusiveGrade = exclusiveGrade; }

    public int getAidTree() { return aidTree; }
    public void setAidTree(int aidTree) { this.aidTree = aidTree; }
    public int getAidStarId() { return aidStarId; }
    public void setAidStarId(int aidStarId) { this.aidStarId = aidStarId; }

    public String getAidSkillsJson() { return aidSkillsJson; }
    public void setAidSkillsJson(String aidSkillsJson) { this.aidSkillsJson = aidSkillsJson; }

    public int getFollowerGrade() { return followerGrade; }
    public void setFollowerGrade(int followerGrade) { this.followerGrade = followerGrade; }
    public String getFollowerStatsJson() { return followerStatsJson; }
    public void setFollowerStatsJson(String followerStatsJson) { this.followerStatsJson = followerStatsJson; }
    public String getFollowerPendingJson() { return followerPendingJson; }
    public void setFollowerPendingJson(String followerPendingJson) { this.followerPendingJson = followerPendingJson; }

    public boolean isStandActivated() { return standActivated; }
    public void setStandActivated(boolean standActivated) { this.standActivated = standActivated; }
    public int getStandLevel() { return standLevel; }
    public void setStandLevel(int standLevel) { this.standLevel = standLevel; }
    public int getStandGrade() { return standGrade; }
    public void setStandGrade(int standGrade) { this.standGrade = standGrade; }
    public long getStandHpBonus() { return standHpBonus; }
    public void setStandHpBonus(long standHpBonus) { this.standHpBonus = standHpBonus; }
    public long getStandAtkBonus() { return standAtkBonus; }
    public void setStandAtkBonus(long standAtkBonus) { this.standAtkBonus = standAtkBonus; }
    public long getStandCritResBonus() { return standCritResBonus; }
    public void setStandCritResBonus(long standCritResBonus) { this.standCritResBonus = standCritResBonus; }

    public int getOrbmentId() { return orbmentId; }
    public void setOrbmentId(int orbmentId) { this.orbmentId = orbmentId; }
    public int getOrbmentStar() { return orbmentStar; }
    public void setOrbmentStar(int orbmentStar) { this.orbmentStar = orbmentStar; }
    public String getOrbmentGemsJson() { return orbmentGemsJson; }
    public void setOrbmentGemsJson(String orbmentGemsJson) { this.orbmentGemsJson = orbmentGemsJson; }

    public int getTotemId() { return totemId; }
    public void setTotemId(int totemId) { this.totemId = totemId; }
    public int getTotemLevel() { return totemLevel; }
    public void setTotemLevel(int totemLevel) { this.totemLevel = totemLevel; }
    public int getTotemGrade() { return totemGrade; }
    public void setTotemGrade(int totemGrade) { this.totemGrade = totemGrade; }
}
