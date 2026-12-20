package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

/**
 * Chế độ nhận kết quả Triệu Hồi / Triệu Hồi Hệ (yêu cầu chủ dự án, KHÔNG có trong bản gốc — QUY ƯỚC Q-SUMMON-STORE):
 * <ul>
 *   <li><b>HERO</b> (Kho Anh Hùng, mặc định): tướng vào thẳng túi tướng như bản gốc.</li>
 *   <li><b>SHARD</b> (Lưu kho): mỗi tướng được tách thành đúng số mảnh đủ ghép lại tướng đó
 *       (mảnh TAB_Item ItemType 6001 = 1.600.000 + ID tướng, số mảnh = {@link OriginalBagService#shardRequirementForStar})
 *       và cất vào Túi → Mảnh. Tướng không có mảnh tương ứng thì vẫn vào túi tướng.</li>
 * </ul>
 */
@Service
public class OriginalSummonStorageService {

    public static final int SHARD_HERO_ID_OFFSET = 1_600_000;

    private final OriginalHeroInstanceRepository instanceRepo;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewardService;

    public OriginalSummonStorageService(OriginalHeroInstanceRepository instanceRepo,
                                        OriginalItemCatalog itemCatalog,
                                        OriginalRewardService rewardService) {
        this.instanceRepo = instanceRepo;
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
    }

    public static boolean isShardMode(String storage) {
        return storage != null && "SHARD".equalsIgnoreCase(storage.trim());
    }

    /** Mảnh tương ứng của tướng, hoặc null nếu tướng không có mảnh ghép được. */
    public OriginalItemCatalog.Item shardItemOf(long originalHeroId) {
        int itemId = (int) (SHARD_HERO_ID_OFFSET + originalHeroId);
        OriginalItemCatalog.Item def = itemCatalog.get(itemId);
        return def != null && def.itemType() == OriginalItemCatalog.TYPE_HERO_SHARD ? def : null;
    }

    /**
     * Đổi các tướng vừa triệu hồi (đã lưu thành OriginalHeroInstance trong cùng transaction) thành mảnh.
     * Gọi trong transaction của dịch vụ triệu hồi.
     */
    public List<OriginalSummonPullDto> storeAsShards(long playerId, List<OriginalSummonPullDto> pulls) {
        List<OriginalSummonPullDto> out = new ArrayList<>(pulls.size());
        for (OriginalSummonPullDto p : pulls) {
            OriginalItemCatalog.Item shard = p.instanceId() > 0 ? shardItemOf(p.originalHeroId()) : null;
            if (shard == null) {
                out.add(p);
                continue;
            }
            int count = OriginalBagService.shardRequirementForStar(shard.star());
            instanceRepo.deleteById(p.instanceId());
            rewardService.addStack(playerId, shard.id(), count);
            out.add(new OriginalSummonPullDto(
                    0L, p.originalHeroId(), p.name(), p.originalName(), p.race(), p.type(), p.quality(), p.stars(),
                    p.modelId(), p.sourceDropId(), p.isNew(), p.pityTriggered(), p.rareFiveStar(),
                    true, shard.id(), count));
        }
        instanceRepo.flush();
        return out;
    }
}
