package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

import java.time.Instant;

/** Nhóm 3 — tin nhắn kênh Thế giới (WORLD) hoặc Bang hội (GUILD, kèm guildId). Lưu sẵn tên người gửi. */
@Entity
@Table(name = "chat_messages", indexes = {
        @Index(name = "idx_chat_channel_id", columnList = "channel, guild_id, id"),
        @Index(name = "idx_chat_created", columnList = "created_at"),
        @Index(name = "idx_chat_sender_id", columnList = "sender_id, id")
})
public class ChatMessage {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 10)
    private String channel;

    @Column(name = "guild_id")
    private Long guildId;

    @Column(name = "sender_id", nullable = false)
    private Long senderId;

    @Column(nullable = false, length = 40)
    private String senderName;

    @Column(nullable = false)
    private int senderLevel;

    @Column(length = 30)
    private String senderTitle;

    @Column(nullable = false, length = 200)
    private String content;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt = Instant.now();

    /** Kênh PRIVATE: người nhận, đã đọc chưa, mỗi bên đã xóa cuộc trò chuyện ở phía mình chưa. */
    @Column(name = "receiver_id")
    private Long receiverId;

    @Column(name = "seen")
    private Boolean seen;

    @Column(name = "hidden_by_sender")
    private Boolean hiddenBySender;

    @Column(name = "hidden_by_receiver")
    private Boolean hiddenByReceiver;

    public ChatMessage() {
    }

    public ChatMessage(String channel, Long guildId, Long senderId, String senderName, int senderLevel, String senderTitle, String content) {
        this.channel = channel;
        this.guildId = guildId;
        this.senderId = senderId;
        this.senderName = senderName;
        this.senderLevel = senderLevel;
        this.senderTitle = senderTitle;
        this.content = content;
    }

    public Long getId() { return id; }
    public String getChannel() { return channel; }
    public Long getGuildId() { return guildId; }
    public Long getSenderId() { return senderId; }
    public String getSenderName() { return senderName; }
    public int getSenderLevel() { return senderLevel; }
    public String getSenderTitle() { return senderTitle; }
    public String getContent() { return content; }
    public Instant getCreatedAt() { return createdAt; }
    public boolean isSeen() { return Boolean.TRUE.equals(seen); }
    public void markSeen() { if (!isSeen()) seen = true; }
    public Long peerOf(Long playerId) { return senderId.equals(playerId) ? receiverId : senderId; }

    public static ChatMessage toPlayer(Long senderId, String senderName, int senderLevel, String senderTitle, Long receiverId, String content) {
        ChatMessage m = new ChatMessage("PRIVATE", null, senderId, senderName, senderLevel, senderTitle, content);
        m.receiverId = receiverId;
        return m;
    }
}
