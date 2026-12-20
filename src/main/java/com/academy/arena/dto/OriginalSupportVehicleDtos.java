package com.academy.arena.dto;

import java.util.List;

/** F30 — DTO Chiến Xa / Thần Giáp Cơ gốc (TAB_SupportUpgrade, TAB_SupportReform, UIMyHeroHelp*, Luật 100). */
public final class OriginalSupportVehicleDtos {
    private OriginalSupportVehicleDtos() {}

    public record CostDto(int itemId, String name, long icon, int quality, long need, long owned) {}
    public record AttrDto(int attrId, String label, long value, boolean percent) {}

    public record ReformStageDto(
            int lv,
            String name,
            int modelId,
            int needStrengLv,
            int baseProbabilityBps,
            int luckStepBps,
            String effectDesc,
            boolean unlocked,
            boolean current
    ) {}

    public record VehicleOverviewDto(
            int strengLevel,
            int maxStrengLevel,
            int reformLevel,
            int maxReformLevel,
            int reformLuckBps,
            int effectiveReformProbBps,
            String currentName,
            String nextName,
            int currentModelId,
            String currentEffectDesc,
            int reformNeedStrengLv,
            List<AttrDto> totalAttributes,
            List<AttrDto> nextUpgradeDelta,
            List<CostDto> upgradeCosts,
            List<CostDto> reformCosts,
            boolean canStrengthen,
            boolean canReform,
            long gold,
            long stone1148,
            long core1149,
            List<ReformStageDto> stages
    ) {}

    public record VehicleActionResultDto(
            String message,
            boolean success,
            int strengLevel,
            int reformLevel,
            int reformLuckBps,
            VehicleOverviewDto overview
    ) {}
}
