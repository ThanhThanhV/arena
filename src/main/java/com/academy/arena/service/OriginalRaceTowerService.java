package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.StageClear;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalRaceTowerCatalog;
import com.academy.arena.domain.catalog.OriginalRaceTowerCatalog.RaceTowerFloor;
import com.academy.arena.domain.catalog.OriginalRaceTowerCatalog.RaceTowerSpec;
import com.academy.arena.domain.entity.OriginalRaceTowerState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerBattleResultDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerDetailDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerSummaryDto;
import com.academy.arena.repository.OriginalRaceTowerStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalPveService.AwardDto;
import com.academy.arena.service.OriginalPveService.FloorDto;
import com.academy.arena.service.OriginalPveService.ItemDto;
import com.academy.arena.service.OriginalPveService.MonsterDto;
import com.academy.arena.service.OriginalPveService.StageClearDto;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.TreeMap;

/**
 * C5 — Tháp Hệ gốc (racetower_pb):
 * <ul>
 *   <li>5 tháp hệ từ {@code TAB_RaceTowerOpen}: Khoa Học (2), Ma Pháp (3), Chiến Đấu (4), Thần Minh (5), Ác Ma (6).</li>
 *   <li>Mỗi tháp gồm 1.000 tầng từ {@code TAB_ClimbTower} Type 2..6 + quái {@code TAB_MonsterEX}, thưởng qua tầng lần đầu {@code FirstDrop}.</li>
 *   <li>Giới hạn lên trận đúng theo {@code UILine.lua:6002}: tướng gốc thuộc hệ tương ứng hoặc Hỗn Loạn (HeroRace = 7).</li>
 *   <li>Giới hạn vượt tầng mỗi ngày {@code LevelLimit = 15} (thua không mất lượt); thưởng mốc {@code TAB_StageClear} Type 12..16.</li>
 * </ul>
 * QUY ƯỚC Q12: mở tự do tất cả các ngày trong tuần khi đạt {@code OpenLv = 140} (vẫn trả {@code openDays/openToday} cho UI);
 * đội hình tự chọn tối đa 5 tướng gốc hợp lệ mạnh nhất mà không ghi đè đội hình Chinh Chiến chính.
 */
