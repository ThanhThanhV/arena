package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.LocalDate;

/** Hỗ trợ bạn bè (NFRIEND_SETLEASELIST / NFRIEND_SELECT_LEASEHERO): tướng tôi cho mượn hôm nay và bạn tôi đang mượn tướng. */
@Entity
@Table(name = "original_hero_leases", uniqueConstraints = @UniqueConstraint(name = "uk_original_hero_lease_player", columnNames = "player_id"))
public class OriginalHeroLease {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    /** Tướng cho bạn bè mượn; mỗi ngày chọn một lần. */
    @Column(name = "hero_id")
    private Long heroId;

    @Column(name = "lease_date")
    private LocalDate leaseDate;

    /** Bạn có tướng tôi đang chọn mượn. */
    @Column(name = "from_player_id")
    private Long fromPlayerId;

    @Column(name = "from_date")
    private LocalDate fromDate;

    /** Ngày gần nhất đã gửi thư cảm ơn vì tướng của tôi được mượn, mỗi người mượn tính một lần: danh sách id cách nhau dấu phẩy. */
    @Column(name = "thanked_date")
    private LocalDate thankedDate;

    @Column(name = "thanked_ids", length = 2000)
    private String thankedIds;

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public Long getHeroId() { return heroId; }
    public LocalDate getLeaseDate() { return leaseDate; }
    public void setLease(Long heroId, LocalDate day) { this.heroId = heroId; this.leaseDate = day; }
    public Long getFromPlayerId() { return fromPlayerId; }
    public LocalDate getFromDate() { return fromDate; }
    public void setFrom(Long playerId, LocalDate day) { this.fromPlayerId = playerId; this.fromDate = day; }

    /** true nếu hôm nay chưa cảm ơn người mượn này. */
    public boolean markThanked(long borrowerId, LocalDate day) {
        if (!day.equals(thankedDate)) {
            thankedDate = day;
            thankedIds = "";
        }
        String key = "," + borrowerId + ",";
        String cur = "," + (thankedIds == null ? "" : thankedIds) + ",";
        if (cur.contains(key) || cur.length() > 1900) return false;
        thankedIds = thankedIds == null || thankedIds.isEmpty() ? String.valueOf(borrowerId) : thankedIds + "," + borrowerId;
        return true;
    }
}
