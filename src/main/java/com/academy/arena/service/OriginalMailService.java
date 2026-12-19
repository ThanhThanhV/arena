package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalMailCatalog;
import com.academy.arena.domain.entity.OriginalMailMessage;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalMailDtos.AttachmentDto;
import com.academy.arena.dto.OriginalMailDtos.MailActionResultDto;
import com.academy.arena.dto.OriginalMailDtos.MailItemDto;
import com.academy.arena.dto.OriginalMailDtos.MailboxDto;
import com.academy.arena.repository.OriginalMailMessageRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Thư hệ thống gốc theo mail_pb.lua + TAB_Mail + TAB_GlobleValue[60, 61].
 * <p>Mọi vật phẩm đính kèm đều trao bằng {@link OriginalRewardService} theo TAB_Item.id.</p>
 */
@Service
public class OriginalMailService {

    private static final String SEED_WELCOME_9999 = "STARTER_WELCOME_9999";
    private static final String SEED_MCM_28 = "STARTER_MCM_28";
    private static final String SEED_NOTICE_0 = "STARTER_NOTICE_0";

    private record StoredAttachment(int itemId, long count) { }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalMailMessageRepository mailRepo;
    private final OriginalMailCatalog mailCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalRewardService rewardService;
    private final ObjectMapper objectMapper;

    public OriginalMailService(PlayerBootstrapService bootstrapService,
                               PlayerProfileRepository playerRepo,
                               OriginalMailMessageRepository mailRepo,
                               OriginalMailCatalog mailCatalog,
                               OriginalItemCatalog itemCatalog,
                               OriginalHeroCatalog heroCatalog,
                               OriginalRewardService rewardService,
                               ObjectMapper objectMapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.mailRepo = mailRepo;
        this.mailCatalog = mailCatalog;
        this.itemCatalog = itemCatalog;
        this.heroCatalog = heroCatalog;
        this.rewardService = rewardService;
        this.objectMapper = objectMapper;
    }

    /** MSG_MAIL_LOAD_RESP */
    @Transactional
    public MailboxDto getMailbox() {
        PlayerProfile profile = lockCurrentPlayer();
        ensureStarterMails(profile.getId());
        return buildMailbox(profile.getId());
    }

