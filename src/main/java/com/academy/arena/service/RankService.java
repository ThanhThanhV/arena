package com.academy.arena.service;

import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.PveProgress;
import com.academy.arena.dto.ArenaOverviewDto;
import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.dto.RankDtos.RankBoardSummaryDto;
import com.academy.arena.dto.RankDtos.RankEntryDto;
import com.academy.arena.dto.RankDtos.RankOverviewDto;
import com.academy.arena.dto.SocialDtos.PlayerBriefDto;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Bảng Xếp Hạng chung (UIRank / UIRankShow):
 * 5 bảng chuẩn bản gốc: Lực chiến (POWER), Vượt ải (CAMPAIGN), Tháp Vô Tận (TOWER), Đấu Trường (ARENA), Bang Hội (GUILD).
 */
@Service
public class RankService {

    private static final int MAX_ENTRIES = 50;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final PveProgressRepository pveRepo;
    private final GuildRepository guildRepo;
    private final GuildMemberRepository guildMemberRepo;
    private final ArenaService arenaService;
    private final SocialService socialService;

    public RankService(PlayerBootstrapService bootstrapService,
                       PlayerProfileRepository playerRepo,
                       PveProgressRepository pveRepo,
                       GuildRepository guildRepo,
                       GuildMemberRepository guildMemberRepo,
                       ArenaService arenaService,
                       SocialService socialService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.pveRepo = pveRepo;
        this.guildRepo = guildRepo;
        this.guildMemberRepo = guildMemberRepo;
        this.arenaService = arenaService;
        this.socialService = socialService;
    }

    @Transactional
    public RankOverviewDto getOverview() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        List<RankBoardDetailDto> details = List.of(
                buildPowerBoard(me),
                buildCampaignBoard(me),
                buildTowerBoard(me),
                buildArenaBoard(),
                buildGuildBoard(me)
        );
        List<RankBoardSummaryDto> summaries = details.stream()
                .map(d -> new RankBoardSummaryDto(
                        d.type(),
                        d.title(),
                        d.entries().isEmpty() ? null : d.entries().get(0),
                        d.myRank(),
                        d.myScoreLabel(),
                        d.entries().size()
                ))
                .toList();
        return new RankOverviewDto(summaries);
    }

    @Transactional
    public RankBoardDetailDto getBoard(String rawType) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        String type = rawType == null ? "" : rawType.trim().toUpperCase(Locale.ROOT);
        return switch (type) {
            case "POWER" -> buildPowerBoard(me);
            case "CAMPAIGN" -> buildCampaignBoard(me);
            case "TOWER" -> buildTowerBoard(me);
            case "ARENA" -> buildArenaBoard();
            case "GUILD" -> buildGuildBoard(me);
            default -> throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Bảng xếp hạng không tồn tại: " + rawType);
        };
    }

    private RankBoardDetailDto buildPowerBoard(PlayerProfile me) {
        List<PlayerProfile> players = playerRepo.findAll();
        Map<Long, PlayerBriefDto> briefs = computeBriefs(players);
        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed()
                        .thenComparingInt(PlayerProfile::getPlayerLevel).reversed()
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = String.format("%,d", brief.power());
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        brief.power(), label, brief.titleName(), brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("POWER", "Bảng Lực Chiến", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildCampaignBoard(PlayerProfile me) {
        List<PlayerProfile> players = playerRepo.findAll();
        Map<Long, PlayerBriefDto> briefs = computeBriefs(players);
        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingInt(PlayerProfile::getHighestClearedStage).reversed()
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Ải 0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = "Ải " + p.getHighestClearedStage();
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        p.getHighestClearedStage(), label,
                        "Lực chiến " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("CAMPAIGN", "Bảng Vượt Ải", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildTowerBoard(PlayerProfile me) {
        List<PlayerProfile> players = playerRepo.findAll();
        Map<Long, PlayerBriefDto> briefs = computeBriefs(players);
        Map<Long, PveProgress> pveByPlayer = pveRepo.findAll().stream()
                .collect(Collectors.toMap(PveProgress::getPlayerId, Function.identity(), (a, b) -> a));

        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingInt((PlayerProfile p) -> towerFloor(pveByPlayer, p.getId())).reversed()
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Tầng 0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int floor = towerFloor(pveByPlayer, p.getId());
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = "Tầng " + floor;
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        floor, label,
                        "Lực chiến " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("TOWER", "Tháp Vô Tận", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildArenaBoard() {
        ArenaOverviewDto arena = arenaService.getOverview();
        List<RankEntryDto> entries = new ArrayList<>();
        for (ArenaOverviewDto.LeaderboardEntryDto e : arena.leaderboard()) {
            if (entries.size() >= MAX_ENTRIES) break;
            entries.add(new RankEntryDto(
                    e.rank(),
                    null,
                    e.name(),
                    0,
                    e.rating(),
                    e.rating() + " điểm",
                    (e.title() == null || e.title().isBlank() ? "" : e.title() + " • ")
                            + "LC " + String.format("%,d", e.combatPower()),
                    null,
                    e.isPlayer()
            ));
        }
        return new RankBoardDetailDto(
                "ARENA",
                "Đấu Trường",
                arena.playerRank(),
                arena.rating() + " điểm",
                entries
        );
    }

    private RankBoardDetailDto buildGuildBoard(PlayerProfile me) {
        List<Guild> guilds = guildRepo.findAllByOrderByLevelDescExpDescIdAsc();
        Optional<GuildMember> myMembership = guildMemberRepo.findByPlayerId(me.getId());
        Long myGuildId = myMembership.map(GuildMember::getGuildId).orElse(null);

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Chưa vào Bang";
        for (int i = 0; i < guilds.size(); i++) {
            Guild g = guilds.get(i);
            int rank = i + 1;
            boolean mine = myGuildId != null && myGuildId.equals(g.getId());
            int memberCount = Math.max(g.getMemberCount(), guildMemberRepo.findByGuildId(g.getId()).size());
            String label = "Lv." + g.getLevel() + " (" + String.format("%,d", g.getExp()) + " EXP)";
            if (mine) {
                myRank = rank;
                myLabel = g.getName() + " • Lv." + g.getLevel();
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank,
                        g.getId(),
                        g.getName(),
                        g.getLevel(),
                        g.getLevel() * 1_000_000L + g.getExp(),
                        label,
                        "Thành viên " + memberCount + "/" + GuildService.MAX_GUILD_MEMBERS + " • Boss " + g.getBossStage(),
                        g.getBannerIcon(),
                        mine
                ));
            }
        }
        return new RankBoardDetailDto("GUILD", "Bảng Bang Hội", myRank, myLabel, entries);
    }

    private Map<Long, PlayerBriefDto> computeBriefs(List<PlayerProfile> players) {
        Map<Long, PlayerBriefDto> map = new HashMap<>();
        for (PlayerProfile p : players) {
            map.put(p.getId(), socialService.brief(p, "NONE", false, false));
        }
        return map;
    }

    private static int towerFloor(Map<Long, PveProgress> pveByPlayer, Long playerId) {
        PveProgress p = pveByPlayer.get(playerId);
        return p == null ? 0 : p.getHighestTowerFloor();
    }
}
