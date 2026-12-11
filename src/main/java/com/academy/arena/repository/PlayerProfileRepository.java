package com.academy.arena.repository;

import com.academy.arena.domain.entity.PlayerProfile;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface PlayerProfileRepository extends JpaRepository<PlayerProfile, Long> {
    Optional<PlayerProfile> findFirstByOrderByIdAsc();
}
