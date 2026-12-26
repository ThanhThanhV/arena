package com.academy.arena.dto;

import com.academy.arena.dto.OriginalHeroExpansionDtos.AttrDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipSuiteBonusDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.EquipmentSlotStateDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RelicBriefDto;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.RuneSlotStateDto;

import java.util.List;

/** Màn "Chi tiết người chơi" gốc (UIChatAdd.lua, MSGID_PLAYER_LOOK_EX_RESP / LinueupLook). */
public final class OriginalPlayerViewDtos {

    private OriginalPlayerViewDtos() {
    }

    /** relation: SELF / FRIEND / OUTGOING / INCOMING / NONE. guildName = null khi chưa vào guild. */
    public record PlayerViewDto(long playerId, String username, int level, String guildName,
                                String avatarModelId, int avatarFrameIcon, String roleModelId, String relation,
                                VehicleDto vehicle, DuelDiskDto duelDisk, ArtifactDto artifact, HeartenDto hearten,
                                List<LineupDto> lineups) {
    }

    /** Một đội hình trong LinueupLook: loại (lineup_pb.LINEUPTYPE), nhãn, lực chiến, 5 tướng + Viện Quân. */
    public record LineupDto(int type, String name, long power, List<HeroDto> heroes) {
    }

    public record HeroDto(long instanceId, String name, String modelId, int level, int stars, int race, int quality,
                          long power, boolean relief) {
    }

    /** Màn UISpaceHeroMessage. talents / aidSkills luôn đủ 3 phần tử, null = ô trống. followerRank: nhãn "Grand No.x", 0 = không có. */
    public record HeroViewDto(long instanceId, long originalHeroId, String name, String modelId, int race, int heroType,
                              int level, int stars, int breakthrough, int maxBreakthrough, HeroStatsDto stats,
                              List<HeroSkillDto> skills, List<EquipmentSlotStateDto> equips, List<Integer> soulLevels,
                              List<EquipSuiteBonusDto> equipSuites, List<RuneSlotStateDto> runes,
                              List<HeroTalentDto> talents, List<RelicBriefDto> relics, List<String> relicBonuses,
                              List<HeroSkillDto> aidSkills, HeroGearDto exclusive, HeroGearDto totem,
                              HeroGearDto orbment, HeroGearDto stand, int followerRank) {
    }

    public record HeroSkillDto(String name, long icon, int quality, int level, boolean unlocked, int type,
                               int startRound, int cooldown, String description) {
    }

    public record HeroTalentDto(String code, String name, int grade, String description) {
    }

    /** Vũ Khí Độc Quyền / Totem / Máy Dẫn Lực / Stand; active = false: tướng có thể dùng nhưng chưa trang bị. */
    public record HeroGearDto(boolean active, int id, String name, String description, int icon, int quality,
                              int level, int grade, int star, int maxStar, List<AttrDto> attributes) {
    }

    public record VehicleDto(String name, int modelId, int reformLevel, int strengLevel) {
    }

    /** cards luôn đủ 4 phần tử, null = ô trống. */
    public record DuelDiskDto(int level, int grade, List<DuelCardDto> cards) {
    }

    public record DuelCardDto(int id, String name, int icon, int quality, int star, int evoLevel,
                              String skillName, int skillIcon, String skillDesc) {
    }

    public record ArtifactDto(int id, String name, int icon, int quality, int level, int skillLevel,
                              String skillName, int skillIcon, String skillDesc) {
    }

    public record HeartenDto(int id, String name, int icon, int quality, int level, int skillLevel,
                             String skillName, int skillIcon, String skillDesc) {
    }
}