@Service
public class OriginalRaceTowerService {

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalRaceTowerStateRepository stateRepo;
    private final OriginalRaceTowerCatalog catalog;
    private final OriginalCampaignCatalog campaign;
    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMonsterBattleService battles;
    private final ObjectMapper mapper;
    private OriginalMissionService missionService;
    private OriginalVideoService videoService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }

    public OriginalRaceTowerService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalRaceTowerStateRepository stateRepo,
            OriginalRaceTowerCatalog catalog,
            OriginalCampaignCatalog campaign,
            OriginalItemCatalog items,
            OriginalDropService drops,
            OriginalRewardService rewards,
            CombatTeamBuilderService teamBuilder,
            OriginalMonsterBattleService battles,
            ObjectMapper mapper
    ) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.campaign = campaign;
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.teamBuilder = teamBuilder;
        this.battles = battles;
        this.mapper = mapper;
    }

    private PlayerProfile lockedPlayer() {
        return playerRepo.findByIdForUpdate(bootstrap.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }

    private OriginalRaceTowerState stateOf(Long playerId) {
        OriginalRaceTowerState st = stateRepo.findByPlayerId(playerId)
                .orElseGet(() -> new OriginalRaceTowerState(playerId));
        LocalDate today = GameTime.today();
        if (!today.equals(st.getResetDate())) {
            st.setResetDate(today);
            st.setTodayUsedJson("{}");
        }
        return st;
    }

    private Map<Integer, Integer> readIntMap(String json) {
        try {
            Map<Integer, Integer> m = mapper.readValue(json == null || json.isBlank() ? "{}" : json,
                    new TypeReference<TreeMap<Integer, Integer>>() { });
            return new TreeMap<>(m);
        } catch (Exception e) {
            return new TreeMap<>();
        }
    }

    private String writeIntMap(Map<Integer, Integer> map) {
        try {
            return mapper.writeValueAsString(map);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private RaceTowerSpec requireSpec(int raceType) {
        RaceTowerSpec spec = catalog.tower(raceType);
        if (spec == null) {
            throw new IllegalArgumentException("Tháp Hệ không hợp lệ: " + raceType);
        }
        return spec;
    }

    private static int todayApkWeekday() {
        DayOfWeek dow = GameTime.today().getDayOfWeek();
        return dow == DayOfWeek.SUNDAY ? 0 : dow.getValue();
    }

    private static String heroRaceName(int heroRace) {
        return switch (heroRace) {
            case 1 -> "Khoa Học";
            case 2 -> "Ma Pháp";
            case 3 -> "Chiến Đấu";
            case 4 -> "Thần Minh";
            case 5 -> "Ác Ma";
            default -> "Hệ #" + heroRace;
        };
    }

    private List<ItemDto> itemDtos(List<ItemStack> stacks) {
        return stacks.stream().map(s -> {
            var it = items.get(s.itemId());
            return new ItemDto(s.itemId(), items.name(s.itemId()), it == null ? 0 : it.quality(),
                    it == null ? s.itemId() : it.icon(), s.count());
        }).toList();
    }

    private List<MonsterDto> monsterDtos(List<MonsterSpawn> spawns) {
        List<MonsterDto> out = new ArrayList<>();
        for (MonsterSpawn s : spawns) {
            Monster m = catalog.monster(s.monsterId());
            if (m != null) {
                out.add(new MonsterDto(m.id(), m.name(), m.level(), s.position(), m.shapeId(), m.race(), m.fightValue()));
            }
        }
        return out;
    }

    private List<StageClearDto> buildStageClear(RaceTowerSpec spec, int floor, int claimedIdx) {
        List<StageClearDto> sc = new ArrayList<>();
        for (StageClear s : campaign.stageClear(spec.stageClearType())) {
            boolean claimed = s.rewardIndex() <= claimedIdx;
            boolean claimable = !claimed && s.rewardIndex() == claimedIdx + 1 && floor >= s.param();
            sc.add(new StageClearDto(
                    s.rewardIndex(),
                    s.param(),
                    s.description(),
                    itemDtos(s.reward().stream().map(a -> new ItemStack(a[0], a[1])).toList()),
                    claimed,
                    claimable
            ));
        }
        return sc;
    }

    private RaceTowerSummaryDto summaryOf(PlayerProfile player, RaceTowerSpec spec,
                                          Map<Integer, Integer> floors, Map<Integer, Integer> todayUsed,
                                          Map<Integer, Integer> stageClaimed) {
        int floor = floors.getOrDefault(spec.raceType(), 0);
        int used = todayUsed.getOrDefault(spec.raceType(), 0);
        int claimedIdx = stageClaimed.getOrDefault(spec.raceType(), 0);
        boolean openByLevel = player.getPlayerLevel() >= spec.openLevel();
        boolean openToday = spec.openDays().contains(todayApkWeekday());
        int claimable = (int) buildStageClear(spec, floor, claimedIdx).stream().filter(StageClearDto::claimable).count();
        return new RaceTowerSummaryDto(
                spec.raceType(),
                spec.heroRace(),
                spec.stageClearType(),
                spec.name(),
                spec.openLevel(),
                spec.banner(),
                spec.openDays(),
                spec.openDesc(),
                openByLevel,
                openToday,
                openByLevel,
                floor,
                catalog.maxFloor(spec.raceType()),
                used,
                spec.dailyLimit(),
                claimable
        );
    }

    @Transactional
    public List<RaceTowerSummaryDto> listOverview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        OriginalRaceTowerState st = stateOf(p.getId());
        stateRepo.save(st);
        Map<Integer, Integer> floors = readIntMap(st.getFloorsJson());
        Map<Integer, Integer> used = readIntMap(st.getTodayUsedJson());
        Map<Integer, Integer> claimed = readIntMap(st.getStageClearJson());
        return catalog.towers().stream().map(spec -> summaryOf(p, spec, floors, used, claimed)).toList();
    }

    @Transactional
    public RaceTowerDetailDto detail(int raceType) {
        RaceTowerSpec spec = requireSpec(raceType);
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        OriginalRaceTowerState st = stateOf(p.getId());
        stateRepo.save(st);
        Map<Integer, Integer> floorsMap = readIntMap(st.getFloorsJson());
        Map<Integer, Integer> usedMap = readIntMap(st.getTodayUsedJson());
        Map<Integer, Integer> claimedMap = readIntMap(st.getStageClearJson());

        int floor = floorsMap.getOrDefault(raceType, 0);
        int maxFloor = catalog.maxFloor(raceType);
        int from = Math.max(1, floor - 2);
        int to = Math.min(maxFloor, Math.max(floor + 2, 3));
        List<FloorDto> floors = new ArrayList<>();
        for (int f = from; f <= to; f++) {
            RaceTowerFloor rf = catalog.floor(raceType, f);
            if (rf == null) continue;
            List<MonsterDto> mons = monsterDtos(rf.monsters());
            floors.add(new FloorDto(
                    f,
                    "Tầng " + f,
                    rf.fightValueRecommend(),
                    mons.stream().mapToLong(MonsterDto::fightValue).sum(),
                    f <= floor,
                    f == floor + 1,
                    mons,
                    itemDtos(drops.preview(rf.firstDrop())),
                    List.of()
            ));
        }
        int claimedIdx = claimedMap.getOrDefault(raceType, 0);
        return new RaceTowerDetailDto(
                summaryOf(p, spec, floorsMap, usedMap, claimedMap),
                floors,
                buildStageClear(spec, floor, claimedIdx)
        );
    }

    /** MSG_RACETOWER_CHALLENGE_REQ — Khiêu chiến tầng tiếp theo của Tháp Hệ. */
    @Transactional
    public RaceTowerBattleResultDto challenge(int raceType) {
        RaceTowerSpec spec = requireSpec(raceType);
        PlayerProfile p = lockedPlayer();
        if (p.getPlayerLevel() < spec.openLevel()) {
            throw new IllegalStateException("Cần đạt cấp " + spec.openLevel() + " để mở " + spec.name() + ".");
        }
        OriginalRaceTowerState st = stateOf(p.getId());
        Map<Integer, Integer> floorsMap = readIntMap(st.getFloorsJson());
        Map<Integer, Integer> usedMap = readIntMap(st.getTodayUsedJson());

        int curFloor = floorsMap.getOrDefault(raceType, 0);
        int usedToday = usedMap.getOrDefault(raceType, 0);
        if (usedToday >= spec.dailyLimit()) {
            throw new IllegalStateException("Đã hết lượt vượt tầng hôm nay (" + spec.dailyLimit() + "/" + spec.dailyLimit() + ").");
        }
        int targetFloor = curFloor + 1;
        RaceTowerFloor rf = catalog.floor(raceType, targetFloor);
        if (rf == null) {
            throw new IllegalStateException("Đã vượt toàn bộ " + catalog.maxFloor(raceType) + " tầng " + spec.name() + ".");
        }

        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildOriginalRaceTeam(p, spec.heroRace());
        String emptyMsg = "Chưa có anh hùng hệ " + heroRaceName(spec.heroRace()) + " (hoặc Hỗn Loạn) để khiêu chiến " + spec.name() + ".";
        long seed = System.nanoTime() ^ ((long) raceType << 24) ^ ((long) targetFloor << 10);
        BattleReportDto sim = battles.fightWithTeam(
                team,
                emptyMsg,
                rf.monsters(),
                catalog::monster,
                catalog::skill,
                targetFloor,
                "RT" + raceType + "-" + targetFloor,
                spec.name() + " • Tầng " + targetFloor,
                rf.fightGround(),
                false,
                seed
        );
        if (videoService != null) {
            videoService.recordBattle(p, "TOWER", spec.name() + " • Tầng " + targetFloor, spec.name() + " Tầng " + targetFloor, sim);
        }

        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            floorsMap.put(raceType, targetFloor);
            usedToday += 1;
            usedMap.put(raceType, usedToday);
            st.setFloorsJson(writeIntMap(floorsMap));
            st.setTodayUsedJson(writeIntMap(usedMap));
            award = rewards.grant(p, drops.roll(rf.firstDrop(), new Random(seed))).items();
            playerRepo.save(p);
            if (missionService != null) {
                missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_TOWER, 1);
            }
        }
        stateRepo.save(st);

        return new RaceTowerBattleResultDto(
                sim,
                sim.victory(),
                award,
                floorsMap.getOrDefault(raceType, 0),
                usedToday,
                spec.dailyLimit()
        );
    }

    /** Nhận thưởng mốc tầng Tháp Hệ (TAB_StageClear Type 12..16). */
    @Transactional
    public AwardDto claimStageClear(int raceType) {
        RaceTowerSpec spec = requireSpec(raceType);
        PlayerProfile p = lockedPlayer();
        OriginalRaceTowerState st = stateOf(p.getId());
        Map<Integer, Integer> floorsMap = readIntMap(st.getFloorsJson());
        Map<Integer, Integer> claimedMap = readIntMap(st.getStageClearJson());

        int floor = floorsMap.getOrDefault(raceType, 0);
        int claimedIdx = claimedMap.getOrDefault(raceType, 0);
        StageClear next = campaign.stageClear(spec.stageClearType()).stream()
                .filter(s -> s.rewardIndex() == claimedIdx + 1)
                .findFirst()
                .orElseThrow(() -> new IllegalStateException("Đã nhận hết thưởng mốc " + spec.name() + "."));
        if (floor < next.param()) {
            throw new IllegalStateException("Cần vượt tầng " + next.param() + " " + spec.name() + ".");
        }
        List<GrantedItem> award = rewards.grant(
                p,
                next.reward().stream().map(a -> new ItemStack(a[0], a[1])).toList()
        ).items();
        claimedMap.put(raceType, next.rewardIndex());
        st.setStageClearJson(writeIntMap(claimedMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new AwardDto(award, 0L);
    }
}
