package com.academy.arena.controller;

import com.academy.arena.dto.OriginalMailDtos.DeleteMailRequest;
import com.academy.arena.dto.OriginalMailDtos.MailActionResultDto;
import com.academy.arena.dto.OriginalMailDtos.MailboxDto;
import com.academy.arena.service.OriginalMailService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** C3 — API Hộp Thư gốc (mail_pb: MSG_MAIL_LOAD / READ / ALL_READ / DELETE, TAB_Mail). */
@RestController
@RequestMapping("/api/original/mail")
public class OriginalMailApiController {

    private final OriginalMailService service;

    public OriginalMailApiController(OriginalMailService service) {
        this.service = service;
    }

    @GetMapping
    public MailboxDto getMailbox() {
        return service.getMailbox();
    }

    @PostMapping("/{id}/read")
    public MailActionResultDto readMail(@PathVariable long id) {
        return service.readOrClaimMail(id);
    }

    @PostMapping("/{id}/claim")
    public MailActionResultDto claimMail(@PathVariable long id) {
        return service.readOrClaimMail(id);
    }

    @PostMapping("/claim-all")
    public MailActionResultDto claimAllMails() {
        return service.claimAllMails();
    }

    @PostMapping("/delete")
    public MailActionResultDto deleteMails(@RequestBody(required = false) DeleteMailRequest request) {
        List<Long> ids = request == null ? null : request.mailIds();
        return service.deleteMails(ids);
    }
}
