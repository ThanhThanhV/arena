package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.AidNode;
import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Hoàn trả tiêu hao của Kế Hoạch Hoàn Thiện (TAB_Describe[3324] mục 6): khi tướng bị hủy hiệp ước, tiêu hao hoặc hiến,
 * trả đúng cột SelfStar / SelfNum (bản thể) và u_ItemReturn (vật phẩm, đã cộng dồn) của nút đang đứng.
 */
@Service
public class OriginalAidRefundService {

    /** Phần sẽ trả: selfNum bản thể selfStar★ và danh sách vật phẩm. */
    public record AidReturn(int selfStar, int selfNum, List<ItemStack> items) {
        public static final AidReturn NONE = new AidReturn(0, 0, List.of());

        public boolean isEmpty() { return selfNum == 0 && items.isEmpty(); }
    }

    private final OriginalHeroExpansionCatalog catalog;
    private final OriginalHeroExpansionStateRepository stateRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalRewardService rewards;

    public OriginalAidRefundService(OriginalHeroExpansionCatalog catalog, OriginalHeroExpansionStateRepository stateRepo,
                                    OriginalHeroInstanceRepository heroRepo, OriginalRewardService rewards) {
        this.catalog = catalog;
        this.stateRepo = stateRepo;
        this.heroRepo = heroRepo;
        this.rewards = rewards;
    }

    /** Xem trước, không đổi dữ liệu. */
    @Transactional(readOnly = true)
    public AidReturn preview(OriginalHeroInstance hero) {
        return stateRepo.findByHeroInstanceId(hero.getId()).map(st -> returnOf(hero, st)).orElse(AidReturn.NONE);
    }

    /** Trả vật phẩm + bản thể rồi đưa tiến độ hoàn thiện về 0. Người gọi tự lưu profile. */
    @Transactional
    public AidReturn refund(PlayerProfile p, OriginalHeroInstance hero) {
        OriginalHeroExpansionState st = stateRepo.findByHeroInstanceId(hero.getId()).orElse(null);
        AidReturn back = st == null ? AidReturn.NONE : returnOf(hero, st);
        if (back.isEmpty()) {
            return back;
        }
        rewards.grant(p, back.items());
        for (int i = 0; i < back.selfNum(); i++) {
            OriginalHeroInstance copy = new OriginalHeroInstance();
            copy.setPlayerId(p.getId());
            copy.setOriginalHeroId(hero.getOriginalHeroId());
            copy.setLevel(1);
            copy.setBreakthrough(0);
            copy.setStars(back.selfStar());
            copy.setShards(0);
            heroRepo.save(copy);
        }
        st.setAidStarId(0);
        st.setAidTree(1);
        st.setAidSkillsJson(null);
        stateRepo.save(st);
        return back;
    }

    private AidReturn returnOf(OriginalHeroInstance hero, OriginalHeroExpansionState st) {
        Integer group = catalog.aidGroupForHero(hero.getOriginalHeroId().intValue());
        AidNode node = group == null || st.getAidStarId() <= 0 ? null : catalog.aidNode(group, st.getAidStarId());
        if (node == null) {
            return AidReturn.NONE;
        }
        return new AidReturn(node.returnSelfStar(), node.returnSelfNum(),
                node.itemReturn().stream().map(x -> new ItemStack(x.id(), x.val())).toList());
    }
}
