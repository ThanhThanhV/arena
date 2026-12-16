package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroLiberationCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationFireNodeDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationStatusDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.List;

/**
 * GĐ 3.9 — Nghiệp vụ Giải Phóng tướng 13★+ (TAB_HeroLiberation_1.lua).
 *
 * Luồng chuẩn HVBV (UIMyHero / Panel_next):
 * - Tướng dưới 13★: hiển thị trạng thái chưa mở khóa ("Yêu cầu đạt 13★").
 * - Tướng 13★ (Phàm Đỉnh): thắp sáng 4 Hồn Hỏa (bước 1..4) bằng Đá Tiến Bậc (1001) + Xu Linh Hồn (1032),
 *   đủ 4 Hồn Hỏa → Đột Phá Giải Phóng lên 14★ (Linh Nguyệt), mở giới hạn cấp 340.
 * - Tướng 14★ (Linh Nguyệt): tiếp tục thắp sáng 4 Hồn Hỏa 14★ → Đột Phá lên 15★ (Thánh Nhật — tối đa).
 */
@Service
public class OriginalHeroLiberationService {

    private static final int ALL_FIRES_MASK = 0b1111;
    private static final String[] FIRE_NAMES = {
            "Hồn Hỏa · Nhật Vựng",
            "Hồn Hỏa · Nguyệt Ảnh",
            "Hồn Hỏa · Tinh Hải",
            "Hồn Hỏa · Thần Diệm"
    };

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroLiberationCatalog liberationCatalog;
    private final OriginalHeroInstanceProgressionService progressionService;

