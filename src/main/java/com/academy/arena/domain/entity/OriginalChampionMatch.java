package com.academy.arena.domain.entity;

import jakarta.persistence.Basic;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

/** Một cặp đấu của Giải Vô Địch Chiến Đấu. */
@Entity
@Table(name = "original_champion_matches",
        indexes = @Index(name = "idx_original_champion_match", columnList = "tournament_id,round_index"))
public class OriginalChampionMatch {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "tournament_id", nullable = false)
    private Long tournamentId;

    /** 0..10 theo thứ tự TAB_ChampionRule. */
    @Column(name = "round_index", nullable = false)
    private int roundIndex;

    /** Nhóm 0..3 ở Top 32; 0 ở vòng khác. */
    @Column(name = "group_no", nullable = false)
    private int groupNo;

    /** Thứ tự trong nhóm / vòng (vẽ nhánh đấu). */
    @Column(name = "slot_no", nullable = false)
    private int slotNo;

    @Column(name = "atk_key", nullable = false, length = 40)
    private String atkKey;

    @Column(name = "def_key", nullable = false, length = 40)
    private String defKey;

    @Column(name = "atk_player_id")
    private Long atkPlayerId;

    @Column(name = "def_player_id")
    private Long defPlayerId;

    /** JSON đội hình đã khóa (OriginalChampionService.TeamSnap). */
    @Column(name = "atk_team_json", nullable = false, columnDefinition = "TEXT")
    private String atkTeamJson = "{}";

    @Column(name = "def_team_json", nullable = false, columnDefinition = "TEXT")
    private String defTeamJson = "{}";

    @Column(name = "atk_odds", nullable = false)
    private int atkOdds;

    @Column(name = "def_odds", nullable = false)
    private int defOdds;

    /** Trận được chọn để dự đoán trong vòng này. */
    @Column(nullable = false)
    private boolean featured;

    /** null = chưa đánh. */
    @Column(name = "atk_win")
    private Boolean atkWin;

    @Column(name = "has_report", nullable = false)
    private boolean hasReport;

    /** BattleReportDto nén gzip; chỉ lưu trận người chơi có thể mở xem. */
    @Basic(fetch = FetchType.LAZY)
    @Column(name = "report_gz", columnDefinition = "LONGBLOB")
    private byte[] reportGz;

    public Long getId() { return id; }
    public Long getTournamentId() { return tournamentId; }
    public void setTournamentId(Long tournamentId) { this.tournamentId = tournamentId; }
    public int getRoundIndex() { return roundIndex; }
    public void setRoundIndex(int roundIndex) { this.roundIndex = roundIndex; }
    public int getGroupNo() { return groupNo; }
    public void setGroupNo(int groupNo) { this.groupNo = groupNo; }
    public int getSlotNo() { return slotNo; }
    public void setSlotNo(int slotNo) { this.slotNo = slotNo; }
    public String getAtkKey() { return atkKey; }
    public void setAtkKey(String atkKey) { this.atkKey = atkKey; }
    public String getDefKey() { return defKey; }
    public void setDefKey(String defKey) { this.defKey = defKey; }
    public Long getAtkPlayerId() { return atkPlayerId; }
    public void setAtkPlayerId(Long atkPlayerId) { this.atkPlayerId = atkPlayerId; }
    public Long getDefPlayerId() { return defPlayerId; }
    public void setDefPlayerId(Long defPlayerId) { this.defPlayerId = defPlayerId; }
    public String getAtkTeamJson() { return atkTeamJson; }
    public void setAtkTeamJson(String atkTeamJson) { this.atkTeamJson = atkTeamJson; }
    public String getDefTeamJson() { return defTeamJson; }
    public void setDefTeamJson(String defTeamJson) { this.defTeamJson = defTeamJson; }
    public int getAtkOdds() { return atkOdds; }
    public void setAtkOdds(int atkOdds) { this.atkOdds = atkOdds; }
    public int getDefOdds() { return defOdds; }
    public void setDefOdds(int defOdds) { this.defOdds = defOdds; }
    public boolean isFeatured() { return featured; }
    public void setFeatured(boolean featured) { this.featured = featured; }
    public Boolean getAtkWin() { return atkWin; }
    public void setAtkWin(Boolean atkWin) { this.atkWin = atkWin; }
    public boolean isHasReport() { return hasReport; }
    public byte[] getReportGz() { return reportGz; }
    public void setReportGz(byte[] reportGz) { this.reportGz = reportGz; this.hasReport = reportGz != null; }
}
