package com.academy.arena.dto;

import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;

import java.util.List;

/** DTO cho Triệu Hồi Hệ / Chuyển đổi (2 bước Lưu-Hủy) / Thẻ Hệ / Tiệm hệ canonical (97 tướng gốc). */
public final class OriginalHeroFactionSummonDtos {

    private OriginalHeroFactionSummonDtos() {
    }

    public record CrystalHeroPreviewDto(
            long originalHeroId,
            String name,
            int race,
            int stars,
            String modelId
    ) {
    }

    public record CrystalOptionDto(
            int crystalId,
            String name,
            List<Integer> races,
            int ensurePulls,
            int fourStarCount,
            int fiveStarCount,
            List<CrystalHeroPreviewDto> fiveStarHeroes,
            List<CrystalHeroPreviewDto> fourStarHeroes
    ) {
    }

    public record TransmutableHeroDto(
            long instanceId,
            long originalHeroId,
            String name,
            int race,
            String raceName,
            int stars,
            int level,
            String modelId,
            int costOrders
    ) {
    }

    public record PendingTransmuteDto(
            long instanceId,
            long sourceHeroId,
            String sourceName,
            long candidateHeroId,
            String candidateName,
            int race,
            String raceName,
            int stars,
            int level,
            String candidateModelId
    ) {
    }

    public record OriginalFactionShopEntryDto(
            long originalHeroId,
            String name,
            int race,
            String raceName,
            int stars,
            String modelId,
            int costCards
    ) {
    }

    public record OriginalFactionSummonStateDto(
            int magicCrystals,
            int transmuteOrders,
            int heroCards,
            int cardsPerSummon,
            long heroExp,
            PendingTransmuteDto pendingTransmute,
            List<CrystalOptionDto> crystals,
            List<TransmutableHeroDto> transmutableHeroes,
            List<OriginalFactionShopEntryDto> shop
    ) {
    }

    public record OriginalFactionSummonResultDto(
            String message,
            List<OriginalSummonPullDto> pulls,
            OriginalFactionSummonStateDto state
    ) {
    }
}
