package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;

class OriginalEquipmentCatalogTest {

    private OriginalEquipmentCatalog catalog;

    @BeforeEach
    void setUp() {
        catalog = new OriginalEquipmentCatalog(new ObjectMapper(), new DefaultResourceLoader());
    }

    @Test
    void loadsAllCanonicalEquipmentDefinitionsByApkConfigId() {
        assertEquals(69, catalog.size());
        assertEquals("Gậy Tân Thủ", catalog.get(1400101).name());
        assertEquals(4001, catalog.get(1400101).itemType());
        assertEquals(1, catalog.get(1400101).attributes().size());
        assertEquals(new OriginalEquipmentCatalog.Attribute(7, 44),
                catalog.get(1400101).attributes().get(0));
    }

    @Test
    void exposesFourEquipmentFamiliesWithSourceCounts() {
        assertEquals(18, catalog.getByType(4001).size());
        assertEquals(17, catalog.getByType(4002).size());
        assertEquals(17, catalog.getByType(4003).size());
        assertEquals(17, catalog.getByType(4004).size());
    }

    @Test
    void rejectsUnknownItemAndSlotTypes() {
        assertThrows(IllegalArgumentException.class, () -> catalog.get(999999));
        assertThrows(IllegalArgumentException.class, () -> catalog.getByType(7001));
    }

    @Test
    void returnsImmutableDefinitions() {
        assertThrows(UnsupportedOperationException.class, () -> catalog.getAll().clear());
        assertThrows(UnsupportedOperationException.class,
                () -> catalog.get(1400101).attributes().clear());
    }
}
