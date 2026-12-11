package com.academy.arena.repository;

import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.enums.HeroRole;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface GuildTechRepository extends JpaRepository<GuildTech, Long> {
    List<GuildTech> findByPlayerId(Long playerId);

    Optional<GuildTech> findByPlayerIdAndHeroRole(Long playerId, HeroRole heroRole);

    void deleteByPlayerId(Long playerId);
}
