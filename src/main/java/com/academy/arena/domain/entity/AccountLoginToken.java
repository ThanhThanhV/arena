package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

import java.time.Instant;

/**
 * Mã "ghi nhớ đăng nhập" của một thiết bị. Client giữ mã gốc trong localStorage, server chỉ giữ bản băm SHA-256:
 * lộ bảng này cũng không đăng nhập được.
 */
@Entity
@Table(name = "account_login_tokens", indexes = @Index(name = "idx_account_login_tokens_account", columnList = "account_id"))
public class AccountLoginToken {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "account_id", nullable = false)
    private Long accountId;

    @Column(name = "token_hash", nullable = false, unique = true, length = 64)
    private String tokenHash;

    @Column(name = "last_used_at", nullable = false)
    private Instant lastUsedAt;

    @Column(name = "expires_at", nullable = false)
    private Instant expiresAt;

    protected AccountLoginToken() {
    }

    public AccountLoginToken(Long accountId, String tokenHash, Instant now, Instant expiresAt) {
        this.accountId = accountId;
        this.tokenHash = tokenHash;
        this.lastUsedAt = now;
        this.expiresAt = expiresAt;
    }

    public Long getId() {
        return id;
    }

    public Long getAccountId() {
        return accountId;
    }

    public Instant getExpiresAt() {
        return expiresAt;
    }

    public void renew(Instant now, Instant newExpiresAt) {
        this.lastUsedAt = now;
        this.expiresAt = newExpiresAt;
    }
}
