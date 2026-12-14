package com.academy.arena.repository;

import com.academy.arena.domain.entity.GuildMember;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface GuildMemberRepository extends JpaRepository<GuildMember, Long> {
    Optional<GuildMember> findByPlayerId(Long playerId);

    Optional<GuildMember> findFirstByGuildIdAndPlayerIdNotOrderByIdAsc(Long guildId, Long playerId);

    void deleteByPlayerId(Long playerId);

    /** Nhóm 3 — danh sách thành viên thật của một bang. */
    java.util.List<GuildMember> findByGuildId(Long guildId);
}
