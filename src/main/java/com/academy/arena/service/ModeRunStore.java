package com.academy.arena.service;

import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.fasterxml.jackson.annotation.JsonAutoDetect;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.PropertyAccessor;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.List;
import java.util.function.BiConsumer;

/** Đọc / ghi {@link OriginalModeRun}: dữ liệu chặng là một lớp Java có trường public, lưu thành JSON. */
@Service
public class ModeRunStore {

    private final OriginalModeRunRepository repo;
    private final ObjectMapper mapper;

    private final TransactionTemplate settleTx;

    public ModeRunStore(OriginalModeRunRepository repo, ObjectMapper mapper, PlatformTransactionManager txManager) {
        this.repo = repo;
        this.settleTx = new TransactionTemplate(txManager);
        this.settleTx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        this.mapper = mapper.copy().configure(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES, false)
                .setSerializationInclusion(JsonInclude.Include.NON_NULL)
                .setVisibility(PropertyAccessor.FIELD, JsonAutoDetect.Visibility.PUBLIC_ONLY);
    }

    /** Phát thưởng hạng của kỳ periodDay đúng một lần: reward nhận (dòng, hạng) theo thứ tự điểm giảm dần. */
    public synchronized void settle(String mode, long periodDay, BiConsumer<OriginalModeRun, Integer> reward) {
        settleTx.executeWithoutResult(status -> {
            List<OriginalModeRun> rows = repo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(mode, periodDay, 0);
            for (int i = 0; i < rows.size(); i++) {
                OriginalModeRun r = rows.get(i);
                if (Long.valueOf(periodDay).equals(r.getSettledDay())) continue;
                r.setSettledDay(periodDay);
                reward.accept(r, i + 1);
            }
            repo.saveAll(rows);
        });
    }

    public OriginalModeRun row(Long playerId, String mode) {
        return repo.findByPlayerIdAndMode(playerId, mode).orElseGet(() -> {
            OriginalModeRun r = new OriginalModeRun();
            r.setPlayerId(playerId);
            r.setMode(mode);
            return r;
        });
    }

    /** null nếu chưa có dữ liệu. */
    public <T> T read(OriginalModeRun row, Class<T> type) {
        if (row.getData() == null || row.getData().isBlank()) return null;
        try {
            return mapper.readValue(row.getData(), type);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Dữ liệu chặng " + row.getMode() + " bị hỏng", e);
        }
    }

    public void save(OriginalModeRun row, long periodDay, Object data) {
        try {
            row.setData(mapper.writeValueAsString(data));
        } catch (JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
        row.setPeriodDay(periodDay);
        repo.save(row);
    }
}
