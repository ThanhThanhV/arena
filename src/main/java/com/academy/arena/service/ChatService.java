package com.academy.arena.service;

import com.academy.arena.domain.entity.ChatMessage;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.SocialDtos.ChatFeedDto;
import com.academy.arena.dto.SocialDtos.ChatMessageDto;
import com.academy.arena.repository.ChatMessageRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * Nhóm 3 — Chat kênh Thế giới và Bang hội (1 server). Client hỏi tin mới theo afterId (polling).
 * Chống spam: mỗi người 1 tin / {@value #COOLDOWN_SECONDS} giây, tối đa {@value #MAX_LENGTH} ký tự, chặn lặp lại y hệt trong 30 giây.
 */
@Service
public class ChatService {

    public static final String WORLD = "WORLD";
    public static final String GUILD = "GUILD";
    public static final int MAX_LENGTH = 120;
    public static final int COOLDOWN_SECONDS = 3;
    private static final Duration KEEP = Duration.ofDays(3);
    private static final Pattern CONTROL = Pattern.compile("[\\p{Cntrl}&&[^\\n]]");
    private static final Pattern BAD_WORDS = Pattern.compile(
            "(?iu)(?<![\\p{L}\\p{N}])(đm|dm|đmm|vcl|vkl|đéo|địt|dit|lồn|cặc|buồi|fuck|shit)(?![\\p{L}\\p{N}])");

    private final PlayerBootstrapService bootstrapService;
    private final ChatMessageRepository chatRepo;
    private final GuildMemberRepository guildMemberRepo;
    private final GuildRepository guildRepo;
    private final PlayerProfileRepository playerRepo;
    private final PlayerExtrasService extras;
    private OriginalMissionService missionService;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    private com.academy.arena.repository.ChatBlockRepository blockRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setBlockRepo(com.academy.arena.repository.ChatBlockRepository blockRepo) { this.blockRepo = blockRepo; }

    public ChatService(PlayerBootstrapService bootstrapService,
                       ChatMessageRepository chatRepo,
                       GuildMemberRepository guildMemberRepo,
                       GuildRepository guildRepo,
                       PlayerProfileRepository playerRepo,
                       PlayerExtrasService extras) {
        this.bootstrapService = bootstrapService;
        this.chatRepo = chatRepo;
        this.guildMemberRepo = guildMemberRepo;
        this.guildRepo = guildRepo;
        this.playerRepo = playerRepo;
        this.extras = extras;
    }

    @Transactional
    public ChatFeedDto feed(String channel, Long afterId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        return buildFeed(me, normalize(channel), afterId == null ? 0L : afterId);
    }

    @Transactional
    public ChatFeedDto send(String channel, String rawContent, Long afterId) {
        // A database row lock serializes sends by this player across all application instances.
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        String ch = normalize(channel);
        String content = clean(rawContent);
        if (content.isEmpty()) {
            throw new IllegalArgumentException("Hãy nhập nội dung tin nhắn.");
        }
        if (content.length() > MAX_LENGTH) {
            throw new IllegalArgumentException("Tin nhắn tối đa " + MAX_LENGTH + " ký tự.");
        }
        Instant now = Instant.now();
        ChatMessage last = chatRepo.findTopBySenderIdOrderByIdDesc(me.getId()).orElse(null);
        if (last != null && last.getCreatedAt().plusSeconds(COOLDOWN_SECONDS).isAfter(now)) {
            throw new IllegalStateException("Bạn gửi quá nhanh, chờ " + COOLDOWN_SECONDS + " giây nhé.");
        }
        if (last != null && last.getContent().equalsIgnoreCase(content)
                && last.getCreatedAt().plusSeconds(30).isAfter(now)) {
            throw new IllegalStateException("Không gửi lặp lại cùng một nội dung.");
        }
        Long guildId = null;
        if (GUILD.equals(ch)) {
            Guild g = currentGuild(me);
            if (g == null) {
                throw new IllegalStateException("Bạn chưa vào Bang hội nào.");
            }
            guildId = g.getId();
        }
        chatRepo.save(new ChatMessage(ch, guildId, me.getId(), me.getUsername(), me.getPlayerLevel(),
                extras.titleNameOf(me), content));
        if (WORLD.equals(ch) && missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_WORLD_CHAT, 1);
        }
        return buildFeed(me, ch, afterId == null ? 0L : afterId);
    }

    /** Chia sẻ thẻ phát lại trận đấu ([REPLAY:<videoId>]) lên kênh Thế giới hoặc Bang hội (UIVideoShareTips.lua). */
    @Transactional
    public String postReplayShare(PlayerProfile me, String channel, String content) {
        if (me == null || me.getId() == null) {
            throw new IllegalStateException("Không tìm thấy hồ sơ người chơi.");
        }
        String ch = normalize(channel);
        Long guildId = null;
        if (GUILD.equals(ch)) {
            Guild g = currentGuild(me);
            if (g == null) {
                throw new IllegalStateException("Bạn chưa vào Bang hội nào để chia sẻ kênh Bang.");
            }
            guildId = g.getId();
        }
        String trimmed = content == null ? "" : content.trim();
        if (trimmed.length() > 240) {
            trimmed = trimmed.substring(0, 240);
        }
        chatRepo.save(new ChatMessage(ch, guildId, me.getId(), me.getUsername(), me.getPlayerLevel(),
                extras.titleNameOf(me), trimmed));
        return ch;
    }

    /** Gửi thông báo hệ thống Bang Hội (Chiêu mộ kênh Thế Giới hoặc Lì Xì kênh Bang — I11, Luật 41 #2). */
    @Transactional
    public void postGuildAnnouncement(PlayerProfile me, String channel, Long explicitGuildId, String content) {
        if (me == null || me.getId() == null || content == null || content.isBlank()) {
            return;
        }
        String ch = normalize(channel);
        Long guildId = GUILD.equals(ch) ? explicitGuildId : null;
        if (GUILD.equals(ch) && guildId == null) {
            Guild g = currentGuild(me);
            if (g == null) return;
            guildId = g.getId();
        }
        String trimmed = content.trim();
        if (trimmed.length() > 240) {
            trimmed = trimmed.substring(0, 240);
        }
        chatRepo.save(new ChatMessage(ch, guildId, me.getId(), me.getUsername(), me.getPlayerLevel(),
                extras.titleNameOf(me), trimmed));
    }

    @Scheduled(
            fixedDelayString = "${academy.chat.cleanup-interval-ms:3600000}",
            initialDelayString = "${academy.chat.cleanup-initial-delay-ms:60000}"
    )
    @Transactional
    public void cleanupExpiredMessages() {
        chatRepo.deleteOlderThan(Instant.now().minus(KEEP));
    }

    private ChatFeedDto buildFeed(PlayerProfile me, String ch, long afterId) {
        Guild guild = currentGuild(me);
        List<ChatMessage> rows;
        if (GUILD.equals(ch)) {
            if (guild == null) {
                return new ChatFeedDto(ch, false, null, List.of());
            }
            rows = afterId > 0
                    ? chatRepo.findTop50ByChannelAndGuildIdAndIdGreaterThanOrderByIdAsc(GUILD, guild.getId(), afterId)
                    : chatRepo.findTop50ByChannelAndGuildIdOrderByIdDesc(GUILD, guild.getId());
        } else {
            rows = afterId > 0
                    ? chatRepo.findTop50ByChannelAndGuildIdIsNullAndIdGreaterThanOrderByIdAsc(WORLD, afterId)
                    : chatRepo.findTop50ByChannelAndGuildIdIsNullOrderByIdDesc(WORLD);
        }
        if (blockRepo != null) {
            // tin của người trong danh sách đen không hiện
            java.util.Set<Long> blocked = blockRepo.findByPlayerIdOrderByIdDesc(me.getId()).stream().map(com.academy.arena.domain.entity.ChatBlock::getBlockedId).collect(java.util.stream.Collectors.toSet());
            if (!blocked.isEmpty()) rows = new ArrayList<>(rows.stream().filter(m -> !blocked.contains(m.getSenderId())).toList());
        }
        java.util.Set<Long> senderIds = new java.util.HashSet<>();
        for (ChatMessage m : rows) {
            if (m.getSenderId() != null) senderIds.add(m.getSenderId());
        }
        java.util.Map<Long, String> avatarBySender = new java.util.HashMap<>();
        if (!senderIds.isEmpty()) {
            for (PlayerProfile p : playerRepo.findAllById(senderIds)) {
                if (p.getAvatarModelId() != null && !p.getAvatarModelId().isBlank()) {
                    avatarBySender.put(p.getId(), "herohead_" + p.getAvatarModelId());
                }
            }
        }
        List<ChatMessageDto> out = new ArrayList<>(rows.size());
        for (ChatMessage m : rows) {
            out.add(new ChatMessageDto(m.getId(), m.getSenderId(), m.getSenderName(), m.getSenderLevel(),
                    m.getSenderTitle(), m.getContent(), m.getCreatedAt().toEpochMilli(),
                    m.getSenderId().equals(me.getId()), avatarBySender.get(m.getSenderId())));
        }
        if (afterId <= 0) {
            Collections.reverse(out);
        }
        return new ChatFeedDto(ch, guild != null, guild == null ? null : guild.getName(), out);
    }

    private Guild currentGuild(PlayerProfile me) {
        return guildMemberRepo.findByPlayerId(me.getId())
                .filter(m -> m.getGuildId() != null)
                .flatMap(m -> guildRepo.findById(m.getGuildId()))
                .orElse(null);
    }

    private static String normalize(String channel) {
        return channel != null && GUILD.equals(channel.toUpperCase(Locale.ROOT)) ? GUILD : WORLD;
    }

    static String clean(String raw) {
        if (raw == null) {
            return "";
        }
        String s = CONTROL.matcher(raw).replaceAll("").replace('\n', ' ').trim().replaceAll("\\s{2,}", " ");
        return BAD_WORDS.matcher(s).replaceAll("***");
    }
}
