package com.academy.arena.service;

import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.ArtifactInstanceRepository;
import com.academy.arena.repository.DuelDiskProfileRepository;
import com.academy.arena.repository.DuelMonsterRepository;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.GiftcodeRedemptionRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.HeroShardStashRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.academy.arena.repository.QuestProgressRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.ShopDailyStateRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.repository.UserAccountRepository;
import com.academy.arena.repository.WelfareStateRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

@Service
public class GuestCleanupService {

    private static final Logger log = LoggerFactory.getLogger(GuestCleanupService.class);

    private final PlayerProfileRepository playerRepo;
    private final UserAccountRepository userAccountRepo;
    private final HeroInstanceRepository heroRepo;
    private final OriginalHeroInstanceRepository originalHeroRepo;
    private final HeroShardStashRepository heroShardStashRepo;
    private final TalentItemRepository talentItemRepo;
    private final SigilRepository sigilRepo;
    private final RelicRepository relicRepo;
    private final DuelDiskProfileRepository duelDiskProfileRepo;
    private final DuelMonsterRepository duelMonsterRepo;
    private final FormationSlotRepository formationSlotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final OriginalEquipmentInstanceRepository originalEquipmentRepo;
    private final ArtifactInstanceRepository artifactRepo;
    private final InventoryItemRepository inventoryRepo;
    private final PveProgressRepository pveRepo;
    private final ArenaProfileRepository arenaRepo;
    private final GuildMemberRepository guildMemberRepo;
    private final FriendshipRepository friendshipRepo;
    private final GuildRepository guildRepo;
    private final GuildTechRepository guildTechRepo;
    private final QuestProgressRepository questRepo;
    private final WelfareStateRepository welfareRepo;
    private final GiftcodeRedemptionRepository giftcodeRepo;
    private final ShopDailyStateRepository shopDailyRepo;
    private final TransactionTemplate cleanupTransaction;

