package com.academy.arena.service;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.UserAccount;
import com.academy.arena.dto.AuthSessionDto;
import com.academy.arena.dto.AuthStatusDto;
import com.academy.arena.repository.UserAccountRepository;
import com.academy.arena.security.AccountPrincipal;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.context.HttpSessionSecurityContextRepository;
import org.springframework.security.web.context.SecurityContextRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;
import java.util.regex.Pattern;

@Service
public class AuthService {

    private static final Pattern USERNAME_PATTERN = Pattern.compile("^[a-zA-Z0-9_]{3,24}$");
    private static final int MAX_BCRYPT_PASSWORD_BYTES = 72;

    private final UserAccountRepository accountRepo;
    private final PlayerBootstrapService bootstrapService;
    private final PasswordEncoder passwordEncoder;
    private final LoginTokenService loginTokens;
    private final SecurityContextRepository securityContextRepo = new HttpSessionSecurityContextRepository();

    public AuthService(UserAccountRepository accountRepo,
                       PlayerBootstrapService bootstrapService,
                       PasswordEncoder passwordEncoder,
                       LoginTokenService loginTokens) {
        this.accountRepo = accountRepo;
        this.bootstrapService = bootstrapService;
        this.passwordEncoder = passwordEncoder;
        this.loginTokens = loginTokens;
    }

