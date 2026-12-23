package com.academy.arena.service;

import com.academy.arena.domain.entity.AccountLoginToken;
import com.academy.arena.repository.AccountLoginTokenRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.List;
import java.util.Optional;

/** Cấp, kiểm tra và thu hồi mã "ghi nhớ đăng nhập". Mã hết hạn nếu không dùng tới trong thời gian cấu hình. */
@Service
public class LoginTokenService {

    /** Mỗi tài khoản nhớ tối đa từng này thiết bị; thêm nữa thì bỏ thiết bị lâu không dùng nhất. */
    static final int MAX_DEVICES = 10;
    private static final int TOKEN_BYTES = 32;

    private final AccountLoginTokenRepository tokens;
    private final Duration lifetime;
    private final SecureRandom random = new SecureRandom();

    public LoginTokenService(AccountLoginTokenRepository tokens,
                             @Value("${academy.auth.remember-for:30d}") Duration lifetime) {
        this.tokens = tokens;
        this.lifetime = lifetime;
    }

    @Transactional
    public String issue(Long accountId) {
        Instant now = Instant.now();
        tokens.deleteByAccountIdAndExpiresAtBefore(accountId, now);
        List<AccountLoginToken> devices = tokens.findByAccountIdOrderByLastUsedAtDescIdDesc(accountId);
        if (devices.size() >= MAX_DEVICES) {
            tokens.deleteAll(devices.subList(MAX_DEVICES - 1, devices.size()));
        }
        byte[] raw = new byte[TOKEN_BYTES];
        random.nextBytes(raw);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(raw);
        tokens.save(new AccountLoginToken(accountId, hash(token), now, now.plus(lifetime)));
        return token;
    }

    /** @return id tài khoản nếu mã còn dùng được (đồng thời gia hạn mã). */
    @Transactional
    public Optional<Long> redeem(String token) {
        if (token == null || token.isBlank()) {
            return Optional.empty();
        }
        Instant now = Instant.now();
        return tokens.findByTokenHash(hash(token))
                .filter(t -> t.getExpiresAt().isAfter(now))
                .map(t -> {
                    t.renew(now, now.plus(lifetime));
                    return t.getAccountId();
                });
    }

    @Transactional
    public void revoke(String token) {
        if (token != null && !token.isBlank()) {
            tokens.deleteByTokenHash(hash(token));
        }
    }

    @Transactional
    public void revokeAll(Long accountId) {
        tokens.deleteByAccountId(accountId);
    }

    private static String hash(String token) {
        try {
            return HexFormat.of().formatHex(
                    MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("Máy chủ thiếu thuật toán SHA-256.", e);
        }
    }
}
