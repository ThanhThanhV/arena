package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroLiberationCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderRequirementDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationFireNodeDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationShapeDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationStatusDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.NextStarActionResultDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.NextStarStatusDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.NextStarStepDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.StatSnapshotDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.Comparator;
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

    private OriginalHeroProgressionCatalog progressionCatalog;
    private OriginalHeroCatalog heroCatalog;
    private OriginalHeroAwakeningService awakeningService;
    private com.academy.arena.repository.ResonanceSlotRepository resonanceSlotRepo;

    @Autowired(required = false)
    public void setNextStarDeps(
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroAwakeningService awakeningService
    ) {
        this.progressionCatalog = progressionCatalog;
        this.heroCatalog = heroCatalog;
        this.awakeningService = awakeningService;
    }

    @Autowired(required = false)
    public void setResonanceSlotRepo(com.academy.arena.repository.ResonanceSlotRepository resonanceSlotRepo) {
        this.resonanceSlotRepo = resonanceSlotRepo;
    }

    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;

    @Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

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

    // =====================================================================
    // E1: Giải Phóng chuẩn APK (TAB_ElevateStar 13★ → 23★)
    // - Giai đoạn 1 (13★..17★ → 18★ Linh Nguyệt): 4 bước Hồn Hỏa 13→14→15→16→17 + Đột phá 17→18★ (MaxLv 360)
    // - Giai đoạn 2 (18★..22★ → 23★ Thánh Nhật):  4 bước Hồn Hỏa 18→19→20→21→22 + Đột phá 22→23★ (MaxLv 390)
    // =====================================================================

    private static final int GLOBLE_RESONANCE_STAGE1 = 360; // TAB_GlobleValue[10386]
    private static final int GLOBLE_RESONANCE_STAGE2 = 390; // TAB_GlobleValue[10387]

    @Transactional
    public NextStarStatusDto getNextStarStatus(long heroInstanceId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);
        return buildNextStarStatus(player, hero, null);
    }

    @Transactional
    public NextStarActionResultDto advanceNextStarStep(long heroInstanceId, List<Long> fodderIds, List<Integer> fodderItemIds) {
        PlayerProfile player = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);
        int stars = hero.getStars();
        int maxStars = progressionCatalog != null ? progressionCatalog.getMaxStar(hero.getOriginalHeroId()) : 23;

        if (stars < 13) {
            throw new IllegalStateException("Tướng cần đạt tối thiểu 13★ mới mở Giải Phóng.");
        }
        if (maxStars < 14) {
            throw new IllegalStateException("Tướng này không có nhánh Giải Phóng 13★+.");
        }
        if (stars >= maxStars) {
            throw new IllegalStateException("Tướng đã đạt cảnh giới Giải Phóng tối đa (" + maxStars + "★).");
        }
        if (stars == 17 || stars == 22) {
            throw new IllegalStateException("Đã thắp đủ 4 Hồn Hỏa — hãy nhấn nút Giải Phóng để đột phá cảnh giới kế tiếp!");
        }
        if (awakeningService == null) {
            throw new IllegalStateException("Dịch vụ Thức Tỉnh chưa sẵn sàng.");
        }

        StatSnapshotDto before = snapshotStats(hero);
        awakeningService.awakenWithinCap(heroInstanceId, fodderIds, fodderItemIds, maxStars);
        OriginalHeroInstance updated = ownHeroOr404(player.getId(), heroInstanceId);
        StatSnapshotDto after = snapshotStats(updated);

        int lit = updated.getStars() <= 17 ? (updated.getStars() - 13) : (updated.getStars() - 18);
        String msg = "Đã thắp sáng Hồn Hỏa " + Math.max(1, Math.min(4, lit)) + "/4 — nâng lên " + updated.getStars() + "★!";
        return new NextStarActionResultDto(
                msg, false, before, after, List.of(), buildNextStarStatus(player, updated, msg)
        );
    }

    @Transactional
    public NextStarActionResultDto breakthroughNextStar(long heroInstanceId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);
        int stars = hero.getStars();
        int maxStars = progressionCatalog != null ? progressionCatalog.getMaxStar(hero.getOriginalHeroId()) : 23;

        if (stars != 17 && stars != 22) {
            throw new IllegalStateException("Cần thắp sáng đủ 4/4 Hồn Hỏa (đạt 17★ hoặc 22★) mới có thể Đột Phá Giải Phóng.");
        }
        if (stars + 1 > maxStars) {
            throw new IllegalStateException("Tướng đã đạt giới hạn sao tối đa (" + maxStars + "★).");
        }

        StatSnapshotDto before = snapshotStats(hero);
        int targetStars = stars + 1;
        hero.setStars(targetStars);
        hero.setLiberationFireMask(0);
        List<Integer> runes = extractRunes(hero.getOriginalHeroId(), targetStars);
        if (!runes.isEmpty()) {
            Integer curShape = hero.getSelectedLiberationShapeId();
            if (curShape == null) {
                hero.setSelectedLiberationShapeId(runes.get(0));
            } else if (!runes.contains(curShape)) {
                // Đột phá 22→23★: nâng tư thế 18★ (ví dụ 30111/30311) sang bản 23★ cùng nhóm (30112/30312)
                int group = curShape / 10;
                Integer upgraded = runes.stream().filter(r -> r / 10 == group).findFirst().orElse(runes.get(0));
                hero.setSelectedLiberationShapeId(upgraded);
            }
        }
        heroRepo.save(hero);

        StatSnapshotDto after = snapshotStats(hero);
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        String msg = "Giải Phóng thành công! " + base.name() + " đột phá lên " + targetStars + "★ (" + nextRealmName(targetStars) + ")!";
        return new NextStarActionResultDto(
                msg, true, before, after, runes, buildNextStarStatus(player, hero, msg)
        );
    }

    /** F12 — MSGID_HERO_STAR_SHAPE_REQ: chọn / chuyển đổi Tư Thế Giải Phóng (Vạn Giải / Quy Nhận / Thể Hoàn Hảo) ở 18★+. */
    @Transactional
    public NextStarStatusDto selectNextStarShape(long heroInstanceId, int shapeId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OriginalHeroInstance hero = ownHeroOr404(player.getId(), heroInstanceId);
        if (hero.getStars() < 18) {
            throw new IllegalStateException("Tướng cần đạt tối thiểu 18★ (Linh Nguyệt) mới mở khóa chọn Tư Thế Giải Phóng.");
        }
        List<Integer> runes = extractRunes(hero.getOriginalHeroId(), hero.getStars());
        if (!runes.contains(shapeId)) {
            throw new IllegalArgumentException("Tư thế #" + shapeId + " không thuộc danh sách Tư Thế hợp lệ của tướng ở " + hero.getStars() + "★.");
        }
        hero.setSelectedLiberationShapeId(shapeId);
        heroRepo.save(hero);
        OriginalHeroLiberationCatalog.LiberationShapeDef def = OriginalHeroLiberationCatalog.getShape(shapeId);
        return buildNextStarStatus(player, hero, "Đã chuyển sang tư thế [" + def.name() + "]!");
    }

    private NextStarStatusDto buildNextStarStatus(PlayerProfile player, OriginalHeroInstance hero, String customMessage) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(hero.getOriginalHeroId());
        String modelId = hero.getSelectedModelId();
        if ((modelId == null || modelId.isBlank()) && heroCatalog != null) {
            JsonNode j = heroCatalog.getHero(hero.getOriginalHeroId());
            if (j != null) modelId = j.path("modelId").asText("");
        }

        int stars = hero.getStars();
        int maxStars = progressionCatalog != null ? progressionCatalog.getMaxStar(hero.getOriginalHeroId()) : 23;
        boolean eligible = stars >= 13 && maxStars >= 14;
        boolean maxed = stars >= maxStars && maxStars >= 14;
        int stage = stars >= 23 ? 3 : (stars >= 18 ? 2 : 1);
        int litCount = !eligible ? 0 : (maxed ? 4 : (stars <= 17 ? (stars - 13) : (stars - 18)));
        boolean readyToLiberate = eligible && !maxed && (stars == 17 || stars == 22);

        // Cấp Cộng Hưởng tham chiếu (mức cao nhất thứ 6 trong đội hình gốc, chuẩn TAB_GlobleValue 10386/10387)
        int resLv = computeResonanceLevel(player.getId());
        int reqResLv = stage == 1 ? GLOBLE_RESONANCE_STAGE1 : GLOBLE_RESONANCE_STAGE2;
        // QUY ƯỚC Q22: Hiển thị mốc Cộng Hưởng gốc 360/390 để tham chiếu, không khóa cứng tiến trình chơi đơn khi tướng đã đạt 13★+
        boolean resGateMet = true;

        int baseStageStar = stage == 1 ? 13 : 18;
        List<NextStarStepDto> steps = new ArrayList<>(4);
        if (progressionCatalog != null && maxStars >= 14) {
            for (int i = 0; i < 4; i++) {
                int fromSt = baseStageStar + i;
                int toSt = fromSt + 1;
                if (toSt > maxStars) break;
                OriginalHeroStarProgression row = progressionCatalog.getStarProgression(hero.getOriginalHeroId(), fromSt);
                boolean unlocked = maxed || (eligible && stars > fromSt);
                boolean current = eligible && !maxed && stars == fromSt;
                steps.add(new NextStarStepDto(
                        i + 1,
                        fromSt,
                        toSt,
                        FIRE_NAMES[i],
                        row.explanation() == null ? "" : row.explanation().replace("\\n", "\n"),
                        row.maxLevel(),
                        unlocked,
                        current,
                        extractConsume2Item(row.consume2(), 1001),
                        extractConsume2Item(row.consume2(), 1032),
                        parseSimpleConsume1(row.consume1(), base)
                ));
            }
        }

        AwakenPreviewDto preview = null;
        if (eligible && !maxed && !readyToLiberate && awakeningService != null) {
            preview = awakeningService.getAwakenPreviewWithinCap(hero.getId(), maxStars);
        }

        StatSnapshotDto snap = snapshotStats(hero);
        List<Integer> unlockedRunes = extractRunes(hero.getOriginalHeroId(), stars);
        Integer effectiveShapeId = null;
        if (!unlockedRunes.isEmpty()) {
            Integer cur = hero.getSelectedLiberationShapeId();
            if (cur != null && unlockedRunes.contains(cur)) {
                effectiveShapeId = cur;
            } else if (cur != null) {
                int grp = cur / 10;
                effectiveShapeId = unlockedRunes.stream().filter(r -> r / 10 == grp).findFirst().orElse(unlockedRunes.get(0));
            } else {
                effectiveShapeId = unlockedRunes.get(0);
            }
        }
        final Integer selShape = effectiveShapeId;
        List<LiberationShapeDto> shapes = unlockedRunes.stream().map(rid -> {
            var def = OriginalHeroLiberationCatalog.getShape(rid);
            return new LiberationShapeDto(def.shapeId(), def.name(), def.tierLabel(), def.description(),
                    def.bankai(), selShape != null && selShape == def.shapeId());
        }).toList();

        String msg;
        if (customMessage != null && !customMessage.isBlank()) {
            msg = customMessage;
        } else if (!eligible) {
            msg = maxStars < 14
                    ? "Anh hùng này không hỗ trợ Giải Phóng 13★+."
                    : "Yêu cầu anh hùng đạt 13★ để mở khóa Giải Phóng (13★ → 23★).";
        } else if (maxed) {
            msg = "Đã đạt cảnh giới Giải Phóng tối cao: " + stars + "★ Thánh Nhật (Trần cấp " + snap.maxLevel() + ").";
        } else if (readyToLiberate) {
            int nextSt = stars + 1;
            msg = "Đã thắp đủ 4/4 Hồn Hỏa — nhấn Giải Phóng để đột phá lên " + nextSt + "★ " + nextRealmName(nextSt) + "!";
        } else {
            msg = "Giai đoạn " + stage + " (" + nextRealmName(stars) + ") • Hồn Hỏa " + litCount + "/4 • Bấm Hồn Hỏa tiếp theo để mở khóa.";
        }

        return new NextStarStatusDto(
                hero.getId(),
                hero.getOriginalHeroId(),
                base.name(),
                modelId == null ? "" : modelId,
                base.race(),
                eligible,
                maxed,
                stars,
                maxStars,
                stage,
                nextRealmName(stars),
                maxed ? nextRealmName(23) : (stage == 1 ? "Linh Nguyệt (18★)" : "Thánh Nhật (23★)"),
                litCount,
                readyToLiberate,
                snap.maxLevel(),
                resLv,
                reqResLv,
                resGateMet,
                unlockedRunes,
                snap,
                List.copyOf(steps),
                preview,
                msg,
                effectiveShapeId,
                shapes
        );
    }

    private StatSnapshotDto snapshotStats(OriginalHeroInstance hero) {
        var prog = progressionService.getProgression(hero.getId());
        var cs = prog.computedStats();
        return new StatSnapshotDto(
                hero.getStars(),
                prog.maxLevel(),
                cs != null ? cs.hp() : 0L,
                cs != null ? cs.atk() : 0L,
                cs != null ? cs.def() : 0L,
                cs != null ? cs.spd() : 0L,
                cs != null ? cs.combatPower() : 0L
        );
    }

    private int computeResonanceLevel(Long playerId) {
        if (resonanceServiceProvider != null) {
            ResonanceService rs = resonanceServiceProvider.getIfAvailable();
            if (rs != null) {
                return rs.getEffectiveResonanceLevel(playerId);
            }
        }
        java.util.Set<Long> slottedIds = new java.util.HashSet<>();
        if (resonanceSlotRepo != null) {
            for (var s : resonanceSlotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
                if (s.getOriginalHeroInstanceId() != null) {
                    slottedIds.add(s.getOriginalHeroInstanceId());
                }
            }
        }
        List<Integer> topLevels = heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream()
                .filter(h -> !slottedIds.contains(h.getId()))
                .map(OriginalHeroInstance::getLevel)
                .sorted(Comparator.reverseOrder())
                .limit(6)
                .toList();
        return topLevels.size() >= 6 ? topLevels.get(5) : (topLevels.isEmpty() ? 1 : topLevels.get(topLevels.size() - 1));
    }

    private List<Integer> extractRunes(long originalHeroId, int stars) {
        List<Integer> out = new ArrayList<>();
        if (progressionCatalog == null) return out;
        try {
            OriginalHeroStarProgression row = progressionCatalog.getStarProgression(originalHeroId, stars);
            JsonNode r = row.runes();
            if (r != null && r.isArray()) {
                for (JsonNode x : r) {
                    int v = x.asInt(0);
                    if (v > 0) out.add(v);
                }
            }
        } catch (IllegalArgumentException ignored) { }
        return out;
    }

    private static long extractConsume2Item(JsonNode consume2, int itemId) {
        if (consume2 == null || !consume2.isArray()) return 0L;
        for (JsonNode entry : consume2) {
            if (entry.isArray() && entry.size() >= 2 && entry.get(0).asInt(-1) == itemId) {
                return entry.get(1).asLong(0L);
            }
        }
        return 0L;
    }

    private static List<FodderRequirementDto> parseSimpleConsume1(JsonNode consume1, OriginalHeroBaseProfile base) {
        List<FodderRequirementDto> out = new ArrayList<>();
        if (consume1 == null || !consume1.isArray()) return out;
        for (JsonNode entry : consume1) {
            if (!entry.isArray() || entry.size() < 3) continue;
            int code = entry.get(0).asInt();
            int reqStar = entry.get(1).asInt();
            int count = entry.get(2).asInt();
            int quality = entry.size() >= 4 ? entry.get(3).asInt(5) : 5;
            if (reqStar <= 0 || count <= 0) continue;
            String kind;
            long targetVal;
            String label;
            if (code == 0) {
                kind = "SELF";
                targetVal = base.originalHeroId();
                label = count + "× " + base.name() + " " + reqStar + "★";
            } else if (code == -1) {
                kind = "ANY_RACE";
                targetVal = 0L;
                label = count + "× Bất kỳ " + reqStar + "★";
            } else if (code >= 1 && code <= 7) {
                kind = "SAME_RACE";
                targetVal = code;
                label = count + "× Cùng hệ " + reqStar + "★";
            } else {
                kind = "SPECIFIC_HERO";
                targetVal = code;
                label = count + "× Tướng #" + code + " " + reqStar + "★";
            }
            out.add(new FodderRequirementDto(kind, targetVal, label, reqStar, count, quality, ""));
        }
        return out;
    }

    public static String nextRealmName(int stars) {
        if (stars >= 23) return "Thánh Nhật";
        if (stars >= 18) return "Linh Nguyệt";
        if (stars >= 13) return "Phàm Đỉnh";
        return stars + "★";
    }
}
