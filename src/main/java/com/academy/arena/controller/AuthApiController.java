package com.academy.arena.controller;

import com.academy.arena.dto.AuthLoginRequest;
import com.academy.arena.dto.AuthRegisterRequest;
import com.academy.arena.dto.AuthStatusDto;
import com.academy.arena.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/auth")
public class AuthApiController {

    private final AuthService authService;

    public AuthApiController(AuthService authService) {
        this.authService = authService;
    }

    @GetMapping("/me")
    public AuthStatusDto getMe() {
        return authService.getStatus();
    }

    @PostMapping("/register")
    public AuthStatusDto register(@RequestBody AuthRegisterRequest req,
                                  HttpServletRequest request,
                                  HttpServletResponse response) {
        if (req == null) {
            throw new IllegalArgumentException("Thiếu thông tin đăng ký tài khoản.");
        }
        return authService.register(req.username(), req.password(), req.displayName(), req.keepGuestProgress(), request, response);
    }

    @PostMapping("/login")
    public AuthStatusDto login(@RequestBody AuthLoginRequest req,
                               HttpServletRequest request,
                               HttpServletResponse response) {
        if (req == null) {
            throw new IllegalArgumentException("Thiếu thông tin đăng nhập.");
        }
        return authService.login(req.username(), req.password(), request, response);
    }

    @PostMapping("/logout")
    public AuthStatusDto logout(HttpServletRequest request, HttpServletResponse response) {
        return authService.logout(request, response);
    }

    public record ChangePasswordRequest(String currentPassword, String newPassword) { }

    @PostMapping("/change-password")
    public AuthStatusDto changePassword(@RequestBody ChangePasswordRequest req) {
        if (req == null) {
            throw new IllegalArgumentException("Thiếu thông tin đổi mật khẩu.");
        }
        return authService.changePassword(req.currentPassword(), req.newPassword());
    }
}
