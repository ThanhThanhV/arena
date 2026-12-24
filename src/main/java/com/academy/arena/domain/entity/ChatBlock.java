package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.Instant;

/** Danh sách đen: playerId chặn blockedId. */
@Entity
@Table(name = "chat_blocks", uniqueConstraints = @UniqueConstraint(name = "uk_chat_block", columnNames = {"player_id", "blocked_id"}))
public class ChatBlock {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "blocked_id", nullable = false)
    private Long blockedId;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt = Instant.now();

    protected ChatBlock() { }

    public ChatBlock(Long playerId, Long blockedId) {
        this.playerId = playerId;
        this.blockedId = blockedId;
    }

    public Long getPlayerId() { return playerId; }
    public Long getBlockedId() { return blockedId; }
    public Instant getCreatedAt() { return createdAt; }
}
