package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

/**
 * Trạng thái Duel Disk gốc (E4: dueldisk_pb + card_pb).
 * Lưu độc lập ở bảng mới {@code original_duel_disk_states}, không động cột/bảng prototype.
 */
@Entity
@Table(name = "original_duel_disk_states")
public class OriginalDuelDiskState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version = 0L;

    @Column(name = "player_id", nullable = false, unique = true)
    private Long playerId;

    @Column(name = "disk_level", nullable = false)
    private int level = 1;

    @Column(name = "disk_grade", nullable = false)
    private int grade = 1;

    /** Mảng JSON 4 phần tử: cardConfigId (TAB_DuelCard.id) gắn vào 4 ô Hole 1..4 (0 = trống). */
    @Column(name = "slots_json", nullable = false, length = 128)
    private String slotsJson = "[0,0,0,0]";

    /** Mảng JSON 4 ghế giám định (seat 1..4): packItemId đang đặt (0 = trống). */
    @Column(name = "identify_json", nullable = false, length = 512)
    private String identifyJson = "[0,0,0,0]";

    /** Mảng JSON các Type (11..40) đã từng mở khóa trong Sổ Tay Thẻ Quyết Đấu. */
    @Column(name = "discovered_types_json", nullable = false, length = 512)
    private String discoveredTypesJson = "[]";

    /** Số lần giám định Gói Atem (3503) liên tiếp chưa ra Thẻ Truyền Thuyết (FloorNum=10 chuẩn TAB_DuelcardEntrust[7]). */
    @Column(name = "atem_pity_count")
    private Integer atemPityCount = 0;

    /** Mảng JSON các cardConfigId đang được khóa (CARD_LOCK — bảo vệ khỏi phân tách lẻ & phân tách nhanh). */
    @Column(name = "locked_cards_json", length = 512)
    private String lockedCardsJson = "[]";

    /** Ngày gần nhất mua Thẻ Di Tích (3501) bằng Vàng (TAB_SimpleShop[3501]: 1.800.000 Vàng, tối đa 12/ngày). */
    @Column(name = "relic_pack_buy_date", length = 16)
    private String relicPackBuyDate;

    @Column(name = "relic_pack_bought_today")
    private Integer relicPackBoughtToday = 0;

    public OriginalDuelDiskState() {
    }

    public OriginalDuelDiskState(Long playerId) {
        this.playerId = playerId;
    }

    public Long getId() { return id; }
    public Long getVersion() { return version; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public int getLevel() { return level; }
    public void setLevel(int level) { this.level = level; }
    public int getGrade() { return grade; }
    public void setGrade(int grade) { this.grade = grade; }
    public String getSlotsJson() { return slotsJson; }
    public void setSlotsJson(String slotsJson) { this.slotsJson = slotsJson; }
    public String getIdentifyJson() { return identifyJson; }
    public void setIdentifyJson(String identifyJson) { this.identifyJson = identifyJson; }
    public String getDiscoveredTypesJson() { return discoveredTypesJson; }
    public void setDiscoveredTypesJson(String discoveredTypesJson) { this.discoveredTypesJson = discoveredTypesJson; }
    public int getAtemPityCount() { return atemPityCount == null ? 0 : atemPityCount; }
    public void setAtemPityCount(int atemPityCount) { this.atemPityCount = Math.max(0, atemPityCount); }
    public String getLockedCardsJson() { return lockedCardsJson == null ? "[]" : lockedCardsJson; }
    public void setLockedCardsJson(String lockedCardsJson) { this.lockedCardsJson = lockedCardsJson == null ? "[]" : lockedCardsJson; }
    public String getRelicPackBuyDate() { return relicPackBuyDate; }
    public void setRelicPackBuyDate(String relicPackBuyDate) { this.relicPackBuyDate = relicPackBuyDate; }
    public int getRelicPackBoughtToday() { return relicPackBoughtToday == null ? 0 : relicPackBoughtToday; }
    public void setRelicPackBoughtToday(int relicPackBoughtToday) { this.relicPackBoughtToday = Math.max(0, relicPackBoughtToday); }
}
