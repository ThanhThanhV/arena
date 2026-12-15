package com.academy.arena.repository;

import com.academy.arena.domain.entity.Guild;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;

import java.util.List;
import java.util.Optional;

public interface GuildRepository extends JpaRepository<Guild, Long> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT g FROM Guild g WHERE g.id = :id")
    Optional<Guild> findByIdForUpdate(@Param("id") Long id);

    Optional<Guild> findByNameIgnoreCase(String name);

    List<Guild> findAllByOrderByLevelDescExpDescIdAsc();
}
