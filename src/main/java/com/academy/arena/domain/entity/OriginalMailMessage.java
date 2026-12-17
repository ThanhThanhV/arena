package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

import java.time.Instant;

/**
 * Bản ghi thư gốc theo giao thức mail_pb.Mail (TAB_Mail + đính kèm TAB_Item).
 * Bảng mới độc lập — an toàn với spring.jpa.hibernate.ddl-auto=update.
 */
@Entity
@Table(name = "original_mail_messages", indexes = {
        @Index(name = "idx_orig_mail_player_deleted", columnList = "player_id, deleted, created_at"),
        @Index(name = "idx_orig_mail_player_seed", columnList = "player_id, seed_key")
})
public class OriginalMailMessage {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    /** ID mẫu trong TAB_Mail; 0 = thư tuỳ biến dùng trực tiếp sender/title/content. */
    @Column(name = "config_id", nullable = false)
    private int configId;

    @Column(name = "sender", length = 120)
    private String sender;

    @Column(name = "title", length = 240)
    private String title;

    /** Khi configId > 0: tham số ngăn cách bởi '=' (theo UIMailReward.lua); khi configId == 0: nội dung đầy đủ. */
    @Column(name = "content", columnDefinition = "TEXT")
    private String content;

    /** Mảng JSON [{"itemId":8002,"count":300}, ...] theo TAB_Item.id. */
    @Column(name = "attachments_json", columnDefinition = "TEXT")
    private String attachmentsJson;

    @Column(name = "readed", nullable = false)
    private boolean readed;

    @Column(name = "claimed", nullable = false)
    private boolean claimed;

    @Column(name = "deleted", nullable = false)
    private boolean deleted;

    @Column(name = "seed_key", length = 64)
    private String seedKey;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @Column(name = "expires_at", nullable = false)
    private Instant expiresAt;

    public OriginalMailMessage() {
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }

    public int getConfigId() { return configId; }
    public void setConfigId(int configId) { this.configId = configId; }

    public String getSender() { return sender; }
    public void setSender(String sender) { this.sender = sender; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }

    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }

    public String getAttachmentsJson() { return attachmentsJson; }
    public void setAttachmentsJson(String attachmentsJson) { this.attachmentsJson = attachmentsJson; }

    public boolean isReaded() { return readed; }
    public void setReaded(boolean readed) { this.readed = readed; }

    public boolean isClaimed() { return claimed; }
    public void setClaimed(boolean claimed) { this.claimed = claimed; }

    public boolean isDeleted() { return deleted; }
    public void setDeleted(boolean deleted) { this.deleted = deleted; }

    public String getSeedKey() { return seedKey; }
    public void setSeedKey(String seedKey) { this.seedKey = seedKey; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getExpiresAt() { return expiresAt; }
    public void setExpiresAt(Instant expiresAt) { this.expiresAt = expiresAt; }
}
