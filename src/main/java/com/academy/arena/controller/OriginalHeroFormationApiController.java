package com.academy.arena.controller;

import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.service.OriginalHeroFormationService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

/**
 * Canonical formation API ({@code lineup_pb}: LINEUP_LIST, LINEUP_GET_BY_TYPE, LINEUP_SAVE);
 * never accepts prototype HeroInstance IDs.
 */
@RestController
@RequestMapping("/api/original-heroes/formation")
public class OriginalHeroFormationApiController {

    private final OriginalHeroFormationService formationService;

    public OriginalHeroFormationApiController(OriginalHeroFormationService formationService) {
        this.formationService = formationService;
    }

    @GetMapping
    public OriginalHeroFormationService.FormationDto getFormation(
            @RequestParam(name = "lineupType", required = false) Integer lineupType) {
        try {
            int type = lineupType == null ? OriginalLineupType.LEVEL.getCode() : lineupType;
            return formationService.getFormation(type);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        }
    }

    @GetMapping("/types/{lineupType}")
    public OriginalHeroFormationService.FormationDto getFormationByType(@PathVariable int lineupType) {
        try {
            return formationService.getFormation(lineupType);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        }
    }

    private com.academy.arena.service.CombatTeamBuilderService teamBuilder;
    private com.academy.arena.service.PlayerBootstrapService bootstrapService;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setPreviewDeps(com.academy.arena.service.CombatTeamBuilderService teamBuilder,
                               com.academy.arena.service.PlayerBootstrapService bootstrapService) {
        this.teamBuilder = teamBuilder;
        this.bootstrapService = bootstrapService;
    }

    public record PowerPreviewSlot(int slotIndex, Long originalHeroInstanceId, long combatPower) {
    }

    public record PowerPreviewDto(long totalPower, List<PowerPreviewSlot> slots, long reliefCombatPower) {
    }

    /**
     * Lực chiến xem trước cho màn Bày Trận (chưa lưu). Cùng công thức với {@code GameState.totalTeamPower}
     * hiển thị ở màn hình chính: trang bị/ấn ký/thiên phú/bảo khí/thần khí/Duel Disk/Thánh Văn/vị trí trận/kích hệ.
     */
    @PostMapping("/preview-power")
    public PowerPreviewDto previewPower(@RequestBody OriginalHeroFormationUpdateRequest request) {
        if (teamBuilder == null || bootstrapService == null || request == null) {
            return new PowerPreviewDto(0L, List.of(), 0L);
        }
        var profile = bootstrapService.getOrCreateDefaultPlayer();
        Long[] ids = new Long[com.academy.arena.domain.enums.FormationPattern.MAX_TEAM_SIZE];
        if (request.slots() != null) {
            for (var s : request.slots()) {
                if (s != null && s.slotIndex() >= 0 && s.slotIndex() < ids.length) ids[s.slotIndex()] = s.originalHeroInstanceId();
            }
        }
        var pattern = request.pattern() != null && request.pattern().isOriginalApkArrangement()
                ? request.pattern() : com.academy.arena.domain.enums.FormationPattern.APK_RING_WIND;
        try {
            var built = teamBuilder.buildOriginalPreviewTeam(profile, java.util.Arrays.asList(ids), pattern, request.reliefOriginalHeroInstanceId());
            java.util.Map<Integer, Long> powerByCell = new java.util.HashMap<>();
            for (var u : built.units()) powerByCell.put(u.getSlotIndex(), u.getCombatPower());
            List<PowerPreviewSlot> out = new java.util.ArrayList<>();
            for (int i = 0; i < ids.length; i++) {
                if (ids[i] == null) continue;
                Long p = powerByCell.get(pattern.getGridCellForSlot(i));
                if (p != null) out.add(new PowerPreviewSlot(i, ids[i], p));
            }
            long mainSlotsPower = out.stream().mapToLong(PowerPreviewSlot::combatPower).sum();
            long reliefPower = Math.max(0L, built.totalPower() - mainSlotsPower);
            return new PowerPreviewDto(built.totalPower(), out, reliefPower);
        } catch (IllegalStateException ex) {
            return new PowerPreviewDto(0L, List.of(), 0L);
        }
    }

    @GetMapping("/all")
    public List<OriginalHeroFormationService.FormationDto> listAllFormations() {
        return formationService.listAllFormations();
    }

    @PutMapping
    public OriginalHeroFormationService.FormationDto updateFormation(
            @RequestParam(name = "lineupType", required = false) Integer lineupType,
            @RequestBody OriginalHeroFormationUpdateRequest request) {
        int type = lineupType == null ? OriginalLineupType.LEVEL.getCode() : lineupType;
        return saveForType(type, request);
    }

    @PutMapping("/types/{lineupType}")
    public OriginalHeroFormationService.FormationDto updateFormationByType(
            @PathVariable int lineupType,
            @RequestBody OriginalHeroFormationUpdateRequest request) {
        return saveForType(lineupType, request);
    }

    private OriginalHeroFormationService.FormationDto saveForType(
            int lineupType, OriginalHeroFormationUpdateRequest request) {
        try {
            return formationService.updateFormation(lineupType, request);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, ex.getMessage(), ex);
        }
    }
}
