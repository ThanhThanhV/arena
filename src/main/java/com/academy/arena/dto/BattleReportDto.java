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
        EnemyLoadoutDto enemyLoadout,
        /** Số hiệp tối đa của trận (TAB_FightGround.Round), hiện ở thanh "Lượt". */
        int maxRounds
) {
    public static final int DEFAULT_MAX_ROUNDS = 15;

    public BattleReportDto(
            int stageNumber, String stageCode, String stageTitle, String backgroundKey, boolean victory, int totalRounds,
            FactionAuraDto playerAura, FactionAuraDto enemyAura, List<BattleUnitSnapshotDto> initialUnits,
            List<BattleEventDto> events, RewardBundleDto rewards, SupportVehicleBattleDto playerVehicle,
            BattleUnitSnapshotDto playerReinforcement, SupportVehicleBattleDto enemyVehicle,
            BattleUnitSnapshotDto enemyReinforcement, EnemyLoadoutDto enemyLoadout
    ) {
        this(stageNumber, stageCode, stageTitle, backgroundKey, victory, totalRounds, playerAura, enemyAura, initialUnits,
                events, rewards, playerVehicle, playerReinforcement, enemyVehicle, enemyReinforcement, enemyLoadout, DEFAULT_MAX_ROUNDS);
    }

    /** Gắn thưởng vào biên bản, giữ nguyên Viện Quân, Chiến Xa, đồ của phe địch và số hiệp tối đa. */
    public BattleReportDto withRewards(RewardBundleDto newRewards) {
        return new BattleReportDto(stageNumber, stageCode, stageTitle, backgroundKey, victory, totalRounds, playerAura, enemyAura,
                initialUnits, events, newRewards, playerVehicle, playerReinforcement, enemyVehicle, enemyReinforcement, enemyLoadout, maxRounds);
    }

    /** Lực chiến một phe = tướng trên sân + Viện Quân, trùng {@code TeamBuild.totalPower}. */
    public long teamPower(boolean playerSide) {
        long sum = initialUnits == null ? 0L : initialUnits.stream()
                .filter(u -> u != null && u.playerSide() == playerSide).mapToLong(u -> Math.max(0L, u.combatPower())).sum();
        BattleUnitSnapshotDto relief = playerSide ? playerReinforcement : enemyReinforcement;
        return relief == null ? sum : sum + Math.max(0L, relief.combatPower());
    }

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
