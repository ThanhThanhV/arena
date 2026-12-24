package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalVideoStrongerCatalog;
import com.academy.arena.domain.entity.OriginalBattleVideo;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalVideoUserState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.BattleUnitSnapshotDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoActionDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoFeedDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoReplayDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoSummaryDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoUnitBriefDto;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.OriginalBattleVideoRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalVideoUserStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * G7 — Hệ thống Video phát lại trận đấu gốc (UIVideo / UIVideoRecords / UIVideoCollect / TAB_ReVideo).
 * - Lưu tự động các trận chiến thật (Chiến Dịch, Tháp, Đấu Trường, Boss, Bang Hội, So Tài).
 * - Hỗ trợ xem lại đầy đủ BattleReportDto trên UIFight, Thích (+3.000 Vàng tối đa 3 lần/ngày theo TAB_ReVideo),
 *   và Lưu vào Bộ Sưu Tập (tối đa 20 trận theo TAB_ReVideo.ReportCollect).
 */
@Service
public class OriginalVideoService {

    private static final Logger log = LoggerFactory.getLogger(OriginalVideoService.class);
    private static final Pattern DIGITS_PATTERN = Pattern.compile("(\\d{4,7})");
    /** Cooldown chia sẻ bản phát lại chuẩn UIVideoShareTips.lua:34 (Thế Giới 10s, Bang Hội 5s). */
    public static final long SHARE_COOLDOWN_WORLD_MS = 10_000L;
    public static final long SHARE_COOLDOWN_GUILD_MS = 5_000L;

    private final Map<String, Long> lastShareAtMs = new ConcurrentHashMap<>();

    private final OriginalVideoStrongerCatalog catalog;
    private final OriginalBattleVideoRepository videoRepo;
    private final OriginalVideoUserStateRepository userStateRepo;
    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalRewardService rewardService;
    private final ObjectMapper objectMapper;
    @Autowired(required = false)
    private ChatService chatService;
    @Autowired(required = false)
    private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired(required = false)
    private OriginalHeroCatalog originalHeroCatalog;
    @Autowired(required = false)
    private GuildMemberRepository guildMemberRepo;

    public OriginalVideoService(OriginalVideoStrongerCatalog catalog,
                                OriginalBattleVideoRepository videoRepo,
                                OriginalVideoUserStateRepository userStateRepo,
                                PlayerBootstrapService bootstrapService,
                                PlayerProfileRepository playerRepo,
                                OriginalRewardService rewardService,
                                ObjectMapper objectMapper) {
        this.catalog = catalog;
        this.videoRepo = videoRepo;
        this.userStateRepo = userStateRepo;
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.rewardService = rewardService;
        this.objectMapper = objectMapper;
    }

