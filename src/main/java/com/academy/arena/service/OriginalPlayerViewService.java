package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.OriginalHeroExpansionDtos.AidSkillDto;
import com.academy.arena.dto.OriginalHeroExpansionDtos.AttrDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.HeroDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.HeroGearDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.HeroSkillDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.HeroTalentDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.HeroViewDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.LineupDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.PlayerViewDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.VehicleDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Dữ liệu màn "Chi tiết người chơi" (UIChatAdd.lua): đội hình theo từng chế độ kèm lực chiến,
 * Chiến Xa, Duel Disk, Thần Khí, Tiếp Ứng. Lực chiến dùng chung công thức với Bảng Xếp Hạng / trận đấu.
 */
@Service
public class OriginalPlayerViewService {

    /** UIChatAdd.lua: self.lines {1,6,9,15,19,35} + self.des {966,1020,1027,2351,2930,4302}. */
    private static final Map<Integer, String> LINEUP_NAMES = new LinkedHashMap<>();

    static {
        LINEUP_NAMES.put(OriginalLineupType.LEVEL.getCode(), "Đội hình chiến đấu chính");
        LINEUP_NAMES.put(OriginalLineupType.RANKDEF.getCode(), "Đấu Trường");
        LINEUP_NAMES.put(OriginalLineupType.ZONEARENA.getCode(), "Giải Đấu Võ Đạo");
        LINEUP_NAMES.put(OriginalLineupType.TEAM.getCode(), "Giải Guild Anh Hùng");
        LINEUP_NAMES.put(OriginalLineupType.TOPCOMPETITION.getCode(), "Giải Bậc Chí Tôn");
        LINEUP_NAMES.put(OriginalLineupType.ARRANGE.getCode(), "Đội hình so tài");
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final PlayerExtrasService extras;
    private final FriendshipRepository friendRepo;
    private final CombatTeamBuilderService teamBuilder;
    private final FormationSlotRepository slotRepo;
    private final OriginalModeLineupRepository modeLineupRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalSupportVehicleService vehicleService;
    private final OriginalDuelDiskService duelDiskService;
    private final OriginalArtifactService artifactService;
    private final OriginalSupportService supportService;
    private final OriginalHeroCombatProfileService combatProfiles;
    private final OriginalHeroInstanceProgressionService progressionService;
    private final OriginalHeroLoadoutService loadoutService;
    private final OriginalHeroExpansionService expansionService;
    private final OriginalFollowerRankService followerRankService;

    public OriginalPlayerViewService(PlayerBootstrapService bootstrapService, PlayerProfileRepository playerRepo,
                                     PlayerExtrasService extras, FriendshipRepository friendRepo,
                                     CombatTeamBuilderService teamBuilder, FormationSlotRepository slotRepo,
                                     OriginalModeLineupRepository modeLineupRepo, OriginalHeroInstanceRepository heroRepo,
                                     OriginalHeroCatalog heroCatalog, OriginalSupportVehicleService vehicleService,
                                     OriginalDuelDiskService duelDiskService, OriginalArtifactService artifactService,
                                     OriginalSupportService supportService,
                                     OriginalHeroCombatProfileService combatProfiles,
                                     OriginalHeroInstanceProgressionService progressionService,
                                     OriginalHeroLoadoutService loadoutService,
                                     OriginalHeroExpansionService expansionService,
                                     OriginalFollowerRankService followerRankService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.extras = extras;
        this.friendRepo = friendRepo;
        this.teamBuilder = teamBuilder;
        this.slotRepo = slotRepo;
        this.modeLineupRepo = modeLineupRepo;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.vehicleService = vehicleService;
        this.duelDiskService = duelDiskService;
        this.artifactService = artifactService;
        this.supportService = supportService;
        this.combatProfiles = combatProfiles;
        this.progressionService = progressionService;
        this.loadoutService = loadoutService;
        this.expansionService = expansionService;
        this.followerRankService = followerRankService;
    }

    @Transactional
    public PlayerViewDto view(Long playerId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        PlayerProfile target = playerRepo.findById(playerId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
        var card = extras.getProfileCardOf(playerId);
        Map<Long, OriginalHeroInstance> owned = new HashMap<>();
        heroRepo.findByPlayerIdOrderByIdAsc(playerId).forEach(h -> owned.put(h.getId(), h));

        List<LineupDto> lineups = new ArrayList<>();
        LINEUP_NAMES.forEach((type, name) -> {
            LineupDto lineup = lineup(target, type, name, owned);
            if (lineup != null) lineups.add(lineup);
        });

        // Bản gốc chỉ vẽ Chiến Xa khi reform_level khác 0
        var vehicle = vehicleService.buildCombatSpec(playerId);
        VehicleDto vehicleDto = vehicle == null || vehicle.reformLevel() <= 0 ? null
                : new VehicleDto(vehicle.name(), vehicle.modelId(), vehicle.reformLevel(), vehicle.strengLevel());
        return new PlayerViewDto(playerId, card.username(), card.level(),
                "Không".equals(card.guildName()) ? null : card.guildName(),
                card.avatarModelId(), card.avatarFrameIcon(), card.roleModelId(), relation(me.getId(), playerId),
                vehicleDto, duelDiskService.publicView(playerId), artifactService.publicView(playerId),
                supportService.publicView(playerId), lineups);
    }

    /** Chi tiết một tướng (UISpaceHeroMessage.lua); chỉ xem được tướng nằm trong một đội hình đã lưu hoặc có tên trên bảng Xếp hạng Grand. */
    @Transactional
    public HeroViewDto hero(Long playerId, Long heroInstanceId) {
        bootstrapService.getOrCreateDefaultPlayer();
        PlayerProfile owner = playerRepo.findById(playerId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
        OriginalHeroInstance h = heroRepo.findByIdAndPlayerId(heroInstanceId, playerId)
                .filter(x -> isDeployed(playerId, heroInstanceId) || followerRankService.isGrand(heroInstanceId))
                .orElseThrow(() -> new IllegalArgumentException("Tướng này không còn trong đội hình của người chơi."));
        var profile = combatProfiles.getOwnedProfile(heroInstanceId, playerId);
        var loadout = loadoutService.viewLoadout(playerId, h);
        var exp = expansionService.viewOverview(owner, h);

        List<HeroSkillDto> skills = profile.skills().stream().limit(4).map(s -> {
            var k = s.sourceSkill();
            return k == null ? null : new HeroSkillDto(k.name(), k.iconId(), k.quality(), Math.max(1, s.unlockedLevel()),
                    s.unlocked(), k.type(), k.startRound(), k.cooldown(), k.description());
        }).filter(java.util.Objects::nonNull).toList();
        List<HeroTalentDto> talents = new ArrayList<>(loadout.talentSlots().stream().limit(3)
                .map(t -> t.equippedItemId() == null ? null
                        : new HeroTalentDto(t.talentCode(), t.talentName(), t.grade(), t.description())).toList());
        while (talents.size() < 3) talents.add(null);

        var ex = exp.exclusive();
        var to = exp.totem();
        var or = exp.orbment();
        var st = exp.stand();
        HeroDto base = hero(h, 0L, false);
        return new HeroViewDto(h.getId(), h.getOriginalHeroId(), base.name(), base.modelId(), base.race(),
                profile.base().type(), h.getLevel(), h.getStars(), h.getBreakthrough(),
                profile.starProgression() == null ? 0 : profile.starProgression().maxBreakLevel(),
                progressionService.statsOf(playerId, h, profile), skills,
                loadout.equipmentSlots(), profile.soulHoles(), loadout.equipSuiteBonuses(),
                loadout.runeSlots(), talents, loadout.equippedRelics(), loadout.activeRelicSetBonuses(),
                aidSkills(exp.aidProject().allNodes().stream().filter(n -> n.unlocked() && !n.skills().isEmpty())
                        .map(n -> n.skills().stream().filter(AidSkillDto::selected).findFirst().orElse(null)).toList()),
                ex.supported() ? new HeroGearDto(ex.activated(), ex.weaponId(), ex.name(), ex.desc(), ex.icon(), 5,
                        ex.level(), ex.grade(), 0, 0, ex.activated() ? ex.attributes() : List.<AttrDto>of()) : null,
                to.equipped() ? new HeroGearDto(true, to.totemId(), to.name(), to.desc(), to.icon(), to.quality(),
                        to.level(), to.grade(), 0, 0, to.attributes()) : null,
                or.equipped() ? new HeroGearDto(true, or.orbmentId(), or.name(), or.groupName(), or.icon(), 5,
                        0, 0, or.star(), or.maxStar(), or.totalAttributes()) : null,
                st.supported() && st.activated() ? new HeroGearDto(true, st.standId(), st.name(), "", st.icon(), 5,
                        st.level(), st.grade(), 0, 0, List.<AttrDto>of()) : null,
                followerRankService.labelRankOf(h));
    }

    /** UISpaceHeroMessage.lua: 3 ô theo nút vương miện; kỹ năng Cây Tà Ác (nút 4–6) đã chọn thì thay ô tương ứng. */
    private static List<HeroSkillDto> aidSkills(List<AidSkillDto> chosen) {
        HeroSkillDto[] out = new HeroSkillDto[3];
        for (int i = 0; i < chosen.size(); i++) {
            AidSkillDto s = chosen.get(i);
            if (s != null) out[i % 3] = new HeroSkillDto(s.name(), s.icon(), 5, 1, true, 3, 0, 0, s.desc());
        }
        return Arrays.asList(out);
    }

    private boolean isDeployed(Long playerId, Long heroId) {
        return slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId).stream().anyMatch(s -> heroId.equals(s.getOriginalHeroInstanceId()))
                || heroId.equals(vehicleService.getMainReliefHeroInstanceId(playerId))
                || modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId).stream()
                    .filter(l -> LINEUP_NAMES.containsKey(l.getLineupType()))
                    .anyMatch(l -> heroId.equals(l.getReliefInstanceId())
                            || java.util.stream.IntStream.range(0, FormationPattern.MAX_TEAM_SIZE)
                                .anyMatch(i -> heroId.equals(l.getSlotInstanceId(i))));
    }

    private String relation(Long me, Long other) {
        if (me.equals(other)) return "SELF";
        var mine = friendRepo.findByPlayerIdAndFriendId(me, other);
        if (mine.isPresent()) return Friendship.ACCEPTED.equals(mine.get().getStatus()) ? "FRIEND" : "OUTGOING";
        return friendRepo.findByPlayerIdAndFriendId(other, me)
                .filter(f -> Friendship.PENDING.equals(f.getStatus())).isPresent() ? "INCOMING" : "NONE";
    }

    /** null = người chơi chưa lưu đội riêng cho chế độ này (bản gốc cũng không liệt kê). */
    private LineupDto lineup(PlayerProfile player, int type, String name, Map<Long, OriginalHeroInstance> owned) {
        Map<Integer, OriginalHeroInstance> bySlot = new LinkedHashMap<>();
        Long reliefId;
        if (type == OriginalLineupType.LEVEL.getCode()) {
            for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId())) {
                put(bySlot, s.getSlotIndex(), s.getOriginalHeroInstanceId(), owned);
            }
            reliefId = vehicleService.getMainReliefHeroInstanceId(player.getId());
        } else {
            OriginalModeLineup saved = modeLineupRepo.findByPlayerIdAndLineupType(player.getId(), type).orElse(null);
            if (saved == null) return null;
            for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
                put(bySlot, i, saved.getSlotInstanceId(i), owned);
            }
            if (bySlot.isEmpty()) return null;
            reliefId = saved.getReliefInstanceId();
        }
        if (bySlot.isEmpty()) return new LineupDto(type, name, 0L, List.of());

        var team = teamBuilder.buildModeFormationTeam(player, type);
        // Đơn vị ra theo đúng thứ tự ô đội hình (slotIndex của CombatUnit là ô lưới, không dùng để tra được)
        var units = team.units();
        List<HeroDto> heroes = new ArrayList<>();
        bySlot.values().forEach(h -> heroes.add(hero(h,
                heroes.size() < units.size() ? units.get(heroes.size()).getCombatPower() : 0L, false)));
        // UIChatAdd:drawHeros — sao, lực chiến, mã tướng giảm dần; Viện Quân luôn đứng cuối
        heroes.sort(Comparator.comparingInt(HeroDto::stars).thenComparingLong(HeroDto::power)
                .thenComparingLong(HeroDto::instanceId).reversed());
        OriginalHeroInstance relief = reliefId == null || bySlot.values().stream().anyMatch(h -> h.getId().equals(reliefId))
                ? null : owned.get(reliefId);
        if (relief != null) heroes.add(hero(relief, 0L, true));
        return new LineupDto(type, name, team.totalPower(), heroes);
    }

    private static void put(Map<Integer, OriginalHeroInstance> bySlot, int slot, Long id, Map<Long, OriginalHeroInstance> owned) {
        OriginalHeroInstance h = id == null ? null : owned.get(id);
        if (h != null) bySlot.put(slot, h);
    }

    private HeroDto hero(OriginalHeroInstance h, long power, boolean relief) {
        var source = heroCatalog.getHero(h.getOriginalHeroId());
        String modelId = h.getSelectedModelId();
        if (modelId == null || modelId.isBlank()) modelId = source == null ? "" : source.path("modelId").asText("");
        return new HeroDto(h.getId(), source == null ? "#" + h.getOriginalHeroId()
                : source.path("originalName").asText(source.path("name").asText("")),
                modelId, h.getLevel(), h.getStars(), source == null ? 0 : source.path("race").asInt(0),
                source == null ? 0 : source.path("quality").asInt(0), power, relief);
    }
}
