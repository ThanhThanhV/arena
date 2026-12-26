package com.academy.arena.service;

import com.academy.arena.domain.entity.ChatBlock;
import com.academy.arena.domain.entity.ChatMessage;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.SocialDtos.ChatMessageDto;
import com.academy.arena.repository.ChatBlockRepository;
import com.academy.arena.repository.ChatMessageRepository;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/** Chat riêng (UIChat kênh 5) và danh sách đen (NFRIEND_ADD_BLACK / REMOVE_BLACK). Quy ước Q68. */
@Service
public class PrivateChatService {

    public static final String PRIVATE = "PRIVATE";
    /** TAB_Chat[5].Level. */
    static final int OPEN_LEVEL = 10;
    /** TAB_GlobleValue[10055]: chênh cấp tối đa giữa hai người. */
    static final int LEVEL_GAP = 30;
    /** TAB_GlobleValue[10171]: chưa đủ thì cần VIP {@link #NEED_VIP}. */
    static final int NEED_STAGE = 131;
    static final int NEED_VIP = 3;
    /** TAB_GlobleValue[117]. */
    static final int MAX_BLOCKS = 100;

    /** Người ở đầu bên kia một cuộc trò chuyện hoặc trong danh sách đen. */
    public record PeerDto(long playerId, String username, int level, String avatarKey, int unread, String last, long epochMillis) { }

    /** note khác rỗng: chưa gửi được và lý do. */
    public record InboxDto(boolean open, String note, int unread, List<PeerDto> peers) { }

    public record ThreadDto(PeerDto peer, String note, List<ChatMessageDto> messages) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final ChatMessageRepository chatRepo;
    private final ChatBlockRepository blockRepo;
    private final FriendshipRepository friendRepo;
    private final OriginalCampaignStateRepository campaignRepo;
    private final PlayerExtrasService extras;
    private final OriginalVipService vip;

