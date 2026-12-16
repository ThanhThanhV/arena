package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenRequestDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.BatchDismantleRequestDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.BatchDismantleResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.ResetOrDismantleResultDto;
import com.academy.arena.service.OriginalHeroAwakeningService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API Thức Tỉnh (TAB_ElevateStar), Tái Sinh & Điều Trả cho bản thể tướng gốc. */
@RestController
@RequestMapping("/api/original-hero-progression/instances")
public class OriginalHeroAwakeningApiController {

    private final OriginalHeroAwakeningService service;

    public OriginalHeroAwakeningApiController(OriginalHeroAwakeningService service) {
        this.service = service;
    }

    @GetMapping("/{instanceId}/awaken-preview")
    public AwakenPreviewDto preview(@PathVariable long instanceId) {
        return service.getAwakenPreview(instanceId);
    }

    @PostMapping("/{instanceId}/awaken")
    public AwakenResultDto awaken(@PathVariable long instanceId, @RequestBody(required = false) AwakenRequestDto body) {
        return service.awaken(instanceId,
                body == null ? null : body.fodderInstanceIds(),
                body == null ? null : body.fodderItemIds());
    }

    @GetMapping("/{instanceId}/lock")
    public com.academy.arena.dto.OriginalHeroAwakeningDtos.HeroLockDto lock(@PathVariable long instanceId) {
        return service.getLocked(instanceId);
    }

    @PostMapping("/{instanceId}/lock")
    public com.academy.arena.dto.OriginalHeroAwakeningDtos.HeroLockDto setLock(@PathVariable long instanceId,
            @RequestBody(required = false) java.util.Map<String, Object> body) {
        boolean locked = body != null && Boolean.TRUE.equals(body.get("locked"));
        return service.setLocked(instanceId, locked);
    }

    @PostMapping("/{instanceId}/reset")
    public ResetOrDismantleResultDto reset(@PathVariable long instanceId) {
        return service.resetHero(instanceId);
    }

    @PostMapping("/{instanceId}/dismantle")
    public ResetOrDismantleResultDto dismantle(@PathVariable long instanceId) {
        return service.dismantleHero(instanceId);
    }

    @PostMapping("/batch-dismantle-preview")
    public BatchDismantleResultDto batchDismantlePreview(@RequestBody(required = false) BatchDismantleRequestDto body) {
        return service.previewBatchDismantle(body == null ? null : body.instanceIds());
    }

    @PostMapping("/batch-dismantle")
    public BatchDismantleResultDto batchDismantle(@RequestBody(required = false) BatchDismantleRequestDto body) {
        return service.batchDismantle(body == null ? null : body.instanceIds());
    }
}
