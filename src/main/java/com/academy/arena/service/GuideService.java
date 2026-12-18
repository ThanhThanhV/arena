package com.academy.arena.service;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Pattern;

@Service
public class GuideService {

    private static final Pattern KEY_PATTERN = Pattern.compile("^[a-z0-9_-]{1,40}$");

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final boolean serverGuideEnabled;

    public GuideService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            @Value("${academy.guide.enabled:true}") boolean serverGuideEnabled) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.serverGuideEnabled = serverGuideEnabled;
    }

    public record GuideStateDto(
            boolean serverEnabled,
            boolean playerEnabled,
            boolean effectiveEnabled,
            List<String> completedFeatures
    ) { }

    @Transactional(readOnly = true)
    public GuideStateDto getState() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        return toDto(p);
    }

    @Transactional
    public GuideStateDto setPlayerEnabled(boolean enabled) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        p.setGuideEnabled(enabled);
        playerRepo.save(p);
        return toDto(p);
    }

    @Transactional
    public GuideStateDto markCompleted(String rawKey) {
        String key = normalizeKey(rawKey);
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        Set<String> set = parseCsv(p.getCompletedGuidesCsv());
        if (set.add(key)) {
            p.setCompletedGuidesCsv(String.join(",", set));
            playerRepo.save(p);
        }
        return toDto(p);
    }

    @Transactional
    public GuideStateDto resetCompleted() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId()).orElseThrow();
        p.setCompletedGuidesCsv(null);
        playerRepo.save(p);
        return toDto(p);
    }

    private GuideStateDto toDto(PlayerProfile p) {
        boolean playerEnabled = p.isGuideEnabled();
        List<String> done = List.copyOf(parseCsv(p.getCompletedGuidesCsv()));
        return new GuideStateDto(serverGuideEnabled, playerEnabled, serverGuideEnabled && playerEnabled, done);
    }

    private static String normalizeKey(String raw) {
        String k = raw == null ? "" : raw.trim().toLowerCase(Locale.ROOT);
        if (!KEY_PATTERN.matcher(k).matches()) {
            throw new IllegalArgumentException("Mã hướng dẫn không hợp lệ: " + raw);
        }
        return k;
    }

    private static Set<String> parseCsv(String csv) {
        Set<String> set = new LinkedHashSet<>();
        if (csv == null || csv.isBlank()) return set;
        Arrays.stream(csv.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty() && KEY_PATTERN.matcher(s).matches())
                .forEach(set::add);
        return set;
    }
}
