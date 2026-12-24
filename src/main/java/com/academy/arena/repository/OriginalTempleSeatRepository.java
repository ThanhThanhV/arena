package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalTempleSeat;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface OriginalTempleSeatRepository extends JpaRepository<OriginalTempleSeat, Integer> {
    List<OriginalTempleSeat> findByHolderId(Long holderId);

    /** Tài khoản bị xóa thì trả thần vị về thủ vệ, giữ số lần tiến hóa. */
    @Modifying
    @Query("UPDATE OriginalTempleSeat s SET s.holderId = NULL WHERE s.holderId = :playerId")
    void releaseHolder(@Param("playerId") Long playerId);
}
