package com.academy.arena.controller;

import com.academy.arena.dto.OriginalDuelDiskDtos.ActionResultDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.BatchSlotsRequest;
import com.academy.arena.dto.OriginalDuelDiskDtos.BulkResolveRequest;
import com.academy.arena.dto.OriginalDuelDiskDtos.OverviewDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.ReorderSlotsRequest;
import com.academy.arena.service.OriginalDuelDiskService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** API Duel Disk + Thẻ Quyết Đấu gốc (E4: dueldisk_pb + card_pb). */
@RestController
@RequestMapping("/api/original/duel-disk")
public class OriginalDuelDiskApiController {

    private final OriginalDuelDiskService service;

    public OriginalDuelDiskApiController(OriginalDuelDiskService service) {
        this.service = service;
    }

    @GetMapping
    public OverviewDto overview() {
        return service.overview();
    }

    @PostMapping("/level-up")
    public ActionResultDto levelUp(@RequestParam(defaultValue = "1") int times) {
        return service.levelUp(times);
    }

    @PostMapping("/breakthrough")
    public ActionResultDto breakthrough() {
        return service.breakthrough();
    }

    @PostMapping("/slots/{holeIndex}")
    public ActionResultDto equipSlot(@PathVariable int holeIndex,
                                     @RequestParam(defaultValue = "0") int cardConfigId) {
        return service.equipSlot(holeIndex, cardConfigId);
    }

    @PostMapping("/slots/reorder")
    public ActionResultDto reorderSlots(@RequestBody ReorderSlotsRequest req) {
        return service.reorderSlots(req != null ? req.order() : null);
    }

    @PostMapping("/slots/batch")
    public ActionResultDto setSlotsBatch(@RequestBody BatchSlotsRequest req) {
        return service.setSlotsBatch(req != null ? req.slots() : null);
    }

    @PostMapping("/identify")
    public ActionResultDto identify(@RequestParam(defaultValue = "1") int seatIndex,
                                    @RequestParam int packItemId) {
        return service.identifyPack(seatIndex, packItemId);
    }

    @PostMapping("/cards/{cardConfigId}/star-up")
    public ActionResultDto starUp(@PathVariable int cardConfigId) {
        return service.starUpCard(cardConfigId);
    }

    @PostMapping("/cards/{cardConfigId}/evolve")
    public ActionResultDto evolve(@PathVariable int cardConfigId) {
        return service.evolveCard(cardConfigId);
    }

    @PostMapping("/cards/{cardConfigId}/resolve")
    public ActionResultDto resolve(@PathVariable int cardConfigId,
                                   @RequestParam(defaultValue = "1") int count) {
        return service.resolveCard(cardConfigId, count);
    }

    @PostMapping("/cards/{cardConfigId}/lock")
    public ActionResultDto toggleLock(@PathVariable int cardConfigId) {
        return service.toggleLockCard(cardConfigId);
    }

    @PostMapping("/packs/buy-relic")
    public ActionResultDto buyRelicPack(@RequestParam(defaultValue = "1") int count) {
        return service.buyRelicPackWithGold(count);
    }

    @PostMapping("/cards/resolve-bulk")
    public ActionResultDto resolveBulk(@RequestBody(required = false) BulkResolveRequest req) {
        return service.resolveCardsBulk(req != null ? req.qualities() : null);
    }
}
