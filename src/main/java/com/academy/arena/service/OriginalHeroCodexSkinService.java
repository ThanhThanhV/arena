package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexClaimResultDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexEntryDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexOverviewDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalHeroSkinsDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalSkinOptionDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Đồ Giám (Codex) & Skin (TAB_Shero / models[]) canonical theo originalHeroId & modelId APK.
 * Hoàn toàn tách khỏi CodexService / SkinService prototype.
 */
@Service
public class OriginalHeroCodexSkinService {

    public static final long ALTERNATE_SKIN_GEM_COST = 500L;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository instanceRepo;
    private final OriginalHeroCatalog heroCatalog;

    public OriginalHeroCodexSkinService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository instanceRepo,
            OriginalHeroCatalog heroCatalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.instanceRepo = instanceRepo;
        this.heroCatalog = heroCatalog;
    }

    // ------------------------------------------------------------------ Đồ Giám (Codex)

    @Transactional
    public OriginalCodexOverviewDto getCodex() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        Set<Long> claimed = parseLongSet(p.getOriginalCodexClaimedIds());
        Set<Long> owned = instanceRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .map(OriginalHeroInstance::getOriginalHeroId)
                .collect(Collectors.toSet());

        List<OriginalCodexEntryDto> entries = new ArrayList<>();
        int unlockedCount = 0;
        int claimedCount = 0;
        long claimableGems = 0L;

        for (JsonNode hero : heroCatalog.getAllHeroes()) {
            if (!hero.path("playable").asBoolean(true)) continue;
            long id = hero.path("id").asLong();
            int star = hero.path("initialStar").asInt(1);
            boolean isClaimed = claimed.contains(id);
            boolean isUnlocked = isClaimed || owned.contains(id);
            long reward = rewardGemsForStar(star);
            if (isUnlocked) unlockedCount++;
            if (isClaimed) claimedCount++;
            if (isUnlocked && !isClaimed) claimableGems += reward;

            int skinCount = 0;
            for (JsonNode m : hero.path("models")) {
                if (m.path("available").asBoolean(false)) skinCount++;
            }
            entries.add(new OriginalCodexEntryDto(
                    id,
                    hero.path("name").asText(),
                    hero.path("originalName").asText(),
                    hero.path("race").asInt(),
                    hero.path("raceName").asText(),
                    hero.path("type").asInt(),
                    hero.path("typeName").asText(),
                    star,
                    hero.path("modelId").asText(""),
                    skinCount,
                    isUnlocked,
                    isClaimed,
                    reward
            ));
        }

        return new OriginalCodexOverviewDto(entries.size(), unlockedCount, claimedCount, claimableGems, entries);
    }

    @Transactional
    public OriginalCodexClaimResultDto claimCodex(long originalHeroId) {
        JsonNode hero = lookupHeroOr404(originalHeroId);
        if (!hero.path("playable").asBoolean(true)) {
            throw new IllegalStateException("Mục này không phải tướng có thể nhận thưởng Đồ Giám.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();

        Set<Long> claimed = parseLongSet(p.getOriginalCodexClaimedIds());
        if (claimed.contains(originalHeroId)) {
            throw new IllegalStateException("Bạn đã nhận thưởng Đồ Giám của tướng này rồi.");
        }
        if (!instanceRepo.existsByPlayerIdAndOriginalHeroId(p.getId(), originalHeroId)) {
            throw new IllegalStateException("Bạn chưa sở hữu tướng này để nhận thưởng Đồ Giám.");
        }

        long reward = rewardGemsForStar(hero.path("initialStar").asInt(1));
        claimed.add(originalHeroId);
        p.setOriginalCodexClaimedIds(serializeLongSet(claimed));
        p.setGems(p.getGems() + reward);
        playerRepo.save(p);

        return new OriginalCodexClaimResultDto(originalHeroId, displayName(hero), reward, p.getGems());
    }

    // ------------------------------------------------------------------ Skin (models[] APK)

    @Transactional
    public OriginalHeroSkinsDto getSkins(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance inst = ownedInstanceOr404(p.getId(), instanceId);
        return toSkinsDto(p, inst);
    }

    @Transactional
    public OriginalHeroSkinsDto unlockSkin(long instanceId, String modelId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
        OriginalHeroInstance inst = ownedInstanceOr404(p.getId(), instanceId);
        JsonNode hero = heroCatalog.getHero(inst.getOriginalHeroId());
        String defaultModel = hero.path("modelId").asText("");
        JsonNode modelNode = findModelOrThrow(hero, modelId);
        if (!modelNode.path("available").asBoolean(false)) {
            throw new IllegalStateException("Skin này chưa có đầy đủ tài nguyên Spine để mở khóa.");
        }
        if (defaultModel.equals(modelId)) {
            throw new IllegalStateException("Ngoại hình mặc định đã được sở hữu sẵn.");
        }

        Set<String> owned = parseStringSet(p.getOriginalOwnedModelIds());
        if (owned.contains(modelId)) {
            throw new IllegalStateException("Bạn đã sở hữu skin này rồi.");
        }
        if (p.getGems() < ALTERNATE_SKIN_GEM_COST) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + ALTERNATE_SKIN_GEM_COST + ").");
        }
        p.setGems(p.getGems() - ALTERNATE_SKIN_GEM_COST);
        owned.add(modelId);
        p.setOriginalOwnedModelIds(serializeStringSet(owned));
        playerRepo.save(p);

        return toSkinsDto(p, inst);
    }

    @Transactional
    public OriginalHeroSkinsDto equipSkin(long instanceId, String modelId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow();
        OriginalHeroInstance inst = ownedInstanceOr404(p.getId(), instanceId);
        JsonNode hero = heroCatalog.getHero(inst.getOriginalHeroId());
        String defaultModel = hero.path("modelId").asText("");

        if (modelId == null || modelId.isBlank() || defaultModel.equals(modelId.trim())) {
            inst.setSelectedModelId(null);
            instanceRepo.save(inst);
            return toSkinsDto(p, inst);
        }

        String trimmed = modelId.trim();
        JsonNode modelNode = findModelOrThrow(hero, trimmed);
        if (!modelNode.path("available").asBoolean(false)) {
            throw new IllegalStateException("Skin này chưa có tài nguyên Spine hợp lệ.");
        }
        Set<String> owned = parseStringSet(p.getOriginalOwnedModelIds());
        if (!owned.contains(trimmed)) {
            throw new IllegalStateException("Hãy mở khóa skin trước khi trang bị.");
        }
        inst.setSelectedModelId(trimmed);
        instanceRepo.save(inst);
        return toSkinsDto(p, inst);
    }

    private OriginalHeroSkinsDto toSkinsDto(PlayerProfile p, OriginalHeroInstance inst) {
        JsonNode hero = heroCatalog.getHero(inst.getOriginalHeroId());
        String defaultModel = hero.path("modelId").asText("");
        String equipped = inst.getSelectedModelId() != null && !inst.getSelectedModelId().isBlank()
                ? inst.getSelectedModelId()
                : defaultModel;
        Set<String> ownedSet = parseStringSet(p.getOriginalOwnedModelIds());

        List<OriginalSkinOptionDto> skins = new ArrayList<>();
        for (JsonNode m : hero.path("models")) {
            String mid = m.path("id").asText("");
            boolean isDefault = defaultModel.equals(mid);
            boolean available = m.path("available").asBoolean(false);
            boolean owned = isDefault || ownedSet.contains(mid);
            skins.add(new OriginalSkinOptionDto(
                    mid,
                    isDefault,
                    available,
                    owned,
                    equipped.equals(mid),
                    isDefault ? 0L : ALTERNATE_SKIN_GEM_COST
            ));
        }

        return new OriginalHeroSkinsDto(
                inst.getId(),
                inst.getOriginalHeroId(),
                displayName(hero),
                defaultModel,
                equipped,
                p.getGems(),
                skins
        );
    }

    private OriginalHeroInstance ownedInstanceOr404(long playerId, long instanceId) {
        return instanceRepo.findByIdAndPlayerId(instanceId, playerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy bản thể tướng gốc."));
    }

    private JsonNode lookupHeroOr404(long originalHeroId) {
        try {
            return heroCatalog.getHero(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, ex.getMessage());
        }
    }

    private static JsonNode findModelOrThrow(JsonNode hero, String modelId) {
        for (JsonNode m : hero.path("models")) {
            if (m.path("id").asText("").equals(modelId)) {
                return m;
            }
        }
        throw new IllegalArgumentException("Model/Skin không thuộc tướng này: " + modelId);
    }

    private static String displayName(JsonNode hero) {
        String orig = hero.path("originalName").asText("");
        return !orig.isBlank() ? orig : hero.path("name").asText("");
    }

    public static long rewardGemsForStar(int initialStar) {
        if (initialStar >= 5) return 200L;
        if (initialStar == 4) return 100L;
        return 50L;
    }

    private static Set<Long> parseLongSet(String raw) {
        if (raw == null || raw.isBlank()) return new LinkedHashSet<>();
        Set<Long> out = new LinkedHashSet<>();
        for (String s : raw.split(",")) {
            String t = s.trim();
            if (!t.isEmpty()) {
                try { out.add(Long.parseLong(t)); } catch (NumberFormatException ignored) { }
            }
        }
        return out;
    }

    private static String serializeLongSet(Set<Long> ids) {
        return ids.stream().map(String::valueOf).collect(Collectors.joining(","));
    }

    private static Set<String> parseStringSet(String raw) {
        if (raw == null || raw.isBlank()) return new LinkedHashSet<>();
        return Arrays.stream(raw.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .collect(Collectors.toCollection(LinkedHashSet::new));
    }

    private static String serializeStringSet(Set<String> items) {
        return String.join(",", items);
    }
}