    public GuestCleanupService(PlayerProfileRepository playerRepo,
                               UserAccountRepository userAccountRepo,
                               HeroInstanceRepository heroRepo,
                               OriginalHeroInstanceRepository originalHeroRepo,
                               HeroShardStashRepository heroShardStashRepo,
                               TalentItemRepository talentItemRepo,
                               SigilRepository sigilRepo,
                               RelicRepository relicRepo,
                               DuelDiskProfileRepository duelDiskProfileRepo,
                               DuelMonsterRepository duelMonsterRepo,
                               FormationSlotRepository formationSlotRepo,
                               EquipmentInstanceRepository equipmentRepo,
                               OriginalEquipmentInstanceRepository originalEquipmentRepo,
                               ArtifactInstanceRepository artifactRepo,
                               InventoryItemRepository inventoryRepo,
                               PveProgressRepository pveRepo,
                               ArenaProfileRepository arenaRepo,
                               GuildMemberRepository guildMemberRepo,
                               FriendshipRepository friendshipRepo,
                               GuildRepository guildRepo,
                               GuildTechRepository guildTechRepo,
                               QuestProgressRepository questRepo,
                               WelfareStateRepository welfareRepo,
                               GiftcodeRedemptionRepository giftcodeRepo,
                               ShopDailyStateRepository shopDailyRepo,
                               PlatformTransactionManager transactionManager) {
        this.playerRepo = playerRepo;
        this.userAccountRepo = userAccountRepo;
        this.heroRepo = heroRepo;
        this.originalHeroRepo = originalHeroRepo;
        this.heroShardStashRepo = heroShardStashRepo;
        this.talentItemRepo = talentItemRepo;
        this.sigilRepo = sigilRepo;
        this.relicRepo = relicRepo;
        this.duelDiskProfileRepo = duelDiskProfileRepo;
        this.duelMonsterRepo = duelMonsterRepo;
        this.formationSlotRepo = formationSlotRepo;
        this.equipmentRepo = equipmentRepo;
        this.originalEquipmentRepo = originalEquipmentRepo;
        this.artifactRepo = artifactRepo;
        this.inventoryRepo = inventoryRepo;
        this.pveRepo = pveRepo;
        this.arenaRepo = arenaRepo;
        this.guildMemberRepo = guildMemberRepo;
        this.friendshipRepo = friendshipRepo;
        this.guildRepo = guildRepo;
        this.guildTechRepo = guildTechRepo;
        this.questRepo = questRepo;
        this.welfareRepo = welfareRepo;
        this.giftcodeRepo = giftcodeRepo;
        this.shopDailyRepo = shopDailyRepo;
        this.cleanupTransaction = new TransactionTemplate(transactionManager);
        this.cleanupTransaction.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    /** Bảng Chinh chiến/túi đồ gốc (thêm sau, tiêm qua setter để không đổi chữ ký constructor). */
    private com.academy.arena.repository.OriginalItemStackRepository originalItemStackRepo;
    private com.academy.arena.repository.OriginalCampaignStateRepository originalCampaignStateRepo;
    private com.academy.arena.repository.ResonanceSlotRepository resonanceSlotRepo;
    private com.academy.arena.repository.OriginalMissionStateRepository originalMissionStateRepo;
    private com.academy.arena.repository.OriginalShopExtrasStateRepository originalShopExtrasRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalProgressRepos(com.academy.arena.repository.OriginalItemStackRepository stacks,
                                         com.academy.arena.repository.OriginalCampaignStateRepository campaign) {
        this.originalItemStackRepo = stacks;
        this.originalCampaignStateRepo = campaign;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setExtraClassicRepos(com.academy.arena.repository.ResonanceSlotRepository resonanceSlots,
                                     com.academy.arena.repository.OriginalMissionStateRepository missionStates,
                                     com.academy.arena.repository.OriginalShopExtrasStateRepository shopExtras) {
        this.resonanceSlotRepo = resonanceSlots;
        this.originalMissionStateRepo = missionStates;
        this.originalShopExtrasRepo = shopExtras;
    }

    private com.academy.arena.repository.OriginalPveStateRepository originalPveStateRepo;
    private com.academy.arena.repository.OriginalHeroUploadStateRepository originalHeroUploadRepo;
    private com.academy.arena.repository.OriginalMailMessageRepository originalMailRepo;
    private com.academy.arena.repository.OriginalVipStateRepository originalVipRepo;
    private com.academy.arena.repository.OriginalBossStateRepository originalBossRepo;
    private com.academy.arena.repository.OriginalRaceTowerStateRepository originalRaceTowerRepo;
    private com.academy.arena.repository.OriginalDuelDiskStateRepository originalDuelDiskRepo;
    private com.academy.arena.repository.OriginalSupportStateRepository originalSupportRepo;
    private com.academy.arena.repository.OriginalArtifactStateRepository originalArtifactRepo;
    private com.academy.arena.repository.OriginalRisksStateRepository originalRisksRepo;
    private com.academy.arena.repository.OriginalLuckyStateRepository originalLuckyRepo;
    private com.academy.arena.repository.OriginalGrailStateRepository originalGrailRepo;
    private com.academy.arena.repository.OriginalChaosStateRepository originalChaosRepo;
    private com.academy.arena.repository.OriginalTreasureDrawLogRepository treasureDrawLogRepo;
    private com.academy.arena.repository.OriginalHallowsStateRepository originalHallowsRepo;
    private com.academy.arena.repository.OriginalArenaStateRepository originalArenaRepo;
    private com.academy.arena.repository.OriginalChampionPlayerRepository championPlayerRepo;
    private com.academy.arena.repository.OriginalChampionGuessRepository championGuessRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setChampionRepos(com.academy.arena.repository.OriginalChampionPlayerRepository championPlayerRepo,
                                 com.academy.arena.repository.OriginalChampionGuessRepository championGuessRepo) {
        this.championPlayerRepo = championPlayerRepo;
        this.championGuessRepo = championGuessRepo;
    }

    private com.academy.arena.repository.OriginalGuildPlayerStateRepository originalGuildPlayerRepo;
    private com.academy.arena.repository.OriginalGuildExtraStateRepository originalGuildExtraRepo;
    private com.academy.arena.repository.OriginalActivityStateRepository originalActivityRepo;
    private com.academy.arena.repository.OriginalFavorStateRepository originalFavorRepo;
    private com.academy.arena.repository.OriginalHeroExpansionStateRepository originalHeroExpansionRepo;
    private com.academy.arena.repository.OriginalBattleVideoRepository originalBattleVideoRepo;
    private com.academy.arena.repository.OriginalVideoUserStateRepository originalVideoUserStateRepo;
    private com.academy.arena.repository.OriginalModeLineupRepository originalModeLineupRepo;
    private com.academy.arena.repository.OriginalResonanceStateRepository originalResonanceStateRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalResonanceStateRepo(com.academy.arena.repository.OriginalResonanceStateRepository repo) {
        this.originalResonanceStateRepo = repo;
    }
    private com.academy.arena.repository.ChatMessageRepository chatMessageRepo;
    private com.academy.arena.repository.ChatBlockRepository chatBlockRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setChatBlockRepo(com.academy.arena.repository.ChatBlockRepository chatBlockRepo) { this.chatBlockRepo = chatBlockRepo; }

    private com.academy.arena.repository.OriginalEquipComposeLogRepository originalEquipComposeLogRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalEquipComposeLogRepo(com.academy.arena.repository.OriginalEquipComposeLogRepository repo) {
        this.originalEquipComposeLogRepo = repo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalModeLineupRepo(com.academy.arena.repository.OriginalModeLineupRepository originalModeLineupRepo) {
        this.originalModeLineupRepo = originalModeLineupRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setChatMessageRepo(com.academy.arena.repository.ChatMessageRepository chatMessageRepo) {
        this.chatMessageRepo = chatMessageRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalVideoRepos(com.academy.arena.repository.OriginalBattleVideoRepository videoRepo,
                                      com.academy.arena.repository.OriginalVideoUserStateRepository userStateRepo) {
        this.originalBattleVideoRepo = videoRepo;
        this.originalVideoUserStateRepo = userStateRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalHeroExpansionRepo(com.academy.arena.repository.OriginalHeroExpansionStateRepository repo) {
        this.originalHeroExpansionRepo = repo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalFavorRepo(com.academy.arena.repository.OriginalFavorStateRepository favorRepo) {
        this.originalFavorRepo = favorRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalPveRepo(com.academy.arena.repository.OriginalPveStateRepository pve) {
        this.originalPveStateRepo = pve;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalHeroUploadRepo(com.academy.arena.repository.OriginalHeroUploadStateRepository heroUpload) {
        this.originalHeroUploadRepo = heroUpload;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalMailRepo(com.academy.arena.repository.OriginalMailMessageRepository mailRepo) {
        this.originalMailRepo = mailRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalVipRepo(com.academy.arena.repository.OriginalVipStateRepository vipRepo) {
        this.originalVipRepo = vipRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalBossRepo(com.academy.arena.repository.OriginalBossStateRepository bossRepo) {
        this.originalBossRepo = bossRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalRaceTowerRepo(com.academy.arena.repository.OriginalRaceTowerStateRepository raceTowerRepo) {
        this.originalRaceTowerRepo = raceTowerRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalArtifactRepo(com.academy.arena.repository.OriginalArtifactStateRepository artifactRepo) {
        this.originalArtifactRepo = artifactRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalSupportRepo(com.academy.arena.repository.OriginalSupportStateRepository supportRepo) {
        this.originalSupportRepo = supportRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalDuelDiskRepo(com.academy.arena.repository.OriginalDuelDiskStateRepository duelDiskRepo) {
        this.originalDuelDiskRepo = duelDiskRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalRisksRepo(com.academy.arena.repository.OriginalRisksStateRepository risksRepo) {
        this.originalRisksRepo = risksRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalLuckyRepo(com.academy.arena.repository.OriginalLuckyStateRepository luckyRepo) {
        this.originalLuckyRepo = luckyRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalChaosRepo(com.academy.arena.repository.OriginalChaosStateRepository chaosRepo) {
        this.originalChaosRepo = chaosRepo;
    }

    private final java.util.List<java.util.function.Consumer<Long>> modeCleaners = new java.util.ArrayList<>();

    /** Bảng của các chế độ Mạo Hiểm làm từ v243. */
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setTrialRepos(com.academy.arena.repository.OriginalTrialStateRepository trialRepo,
                              com.academy.arena.repository.OriginalHeroLeaseRepository leaseRepo) {
        modeCleaners.add(trialRepo::deleteByPlayerId);
        modeCleaners.add(leaseRepo::deleteByPlayerId);
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setTempleRepos(com.academy.arena.repository.OriginalTempleSeatRepository seatRepo,
                               com.academy.arena.repository.OriginalTempleStateRepository stateRepo) {
        modeCleaners.add(seatRepo::releaseHolder);
        modeCleaners.add(stateRepo::deleteByPlayerId);
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setTotemCardRepo(com.academy.arena.repository.OriginalTotemCardRepository cardRepo) { modeCleaners.add(cardRepo::deleteByPlayerId); }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setModeRunRepo(com.academy.arena.repository.OriginalModeRunRepository runRepo) { modeCleaners.add(runRepo::deleteByPlayerId); }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setGrailRepos(com.academy.arena.repository.OriginalGrailStateRepository grailRepo,
                              com.academy.arena.repository.OriginalTreasureDrawLogRepository drawLogRepo) {
        this.originalGrailRepo = grailRepo;
        this.treasureDrawLogRepo = drawLogRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalHallowsRepo(com.academy.arena.repository.OriginalHallowsStateRepository hallowsRepo) {
        this.originalHallowsRepo = hallowsRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalArenaRepo(com.academy.arena.repository.OriginalArenaStateRepository arenaRepo) {
        this.originalArenaRepo = arenaRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalGuildPlayerRepo(com.academy.arena.repository.OriginalGuildPlayerStateRepository guildPlayerRepo) {
        this.originalGuildPlayerRepo = guildPlayerRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalGuildExtraRepo(com.academy.arena.repository.OriginalGuildExtraStateRepository guildExtraRepo) {
        this.originalGuildExtraRepo = guildExtraRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalActivityRepo(com.academy.arena.repository.OriginalActivityStateRepository activityRepo) {
        this.originalActivityRepo = activityRepo;
    }

    /**
     * Xóa hoàn toàn hồ sơ Guest chưa gắn tài khoản và toàn bộ dữ liệu con liên quan.
     * Dùng khóa mức dòng PESSIMISTIC_WRITE để tránh race condition với luồng Đăng ký tài khoản.
     */
    @Transactional
    public boolean purgeOrphanGuest(Long playerId) {
        return purgeOrphanGuest(playerId, null);
    }

    private boolean purgeOrphanGuest(Long playerId, Instant staleCutoff) {
        if (playerId == null) {
            return false;
        }
        Optional<PlayerProfile> lockedProfile = playerRepo.findByIdForUpdate(playerId);
        if (lockedProfile.isEmpty() || userAccountRepo.findByPlayerId(playerId).isPresent()) {
            return false;
        }
        PlayerProfile profile = lockedProfile.get();
        if (staleCutoff != null) {
            Instant lastActivity = profile.getLastActiveAt() != null
                    ? profile.getLastActiveAt()
                    : profile.getLastAfkClaimAt();
            // Re-check after acquiring the row lock: the Guest may have become active
            // after the scheduler selected its stale-candidate list.
            if (lastActivity == null || !lastActivity.isBefore(staleCutoff)) {
                return false;
            }
        }

        Optional<GuildMember> memberOpt = guildMemberRepo.findByPlayerId(playerId);
        if (memberOpt.isPresent()) {
            GuildMember member = memberOpt.get();
            if (member.getGuildId() != null) {
                Optional<Guild> guildOpt = guildRepo.findByIdForUpdate(member.getGuildId());
                if (guildOpt.isPresent()) {
                    Guild guild = guildOpt.get();
                    boolean wasLeader = "Hội Trưởng".equals(member.getRoleTitle());
                    int nextCount = Math.max(0, guild.getMemberCount() - 1);
                    if (!guild.isNpc() && nextCount == 0) {
                        if (originalGuildExtraRepo != null) {
                            originalGuildExtraRepo.deleteByGuildId(guild.getId());
                        }
                        guildRepo.delete(guild);
                    } else {
                        guild.setMemberCount(nextCount);
                        guildRepo.save(guild);
                        if (!guild.isNpc() && wasLeader) {
                            guildMemberRepo.findFirstByGuildIdAndPlayerIdNotOrderByIdAsc(guild.getId(), playerId)
                                    .ifPresent(successor -> {
                                        successor.setRoleTitle("Hội Trưởng");
                                        guildMemberRepo.save(successor);
                                    });
                        }
                    }
                }
            }
            guildMemberRepo.deleteByPlayerId(playerId);
        }

        // Xóa quan hệ xã hội ở cả hai chiều để không còn lời mời/quà trỏ tới Guest đã bị xóa.
        friendshipRepo.deleteByPlayerIdOrFriendId(playerId, playerId);

        // Delete hero-referencing child tables first, then heroes and player-scoped state
        formationSlotRepo.deleteByPlayerId(playerId);
        if (originalModeLineupRepo != null) originalModeLineupRepo.deleteByPlayerId(playerId);
        equipmentRepo.deleteByPlayerId(playerId);
        sigilRepo.deleteByPlayerId(playerId);
        relicRepo.deleteByPlayerId(playerId);
        talentItemRepo.deleteByPlayerId(playerId);
        duelMonsterRepo.deleteByPlayerId(playerId);
        duelDiskProfileRepo.deleteByPlayerId(playerId);
        artifactRepo.deleteByPlayerId(playerId);
        heroRepo.deleteByPlayerId(playerId);
        originalHeroRepo.deleteByPlayerId(playerId);
        originalEquipmentRepo.deleteByPlayerId(playerId);
        heroShardStashRepo.deleteByPlayerId(playerId);
        inventoryRepo.deleteByPlayerId(playerId);
        pveRepo.deleteByPlayerId(playerId);
        arenaRepo.deleteByPlayerId(playerId);
        guildTechRepo.deleteByPlayerId(playerId);
        questRepo.deleteByPlayerId(playerId);
        welfareRepo.deleteByPlayerId(playerId);
        giftcodeRepo.deleteByPlayerId(playerId);
        shopDailyRepo.deleteByPlayerId(playerId);
        if (originalItemStackRepo != null) originalItemStackRepo.deleteByPlayerId(playerId);
        if (originalCampaignStateRepo != null) originalCampaignStateRepo.deleteByPlayerId(playerId);
        if (resonanceSlotRepo != null) resonanceSlotRepo.deleteByPlayerId(playerId);
        if (originalMissionStateRepo != null) originalMissionStateRepo.deleteByPlayerId(playerId);
        if (originalShopExtrasRepo != null) originalShopExtrasRepo.deleteByPlayerId(playerId);
        if (originalPveStateRepo != null) originalPveStateRepo.deleteByPlayerId(playerId);
        if (originalHeroUploadRepo != null) originalHeroUploadRepo.deleteByPlayerId(playerId);
        if (originalMailRepo != null) originalMailRepo.deleteByPlayerId(playerId);
        if (originalVipRepo != null) originalVipRepo.deleteByPlayerId(playerId);
        if (originalBossRepo != null) originalBossRepo.deleteByPlayerId(playerId);
        if (originalRaceTowerRepo != null) originalRaceTowerRepo.deleteByPlayerId(playerId);
        if (originalDuelDiskRepo != null) originalDuelDiskRepo.deleteByPlayerId(playerId);
        if (originalSupportRepo != null) originalSupportRepo.deleteByPlayerId(playerId);
        if (originalArtifactRepo != null) originalArtifactRepo.deleteByPlayerId(playerId);
        if (originalRisksRepo != null) originalRisksRepo.deleteByPlayerId(playerId);
        if (originalLuckyRepo != null) originalLuckyRepo.deleteByPlayerId(playerId);
        if (originalGrailRepo != null) originalGrailRepo.deleteByPlayerId(playerId);
        if (originalChaosRepo != null) originalChaosRepo.deleteByPlayerId(playerId);
        modeCleaners.forEach(c -> c.accept(playerId));
        if (treasureDrawLogRepo != null) treasureDrawLogRepo.deleteByPlayerId(playerId);
        if (originalHallowsRepo != null) originalHallowsRepo.deleteByPlayerId(playerId);
        if (originalArenaRepo != null) originalArenaRepo.deleteByPlayerId(playerId);
        if (championPlayerRepo != null) championPlayerRepo.deleteByPlayerId(playerId);
        if (championGuessRepo != null) championGuessRepo.deleteByPlayerId(playerId);
        if (originalGuildPlayerRepo != null) originalGuildPlayerRepo.deleteByPlayerId(playerId);
        if (originalActivityRepo != null) originalActivityRepo.deleteByPlayerId(playerId);
        if (originalFavorRepo != null) originalFavorRepo.deleteByPlayerId(playerId);
        if (originalHeroExpansionRepo != null) originalHeroExpansionRepo.deleteByPlayerId(playerId);
        if (originalBattleVideoRepo != null) originalBattleVideoRepo.deleteByOwnerPlayerId(playerId);
        if (originalVideoUserStateRepo != null) originalVideoUserStateRepo.deleteByPlayerId(playerId);
        if (chatMessageRepo != null) {
            chatMessageRepo.deleteBySenderId(playerId);
            chatMessageRepo.deleteByReceiverId(playerId);
        }
        if (chatBlockRepo != null) chatBlockRepo.deleteByPlayerIdOrBlockedId(playerId, playerId);
        if (originalEquipComposeLogRepo != null) originalEquipComposeLogRepo.deleteByPlayerId(playerId);
        if (originalResonanceStateRepo != null) originalResonanceStateRepo.deleteByPlayerId(playerId);
        playerRepo.delete(profile);
        return true;
    }

    /**
     * Guest không hoạt động quá khoảng này mới bị dọn. Mặc định 24 giờ (test dùng giá trị này);
     * application.properties đặt bằng thời hạn phiên (30 ngày) để Khách còn phiên hợp lệ không bị xóa dữ liệu.
     */
    @Value("${academy.guest.stale-after:24h}")
    private Duration staleAfter = Duration.ofHours(24);

    /**
     * Quét định kỳ các hồ sơ Guest quá {@code academy.guest.stale-after} không hoạt động (dựa trên lastActiveAt).
     */
    @Scheduled(fixedDelayString = "${academy.guest.cleanup-interval-ms:3600000}")
    public int purgeStaleOrphanGuests() {
        Instant cutoff = Instant.now().minus(staleAfter);
        List<PlayerProfile> stale = playerRepo.findStaleGuestProfiles(cutoff);
        int purged = 0;
        for (PlayerProfile p : stale) {
            try {
                Boolean removed = cleanupTransaction.execute(status ->
                        purgeOrphanGuest(p.getId(), cutoff));
                if (Boolean.TRUE.equals(removed)) {
                    purged++;
                }
            } catch (RuntimeException ex) {
                // One corrupt/conflicting Guest must not roll back the entire cleanup batch.
                log.warn("Không thể dọn Guest {} trong lượt này; sẽ thử lại ở lượt kế tiếp.", p.getId(), ex);
            }
        }
        return purged;
    }
}
