package com.academy.arena.service;

import com.academy.arena.domain.entity.ChatMessage;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.SocialDtos.ChatFeedDto;
import com.academy.arena.dto.SocialDtos.ChatMessageDto;
import com.academy.arena.repository.ChatMessageRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;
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

    private record LastPost(Instant at, String content) {
    }

    private final Map<Long, LastPost> lastPost = new ConcurrentHashMap<>();
    private final AtomicInteger sendsSinceCleanup = new AtomicInteger();

    private final PlayerBootstrapService bootstrapService;
    private final ChatMessageRepository chatRepo;
    private final GuildMemberRepository guildMemberRepo;
    private final GuildRepository guildRepo;
    private final PlayerExtrasService extras;

    public ChatService(PlayerBootstrapService bootstrapService,
                       ChatMessageRepository chatRepo,
                       GuildMemberRepository guildMemberRepo,
                       GuildRepository guildRepo,
                       PlayerExtrasService extras) {
        this.bootstrapService = bootstrapService;
        this.chatRepo = chatRepo;
        this.guildMemberRepo = guildMemberRepo;
        this.guildRepo = guildRepo;
        this.extras = extras;
    }

    @Transactional
    public ChatFeedDto feed(String channel, Long afterId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        return buildFeed(me, normalize(channel), afterId == null ? 0L : afterId);
    }

    @Transactional
    public ChatFeedDto send(String channel, String rawContent, Long afterId) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        String ch = normalize(channel);
        String content = clean(rawContent);
        if (content.isEmpty()) {
            throw new IllegalArgumentException("Hãy nhập nội dung tin nhắn.");
        }
        if (content.length() > MAX_LENGTH) {
            throw new IllegalArgumentException("Tin nhắn tối đa " + MAX_LENGTH + " ký tự.");
        }
        Instant now = Instant.now();
        LastPost last = lastPost.get(me.getId());
        if (last != null && last.at().plusSeconds(COOLDOWN_SECONDS).isAfter(now)) {
            throw new IllegalStateException("Bạn gửi quá nhanh, chờ " + COOLDOWN_SECONDS + " giây nhé.");
        }
        if (last != null && last.content().equalsIgnoreCase(content) && last.at().plusSeconds(30).isAfter(now)) {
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
        lastPost.put(me.getId(), new LastPost(now, content));
        if (sendsSinceCleanup.incrementAndGet() >= 200) {
            sendsSinceCleanup.set(0);
            chatRepo.deleteOlderThan(now.minus(KEEP));
        }
        return buildFeed(me, ch, afterId == null ? 0L : afterId);
    }

    private ChatFeedDto buildFeed(PlayerProfile me, String ch, long afterId) {
        Guild guild = currentGuild(me);
        List<ChatMessage> rows;
        if (GUILD.equals(ch)) {
            if (guild == null) {
                return new ChatFeedDto(ch, false, null, List.of());
            }
            rows = afterId > 0
                    ? chatRepo.findTop50ByChannelAndGuildIdAndIdGreaterThanOrderByIdDesc(GUILD, guild.getId(), afterId)
                    : chatRepo.findTop50ByChannelAndGuildIdOrderByIdDesc(GUILD, guild.getId());
        } else {
            rows = afterId > 0
                    ? chatRepo.findTop50ByChannelAndGuildIdIsNullAndIdGreaterThanOrderByIdDesc(WORLD, afterId)
                    : chatRepo.findTop50ByChannelAndGuildIdIsNullOrderByIdDesc(WORLD);
        }
        List<ChatMessageDto> out = new ArrayList<>(rows.size());
        for (ChatMessage m : rows) {
            out.add(new ChatMessageDto(m.getId(), m.getSenderId(), m.getSenderName(), m.getSenderLevel(),
                    m.getSenderTitle(), m.getContent(), m.getCreatedAt().toEpochMilli(), m.getSenderId().equals(me.getId())));
        }
        Collections.reverse(out);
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
