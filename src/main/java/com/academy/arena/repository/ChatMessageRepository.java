package com.academy.arena.repository;

import com.academy.arena.domain.entity.ChatMessage;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.Optional;
import java.util.List;

public interface ChatMessageRepository extends JpaRepository<ChatMessage, Long> {
    Optional<ChatMessage> findTopBySenderIdOrderByIdDesc(Long senderId);
    List<ChatMessage> findTop50ByChannelAndGuildIdIsNullOrderByIdDesc(String channel);

    List<ChatMessage> findTop50ByChannelAndGuildIdIsNullAndIdGreaterThanOrderByIdAsc(String channel, Long afterId);

    List<ChatMessage> findTop50ByChannelAndGuildIdOrderByIdDesc(String channel, Long guildId);

    List<ChatMessage> findTop50ByChannelAndGuildIdAndIdGreaterThanOrderByIdAsc(String channel, Long guildId, Long afterId);

    @Modifying
    @Query("DELETE FROM ChatMessage c WHERE c.createdAt < :cutoff")
    int deleteOlderThan(@Param("cutoff") Instant cutoff);

    @Query("SELECT COALESCE(MAX(c.id), 0) FROM ChatMessage c WHERE c.channel = 'WORLD' AND c.guildId IS NULL")
    long latestWorldId();

    @Query("SELECT COALESCE(MAX(c.id), 0) FROM ChatMessage c WHERE c.channel = 'GUILD' AND c.guildId = :guildId")
    long latestGuildId(@Param("guildId") Long guildId);

    @Query("SELECT COUNT(c) FROM ChatMessage c WHERE c.channel = 'PRIVATE' AND c.receiverId = :me AND c.hiddenByReceiver IS NULL AND (c.seen IS NULL OR c.seen = FALSE)")
    long countUnreadPrivate(@Param("me") Long me);

    void deleteBySenderId(Long senderId);

    void deleteByReceiverId(Long receiverId);

    String VISIBLE = "((c.senderId = :me AND c.hiddenBySender IS NULL) OR (c.receiverId = :me AND c.hiddenByReceiver IS NULL))";

    /** Mọi tin riêng một người còn thấy, mới nhất trước. */
    @Query("SELECT c FROM ChatMessage c WHERE c.channel = 'PRIVATE' AND " + VISIBLE + " ORDER BY c.id DESC")
    List<ChatMessage> findPrivateOf(@Param("me") Long me);

    @Query("SELECT c FROM ChatMessage c WHERE c.channel = 'PRIVATE' AND " + VISIBLE + " AND (c.senderId = :peer OR c.receiverId = :peer) ORDER BY c.id DESC")
    List<ChatMessage> findPrivateWith(@Param("me") Long me, @Param("peer") Long peer, org.springframework.data.domain.Pageable page);

    /** TAB_GlobleValue[65]: giữ 50 tin mỗi cuộc trò chuyện. */
    default List<ChatMessage> findTop50Private(Long me, Long peer) { return findPrivateWith(me, peer, org.springframework.data.domain.PageRequest.of(0, 50)); }

    @Modifying(clearAutomatically = true)
    @Query("UPDATE ChatMessage c SET c.hiddenBySender = TRUE WHERE c.channel = 'PRIVATE' AND c.senderId = :me AND c.receiverId = :peer")
    void hideSent(@Param("me") Long me, @Param("peer") Long peer);

    @Modifying(clearAutomatically = true)
    @Query("UPDATE ChatMessage c SET c.hiddenByReceiver = TRUE WHERE c.channel = 'PRIVATE' AND c.receiverId = :me AND c.senderId = :peer")
    void hideReceived(@Param("me") Long me, @Param("peer") Long peer);
}