    /** Phiên hiện tại là ai, KHÔNG tạo hồ sơ Khách: màn đăng nhập hỏi trước khi người chơi chọn cách vào game. */
    @Transactional(readOnly = true)
    public AuthSessionDto getSession() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal principal) {
            return new AuthSessionDto(true, principal.username(), false);
        }
        return new AuthSessionDto(false, null, bootstrapService.resolveCurrentPlayerId() != null);
    }

    /** Cấp mã ghi nhớ cho thiết bị đang đăng nhập. */
    @Transactional
    public String issueLoginToken() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated() || !(auth.getPrincipal() instanceof AccountPrincipal principal)) {
            throw new IllegalStateException("Hãy đăng nhập trước khi ghi nhớ tài khoản.");
        }
        return loginTokens.issue(principal.accountId());
    }

    @Transactional
    public AuthStatusDto loginWithToken(String token, HttpServletRequest request, HttpServletResponse response) {
        UserAccount account = loginTokens.redeem(token)
                .flatMap(accountRepo::findById)
                .orElseThrow(() -> new IllegalArgumentException("Phiên ghi nhớ đã hết hạn, bạn hãy đăng nhập lại."));
        persistSessionAuth(account, request, response);
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        return new AuthStatusDto(true, account.getUsername(), profile.getUsername(), profile.getId(), false);
    }

    @Transactional
    public AuthStatusDto getStatus() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        if (auth != null && auth.isAuthenticated() && auth.getPrincipal() instanceof AccountPrincipal principal) {
            return new AuthStatusDto(true, principal.username(), profile.getUsername(), profile.getId(), false);
        }
        return new AuthStatusDto(false, null, profile.getUsername(), profile.getId(), true);
    }

    @Transactional
    public AuthStatusDto register(String username, String password, String displayName, Boolean keepGuestProgress,
                                  HttpServletRequest request, HttpServletResponse response) {
        String cleanUser = username == null ? "" : username.trim();
        if (!USERNAME_PATTERN.matcher(cleanUser).matches()) {
            throw new IllegalArgumentException("Tên đăng nhập phải dài 3–24 ký tự (chữ cái, số hoặc dấu gạch dưới _).");
        }
        if (password == null || password.length() < 6 || password.length() > 72) {
            throw new IllegalArgumentException("Mật khẩu phải từ 6 đến 72 ký tự.");
        }
        if (password.getBytes(StandardCharsets.UTF_8).length > MAX_BCRYPT_PASSWORD_BYTES) {
            throw new IllegalArgumentException("Mật khẩu không được vượt quá 72 byte UTF-8 khi sử dụng mã hóa BCrypt.");
        }
        if (accountRepo.findByUsernameIgnoreCase(cleanUser).isPresent()) {
            throw new IllegalStateException("Tên đăng nhập \"" + cleanUser + "\" đã được sử dụng.");
        }

        String profileName = (displayName == null || displayName.isBlank()) ? cleanUser : displayName.trim();
        HttpSession existingSession = request.getSession(false);
        PlayerProfile createdProfile = bootstrapService.claimOrCreateProfileForRegistration(
                profileName, Boolean.TRUE.equals(keepGuestProgress), existingSession
        );

        UserAccount account = new UserAccount();
        account.setUsername(cleanUser);
        account.setPasswordHash(passwordEncoder.encode(password));
        account.setPlayerId(createdProfile.getId());
        account.setCreatedAt(Instant.now());
        account = accountRepo.saveAndFlush(account);

        persistSessionAuth(account, request, response);
        return new AuthStatusDto(true, account.getUsername(), createdProfile.getUsername(), createdProfile.getId(), false);
    }

    @Transactional
    public AuthStatusDto login(String username, String password,
                               HttpServletRequest request, HttpServletResponse response) {
        String cleanUser = username == null ? "" : username.trim();
        if (cleanUser.isEmpty() || password == null || password.isEmpty()) {
            throw new IllegalArgumentException("Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.");
        }

        UserAccount account = accountRepo.findByUsernameIgnoreCase(cleanUser)
                .orElseThrow(() -> new IllegalArgumentException("Sai tên đăng nhập hoặc mật khẩu."));
        if (!passwordEncoder.matches(password, account.getPasswordHash())) {
            throw new IllegalArgumentException("Sai tên đăng nhập hoặc mật khẩu.");
        }

        persistSessionAuth(account, request, response);
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        return new AuthStatusDto(true, account.getUsername(), profile.getUsername(), profile.getId(), false);
    }

    @Transactional
    public AuthStatusDto logout(HttpServletRequest request, HttpServletResponse response) {
        SecurityContext empty = SecurityContextHolder.createEmptyContext();
        SecurityContextHolder.setContext(empty);
        securityContextRepo.saveContext(empty, request, response);
        HttpSession session = request.getSession(false);
        if (session != null) {
            session.invalidate();
        }
        PlayerProfile guestProfile = bootstrapService.getOrCreateDefaultPlayer();
        return new AuthStatusDto(false, null, guestProfile.getUsername(), guestProfile.getId(), true);
    }

    @Transactional
    public AuthStatusDto changePassword(String currentPassword, String newPassword) {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated() || !(auth.getPrincipal() instanceof AccountPrincipal principal)) {
            throw new IllegalStateException("Bạn đang dùng tài khoản Khách. Hãy đăng ký tài khoản trước khi đổi mật khẩu.");
        }
        if (currentPassword == null || currentPassword.isEmpty()) {
            throw new IllegalArgumentException("Vui lòng nhập mật khẩu hiện tại.");
        }
        if (newPassword == null || newPassword.length() < 6 || newPassword.length() > 72) {
            throw new IllegalArgumentException("Mật khẩu mới phải từ 6 đến 72 ký tự.");
        }
        if (newPassword.getBytes(StandardCharsets.UTF_8).length > MAX_BCRYPT_PASSWORD_BYTES) {
            throw new IllegalArgumentException("Mật khẩu không được vượt quá 72 byte UTF-8.");
        }
        UserAccount account = accountRepo.findById(principal.accountId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy tài khoản."));
        if (!passwordEncoder.matches(currentPassword, account.getPasswordHash())) {
            throw new IllegalArgumentException("Mật khẩu hiện tại không chính xác.");
        }
        account.setPasswordHash(passwordEncoder.encode(newPassword));
        accountRepo.save(account);
        loginTokens.revokeAll(account.getId()); // đổi mật khẩu thì mọi thiết bị đang ghi nhớ phải đăng nhập lại
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        return new AuthStatusDto(true, account.getUsername(), profile.getUsername(), profile.getId(), false);
    }

    private void persistSessionAuth(UserAccount account, HttpServletRequest request, HttpServletResponse response) {
        HttpSession session = request.getSession(true);
        session.removeAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR);
        request.changeSessionId();
        AccountPrincipal principal = new AccountPrincipal(account.getId(), account.getPlayerId(), account.getUsername());
        UsernamePasswordAuthenticationToken auth = new UsernamePasswordAuthenticationToken(
                principal,
                null,
                List.of(new SimpleGrantedAuthority("ROLE_PLAYER"))
        );
        SecurityContext context = SecurityContextHolder.createEmptyContext();
        context.setAuthentication(auth);
        SecurityContextHolder.setContext(context);
        securityContextRepo.saveContext(context, request, response);
    }
}
