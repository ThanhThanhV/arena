package com.academy.arena.controller;

import com.academy.arena.dto.AuthLoginRequest;
import com.academy.arena.dto.AuthRegisterRequest;
import com.academy.arena.dto.AuthSessionDto;
import com.academy.arena.dto.AuthStatusDto;
import com.academy.arena.service.AuthService;
import com.academy.arena.service.LoginTokenService;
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
    private final LoginTokenService loginTokens;

    public AuthApiController(AuthService authService, LoginTokenService loginTokens) {
        this.authService = authService;
        this.loginTokens = loginTokens;
    }

    @GetMapping("/me")
    public AuthStatusDto getMe() {
        return authService.getStatus();
    }

    /** Màn đăng nhập hỏi phiên hiện tại; khác /me ở chỗ không tạo hồ sơ Khách. */
    @GetMapping("/session")
    public AuthSessionDto getSession() {
        return authService.getSession();
    }

    public record LoginTokenDto(String token) { }

    /** Cấp mã ghi nhớ đăng nhập cho thiết bị này. */
    @PostMapping("/token")
    public LoginTokenDto issueLoginToken() {
        return new LoginTokenDto(authService.issueLoginToken());
    }

    @PostMapping("/token/login")
    public AuthStatusDto loginWithToken(@RequestBody LoginTokenDto req, HttpServletRequest request, HttpServletResponse response) {
        return authService.loginWithToken(req.token(), request, response);
    }

    /** Quên thiết bị này. Chỉ cần đúng mã, không cần đang đăng nhập. */
    @PostMapping("/token/revoke")
    public void revokeLoginToken(@RequestBody LoginTokenDto req) {
        loginTokens.revoke(req.token());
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
