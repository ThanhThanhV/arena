package com.academy.arena.repository;

import com.academy.arena.domain.entity.Guild;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface GuildRepository extends JpaRepository<Guild, Long> {
    Optional<Guild> findByNameIgnoreCase(String name);

    List<Guild> findAllByOrderByLevelDescExpDescIdAsc();
}
