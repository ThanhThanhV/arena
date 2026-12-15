package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.dto.Epic13Dtos.FactionShopEntryDto;
import com.academy.arena.dto.Epic13Dtos.FactionSummonResultDto;
import com.academy.arena.dto.Epic13Dtos.FactionSummonStateDto;
import com.academy.arena.dto.SummonPullDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Epic 13 / BL-60 — "Triệu Hồi Hệ" theo bản gốc, gồm 3 tính năng:
 * <ul>
 *   <li><b>Triệu hồi hệ</b>: chọn 1 hệ, tốn 1 Bảo Thạch Ma Lực → tướng 4–5★ của hệ đó, +{@value #CARDS_PER_SUMMON} Thẻ Anh Hùng.</li>
 *   <li><b>Chuyển đổi</b>: dùng Lệnh Xuyên Không đổi 1 tướng thành tướng khác cùng hệ, cùng độ hiếm (giữ cấp/bậc/sao).</li>
 *   <li><b>Tiệm hệ</b>: dùng Thẻ Anh Hùng đổi tướng 5★ tự chọn.</li>
 * </ul>
 */
@Service
public class FactionSummonService {

    public static final int CARDS_PER_SUMMON = 10;
    public static final double SSR_RATE = 0.20;
    public static final int SHOP_COST = 300;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final GameCatalog catalog;
    private final SummonService summonService;

    public FactionSummonService(PlayerBootstrapService bootstrapService,
                                PlayerProfileRepository playerRepo,
                                HeroInstanceRepository heroRepo,
                                FormationSlotRepository slotRepo,
                                GameCatalog catalog,
                                SummonService summonService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.catalog = catalog;
        this.summonService = summonService;
    }

    @Transactional
    public FactionSummonStateDto getState() {
        return toDto(bootstrapService.getOrCreateDefaultPlayer());
    }

    @Transactional
    public FactionSummonResultDto summon(Faction faction, int count) {
        if (faction == null || !faction.isCore()) {
            throw new IllegalArgumentException("Hãy chọn hệ để triệu hồi.");
        }
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ triệu hồi x1 hoặc x10.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        if (p.getMagicCrystals() < count) {
            throw new IllegalStateException("Không đủ Bảo Thạch Ma Lực (cần " + count + ", có " + p.getMagicCrystals()
                    + "). Nhận thêm từ Tầm Bảo.");
        }
        summonService.ensureHeroSlots(p, count);
        p.setMagicCrystals(p.getMagicCrystals() - count);
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        List<SummonPullDto> pulls = new ArrayList<>();
        HashSet<String> seen = new HashSet<>();
        for (int i = 0; i < count; i++) {
            Rarity r = rng.nextDouble() < SSR_RATE ? Rarity.SSR : Rarity.SR;
            pulls.add(summonService.grantHero(p, r, faction, null, seen, rng));
        }
        p.setHeroCards(p.getHeroCards() + CARDS_PER_SUMMON * count);
        p = playerRepo.save(p);
        return new FactionSummonResultDto(pulls, "Triệu hồi hệ " + faction.getDisplayName() + " ×" + count, toDto(p));
    }

    @Transactional
    public FactionSummonResultDto transmute(Long heroId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, p.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));
        HeroTemplate cur = catalog.getHero(hero.getTemplateCode());
        int cost = cur.rarity() == Rarity.SSR ? 2 : 1;
        if (p.getTransmuteOrders() < cost) {
            throw new IllegalStateException("Cần " + cost + " Lệnh Xuyên Không (có " + p.getTransmuteOrders() + ").");
        }
        boolean deployed = slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                .map(FormationSlot::getHeroInstanceId)
                .anyMatch(id -> Objects.equals(id, heroId));
        if (deployed) {
            throw new IllegalStateException("Tướng đang ở Đội hình ra trận — hãy gỡ ra trước khi Chuyển đổi.");
        }
        List<HeroTemplate> options = catalog.getAllHeroes().stream()
                .filter(h -> h.faction() == cur.faction() && h.rarity() == cur.rarity() && !h.code().equals(cur.code()))
                .toList();
        if (options.isEmpty()) {
            throw new IllegalStateException("Hệ " + cur.faction().getDisplayName() + " chưa có tướng "
                    + cur.rarity().getLabel() + " khác để Chuyển đổi.");
        }
        HeroTemplate next = options.get(ThreadLocalRandom.current().nextInt(options.size()));
        p.setTransmuteOrders(p.getTransmuteOrders() - cost);
        hero.setTemplateCode(next.code());
        heroRepo.save(hero);
        CodexService.appendUnlockedCode(p, next.code());
        p = playerRepo.save(p);
        return new FactionSummonResultDto(List.of(), cur.name() + " đã chuyển đổi thành " + next.name() + "!", toDto(p));
    }

    @Transactional
    public FactionSummonResultDto buyFromShop(String templateCode) {
        HeroTemplate t = catalog.getHero(templateCode);
        if (t.rarity() != Rarity.SSR) {
            throw new IllegalArgumentException("Tiệm hệ chỉ đổi tướng 5★.");
        }
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        if (p.getHeroCards() < SHOP_COST) {
            throw new IllegalStateException("Cần " + SHOP_COST + " Thẻ Anh Hùng (có " + p.getHeroCards() + ").");
        }
        summonService.ensureHeroSlots(p, 1);
        p.setHeroCards(p.getHeroCards() - SHOP_COST);
        SummonPullDto pull = summonService.grantHero(p, Rarity.SSR, null, templateCode, new HashSet<>(), ThreadLocalRandom.current());
        p = playerRepo.save(p);
        return new FactionSummonResultDto(List.of(pull), "Đã đổi " + t.name() + "!", toDto(p));
    }

    private FactionSummonStateDto toDto(PlayerProfile p) {
        List<FactionShopEntryDto> shop = catalog.getAllHeroes().stream()
                .filter(h -> h.rarity() == Rarity.SSR && h.faction().isCore())
                .sorted(Comparator.comparing((HeroTemplate h) -> h.faction().ordinal()).thenComparing(HeroTemplate::name))
                .map(h -> new FactionShopEntryDto(h.code(), h.name(), h.faction().name(), h.faction().getDisplayName(),
                        h.faction().getColorHex(), h.assetKey(), SHOP_COST))
                .toList();
        return new FactionSummonStateDto(p.getMagicCrystals(), p.getTransmuteOrders(), p.getHeroCards(), CARDS_PER_SUMMON, shop);
    }
}
