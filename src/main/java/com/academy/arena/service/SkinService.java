package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Skin tướng (bản gốc: nút "Skin" góc trên-phải chi tiết tướng). Bản DEMO để thử cơ chế: mua bằng Kim Cương,
 * sở hữu theo tài khoản (mọi bản thể cùng tướng đều mặc được), mặc/tháo từng bản thể.
 * Skin mẫu chưa có ảnh riêng: dùng bộ lọc màu CSS trên ảnh gốc. Khi có ảnh thật: điền assetKey (ảnh trong assets-manifest.json).
 * Chưa cộng chỉ số và chưa đổi hình trong trận (trận dùng ảnh mẫu tướng).
 */
@Service
public class SkinService {

    public record SkinDef(String code, String heroCode, String name, String description,
                          String assetKey, String cssFilter, long gemCost) {
    }

    public record SkinDto(String code, String name, String description, String cssFilter, String assetKey,
                          long gemCost, boolean owned, boolean equipped) {
    }

    public record HeroSkinsDto(Long heroId, String heroCode, String heroName, String equippedCode, List<SkinDto> skins) {
    }

    private static final List<SkinDef> SKINS = List.of(
            new SkinDef("SKIN_LYRA_NEBULA", "MAG_LYRA", "Tinh Vân Huyền Ảo (mẫu)",
                    "Skin mẫu để thử cơ chế — đổi tông màu ảnh. Ảnh thật sẽ bổ sung sau.",
                    null, "hue-rotate(150deg) saturate(1.3)", 500L),
            new SkinDef("SKIN_KAEL_CRIMSON", "SCI_KAEL", "Lõi Đỏ Thẫm (mẫu)",
                    "Skin mẫu để thử cơ chế — đổi tông màu ảnh. Ảnh thật sẽ bổ sung sau.",
                    null, "hue-rotate(180deg) saturate(1.4) brightness(1.05)", 500L)
    );
    private static final Map<String, SkinDef> BY_CODE = SKINS.stream()
            .collect(Collectors.toMap(SkinDef::code, Function.identity()));

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final GameCatalog catalog;

    public SkinService(PlayerBootstrapService bootstrapService, PlayerProfileRepository playerRepo,
                       HeroInstanceRepository heroRepo, GameCatalog catalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
    }

    // ---- tra cứu tĩnh cho HeroService
    public static String assetKeyFor(String skinCode, String defaultKey) {
        SkinDef s = skinCode == null ? null : BY_CODE.get(skinCode);
        return s != null && s.assetKey() != null ? s.assetKey() : defaultKey;
    }

    public static String nameOf(String skinCode) {
        SkinDef s = skinCode == null ? null : BY_CODE.get(skinCode);
        return s == null ? null : s.name();
    }

    public static String filterOf(String skinCode) {
        SkinDef s = skinCode == null ? null : BY_CODE.get(skinCode);
        return s == null ? null : s.cssFilter();
    }

    @Transactional
    public HeroSkinsDto list(Long heroId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        return toDto(p, ownHero(p, heroId));
    }

    @Transactional
    public HeroSkinsDto buy(Long heroId, String skinCode) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p = playerRepo.findByIdForUpdate(p.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance h = ownHero(p, heroId);
        SkinDef s = skinFor(h, skinCode);
        Set<String> owned = owned(p);
        if (owned.contains(s.code())) {
            throw new IllegalStateException("Bạn đã sở hữu skin này.");
        }
        if (p.getGems() < s.gemCost()) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + s.gemCost() + "💎).");
        }
        p.setGems(p.getGems() - s.gemCost());
        owned.add(s.code());
        p.setOwnedSkins(String.join(",", owned));
        playerRepo.save(p);
        h.setSkinCode(s.code());
        heroRepo.save(h);
        return toDto(p, h);
    }

    /** skinCode = "DEFAULT" để tháo skin. */
    @Transactional
    public HeroSkinsDto equip(Long heroId, String skinCode) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p = playerRepo.findByIdForUpdate(p.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance h = ownHero(p, heroId);
        if ("DEFAULT".equalsIgnoreCase(skinCode)) {
            h.setSkinCode(null);
        } else {
            SkinDef s = skinFor(h, skinCode);
            if (!owned(p).contains(s.code())) {
                throw new IllegalStateException("Chưa sở hữu skin này.");
            }
            h.setSkinCode(s.code());
        }
        heroRepo.save(h);
        return toDto(p, h);
    }

    private HeroInstance ownHero(PlayerProfile p, Long heroId) {
        return heroRepo.findById(heroId)
                .filter(h -> h.getPlayerId().equals(p.getId()))
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng."));
    }

    private static SkinDef skinFor(HeroInstance h, String code) {
        SkinDef s = BY_CODE.get(code);
        if (s == null || !s.heroCode().equals(h.getTemplateCode())) {
            throw new IllegalArgumentException("Skin không thuộc tướng này.");
        }
        return s;
    }

    private static Set<String> owned(PlayerProfile p) {
        String raw = p.getOwnedSkins();
        return raw == null || raw.isBlank() ? new LinkedHashSet<>()
                : Arrays.stream(raw.split(",")).filter(x -> !x.isBlank()).collect(Collectors.toCollection(LinkedHashSet::new));
    }

    private HeroSkinsDto toDto(PlayerProfile p, HeroInstance h) {
        Set<String> owned = owned(p);
        List<SkinDto> list = SKINS.stream()
                .filter(s -> s.heroCode().equals(h.getTemplateCode()))
                .map(s -> new SkinDto(s.code(), s.name(), s.description(), s.cssFilter(), s.assetKey(), s.gemCost(),
                        owned.contains(s.code()), s.code().equals(h.getSkinCode())))
                .toList();
        var t = catalog.getHero(h.getTemplateCode());
        return new HeroSkinsDto(h.getId(), t.code(), t.name(), h.getSkinCode(), list);
    }
}