    public OriginalHeroLiberationService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroLiberationCatalog liberationCatalog,
            OriginalHeroInstanceProgressionService progressionService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.sourceCatalog = sourceCatalog;
        this.liberationCatalog = liberationCatalog;
        this.progressionService = progressionService;
    }

    @Transactional(readOnly = true)
    public LiberationStatusDto getStatus(long heroInstanceId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);
        return buildStatus(player, hero, null);
    }

    @Transactional
    public LiberationStatusDto lightFire(long heroInstanceId, int step) {
        if (step < 1 || step > 4) {
            throw new IllegalArgumentException("Chỉ số Hồn Hỏa hợp lệ từ 1 đến 4.");
        }
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);

        if (hero.getStars() < 13) {
            throw new IllegalStateException("Tướng cần đạt tối thiểu 13★ mới có thể Giải Phóng.");
        }
        if (hero.getStars() >= 15) {
            throw new IllegalStateException("Tướng đã đạt cảnh giới Giải Phóng tối đa (15★ Thánh Nhật).");
        }
        int bit = 1 << (step - 1);
        if ((hero.getLiberationFireMask() & bit) != 0) {
            throw new IllegalStateException(FIRE_NAMES[step - 1] + " đã được thắp sáng.");
        }

        OriginalHeroLiberationCatalog.LiberationStepRow row =
                liberationCatalog.getStep(hero.getOriginalHeroId(), hero.getStars(), step);
        if (player.getBreakthroughStones() < row.stoneCost()) {
            throw new IllegalStateException("Không đủ Đá Tiến Bậc (cần " + row.stoneCost() + ").");
        }
        if (player.getSoulCoins() < row.soulCost()) {
            throw new IllegalStateException("Không đủ Xu Linh Hồn (cần " + row.soulCost() + ").");
        }

        player.setBreakthroughStones(player.getBreakthroughStones() - row.stoneCost());
        player.setSoulCoins(player.getSoulCoins() - row.soulCost());
        hero.setLiberationFireMask(hero.getLiberationFireMask() | bit);

        playerRepo.save(player);
        heroRepo.save(hero);

        return buildStatus(player, hero,
                "Đã thắp sáng " + FIRE_NAMES[step - 1] + "! (" + row.explain() + ")");
    }

    @Transactional
    public LiberationStatusDto breakthrough(long heroInstanceId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);

        if (hero.getStars() < 13) {
            throw new IllegalStateException("Tướng cần đạt tối thiểu 13★ mới có thể Giải Phóng.");
        }
        if (hero.getStars() >= 15) {
            throw new IllegalStateException("Tướng đã đạt cảnh giới Giải Phóng tối đa (15★ Thánh Nhật).");
        }
        if ((hero.getLiberationFireMask() & ALL_FIRES_MASK) != ALL_FIRES_MASK) {
            throw new IllegalStateException("Cần thắp sáng đủ cả 4 Hồn Hỏa trước khi đột phá cảnh giới Giải Phóng.");
        }

        int newStars = hero.getStars() + 1;
        hero.setStars(newStars);
        hero.setLiberationFireMask(0);
        heroRepo.save(hero);

        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        return buildStatus(player, hero,
                "Giải Phóng thành công! " + base.name() + " đột phá lên " + newStars + "★ (" + realmName(newStars) + ")!");
    }

    private LiberationStatusDto buildStatus(PlayerProfile player, OriginalHeroInstance hero, String message) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        int stars = hero.getStars();
        boolean eligible = stars >= 13;
        boolean maxed = stars >= 15;
        int fireMask = maxed ? ALL_FIRES_MASK : (hero.getLiberationFireMask() & ALL_FIRES_MASK);
        int litCount = Integer.bitCount(fireMask);
        boolean canBreakthrough = eligible && !maxed && fireMask == ALL_FIRES_MASK;

        int previewStar = Math.min(14, Math.max(13, stars));
        List<LiberationFireNodeDto> fires = new ArrayList<>(4);
        for (int step = 1; step <= 4; step++) {
            OriginalHeroLiberationCatalog.LiberationStepRow row =
                    liberationCatalog.getStep(hero.getOriginalHeroId(), previewStar, step);
            boolean unlocked = maxed || (eligible && (fireMask & (1 << (step - 1))) != 0);
            fires.add(new LiberationFireNodeDto(
                    step,
                    FIRE_NAMES[step - 1],
                    row.stepDesc(),
                    row.explain(),
                    unlocked,
                    row.stoneCost(),
                    row.soulCost(),
                    row.racialLifeMultiple() > 0L ? 10 : 0,
                    row.racialAttMultiple() > 0L ? 10 : 0,
                    row.attributes()
            ));
        }

        OriginalHeroLiberationCatalog.LiberationStatBonus totalBonus =
                liberationCatalog.computeBonus(hero.getOriginalHeroId(), stars, hero.getLiberationFireMask());
        int libMaxLv = liberationCatalog.resolveLiberationMaxLevel(
                hero.getOriginalHeroId(), stars, hero.getLiberationFireMask());
        var prog = progressionService.getProgression(hero.getId());
        long power = prog.computedStats() != null ? prog.computedStats().combatPower() : 0L;
        int effectiveMaxLv = Math.max(prog.maxLevel(), libMaxLv);

        String defaultMsg;
        if (message != null && !message.isBlank()) {
            defaultMsg = message;
        } else if (!eligible) {
            defaultMsg = "Yêu cầu tướng đạt 13★ để mở khóa Giải Phóng Hồn Hỏa.";
        } else if (maxed) {
            defaultMsg = "Đã đạt cảnh giới Giải Phóng tối cao: 15★ Thánh Nhật (Giới hạn cấp 340).";
        } else if (canBreakthrough) {
            defaultMsg = "4 Hồn Hỏa đã viên mãn — nhấn Giải Phóng để đột phá lên " + (stars + 1) + "★ " + realmName(stars + 1) + "!";
        } else {
            defaultMsg = "Thắp sáng đủ 4 Hồn Hỏa (" + litCount + "/4) để đột phá cảnh giới " + (stars + 1) + "★ " + realmName(stars + 1) + ".";
        }

        return new LiberationStatusDto(
                hero.getId(),
                hero.getOriginalHeroId(),
                base.name(),
                eligible,
                maxed,
                stars,
                realmName(stars),
                maxed ? realmName(15) : realmName(Math.max(14, stars + 1)),
                effectiveMaxLv,
                fireMask,
                litCount,
                canBreakthrough,
                player.getBreakthroughStones(),
                player.getSoulCoins(),
                power,
                (int) Math.round(totalBonus.hpGrowthBonus() * 100.0),
                (int) Math.round(totalBonus.atkGrowthBonus() * 100.0),
                List.copyOf(fires),
                defaultMsg
        );
    }

    private OriginalHeroInstance ownHeroOr404(long playerId, long instanceId) {
        return heroRepo.findByIdAndPlayerId(instanceId, playerId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Không tìm thấy bản thể tướng gốc #" + instanceId));
    }

    public static String realmName(int stars) {
        if (stars >= 15) return "Thánh Nhật";
        if (stars == 14) return "Linh Nguyệt";
        if (stars == 13) return "Phàm Đỉnh";
        return stars + "★";
    }
}
