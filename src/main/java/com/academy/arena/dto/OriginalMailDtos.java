package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho hệ thống Thư gốc (mail_pb: MSG_MAIL_LOAD / READ / ALL_READ / DELETE). */
public final class OriginalMailDtos {

    private OriginalMailDtos() {
    }

    public record AttachmentDto(
            int itemId,
            String name,
            int quality,
            int itemType,
            long icon,
            long count
    ) { }

    public record MailItemDto(
            long id,
            int configId,
            String sender,
            String title,
            String content,
            boolean readed,
            boolean claimed,
            boolean hasAttachment,
            String attachmentSummary,
            List<AttachmentDto> attachments,
            long createTimeEpochSec,
            long expireTimeEpochSec,
            int daysRemaining
    ) { }

    public record MailboxDto(
            List<MailItemDto> mails,
            int count,
            int maxCount,
            int expireDays,
            int unreadCount,
            int unclaimedCount
    ) { }

    public record MailActionResultDto(
            MailboxDto mailbox,
            List<GrantedItem> award,
            List<Long> deletedIds,
            String message
    ) { }

    public record DeleteMailRequest(List<Long> mailIds) { }
}
