package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import jakarta.persistence.UniqueConstraint;

import java.time.Instant;
import java.time.LocalDate;

/**
 * Nhóm 3 — Bạn bè. Mỗi chiều quan hệ là 1 dòng (playerId → friendId).
 * PENDING: playerId đã gửi lời mời tới friendId. ACCEPTED: đã là bạn (luôn có đủ 2 dòng A→B và B→A).
 * Quà tình bạn: dòng A→B có giftSentDate = ngày A tặng, giftUnclaimed = B chưa nhận.
 */
@Entity
@Table(name = "friendships",
        uniqueConstraints = @UniqueConstraint(name = "uk_friendship_pair", columnNames = {"player_id", "friend_id"}),
        indexes = @Index(name = "idx_friendship_friend", columnList = "friend_id"))
public class Friendship {

    public static final String PENDING = "PENDING";
    public static final String ACCEPTED = "ACCEPTED";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "friend_id", nullable = false)
    private Long friendId;

    @Column(nullable = false, length = 12)
    private String status = PENDING;

    @Column(nullable = false)
    private Instant createdAt = Instant.now();

    private LocalDate giftSentDate;

    @Column(nullable = false)
    private boolean giftUnclaimed;

    public Friendship() {
    }

    public Friendship(Long playerId, Long friendId, String status) {
        this.playerId = playerId;
        this.friendId = friendId;
        this.status = status;
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public Long getFriendId() { return friendId; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Instant getCreatedAt() { return createdAt; }
    public LocalDate getGiftSentDate() { return giftSentDate; }
    public void setGiftSentDate(LocalDate giftSentDate) { this.giftSentDate = giftSentDate; }
    public boolean isGiftUnclaimed() { return giftUnclaimed; }
    public void setGiftUnclaimed(boolean giftUnclaimed) { this.giftUnclaimed = giftUnclaimed; }
}