    /**
     * Ghi lại 1 bản phát lại trận đấu (an toàn, không ném lỗi làm hỏng luồng chiến đấu chính).
     * Trả về {@code videoId} vừa lưu để Đấu Trường / So Tài liên kết trực tiếp.
     */
    @Transactional
    public Long recordBattle(PlayerProfile player,
                             String category,
                             String modeTitle,
                             String enemyName,
                             BattleReportDto report) {
        if (player == null || player.getId() == null || report == null) return null;
        try {
            String normCat = normalizeCategory(category);
            List<VideoUnitBriefDto> atkUnits = new ArrayList<>();
            List<VideoUnitBriefDto> defUnits = new ArrayList<>();
            int enemyLv = 1;

            // Tra cứu số sao thực của đội hình người chơi (nếu có) để hiện đúng sao gốc trên Panel_hero
            Map<String, Integer> myStarsByModel = new HashMap<>();
            Map<String, Integer> myStarsByName = new HashMap<>();
            if (originalHeroRepo != null) {
                for (OriginalHeroInstance inst : originalHeroRepo.findByPlayerIdOrderByIdAsc(player.getId())) {
                    int st = Math.max(1, inst.getStars());
                    if (inst.getSelectedModelId() != null && !inst.getSelectedModelId().isBlank()) {
                        myStarsByModel.merge(inst.getSelectedModelId().trim(), st, Math::max);
                    }
                    if (originalHeroCatalog != null && inst.getOriginalHeroId() != null) {
                        try {
                            var h = originalHeroCatalog.getHero(inst.getOriginalHeroId());
                            if (h != null) {
                                String mid = h.path("modelId").asText(h.path("defaultModelId").asText(""));
                                if (!mid.isBlank()) myStarsByModel.merge(mid, st, Math::max);
                                String nm = h.path("name").asText("");
                                if (!nm.isBlank()) myStarsByName.merge(nm, st, Math::max);
                            }
                        } catch (RuntimeException ignored) {
                        }
                    }
                }
            }

            if (report.initialUnits() != null) {
                for (BattleUnitSnapshotDto u : report.initialUnits()) {
                    if (u == null) continue;
                    String modelId = extractModelId(u.assetKey(), u.templateCode());
                    int fallbackStar = u.rarity() != null ? switch (u.rarity().name()) {
                        case "UR", "LR", "MYTHIC" -> 10;
                        case "SSR" -> 5;
                        case "SR" -> 4;
                        default -> 3;
                    } : 5;
                    int resolvedStar = fallbackStar;
                    if (u.playerSide()) {
                        Integer byModel = myStarsByModel.get(modelId);
                        Integer byName = u.name() != null ? myStarsByName.get(u.name()) : null;
                        if (byModel != null) resolvedStar = byModel;
                        else if (byName != null) resolvedStar = byName;
                    }
                    VideoUnitBriefDto brief = new VideoUnitBriefDto(
                            u.name() != null ? u.name() : "Anh Hùng",
                            modelId,
                            Math.max(1, u.level()),
                            resolvedStar,
                            u.slotIndex(),
                            factionToRace(u.faction())
                    );
                    if (u.playerSide()) {
                        if (atkUnits.size() < 6) atkUnits.add(brief);
                    } else {
                        if (defUnits.size() < 6) defUnits.add(brief);
                        if (u.level() > enemyLv) enemyLv = u.level();
                    }
                }
            }

            OriginalBattleVideo v = new OriginalBattleVideo();
            v.setOwnerPlayerId(player.getId());
            v.setOwnerName(trimLen(player.getUsername(), 64, "Học viên"));
            v.setOwnerLevel(Math.max(1, player.getPlayerLevel()));
            v.setOwnerPower(report.teamPower(true));
            v.setEnemyName(trimLen(enemyName != null && !enemyName.isBlank() ? enemyName : report.stageTitle(), 96, "Đối thủ"));
            v.setEnemyLevel(enemyLv);
            v.setEnemyPower(report.teamPower(false));
            v.setCategory(normCat);
            v.setModeTitle(trimLen(modeTitle != null && !modeTitle.isBlank() ? modeTitle : report.stageTitle(), 128, categoryLabel(normCat)));
            v.setVictory(report.victory());
            v.setTotalRounds(Math.max(1, report.totalRounds()));
            v.setLikesCount(0);
            v.setViewsCount(0);
            v.setSharesCount(0);
            v.setAtkTeamJson(objectMapper.writeValueAsString(atkUnits));
            v.setDefTeamJson(objectMapper.writeValueAsString(defUnits));
            v.setReportJson(objectMapper.writeValueAsString(report));
            v.setCreatedAt(Instant.now());
            v = videoRepo.save(v);

            // Giữ tối đa maxPersonalRecords (20) trận gần nhất của người chơi (không xóa trận đang nằm trong bộ sưu tập của bất kỳ ai hoặc đã được thích)
            int maxKeep = catalog.getReVideoConfig().maxPersonalRecords();
            List<OriginalBattleVideo> owned = videoRepo.findTop30ByOwnerPlayerIdOrderByIdDesc(player.getId());
            if (owned.size() > maxKeep) {
                Set<Long> protectedIds = new LinkedHashSet<>();
                for (OriginalVideoUserState ust : userStateRepo.findAll()) {
                    protectedIds.addAll(parseIdSet(ust.getCollectedIdsJson()));
                }
                for (int i = maxKeep; i < owned.size(); i++) {
                    OriginalBattleVideo old = owned.get(i);
                    if (old.getLikesCount() <= 0 && !protectedIds.contains(old.getId())) {
                        videoRepo.delete(old);
                    }
                }
            }
            return v.getId();
        } catch (Exception ex) {
            log.warn("Không thể lưu replay trận đấu cho player {}: {}", player.getId(), ex.getMessage());
            return null;
        }
    }

