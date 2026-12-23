package com.academy.arena.repository;

import com.academy.arena.domain.entity.AccountLoginToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

public interface AccountLoginTokenRepository extends JpaRepository<AccountLoginToken, Long> {
    Optional<AccountLoginToken> findByTokenHash(String tokenHash);

    List<AccountLoginToken> findByAccountIdOrderByLastUsedAtDescIdDesc(Long accountId);

    void deleteByTokenHash(String tokenHash);

    void deleteByAccountId(Long accountId);

    void deleteByAccountIdAndExpiresAtBefore(Long accountId, Instant cutoff);
}
