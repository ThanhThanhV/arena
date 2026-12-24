package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.FormationPattern;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import java.time.Instant;
import java.time.LocalDate;

@Entity
@Table(name = "player_profiles")
public class PlayerProfile {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 60)
    private String username;

    @Column(nullable = false)
    private int playerLevel;

    @Column(nullable = false)
    private long gold;

    @Column(nullable = false)
    private long heroExp;

    @Column(nullable = false)
    private long breakthroughStones;

    @Column(nullable = false)
    private long gems;

    @Column(nullable = false)
    private int summonTickets;

    @Column(nullable = false)
    private int highestClearedStage;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private FormationPattern formationPattern;

    @Column(nullable = false)
    private int pityCounter;

    @Column(nullable = false)
    private Instant lastAfkClaimAt;

    @Column
    private Instant lastActiveAt;

    @Column(nullable = false)
    private int quickBattleUsedToday;

    @Column(nullable = false)
    private LocalDate quickBattleResetDate;

    @Column
    private Long soulCoins;

    @Column
    private Long talentEssence;

    // Mảnh Ấn Ký: nhận khi tách Thiên Phú / Ấn Ký (như game gốc). Khác Tinh Hoa Thiên Phú (chỉ bán trong Tiệm).
    @Column(columnDefinition = "bigint default 0")
    private Long sigilShards;

    @Column(length = 40)
    private String equippedArtifactCode;

    @Column(length = 600)
    private String claimedCodexCodes;

    @Column(length = 600)
    private String unlockedCodexCodes;

    // Epic 11 / BL-51 — Triệu Hồi theo bản gốc (Thường / Cao cấp / Tình bạn + điểm triệu hồi 1000)
    @Column(nullable = false, columnDefinition = "int default 0")
    private int normalSummonTickets;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int summonPoints;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int friendshipPoints;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int originalSsPityCounter;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int originalNormalPulls;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int originalPremiumPulls;

    @Column(length = 1200)
    private String originalCodexClaimedIds;

    @Column(length = 2000)
    private String originalOwnedModelIds;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int resonanceExtraSlots;

    @Column
    private LocalDate lastFreeNormalSummon;

    @Column
    private LocalDate lastFreePremiumSummon;

    // Epic 13 / BL-59 Tầm Bảo, BL-60 Triệu Hồi Hệ, BL-61 Lịch Luyện (lưu trong hồ sơ để dọn Khách tự động)
    @Column(nullable = false, columnDefinition = "int default 0")
    private int treasureNormalTickets;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int treasurePremiumTickets;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int treasureLuck;

    @Column(length = 40)
    private String treasureMilestones;

    @Column(length = 400)
    private String treasureWheel;

    @Column
    private Instant treasureFreeRefreshAt;

    @Column(length = 800)
    private String treasureHistory;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int magicCrystals;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int transmuteOrders;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int heroCards;

    /** Triệu Hồi Hệ (UIHighCall.lua): ứng viên Chuyển Đổi đang chờ Lưu / Hủy. */
    @Column
    private Long pendingProphetInstanceId;

    @Column
    private Long pendingProphetHeroId;

    @Column(length = 2400)
    private String bountyBoard;

    @Column
    private LocalDate bountyDate;

    // Epic 13B / BL-63 — thưởng online, nhiệm vụ chính, hộp thư, tôn hiệu
    @Column
    private LocalDate onlineDate;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int onlineSeconds;

    @Column
    private Instant onlineLastBeat;

    @Column(length = 40)
    private String onlineClaimed;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int mainQuestIndex;

    @Column(length = 200)
    private String mailClaimed;

    @Column(length = 200)
    private String mailRead;

    @Column(length = 40)
    private String titleCode;

    /** Nhóm 3 — số quà tình bạn đã nhận trong ngày friendGiftDate. */
    private LocalDate friendGiftDate;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int friendGiftClaims;

    /** Skin đã sở hữu (CSV mã skin). */
    @Column(length = 400)
    private String ownedSkins;

    /** Chiến Lệnh (BL-64): mùa hiện tại (ngày bắt đầu), XP, gói Cao cấp, các cấp đã nhận (CSV). */
    private LocalDate passSeasonStart;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int passXp;

    @Column(nullable = false, columnDefinition = "boolean default false")
    private boolean passPremium;

    @Column(length = 200)
    private String passFreeClaimed;

    @Column(length = 200)
    private String passPremiumClaimed;

    private LocalDate passBattleXpDate;

    @Column(nullable = false, columnDefinition = "int default 0")
    private int passBattleXpToday;

    @Column(name = "rename_count")
    private Integer renameCount = 0;

    @Column(name = "avatar_model_id", length = 32)
    private String avatarModelId;

    /** F26: Khung AVA (TAB_RoleHeadFrame.id, mặc định 1 = Học viên). */
    @Column(name = "avatar_frame_id")
    private Integer avatarFrameId;

    /** F26: Hình tượng đại diện nhân vật (TAB_RoleModel). */
    @Column(name = "role_model_id", length = 32)
    private String roleModelId;

    /** F26: Danh sách ID mốc TAB_RankReward đã nhận thưởng. */
    @Column(name = "claimed_rank_rewards_json", columnDefinition = "TEXT")
    private String claimedRankRewardsJson;

    /** F26: Số quà bạn bè đã gửi trong ngày friendGiftDate (TAB_Gift[1]: 10 lần đầu/ngày thưởng 10.000 Vàng). */
    @Column(name = "friend_gift_send_count")
    private Integer friendGiftSendCount;

    @Column(name = "guide_enabled")
    private Boolean guideEnabled = Boolean.TRUE;

    @Column(name = "completed_guides_csv", length = 2000)
    private String completedGuidesCsv;

    /** Bộ đếm bảo hiểm tích lũy Triệu Hồi Hệ theo 4 pha lê (TAB_ProphetCrystal.Ensure: 10/10/10/20). */
    @Column(name = "faction_pity_json", length = 200)
    private String factionPityJson;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private long version = 0L;

    public PlayerProfile() {
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public String getUsername() {
        return username;
    }

    public void setUsername(String username) {
        this.username = username;
    }

    public int getPlayerLevel() {
        return playerLevel;
    }

    public void setPlayerLevel(int playerLevel) {
        this.playerLevel = playerLevel;
    }

    public long getGold() {
        return gold;
    }

    public void setGold(long gold) {
        this.gold = gold;
    }

    public long getHeroExp() {
        return heroExp;
    }

    public void setHeroExp(long heroExp) {
        this.heroExp = heroExp;
    }

    public long getBreakthroughStones() {
        return breakthroughStones;
    }

    public void setBreakthroughStones(long breakthroughStones) {
        this.breakthroughStones = breakthroughStones;
    }

    /** Tổng Kim Cương đã tiêu từ khi có cột này, dùng cho các sự kiện tính theo tiêu phí. */
    @Column(name = "gems_spent")
    private Long gemsSpent;

    public long getGemsSpent() { return gemsSpent == null ? 0 : gemsSpent; }

    public long getGems() {
        return gems;
    }

    public void setGems(long gems) {
        if (gems < this.gems) gemsSpent = getGemsSpent() + this.gems - gems;
        this.gems = gems;
    }

    public int getSummonTickets() {
        return summonTickets;
    }

    public void setSummonTickets(int summonTickets) {
        this.summonTickets = summonTickets;
    }

    public int getHighestClearedStage() {
        return highestClearedStage;
    }

    public void setHighestClearedStage(int highestClearedStage) {
        this.highestClearedStage = highestClearedStage;
    }

    public FormationPattern getFormationPattern() {
        return formationPattern;
    }

    public void setFormationPattern(FormationPattern formationPattern) {
        this.formationPattern = formationPattern;
    }

    public int getPityCounter() {
        return pityCounter;
    }

    public void setPityCounter(int pityCounter) {
        this.pityCounter = pityCounter;
    }

    public Instant getLastAfkClaimAt() {
        return lastAfkClaimAt;
    }

    public void setLastAfkClaimAt(Instant lastAfkClaimAt) {
        this.lastAfkClaimAt = lastAfkClaimAt;
    }

    public Instant getLastActiveAt() {
        return lastActiveAt;
    }

    public void setLastActiveAt(Instant lastActiveAt) {
        this.lastActiveAt = lastActiveAt;
    }

    public int getQuickBattleUsedToday() {
        return quickBattleUsedToday;
    }

    public void setQuickBattleUsedToday(int quickBattleUsedToday) {
        this.quickBattleUsedToday = quickBattleUsedToday;
    }

    public LocalDate getQuickBattleResetDate() {
        return quickBattleResetDate;
    }

    public void setQuickBattleResetDate(LocalDate quickBattleResetDate) {
        this.quickBattleResetDate = quickBattleResetDate;
    }

    public long getSoulCoins() {
        return soulCoins == null ? 0L : soulCoins;
    }

    public void setSoulCoins(long soulCoins) {
        this.soulCoins = soulCoins;
    }

    public boolean hasTalentEssenceInitialized() {
        return talentEssence != null;
    }

    public long getTalentEssence() {
        return talentEssence == null ? 0L : talentEssence;
    }

    public void setTalentEssence(long talentEssence) {
        this.talentEssence = Math.max(0L, talentEssence);
    }

    public long getSigilShards() {
        return sigilShards == null ? 0L : sigilShards;
    }

    public void setSigilShards(long sigilShards) {
        this.sigilShards = Math.max(0L, sigilShards);
    }

    public String getEquippedArtifactCode() {
        return equippedArtifactCode;
    }

    public void setEquippedArtifactCode(String equippedArtifactCode) {
        this.equippedArtifactCode = equippedArtifactCode;
    }

    public String getClaimedCodexCodes() {
        return claimedCodexCodes;
    }

    public void setClaimedCodexCodes(String claimedCodexCodes) {
        this.claimedCodexCodes = claimedCodexCodes;
    }

    public String getUnlockedCodexCodes() {
        return unlockedCodexCodes;
    }

    public void setUnlockedCodexCodes(String unlockedCodexCodes) {
        this.unlockedCodexCodes = unlockedCodexCodes;
    }

    public int getNormalSummonTickets() {
        return normalSummonTickets;
    }

    public void setNormalSummonTickets(int normalSummonTickets) {
        this.normalSummonTickets = normalSummonTickets;
    }

    public int getSummonPoints() {
        return summonPoints;
    }

    public void setSummonPoints(int summonPoints) {
        this.summonPoints = summonPoints;
    }

    public int getFriendshipPoints() {
        return friendshipPoints;
    }

    public void setFriendshipPoints(int friendshipPoints) {
        this.friendshipPoints = friendshipPoints;
    }

    public LocalDate getLastFreeNormalSummon() {
        return lastFreeNormalSummon;
    }

    public void setLastFreeNormalSummon(LocalDate lastFreeNormalSummon) {
        this.lastFreeNormalSummon = lastFreeNormalSummon;
    }

    public LocalDate getLastFreePremiumSummon() {
        return lastFreePremiumSummon;
    }

    public void setLastFreePremiumSummon(LocalDate lastFreePremiumSummon) {
        this.lastFreePremiumSummon = lastFreePremiumSummon;
    }

    public int getTreasureNormalTickets() {
        return treasureNormalTickets;
    }

    public void setTreasureNormalTickets(int treasureNormalTickets) {
        this.treasureNormalTickets = treasureNormalTickets;
    }

    public int getTreasurePremiumTickets() {
        return treasurePremiumTickets;
    }

    public void setTreasurePremiumTickets(int treasurePremiumTickets) {
        this.treasurePremiumTickets = treasurePremiumTickets;
    }

    public int getTreasureLuck() {
        return treasureLuck;
    }

    public void setTreasureLuck(int treasureLuck) {
        this.treasureLuck = treasureLuck;
    }

    public String getTreasureMilestones() {
        return treasureMilestones;
    }

    public void setTreasureMilestones(String treasureMilestones) {
        this.treasureMilestones = treasureMilestones;
    }

    public String getTreasureWheel() {
        return treasureWheel;
    }

    public void setTreasureWheel(String treasureWheel) {
        this.treasureWheel = treasureWheel;
    }

    public Instant getTreasureFreeRefreshAt() {
        return treasureFreeRefreshAt;
    }

    public void setTreasureFreeRefreshAt(Instant treasureFreeRefreshAt) {
        this.treasureFreeRefreshAt = treasureFreeRefreshAt;
    }

    public String getTreasureHistory() {
        return treasureHistory;
    }

    public void setTreasureHistory(String treasureHistory) {
        this.treasureHistory = treasureHistory;
    }

    public int getMagicCrystals() {
        return magicCrystals;
    }

    public void setMagicCrystals(int magicCrystals) {
        this.magicCrystals = magicCrystals;
    }

    public int getTransmuteOrders() {
        return transmuteOrders;
    }

    public void setTransmuteOrders(int transmuteOrders) {
        this.transmuteOrders = transmuteOrders;
    }

    public int getHeroCards() {
        return heroCards;
    }

    public void setHeroCards(int heroCards) {
        this.heroCards = heroCards;
    }

    public String getBountyBoard() {
        return bountyBoard;
    }

    public void setBountyBoard(String bountyBoard) {
        this.bountyBoard = bountyBoard;
    }

    public LocalDate getBountyDate() {
        return bountyDate;
    }

    public void setBountyDate(LocalDate bountyDate) {
        this.bountyDate = bountyDate;
    }

    public LocalDate getOnlineDate() {
        return onlineDate;
    }

    public void setOnlineDate(LocalDate onlineDate) {
        this.onlineDate = onlineDate;
    }

    public int getOnlineSeconds() {
        return onlineSeconds;
    }

    public void setOnlineSeconds(int onlineSeconds) {
        this.onlineSeconds = onlineSeconds;
    }

    public Instant getOnlineLastBeat() {
        return onlineLastBeat;
    }

    public void setOnlineLastBeat(Instant onlineLastBeat) {
        this.onlineLastBeat = onlineLastBeat;
    }

    public String getOnlineClaimed() {
        return onlineClaimed;
    }

    public void setOnlineClaimed(String onlineClaimed) {
        this.onlineClaimed = onlineClaimed;
    }

    public int getMainQuestIndex() {
        return mainQuestIndex;
    }

    public void setMainQuestIndex(int mainQuestIndex) {
        this.mainQuestIndex = mainQuestIndex;
    }

    public String getMailClaimed() {
        return mailClaimed;
    }

    public void setMailClaimed(String mailClaimed) {
        this.mailClaimed = mailClaimed;
    }

    public String getMailRead() {
        return mailRead;
    }

    public void setMailRead(String mailRead) {
        this.mailRead = mailRead;
    }

    public String getOwnedSkins() { return ownedSkins; }
    public void setOwnedSkins(String v) { this.ownedSkins = v; }
    public LocalDate getPassSeasonStart() { return passSeasonStart; }
    public void setPassSeasonStart(LocalDate v) { this.passSeasonStart = v; }
    public int getPassXp() { return passXp; }
    public void setPassXp(int v) { this.passXp = v; }
    public boolean isPassPremium() { return passPremium; }
    public void setPassPremium(boolean v) { this.passPremium = v; }
    public String getPassFreeClaimed() { return passFreeClaimed; }
    public void setPassFreeClaimed(String v) { this.passFreeClaimed = v; }
    public String getPassPremiumClaimed() { return passPremiumClaimed; }
    public void setPassPremiumClaimed(String v) { this.passPremiumClaimed = v; }
    public LocalDate getPassBattleXpDate() { return passBattleXpDate; }
    public void setPassBattleXpDate(LocalDate v) { this.passBattleXpDate = v; }
    public int getPassBattleXpToday() { return passBattleXpToday; }
    public void setPassBattleXpToday(int v) { this.passBattleXpToday = v; }

    public LocalDate getFriendGiftDate() {
        return friendGiftDate;
    }

    public void setFriendGiftDate(LocalDate friendGiftDate) {
        this.friendGiftDate = friendGiftDate;
    }

    public int getFriendGiftClaims() {
        return friendGiftClaims;
    }

    public void setFriendGiftClaims(int friendGiftClaims) {
        this.friendGiftClaims = friendGiftClaims;
    }

    public String getTitleCode() {
        return titleCode;
    }

    public void setTitleCode(String titleCode) {
        this.titleCode = titleCode;
    }

    public int getOriginalSsPityCounter() {
        return originalSsPityCounter;
    }

    public void setOriginalSsPityCounter(int originalSsPityCounter) {
        this.originalSsPityCounter = originalSsPityCounter;
    }

    public int getOriginalNormalPulls() {
        return originalNormalPulls;
    }

    public void setOriginalNormalPulls(int originalNormalPulls) {
        this.originalNormalPulls = originalNormalPulls;
    }

    public int getOriginalPremiumPulls() {
        return originalPremiumPulls;
    }

    public void setOriginalPremiumPulls(int originalPremiumPulls) {
        this.originalPremiumPulls = originalPremiumPulls;
    }

    public String getOriginalCodexClaimedIds() {
        return originalCodexClaimedIds;
    }

    public void setOriginalCodexClaimedIds(String originalCodexClaimedIds) {
        this.originalCodexClaimedIds = originalCodexClaimedIds;
    }

    public String getOriginalOwnedModelIds() {
        return originalOwnedModelIds;
    }

    public void setOriginalOwnedModelIds(String originalOwnedModelIds) {
        this.originalOwnedModelIds = originalOwnedModelIds;
    }

    public int getResonanceExtraSlots() {
        return resonanceExtraSlots;
    }

    public void setResonanceExtraSlots(int resonanceExtraSlots) {
        this.resonanceExtraSlots = Math.max(0, resonanceExtraSlots);
    }

    public Long getPendingProphetInstanceId() {
        return pendingProphetInstanceId;
    }

    public void setPendingProphetInstanceId(Long pendingProphetInstanceId) {
        this.pendingProphetInstanceId = pendingProphetInstanceId;
    }

    public Long getPendingProphetHeroId() {
        return pendingProphetHeroId;
    }

    public void setPendingProphetHeroId(Long pendingProphetHeroId) {
        this.pendingProphetHeroId = pendingProphetHeroId;
    }

    public int getRenameCount() {
        return renameCount == null ? 0 : renameCount;
    }

    public void setRenameCount(int renameCount) {
        this.renameCount = Math.max(0, renameCount);
    }

    public String getAvatarModelId() {
        return avatarModelId;
    }

    public void setAvatarModelId(String avatarModelId) {
        this.avatarModelId = avatarModelId;
    }

    public int getAvatarFrameId() {
        return avatarFrameId == null || avatarFrameId <= 0 ? 1 : avatarFrameId;
    }

    public void setAvatarFrameId(Integer avatarFrameId) {
        this.avatarFrameId = avatarFrameId;
    }

    public String getRoleModelId() {
        return roleModelId;
    }

    public void setRoleModelId(String roleModelId) {
        this.roleModelId = roleModelId;
    }

    public String getClaimedRankRewardsJson() {
        return claimedRankRewardsJson;
    }

    public void setClaimedRankRewardsJson(String claimedRankRewardsJson) {
        this.claimedRankRewardsJson = claimedRankRewardsJson;
    }

    public int getFriendGiftSendCount() {
        return friendGiftSendCount == null ? 0 : friendGiftSendCount;
    }

    public void setFriendGiftSendCount(int friendGiftSendCount) {
        this.friendGiftSendCount = friendGiftSendCount;
    }

    public boolean isGuideEnabled() {
        return guideEnabled == null || guideEnabled;
    }

    public void setGuideEnabled(boolean guideEnabled) {
        this.guideEnabled = guideEnabled;
    }

    public String getCompletedGuidesCsv() {
        return completedGuidesCsv;
    }

    public void setCompletedGuidesCsv(String completedGuidesCsv) {
        this.completedGuidesCsv = completedGuidesCsv;
    }

    public String getFactionPityJson() {
        return factionPityJson;
    }

    public void setFactionPityJson(String factionPityJson) {
        this.factionPityJson = factionPityJson;
    }

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