    @Transactional
    public VideoFeedDto getFeed(String rawTab) {
        return getFeed(rawTab, false);
    }

    @Transactional
    public VideoFeedDto getFeed(String rawTab, boolean nearLevel) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(me.getId());
        String tab = rawTab == null ? "ALL" : rawTab.trim().toUpperCase(Locale.ROOT);

        List<OriginalBattleVideo> rows = switch (tab) {
            case "ARENA" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("ARENA"));
            case "SPAR" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("SPAR"));
            case "PVP" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("ARENA", "SPAR"));
            case "CAMPAIGN" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("CAMPAIGN", "INSTANCE"));
            case "INSTANCE" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("INSTANCE"));
            case "TOWER" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("TOWER"));
            case "PVE" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("TOWER", "CAMPAIGN", "INSTANCE"));
            case "BOSS", "GUILD" -> videoRepo.findTop40ByCategoryInOrderByIdDesc(List.of("BOSS", "GUILD"));
            default -> {
                tab = "ALL";
                yield videoRepo.findTop40ByOrderByLikesCountDescIdDesc();
            }
        };

        if (nearLevel) {
            int maxDiff = Math.max(1, catalog.getReVideoConfig().minReportLevel());
            int myLv = Math.max(1, me.getPlayerLevel());
            rows = rows.stream()
                    .filter(v -> Math.abs(v.getOwnerLevel() - myLv) <= maxDiff)
                    .toList();
        }

        return buildFeedDto(tab, me.getId(), st, rows);
    }

    @Transactional
    public VideoFeedDto getPersonalRecords() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(me.getId());
        List<OriginalBattleVideo> rows = videoRepo.findTop30ByOwnerPlayerIdOrderByIdDesc(me.getId());
        int maxKeep = catalog.getReVideoConfig().maxPersonalRecords();
        if (rows.size() > maxKeep) rows = rows.subList(0, maxKeep);
        return buildFeedDto("PERSONAL", me.getId(), st, rows);
    }

    @Transactional
    public VideoFeedDto getCollected() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(me.getId());
        List<Long> ids = new ArrayList<>(parseIdSet(st.getCollectedIdsJson()));
        List<OriginalBattleVideo> rows = new ArrayList<>();
        if (!ids.isEmpty()) {
            Map<Long, OriginalBattleVideo> byId = new HashMap<>();
            for (OriginalBattleVideo v : videoRepo.findByIdIn(ids)) {
                byId.put(v.getId(), v);
            }
            for (int i = ids.size() - 1; i >= 0; i--) {
                OriginalBattleVideo v = byId.get(ids.get(i));
                if (v != null) rows.add(v);
            }
        }
        return buildFeedDto("COLLECT", me.getId(), st, rows);
    }

    @Transactional
    public VideoReplayDto watchReplay(Long videoId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(me.getId());
        OriginalBattleVideo v = videoRepo.findById(videoId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy video trận đấu #" + videoId));
        v.setViewsCount(v.getViewsCount() + 1);
        videoRepo.save(v);
        BattleReportDto report;
        try {
            report = objectMapper.readValue(v.getReportJson(), BattleReportDto.class);
        } catch (Exception ex) {
            throw new IllegalStateException("Dữ liệu phát lại trận đấu bị hỏng.", ex);
        }
        // Video lưu trước v276 chưa cộng Viện Quân: xem lại thì sửa cho trùng số trong trận
        if (report.initialUnits() != null) {
            v.setOwnerPower(report.teamPower(true));
            v.setEnemyPower(report.teamPower(false));
        }
        return new VideoReplayDto(toSummary(v, parseIdSet(st.getPraisedIdsJson()), parseIdSet(st.getCollectedIdsJson())), report);
    }

    @Transactional
    public VideoActionDto likeVideo(Long videoId) {
        PlayerProfile locked = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(locked.getId());
        OriginalBattleVideo v = videoRepo.findById(videoId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy video trận đấu #" + videoId));

        Set<Long> praised = parseIdSet(st.getPraisedIdsJson());
        if (praised.contains(v.getId())) {
            throw new IllegalStateException("Bạn đã thích video này rồi.");
        }
        praised.add(v.getId());
        st.setPraisedIdsJson(writeIdSet(praised));
        v.setLikesCount(v.getLikesCount() + 1);
        videoRepo.save(v);

        OriginalVideoStrongerCatalog.ReVideoConfig cfg = catalog.getReVideoConfig();
        long goldRewarded = 0L;
        if (st.getPraiseCountToday() < cfg.dailyPraiseLimit()) {
            st.setPraiseCountToday(st.getPraiseCountToday() + 1);
            goldRewarded = cfg.praiseGoldReward();
            rewardService.grant(locked, List.of(new OriginalDropService.ItemStack(8001, goldRewarded)));
            playerRepo.save(locked);
        }
        userStateRepo.save(st);

        Set<Long> collected = parseIdSet(st.getCollectedIdsJson());
        String msg = goldRewarded > 0
                ? String.format("Đã thích trận đấu! Nhận +%,d Vàng (%d/%d lượt hôm nay).",
                goldRewarded, st.getPraiseCountToday(), cfg.dailyPraiseLimit())
                : "Đã thích trận đấu! (Đã nhận hết thưởng Vàng thích hôm nay).";
        return new VideoActionDto(
                toSummary(v, praised, collected),
                st.getPraiseCountToday(),
                cfg.dailyPraiseLimit(),
                goldRewarded,
                collected.size(),
                cfg.maxCollectRecords(),
                msg
        );
    }

    @Transactional
    public VideoActionDto toggleCollect(Long videoId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(me.getId());
        OriginalBattleVideo v = videoRepo.findById(videoId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy video trận đấu #" + videoId));

        OriginalVideoStrongerCatalog.ReVideoConfig cfg = catalog.getReVideoConfig();
        Set<Long> collected = parseIdSet(st.getCollectedIdsJson());
        String msg;
        if (collected.contains(v.getId())) {
            collected.remove(v.getId());
            msg = "Đã bỏ lưu video khỏi Bộ sưu tập.";
        } else {
            if (collected.size() >= cfg.maxCollectRecords()) {
                throw new IllegalStateException("Bộ sưu tập đã đạt tối đa " + cfg.maxCollectRecords() + " video.");
            }
            collected.add(v.getId());
            msg = "Đã lưu video vào Bộ sưu tập!";
        }
        st.setCollectedIdsJson(writeIdSet(collected));
        userStateRepo.save(st);

        Set<Long> praised = parseIdSet(st.getPraisedIdsJson());
        return new VideoActionDto(
                toSummary(v, praised, collected),
                st.getPraiseCountToday(),
                cfg.dailyPraiseLimit(),
                0L,
                collected.size(),
                cfg.maxCollectRecords(),
                msg
        );
    }

    /** Chia sẻ bản phát lại lên Kênh Thế Giới hoặc Kênh Bang Hội (UIVideoShareTips.lua: cooldown 10s/5s & kiểm tra Guild). */
    @Transactional
    public VideoActionDto shareVideo(Long videoId, String rawChannel) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalVideoUserState st = getOrCreateUserState(me.getId());
        OriginalBattleVideo v = videoRepo.findById(videoId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy video trận đấu #" + videoId));
        if (chatService == null) {
            throw new IllegalStateException("Hệ thống Chat chưa sẵn sàng.");
        }
        boolean wantGuild = rawChannel != null && "GUILD".equalsIgnoreCase(rawChannel.trim());
        if (wantGuild && !hasGuild(me.getId())) {
            throw new IllegalStateException("Chưa có Guild.");
        }
        String ch = wantGuild ? ChatService.GUILD : ChatService.WORLD;
        long cdMs = wantGuild ? SHARE_COOLDOWN_GUILD_MS : SHARE_COOLDOWN_WORLD_MS;
        String cdKey = me.getId() + ":" + ch;
        long nowMs = System.currentTimeMillis();
        Long prevMs = lastShareAtMs.get(cdKey);
        if (prevMs != null && nowMs - prevMs < cdMs) {
            long remSec = Math.max(1L, (cdMs - (nowMs - prevMs) + 999L) / 1000L);
            throw new IllegalStateException("Chia sẻ quá nhiều lần (thử lại sau " + remSec + " giây).");
        }
        String outcome = v.isVictory() ? "Thắng" : "Thua";
        String msgText = String.format("[REPLAY:%d] %s • %s vs %s (%s, %d hiệp)",
                v.getId(), categoryLabel(v.getCategory()), v.getOwnerName(), v.getEnemyName(), outcome, v.getTotalRounds());
        String postedChannel = chatService.postReplayShare(me, ch, msgText);
        lastShareAtMs.put(cdKey, nowMs);
        v.setSharesCount(v.getSharesCount() + 1);
        videoRepo.save(v);

        OriginalVideoStrongerCatalog.ReVideoConfig cfg = catalog.getReVideoConfig();
        Set<Long> praised = parseIdSet(st.getPraisedIdsJson());
        Set<Long> collected = parseIdSet(st.getCollectedIdsJson());
        String chLabel = ChatService.GUILD.equals(postedChannel) ? "Kênh Bang Hội" : "Kênh Thế Giới";
        return new VideoActionDto(
                toSummary(v, praised, collected),
                st.getPraiseCountToday(),
                cfg.dailyPraiseLimit(),
                0L,
                collected.size(),
                cfg.maxCollectRecords(),
                "Đã chia sẻ bản phát lại lên " + chLabel + "!"
        );
    }

    private boolean hasGuild(Long playerId) {
        if (guildMemberRepo == null || playerId == null) return false;
        return guildMemberRepo.findByPlayerId(playerId).map(m -> m.getGuildId() != null).orElse(false);
    }

    private VideoFeedDto buildFeedDto(String tab, Long playerId, OriginalVideoUserState st, List<OriginalBattleVideo> rows) {
        OriginalVideoStrongerCatalog.ReVideoConfig cfg = catalog.getReVideoConfig();
        Set<Long> praised = parseIdSet(st.getPraisedIdsJson());
        Set<Long> collected = parseIdSet(st.getCollectedIdsJson());
        int personalCount = Math.min(cfg.maxPersonalRecords(), videoRepo.findTop30ByOwnerPlayerIdOrderByIdDesc(playerId).size());
        List<VideoSummaryDto> list = rows.stream()
                .map(v -> toSummary(v, praised, collected))
                .toList();
        boolean hasUnpraised = list.stream().anyMatch(v -> !v.praisedByMe());
        boolean hasRedDot = st.getPraiseCountToday() < cfg.dailyPraiseLimit() && hasUnpraised;
        return new VideoFeedDto(
                tab,
                st.getPraiseCountToday(),
                cfg.dailyPraiseLimit(),
                cfg.praiseGoldReward(),
                collected.size(),
                cfg.maxCollectRecords(),
                personalCount,
                cfg.maxPersonalRecords(),
                cfg.minReportLevel(),
                hasRedDot,
                hasGuild(playerId),
                list
        );
    }

    private OriginalVideoUserState getOrCreateUserState(Long playerId) {
        LocalDate today = GameTime.today();
        OriginalVideoUserState st = userStateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalVideoUserState fresh = new OriginalVideoUserState();
            fresh.setPlayerId(playerId);
            fresh.setPraiseDate(today);
            fresh.setPraiseCountToday(0);
            return userStateRepo.save(fresh);
        });
        if (!today.equals(st.getPraiseDate())) {
            st.setPraiseDate(today);
            st.setPraiseCountToday(0);
            userStateRepo.save(st);
        }
        return st;
    }

    private VideoSummaryDto toSummary(OriginalBattleVideo v, Set<Long> praised, Set<Long> collected) {
        return new VideoSummaryDto(
                v.getId(),
                v.getOwnerPlayerId(),
                v.getOwnerName(),
                v.getOwnerLevel(),
                v.getOwnerPower(),
                v.getEnemyName(),
                v.getEnemyLevel(),
                v.getEnemyPower(),
                v.getCategory(),
                categoryLabel(v.getCategory()),
                v.getModeTitle(),
                v.isVictory(),
                v.getTotalRounds(),
                v.getLikesCount(),
                v.getViewsCount(),
                v.getSharesCount(),
                praised.contains(v.getId()),
                collected.contains(v.getId()),
                v.getCreatedAt() != null ? v.getCreatedAt().toEpochMilli() : System.currentTimeMillis(),
                parseUnits(v.getAtkTeamJson()),
                parseUnits(v.getDefTeamJson())
        );
    }

    private List<VideoUnitBriefDto> parseUnits(String json) {
        if (json == null || json.isBlank()) return List.of();
        try {
            return objectMapper.readValue(json, new TypeReference<>() { });
        } catch (Exception ex) {
            return List.of();
        }
    }

    private Set<Long> parseIdSet(String json) {
        if (json == null || json.isBlank()) return new LinkedHashSet<>();
        try {
            List<Long> list = objectMapper.readValue(json, new TypeReference<>() { });
            return new LinkedHashSet<>(list);
        } catch (Exception ex) {
            return new LinkedHashSet<>();
        }
    }

    private String writeIdSet(Set<Long> set) {
        try {
            return objectMapper.writeValueAsString(set);
        } catch (Exception ex) {
            return "[]";
        }
    }

    private static String normalizeCategory(String raw) {
        if (raw == null || raw.isBlank()) return "CAMPAIGN";
        String up = raw.trim().toUpperCase(Locale.ROOT);
        return switch (up) {
            case "ARENA", "TOWER", "BOSS", "GUILD", "SPAR", "INSTANCE", "CAMPAIGN" -> up;
            default -> "CAMPAIGN";
        };
    }

    private static String categoryLabel(String cat) {
        return switch (cat == null ? "" : cat) {
            case "ARENA" -> "Đấu Trường";
            case "SPAR" -> "So Tài";
            case "TOWER" -> "Tháp Vô Tận";
            case "BOSS" -> "Săn Boss";
            case "GUILD" -> "Bang Hội";
            case "INSTANCE" -> "Phó Bản";
            default -> "Chinh Chiến";
        };
    }

    private static int factionToRace(Faction f) {
        if (f == null) return 1;
        return switch (f) {
            case SCIENCE -> 1;
            case MAGIC -> 2;
            case COMBAT -> 3;
            case DIVINE -> 4;
            case DEMON -> 5;
            case CHAOS -> 6;
        };
    }

    private static String extractModelId(String assetKey, String templateCode) {
        if (assetKey != null) {
            Matcher m = DIGITS_PATTERN.matcher(assetKey);
            if (m.find()) return m.group(1);
        }
        if (templateCode != null) {
            Matcher m = DIGITS_PATTERN.matcher(templateCode);
            if (m.find()) return m.group(1);
        }
        return "0";
    }

    private static String trimLen(String s, int max, String fallback) {
        if (s == null || s.isBlank()) return fallback;
        String t = s.trim();
        return t.length() <= max ? t : t.substring(0, max);
    }
}
