package com.academy.arena;

import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.InventoryService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalHeroSelectorBoxTest {

    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private InventoryService inventoryService;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;

    @Test
    void grantsFiveHundredOriginalHeroSelectorBoxesAndOpensChosenPlayableHero() {
        var player = bootstrapService.getOrCreateDefaultPlayer();
        var inv = inventoryService.getInventory();

        var box = inv.items().stream()
                .filter(i -> i.code() == InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX)
                .findFirst()
                .orElseThrow(() -> new AssertionError("Default inventory must contain ORIGINAL_HERO_SELECTOR_BOX"));
        assertEquals(500, box.quantity());
        assertEquals("ORIGINAL_HERO", box.selectionKind());

        long beforeCount = originalHeroRepo.countByPlayerId(player.getId());
        var result = inventoryService.openItem(InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX, null, "41514");

        assertEquals("Yatogami Tohka", result.targetHeroName());
        assertEquals(beforeCount + 1, originalHeroRepo.countByPlayerId(player.getId()));

        int afterQty = inventoryService.getInventory().items().stream()
                .filter(i -> i.code() == InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX)
                .findFirst().orElseThrow().quantity();
        assertEquals(499, afterQty);

        // Từ chối NPC Boss Guild (52512) & placeholder (12408)
        assertThrows(IllegalArgumentException.class, () ->
                inventoryService.openItem(InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX, null, "52512"));
        assertThrows(IllegalArgumentException.class, () ->
                inventoryService.openItem(InventoryItemCode.ORIGINAL_HERO_SELECTOR_BOX, null, "12408"));
    }
}