    public PrivateChatService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, ChatMessageRepository chatRepo, ChatBlockRepository blockRepo,
                              FriendshipRepository friendRepo, OriginalCampaignStateRepository campaignRepo, PlayerExtrasService extras, OriginalVipService vip) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.chatRepo = chatRepo;
        this.blockRepo = blockRepo;
        this.friendRepo = friendRepo;
        this.campaignRepo = campaignRepo;
        this.extras = extras;
        this.vip = vip;
    }

    // ------------------------------------------------------------------ hộp thư

    @Transactional(readOnly = true)
    public InboxDto inbox() {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayer();
        Map<Long, List<ChatMessage>> byPeer = new LinkedHashMap<>();
        for (ChatMessage m : chatRepo.findPrivateOf(me.getId())) byPeer.computeIfAbsent(m.peerOf(me.getId()), k -> new ArrayList<>()).add(m);
        Map<Long, PlayerProfile> players = players(byPeer.keySet());
        List<PeerDto> peers = byPeer.entrySet().stream().filter(e -> players.containsKey(e.getKey())).map(e -> {
            ChatMessage last = e.getValue().get(0);
            int unread = (int) e.getValue().stream().filter(m -> !m.getSenderId().equals(me.getId()) && !m.isSeen()).count();
            return peer(players.get(e.getKey()), unread, last.getContent(), last.getCreatedAt());
        }).toList();
        return new InboxDto(me.getPlayerLevel() >= OPEN_LEVEL, me.getPlayerLevel() >= OPEN_LEVEL ? "" : "Lv" + OPEN_LEVEL + " được chat", peers.stream().mapToInt(PeerDto::unread).sum(), peers);
    }

    /** Đọc một cuộc trò chuyện; tin của đối phương được đánh dấu đã đọc. */
    @Transactional
    public ThreadDto thread(long peerId) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayer();
        return view(me, target(me, peerId));
    }

    @Transactional
    public ThreadDto send(long peerId, String raw) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayerForUpdate();
        PlayerProfile peer = target(me, peerId);
        String note = blockReason(me, peer);
        if (!note.isEmpty()) throw new IllegalStateException(note);
        String content = ChatService.clean(raw);
        if (content.isEmpty()) throw new IllegalArgumentException("Hãy nhập nội dung tin nhắn.");
        if (content.length() > ChatService.MAX_LENGTH) throw new IllegalArgumentException("Tin nhắn tối đa " + ChatService.MAX_LENGTH + " ký tự.");
        ChatMessage last = chatRepo.findTopBySenderIdOrderByIdDesc(me.getId()).orElse(null);
        if (last != null && last.getCreatedAt().plusSeconds(ChatService.COOLDOWN_SECONDS).isAfter(Instant.now())) {
            throw new IllegalStateException("Bạn gửi quá nhanh, chờ " + ChatService.COOLDOWN_SECONDS + " giây nhé.");
        }
        chatRepo.save(ChatMessage.toPlayer(me.getId(), me.getUsername(), me.getPlayerLevel(), extras.titleNameOf(me), peerId, content));
        return view(me, peer);
    }

    /** Button_del: chỉ xóa cuộc trò chuyện ở phía mình. */
    @Transactional
    public InboxDto delete(long peerId) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayer();
        chatRepo.hideSent(me.getId(), peerId);
        chatRepo.hideReceived(me.getId(), peerId);
        return inbox();
    }

    private ThreadDto view(PlayerProfile me, PlayerProfile peer) {
        List<ChatMessage> rows = new ArrayList<>(chatRepo.findTop50Private(me.getId(), peer.getId()));
        Collections.reverse(rows);
        String mine = avatar(me);
        String theirs = avatar(peer);
        int myFrame = extras.frameIconOf(me);
        int theirFrame = extras.frameIconOf(peer);
        List<ChatMessageDto> out = rows.stream().map(m -> {
            boolean own = m.getSenderId().equals(me.getId());
            if (!own) m.markSeen();
            return new ChatMessageDto(m.getId(), m.getSenderId(), m.getSenderName(), m.getSenderLevel(), m.getSenderTitle(), m.getContent(), m.getCreatedAt().toEpochMilli(), own, own ? mine : theirs, own ? myFrame : theirFrame);
        }).toList();
        return new ThreadDto(peer(peer, 0, "", Instant.EPOCH), blockReason(me, peer), out);
    }

    private String blockReason(PlayerProfile me, PlayerProfile peer) {
        if (me.getPlayerLevel() < OPEN_LEVEL) return "Lv" + OPEN_LEVEL + " được chat";
        if (blockRepo.existsByPlayerIdAndBlockedId(me.getId(), peer.getId())) return "Người này đang ở trong danh sách đen của bạn";
        if (blockRepo.existsByPlayerIdAndBlockedId(peer.getId(), me.getId())) return "Không gửi được tin cho người này";
        if (friendRepo.findByPlayerIdAndFriendId(me.getId(), peer.getId()).filter(f -> Friendship.ACCEPTED.equals(f.getStatus())).isPresent()) return "";
        if (Math.abs(me.getPlayerLevel() - peer.getPlayerLevel()) > LEVEL_GAP) return "Chênh lệch quá " + LEVEL_GAP + " cấp, hãy kết bạn để trò chuyện";
        if (stageOf(me) < NEED_STAGE && vip.getCurrentVipLevel(me.getId()) < NEED_VIP) return "Vượt ải " + NEED_STAGE + " hoặc đạt VIP" + NEED_VIP + " mới nhắn được cho người lạ";
        return "";
    }

    // ------------------------------------------------------------------ danh sách đen

    @Transactional(readOnly = true)
    public List<PeerDto> blocks() { return blocksOf(bootstrap.getOrCreateDefaultPlayer()); }

    private List<PeerDto> blocksOf(PlayerProfile me) {
        List<ChatBlock> rows = blockRepo.findByPlayerIdOrderByIdDesc(me.getId());
        Map<Long, PlayerProfile> players = players(rows.stream().map(ChatBlock::getBlockedId).toList());
        return rows.stream().filter(b -> players.containsKey(b.getBlockedId())).map(b -> peer(players.get(b.getBlockedId()), 0, "", b.getCreatedAt())).toList();
    }

    /** Chặn thì hủy luôn quan hệ bạn bè và lời mời hai chiều (TAB_Describe 307). */
    @Transactional
    public List<PeerDto> block(long peerId) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayerForUpdate();
        target(me, peerId);
        if (blockRepo.existsByPlayerIdAndBlockedId(me.getId(), peerId)) throw new IllegalStateException("Người này đã ở trong danh sách đen.");
        if (blockRepo.findByPlayerIdOrderByIdDesc(me.getId()).size() >= MAX_BLOCKS) throw new IllegalStateException("Danh sách đen đã đầy (" + MAX_BLOCKS + ").");
        blockRepo.saveAndFlush(new ChatBlock(me.getId(), peerId));
        friendRepo.findByPlayerIdAndFriendId(me.getId(), peerId).ifPresent(friendRepo::delete);
        friendRepo.findByPlayerIdAndFriendId(peerId, me.getId()).ifPresent(friendRepo::delete);
        return blocksOf(me);
    }

    @Transactional
    public List<PeerDto> unblock(long peerId) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayer();
        blockRepo.deleteByPlayerIdAndBlockedId(me.getId(), peerId);
        return blocksOf(me);
    }

    // ------------------------------------------------------------------

    private int stageOf(PlayerProfile p) { return Math.max(p.getHighestClearedStage(), campaignRepo.findByPlayerId(p.getId()).map(OriginalCampaignState::getLevelId).orElse(0)); }

    private PlayerProfile target(PlayerProfile me, long peerId) {
        if (peerId == me.getId()) throw new IllegalArgumentException("Không thể nhắn cho chính mình.");
        return playerRepo.findById(peerId).orElseThrow(() -> new IllegalArgumentException("Không tìm thấy người chơi."));
    }

    private Map<Long, PlayerProfile> players(java.util.Collection<Long> ids) {
        return playerRepo.findAllById(ids).stream().collect(Collectors.toMap(PlayerProfile::getId, Function.identity()));
    }

    private String avatar(PlayerProfile p) { return "herohead_" + extras.headModelOf(p); }

    private PeerDto peer(PlayerProfile p, int unread, String last, Instant at) {
        return new PeerDto(p.getId(), p.getUsername(), p.getPlayerLevel(), avatar(p), unread, last, at.toEpochMilli());
    }
}