    /**
     * MSG_MAIL_READ_REQ: đánh dấu đã đọc; nếu thư có đính kèm chưa nhận thì trao thưởng qua OriginalRewardService.
     */
    @Transactional
    public MailActionResultDto readOrClaimMail(long mailId) {
        PlayerProfile profile = lockCurrentPlayer();
        ensureStarterMails(profile.getId());
        OriginalMailMessage mail = mailRepo.findByIdAndPlayerIdAndDeletedFalse(mailId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy thư #" + mailId));

        if (isExpired(mail, Instant.now())) {
            mail.setDeleted(true);
            mailRepo.save(mail);
            throw new IllegalStateException("Thư đã hết hạn.");
        }

        List<StoredAttachment> attachments = parseAttachments(mail.getAttachmentsJson());
        List<GrantedItem> granted = List.of();
        String message;

        if (!attachments.isEmpty() && !mail.isClaimed()) {
            List<ItemStack> stacks = attachments.stream()
                    .filter(a -> a.count() > 0)
                    .map(a -> new ItemStack(a.itemId(), a.count()))
                    .toList();
            GrantResult res = rewardService.grant(profile, stacks);
            playerRepo.save(profile);
            granted = res.items();
            mail.setClaimed(true);
            mail.setReaded(true);
            mailRepo.save(mail);
            message = "Đã nhận: " + formatGrantedSummary(granted);
        } else {
            if (!mail.isReaded() || (attachments.isEmpty() && !mail.isClaimed())) {
                mail.setReaded(true);
                if (attachments.isEmpty()) {
                    mail.setClaimed(true);
                }
                mailRepo.save(mail);
            }
            message = attachments.isEmpty() ? "Đã đọc thư." : "Đã nhận đính kèm thư này trước đó.";
        }

        return new MailActionResultDto(buildMailbox(profile.getId()), granted, List.of(), message);
    }

    /**
     * MSG_MAIL_ALL_READ_REQ: đọc và nhận toàn bộ đính kèm của mọi thư chưa nhận.
     * Nếu không có đính kèm nào trả thông báo TAB_Describe[1099]: "Không có đính kèm để nhận".
     */
    @Transactional
    public MailActionResultDto claimAllMails() {
        PlayerProfile profile = lockCurrentPlayer();
        ensureStarterMails(profile.getId());
        Instant now = Instant.now();
        List<OriginalMailMessage> active = pruneAndLoadActive(profile.getId(), now);

        Map<Integer, Long> merged = new LinkedHashMap<>();
        List<OriginalMailMessage> touched = new ArrayList<>();
        for (OriginalMailMessage mail : active) {
            List<StoredAttachment> attachments = parseAttachments(mail.getAttachmentsJson());
            boolean hadUnclaimed = !attachments.isEmpty() && !mail.isClaimed();
            if (hadUnclaimed) {
                for (StoredAttachment a : attachments) {
                    if (a.count() > 0) {
                        merged.merge(a.itemId(), a.count(), Long::sum);
                    }
                }
                mail.setClaimed(true);
                mail.setReaded(true);
                touched.add(mail);
            } else if (!mail.isReaded()) {
                mail.setReaded(true);
                if (attachments.isEmpty()) {
                    mail.setClaimed(true);
                }
                touched.add(mail);
            }
        }

        List<GrantedItem> granted = List.of();
        if (!merged.isEmpty()) {
            List<ItemStack> stacks = merged.entrySet().stream()
                    .map(e -> new ItemStack(e.getKey(), e.getValue()))
                    .toList();
            GrantResult res = rewardService.grant(profile, stacks);
            playerRepo.save(profile);
            granted = res.items();
        }
        if (!touched.isEmpty()) {
            mailRepo.saveAll(touched);
        }

        String message = granted.isEmpty()
                ? "Không có đính kèm để nhận"
                : "Đã nhận toàn bộ đính kèm: " + formatGrantedSummary(granted);
        return new MailActionResultDto(buildMailbox(profile.getId()), granted, List.of(), message);
    }

    /**
     * MSG_MAIL_DELETE_REQ: xóa 1 hoặc nhiều thư đã đọc & đã nhận đính kèm.
     * Nếu {@code mailIds} rỗng/null sẽ xóa toàn bộ thư đã đọc (hành vi nút "Xóa đã đọc" trong UIMail.lua).
     * Nếu chọn xóa thư còn thưởng chưa nhận sẽ báo lỗi theo TAB_Describe[849]: "Còn thưởng chưa nhận".
     */
    @Transactional
    public MailActionResultDto deleteMails(List<Long> mailIds) {
        PlayerProfile profile = lockCurrentPlayer();
        ensureStarterMails(profile.getId());
        Instant now = Instant.now();
        List<OriginalMailMessage> active = pruneAndLoadActive(profile.getId(), now);

        boolean explicitSelection = mailIds != null && !mailIds.isEmpty();
        Set<Long> wanted = explicitSelection ? new LinkedHashSet<>(mailIds) : Set.of();

        List<OriginalMailMessage> toDelete = new ArrayList<>();
        for (OriginalMailMessage mail : active) {
            if (explicitSelection && !wanted.contains(mail.getId())) {
                continue;
            }
            List<StoredAttachment> attachments = parseAttachments(mail.getAttachmentsJson());
            boolean hasUnclaimed = !attachments.isEmpty() && !mail.isClaimed();
            if (explicitSelection) {
                if (hasUnclaimed) {
                    throw new IllegalStateException("Còn thưởng chưa nhận");
                }
                toDelete.add(mail);
            } else if (mail.isReaded() && !hasUnclaimed) {
                toDelete.add(mail);
            }
        }

        if (toDelete.isEmpty()) {
            return new MailActionResultDto(buildMailbox(profile.getId()), List.of(), List.of(), "Không có thư đã đọc để xóa.");
        }

        List<Long> deletedIds = new ArrayList<>();
        for (OriginalMailMessage m : toDelete) {
            m.setDeleted(true);
            deletedIds.add(m.getId());
        }
        mailRepo.saveAll(toDelete);
        return new MailActionResultDto(buildMailbox(profile.getId()), List.of(), deletedIds, "Xóa thành công");
    }

    /**
     * Gửi thư hệ thống theo mẫu TAB_Mail (API dùng chung I12 cho F06, F15, F24…).
     */
    @Transactional
    public OriginalMailMessage sendSystemMail(Long playerId, int mailId, List<ItemStack> items) {
        return sendSystemMail(playerId, mailId, List.of(), items);
    }

    /**
     * Gửi thư hệ thống theo mẫu TAB_Mail có tham số chuỗi (gia nhập Guild, thưởng hạng…).
     */
    @Transactional
    public OriginalMailMessage sendSystemMail(Long playerId, int configId, List<String> params, List<ItemStack> attachments) {
        return sendMailInternal(playerId, configId, null, null,
                params == null || params.isEmpty() ? "" : String.join("=", params),
                attachments, null);
    }

    /** Gửi thư tuỳ biến (configId = 0). */
    @Transactional
    public OriginalMailMessage sendCustomMail(Long playerId, String sender, String title, String body, List<ItemStack> attachments) {
        return sendMailInternal(playerId, 0, sender, title, body, attachments, null);
    }

    /**
     * QUY ƯỚC Q7: Cấp 3 thư khởi đầu 1 lần duy nhất cho mỗi hồ sơ (chống gửi lặp nhờ seed_key + soft-delete):
     * - TAB_Mail[9999] (Thư thưởng): 300 Kim Cương (8002), 50.000 Vàng (8001), 2 Vé Cao Cấp (1003)
     * - TAB_Mail[28] (Mừng MCM): 200 Đá Tiến Bậc (1001), 50.000 EXP Anh Hùng (8005)
     * - configId=0 (Thông báo Học Viện): thư chữ thuần không đính kèm để người chơi đọc & xóa ngay
     */
    private void ensureStarterMails(Long playerId) {
        if (!mailRepo.existsByPlayerIdAndSeedKey(playerId, SEED_WELCOME_9999)) {
            sendMailInternal(playerId, 9999, null, null, "",
                    List.of(
                            new ItemStack(OriginalRewardService.DIAMOND, 300),
                            new ItemStack(OriginalRewardService.GOLD, 50_000),
                            new ItemStack(OriginalRewardService.PREMIUM_TICKET, 2)
                    ),
                    SEED_WELCOME_9999);
        }
        if (!mailRepo.existsByPlayerIdAndSeedKey(playerId, SEED_MCM_28)) {
            sendMailInternal(playerId, 28, null, null, "",
                    List.of(
                            new ItemStack(OriginalRewardService.BREAK_STONE, 200),
                            new ItemStack(OriginalRewardService.HERO_EXP, 50_000)
                    ),
                    SEED_MCM_28);
        }
        if (!mailRepo.existsByPlayerIdAndSeedKey(playerId, SEED_NOTICE_0)) {
            sendMailInternal(playerId, 0, "Hệ thống", "Chào mừng đến Học Viện Chiến Đấu",
                    "Chào mừng Học Viên gia nhập Học Viện! Hãy kiểm tra hộp thư thường xuyên để nhận thưởng sự kiện, Guild và Đấu Trường. Thư được lưu tối đa "
                            + mailCatalog.maxMailCount() + " thư trong " + mailCatalog.expireDays() + " ngày.",
                    List.of(),
                    SEED_NOTICE_0);
        }
    }

    private OriginalMailMessage sendMailInternal(Long playerId, int configId, String sender, String title,
                                                 String content, List<ItemStack> attachments, String seedKey) {
        Instant now = Instant.now();
        enforceMailCap(playerId, now);

        List<StoredAttachment> stored = attachments == null ? List.of() : attachments.stream()
                .filter(s -> s != null && s.count() > 0)
                .map(s -> new StoredAttachment(s.itemId(), s.count()))
                .toList();

        OriginalMailMessage mail = new OriginalMailMessage();
        mail.setPlayerId(playerId);
        mail.setConfigId(configId);
        mail.setSender(sender);
        mail.setTitle(title);
        mail.setContent(content == null ? "" : content);
        mail.setAttachmentsJson(writeAttachments(stored));
        mail.setReaded(false);
        mail.setClaimed(stored.isEmpty());
        mail.setDeleted(false);
        mail.setSeedKey(seedKey);
        mail.setCreatedAt(now);
        mail.setExpiresAt(now.plus(Duration.ofDays(mailCatalog.expireDays())));
        return mailRepo.save(mail);
    }

    /**
     * QUY ƯỚC Q8: Giữ tối đa TAB_GlobleValue[60] (40) thư hoạt động.
     * Khi đầy, dọn thư đã đọc + đã nhận cũ nhất trước; nếu vẫn đầy thì dọn thư cũ nhất.
     */
    private void enforceMailCap(Long playerId, Instant now) {
        List<OriginalMailMessage> active = pruneAndLoadActive(playerId, now);
        int cap = mailCatalog.maxMailCount();
        if (active.size() < cap) {
            return;
        }
        int excess = active.size() - cap + 1;
        List<OriginalMailMessage> ordered = new ArrayList<>(active);
        ordered.sort(Comparator
                .comparing((OriginalMailMessage m) -> !(m.isReaded() && m.isClaimed()))
                .thenComparing(OriginalMailMessage::getCreatedAt)
                .thenComparing(OriginalMailMessage::getId));
        List<OriginalMailMessage> evicted = new ArrayList<>();
        for (int i = 0; i < Math.min(excess, ordered.size()); i++) {
            OriginalMailMessage victim = ordered.get(i);
            victim.setDeleted(true);
            evicted.add(victim);
        }
        if (!evicted.isEmpty()) {
            mailRepo.saveAll(evicted);
        }
    }

    private MailboxDto buildMailbox(Long playerId) {
        Instant now = Instant.now();
        List<OriginalMailMessage> active = pruneAndLoadActive(playerId, now);
        // Khớp UIMail.lua: thư chưa đọc xếp trước, sau đó theo thời gian mới nhất
        active.sort(Comparator
                .comparing(OriginalMailMessage::isReaded)
                .thenComparing(OriginalMailMessage::getCreatedAt, Comparator.reverseOrder())
                .thenComparing(OriginalMailMessage::getId, Comparator.reverseOrder()));

        List<MailItemDto> dtos = new ArrayList<>(active.size());
        int unread = 0;
        int unclaimed = 0;
        for (OriginalMailMessage m : active) {
            List<StoredAttachment> rawAtt = parseAttachments(m.getAttachmentsJson());
            List<AttachmentDto> attDtos = rawAtt.stream()
                    .filter(a -> a.count() > 0)
                    .map(this::toAttachmentDto)
                    .toList();
            boolean hasAtt = !attDtos.isEmpty();
            if (!m.isReaded()) {
                unread++;
            }
            if (hasAtt && !m.isClaimed()) {
                unclaimed++;
            }
            long secLeft = Math.max(0L, Duration.between(now, m.getExpiresAt()).getSeconds());
            int daysRemaining = (int) Math.max(0L, secLeft / 86_400L);
            String summary = attDtos.stream()
                    .map(a -> a.name() + " ×" + a.count())
                    .collect(Collectors.joining(", "));
            dtos.add(new MailItemDto(
                    m.getId(),
                    m.getConfigId(),
                    mailCatalog.resolveSender(m.getConfigId(), m.getSender()),
                    mailCatalog.resolveTitle(m.getConfigId(), m.getTitle()),
                    mailCatalog.resolveContent(m.getConfigId(), m.getContent(), heroCatalog),
                    m.isReaded(),
                    m.isClaimed(),
                    hasAtt,
                    summary,
                    attDtos,
                    m.getCreatedAt().getEpochSecond(),
                    m.getExpiresAt().getEpochSecond(),
                    daysRemaining
            ));
        }
        return new MailboxDto(dtos, dtos.size(), mailCatalog.maxMailCount(), mailCatalog.expireDays(), unread, unclaimed);
    }

    private List<OriginalMailMessage> pruneAndLoadActive(Long playerId, Instant now) {
        List<OriginalMailMessage> rows = mailRepo.findByPlayerIdAndDeletedFalseOrderByCreatedAtDescIdDesc(playerId);
        List<OriginalMailMessage> expired = new ArrayList<>();
        List<OriginalMailMessage> live = new ArrayList<>(rows.size());
        for (OriginalMailMessage m : rows) {
            if (isExpired(m, now)) {
                m.setDeleted(true);
                expired.add(m);
            } else {
                live.add(m);
            }
        }
        if (!expired.isEmpty()) {
            mailRepo.saveAll(expired);
        }
        return live;
    }

    private boolean isExpired(OriginalMailMessage m, Instant now) {
        return m.getExpiresAt() != null && !m.getExpiresAt().isAfter(now);
    }

    private AttachmentDto toAttachmentDto(StoredAttachment a) {
        OriginalItemCatalog.Item it = itemCatalog.get(a.itemId());
        String name = it == null ? ("#" + a.itemId()) : it.name();
        int quality = it == null ? 3 : it.quality();
        int itemType = it == null ? 0 : it.itemType();
        long icon = it == null ? a.itemId() : it.icon();
        return new AttachmentDto(a.itemId(), name, quality, itemType, icon, a.count());
    }

    private String writeAttachments(List<StoredAttachment> attachments) {
        if (attachments == null || attachments.isEmpty()) {
            return "[]";
        }
        try {
            return objectMapper.writeValueAsString(attachments);
        } catch (Exception e) {
            throw new IllegalStateException("Không ghi được danh sách đính kèm thư.", e);
        }
    }

    private List<StoredAttachment> parseAttachments(String json) {
        if (json == null || json.isBlank() || "[]".equals(json.trim())) {
            return List.of();
        }
        try {
            return objectMapper.readValue(json, new TypeReference<>() { });
        } catch (Exception e) {
            return List.of();
        }
    }

    private static String formatGrantedSummary(List<GrantedItem> items) {
        return items.stream()
                .map(i -> i.name() + " ×" + i.count())
                .collect(Collectors.joining(", "));
    }

    private PlayerProfile lockCurrentPlayer() {
        return playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }
}
