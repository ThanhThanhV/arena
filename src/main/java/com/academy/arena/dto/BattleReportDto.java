package com.academy.arena.dto;

import java.util.List;

public record BattleReportDto(
        int stageNumber,
        String stageCode,
        String stageTitle,
        String backgroundKey,
        boolean victory,
        int totalRounds,
        FactionAuraDto playerAura,
        FactionAuraDto enemyAura,
        List<BattleUnitSnapshotDto> initialUnits,
        List<BattleEventDto> events,
        RewardBundleDto rewards,
        SupportVehicleBattleDto playerVehicle,
        BattleUnitSnapshotDto playerReinforcement,
        SupportVehicleBattleDto enemyVehicle,
        BattleUnitSnapshotDto enemyReinforcement,
        EnemyLoadoutDto enemyLoadout
) {
    /** Thần Khí, Duel Disk, Tiếp Ứng của người chơi phe địch để dựng HUD bên phải; null khi đánh quái. */
    public record EnemyLoadoutDto(
            String artifactCode,
            String artifactName,
            int artifactLevel,
            int artifactShape,
            int supportId,
            String supportName,
            int supportIcon,
            int supportSkillLv,
            int supportSpriteStar,
            int duelLevel,
            int duelGrade,
            List<DuelSlotDto> duelSlots
    ) { }

    public record DuelSlotDto(int slotIndex, int cardId, int quality, int skillLevel, int skillIcon, String name) { }

    public record SupportVehicleBattleDto(
            int strengLevel,
            int reformLevel,
            int modelId,
            String name,
            int animation,
            String effectDesc,
            double reinforcementSpdBonusPct
    ) { }

    public BattleReportDto(
            int stageNumber,
            String stageCode,
            String stageTitle,
            String backgroundKey,
            boolean victory,
            int totalRounds,
            FactionAuraDto playerAura,
            FactionAuraDto enemyAura,
            List<BattleUnitSnapshotDto> initialUnits,
            List<BattleEventDto> events,
            RewardBundleDto rewards,
            SupportVehicleBattleDto playerVehicle,
            BattleUnitSnapshotDto playerReinforcement
    ) {
        this(stageNumber, stageCode, stageTitle, backgroundKey, victory, totalRounds,
                playerAura, enemyAura, initialUnits, events, rewards, playerVehicle, playerReinforcement,
                null, null, null);
    }

    public BattleReportDto(
            int stageNumber,
            String stageCode,
            String stageTitle,
            String backgroundKey,
            boolean victory,
            int totalRounds,
            FactionAuraDto playerAura,
            FactionAuraDto enemyAura,
            List<BattleUnitSnapshotDto> initialUnits,
            List<BattleEventDto> events,
            RewardBundleDto rewards
    ) {
        this(stageNumber, stageCode, stageTitle, backgroundKey, victory, totalRounds,
                playerAura, enemyAura, initialUnits, events, rewards, null, null);
    }
}
