package com.academy.arena.dto;

import java.util.List;

/** DTO cho Epic 13 phần B: thưởng online, nhiệm vụ chính, hộp thư, thẻ thông tin cá nhân, cấu hình client. */
public final class Epic13BDtos {

    private Epic13BDtos() {
    }

    public record OnlineTierDto(int index, int minutes, String rewardLabel, boolean claimed, boolean claimable) {
    }

    public record OnlineRewardDto(int onlineSeconds, List<OnlineTierDto> tiers) {
    }

    public record MainQuestDto(int index, int total, String title, String description, long progress, long target,
                               String rewardLabel, boolean claimable, boolean allDone) {
    }

    public record MailDto(String id, String title, String sender, String body, String attachmentLabel,
                          boolean read, boolean claimed) {
    }

    public record MailboxDto(List<MailDto> mails, int unread, int unclaimed) {
    }

    /** icon: ảnh Honor/honor_<icon> của tôn hiệu gốc, 0 nếu không có; attributes: thuộc tính cộng cho cả đội khi đeo. */
    public record TitleDto(String code, String name, String condition, boolean unlocked, int icon, List<String> attributes) {
    }

    public record HeadFrameDto(int id, int icon, String name, String description, boolean unlocked, boolean equipped) {
    }

    public record ProfileCardDto(Long id, String username, int level, int vipLevel, String titleCode, String titleName,
                                 int highestClearedStage, String guildName, List<TitleDto> titles,
                                 List<HeroShowcaseDto> showcase, int renameCount, long nextRenameGemCost,
                                 String avatarModelId, int avatarFrameId, int avatarFrameIcon,
                                 String roleModelId, List<HeadFrameDto> frames) {
        public ProfileCardDto(Long id, String username, int level, int vipLevel, String titleCode, String titleName,
                              int highestClearedStage, String guildName, List<TitleDto> titles,
                              List<HeroShowcaseDto> showcase, int renameCount, long nextRenameGemCost,
                              String avatarModelId) {
            this(id, username, level, vipLevel, titleCode, titleName, highestClearedStage, guildName, titles, showcase,
                    renameCount, nextRenameGemCost, avatarModelId, 1, 1, avatarModelId, List.of());
        }
        public ProfileCardDto(Long id, String username, int level, int vipLevel, String titleCode, String titleName,
                              int highestClearedStage, String guildName, List<TitleDto> titles,
                              List<HeroShowcaseDto> showcase) {
            this(id, username, level, vipLevel, titleCode, titleName, highestClearedStage, guildName, titles, showcase,
                    0, 0L, null, 1, 1, null, List.of());
        }
    }

    /** race / quality: để FE dựng ô ItemHero giống túi Anh Hùng (khung phẩm chất + icon hệ). */
    public record HeroShowcaseDto(String name, String assetKey, int level, int stars, int race, int quality) {
        public HeroShowcaseDto(String name, String assetKey, int level, int stars) {
            this(name, assetKey, level, stars, 0, 0);
        }
    }

    public record ClientConfigDto(boolean testMode, List<UnlockDto> unlocks) {
    }

    public record UnlockDto(String feature, String name, int level) {
    }
}
