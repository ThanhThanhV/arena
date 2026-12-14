package com.academy.arena.repository;

import com.academy.arena.domain.entity.ChatMessage;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;

public interface ChatMessageRepository extends JpaRepository<ChatMessage, Long> {
    List<ChatMessage> findTop50ByChannelAndGuildIdIsNullOrderByIdDesc(String channel);

    List<ChatMessage> findTop50ByChannelAndGuildIdIsNullAndIdGreaterThanOrderByIdDesc(String channel, Long afterId);

    List<ChatMessage> findTop50ByChannelAndGuildIdOrderByIdDesc(String channel, Long guildId);

    List<ChatMessage> findTop50ByChannelAndGuildIdAndIdGreaterThanOrderByIdDesc(String channel, Long guildId, Long afterId);

    @Modifying
    @Query("DELETE FROM ChatMessage c WHERE c.createdAt < :cutoff")
    int deleteOlderThan(@Param("cutoff") Instant cutoff);
}
