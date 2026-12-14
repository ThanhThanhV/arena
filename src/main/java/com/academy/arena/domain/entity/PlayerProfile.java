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

    @Column(length = 40)
    private String equippedArtifactCode;

    @Column(length = 600)
    private String claimedCodexCodes;

    @Column(length = 600)
    private String unlockedCodexCodes;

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

    public long getGems() {
        return gems;
    }

    public void setGems(long gems) {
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

    public long getVersion() {
        return version;
    }

    public void setVersion(long version) {
        this.version = version;
    }
}
