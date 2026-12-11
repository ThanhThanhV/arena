package com.academy.arena.repository;

import com.academy.arena.domain.entity.PlayerProfile;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

public interface PlayerProfileRepository extends JpaRepository<PlayerProfile, Long> {
    Optional<PlayerProfile> findFirstByOrderByIdAsc();

    @Query("SELECT p FROM PlayerProfile p WHERE p.id NOT IN (SELECT u.playerId FROM UserAccount u) ORDER BY p.id ASC")
    List<PlayerProfile> findGuestProfilesOrderByIdAsc();

    @Query("SELECT p FROM PlayerProfile p WHERE p.id NOT IN (SELECT u.playerId FROM UserAccount u) AND p.lastAfkClaimAt < :cutoff")
    List<PlayerProfile> findStaleGuestProfiles(@Param("cutoff") Instant cutoff);
}
