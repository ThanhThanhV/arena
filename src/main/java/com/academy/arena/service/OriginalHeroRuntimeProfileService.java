package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroRuntimeProfile;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Joins source-backed combat identity with the independently extracted visual catalog.
 * No legacy prototype enums or template codes are introduced here.
 */
@Service
public class OriginalHeroRuntimeProfileService {

    private final OriginalHeroCatalog visualCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;

    public OriginalHeroRuntimeProfileService(OriginalHeroCatalog visualCatalog,
                                             OriginalHeroSourceCatalog sourceCatalog) {
        this.visualCatalog = visualCatalog;
        this.sourceCatalog = sourceCatalog;
    }

    public List<OriginalHeroRuntimeProfile> getAll() {
        return sourceCatalog.getOriginalHeroIds().stream()
                .map(this::get)
                .toList();
    }

    public OriginalHeroRuntimeProfile get(long originalHeroId) {
        return OriginalHeroRuntimeProfile.from(
                visualCatalog.getHero(originalHeroId),
                sourceCatalog.getBaseProfile(originalHeroId)
        );
    }
}
