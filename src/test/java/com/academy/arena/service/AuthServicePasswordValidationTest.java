package com.academy.arena.service;

import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

import java.nio.charset.StandardCharsets;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class AuthServicePasswordValidationTest {

    @Test
    void registerRejectsPasswordOverBcryptUtf8ByteLimit() {
        // 25 Vietnamese characters fit the existing 72-character limit,
        // but require 75 UTF-8 bytes and exceed BCrypt's 72-byte input limit.
        String password = "ấ".repeat(25);
        assertEquals(25, password.length());
        assertEquals(75, password.getBytes(StandardCharsets.UTF_8).length);

        AuthService service = new AuthService(null, null, new BCryptPasswordEncoder());

        assertThrows(IllegalArgumentException.class, () ->
                service.register("utf8_password_user", password, null, false, null, null));
    }

    @Test
    void registerAcceptsPasswordAtBcryptUtf8ByteLimit() {
        String password = "a".repeat(72);
        assertEquals(72, password.getBytes(StandardCharsets.UTF_8).length);

        AuthService service = new AuthService(null, null, new BCryptPasswordEncoder());

        // Validation passes; execution reaches the account lookup, where this
        // isolated test intentionally has no repository configured.
        assertThrows(NullPointerException.class, () ->
                service.register("utf8_password_user", password, null, false, null, null));
    }
}
