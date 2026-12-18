package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalGuildExtraState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalGuildExtraStateRepository extends JpaRepository<OriginalGuildExtraState, Long> {
    Optional<OriginalGuildExtraState> findByGuildId(Long guildId);
    void deleteByGuildId(Long guildId);
}
