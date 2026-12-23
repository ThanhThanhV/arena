package com.academy.arena.dto;

import java.util.List;

/** DTO cho Thần Khí Ảo Hóa (UIMagicMagically). */
public final class OriginalArtifactSkinDtos {

    private OriginalArtifactSkinDtos() {
    }

    public record SkinItemDto(int itemId, String name, int icon, int quality, long owned, long required) { }

    /**
     * @param owned     đang có hiệu lực (kể cả dùng thử)
     * @param expiresAt mốc hết hạn (epoch ms), 0 nếu vĩnh viễn hoặc chưa có
     * @param wornBy    Thần Khí đang mang hình dáng này, 0 nếu không
     * @param trialItem thẻ 7 ngày, null nếu đã có vĩnh viễn
     */
    public record SkinDto(int type, int configId, String name, int shape, String desc, boolean owned, long expiresAt,
                          int level, int maxLevel, List<OriginalArtifactDtos.AttrDto> attrs,
                          SkinItemDto activateCost, List<SkinItemDto> upgradeCosts, SkinItemDto trialItem, int wornBy) { }

    public record SkinOverviewDto(List<SkinDto> skins, List<OriginalArtifactDtos.AttrDto> totalAttrs, String message) { }
}
