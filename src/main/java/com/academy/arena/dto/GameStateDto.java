package com.academy.arena.dto;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;

import java.util.List;

public record GameStateDto(
        PlayerProfileDto profile,
        AfkStatusDto afkStatus,
        List<HeroDto> heroes,
        List<FormationSlotDto> formationSlots,
        FactionAuraDto activeAura,
        long totalTeamPower,
        List<StageSummaryDto> stages,
        List<FormationPatternInfo> formationPatterns,
        List<FactionInfo> factions,
        List<EquipmentDto> equipments,
        List<ArtifactDto> artifacts,
        List<HeroCodexEntryDto> codex,
        List<TalentCatalogEntryDto> talentCatalog,
        List<TalentItemDto> talentItems,
        List<SigilDto> sigils,
        List<RelicDto> relics,
        DuelDiskDto duelDisk
) {
    public record FormationPatternInfo(
            FormationPattern code,
            String displayName,
            String shapeCode,
            String description,
            List<Integer> activeCells
    ) {
    }

    public record FactionInfo(Faction code, String displayName, String colorHex, String counterDesc) {
    }
}
