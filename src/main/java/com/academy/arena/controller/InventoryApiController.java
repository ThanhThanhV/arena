package com.academy.arena.controller;

import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.InventoryDto;
import com.academy.arena.dto.InventoryOpenResultDto;
import com.academy.arena.service.InventoryService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/inventory")
public class InventoryApiController {

    private final InventoryService inventoryService;

    public InventoryApiController(InventoryService inventoryService) {
        this.inventoryService = inventoryService;
    }

    @GetMapping
    public InventoryDto getInventory() {
        return inventoryService.getInventory();
    }

    @PostMapping("/open")
    public InventoryOpenResultDto openItem(@RequestParam InventoryItemCode itemCode,
                                           @RequestParam(required = false) Long heroId,
                                           @RequestParam(required = false) String choiceCode) {
        return inventoryService.openItem(itemCode, heroId, choiceCode);
    }

    @PostMapping("/fuse-shards")
    public InventoryOpenResultDto fuseHeroShards(@RequestParam String templateCode) {
        return inventoryService.fuseHeroShards(templateCode);
    }
}
