package com.academy.arena.service;

import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalTotemCard;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalTotemCardRepository;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;
import java.util.Optional;

/** Giữ cấp và bậc của Thẻ Tarot khi thẻ rời tướng: gỡ, đổi hoặc tướng bị tiêu hao. Không hoàn trả vật liệu. */
@Component
public class OriginalTotemCardStore {

    private final OriginalTotemCardRepository cardRepo;
    private final OriginalHeroExpansionStateRepository stateRepo;

    public OriginalTotemCardStore(OriginalTotemCardRepository cardRepo, OriginalHeroExpansionStateRepository stateRepo) {
        this.cardRepo = cardRepo;
        this.stateRepo = stateRepo;
    }

    public Optional<OriginalTotemCard> find(Long playerId, int totemId) {
        return cardRepo.findByPlayerIdAndTotemId(playerId, totemId);
    }

    public Map<Integer, OriginalTotemCard> byTotem(Long playerId) {
        Map<Integer, OriginalTotemCard> out = new HashMap<>();
        for (OriginalTotemCard c : cardRepo.findByPlayerId(playerId)) {
            out.put(c.getTotemId(), c);
        }
        return out;
    }

    /** Ghi cấp và bậc của thẻ đang gắn trên tướng vào kho thẻ. */
    public void keep(OriginalHeroExpansionState st) {
        if (st.getTotemId() <= 0) return;
        OriginalTotemCard card = cardRepo.findByPlayerIdAndTotemId(st.getPlayerId(), st.getTotemId())
                .orElseGet(() -> new OriginalTotemCard(st.getPlayerId(), st.getTotemId()));
        card.setLevel(Math.max(1, st.getTotemLevel()));
        card.setGrade(Math.max(1, st.getTotemGrade()));
        cardRepo.save(card);
    }

    /** Gọi trước khi xóa một bản thể tướng để thẻ không mất cấp theo tướng. */
    public void keepFromHero(long heroInstanceId) {
        stateRepo.findByHeroInstanceId(heroInstanceId).ifPresent(this::keep);
    }
}
