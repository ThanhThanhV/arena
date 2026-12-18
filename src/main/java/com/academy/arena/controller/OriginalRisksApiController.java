package com.academy.arena.controller;

import com.academy.arena.dto.OriginalRisksDtos.DispatchRequest;
import com.academy.arena.dto.OriginalRisksDtos.RisksActionResultDto;
import com.academy.arena.dto.OriginalRisksDtos.RisksOverviewDto;
import com.academy.arena.service.OriginalRisksService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** C8 — API Thám Hiểm / Phái Cử gốc (UIRisks / UIRisksDispatch / adventure_pb). */
@RestController
@RequestMapping("/api/original/risks")
public class OriginalRisksApiController {

    private final OriginalRisksService service;

    public OriginalRisksApiController(OriginalRisksService service) {
        this.service = service;
    }

    @GetMapping
    public RisksOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/refresh")
    public RisksActionResultDto refresh() {
        return service.refresh();
    }

    @PostMapping("/{slotId}/dispatch")
    public RisksActionResultDto dispatch(@PathVariable int slotId,
                                         @RequestBody(required = false) DispatchRequest req) {
        List<Long> ids = req == null ? List.of() : req.heroInstanceIds();
        return service.dispatch(slotId, ids);
    }

    @PostMapping("/{slotId}/speed-up")
    public RisksActionResultDto speedUp(@PathVariable int slotId) {
        return service.speedUp(slotId);
    }

    @PostMapping("/{slotId}/claim")
    public RisksActionResultDto claim(@PathVariable int slotId) {
        return service.claim(slotId);
    }

    @PostMapping("/claim-all")
    public RisksActionResultDto claimAll() {
        return service.claimAll();
    }
}
