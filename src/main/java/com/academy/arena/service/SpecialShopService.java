package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.CardSpec;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.AttrMeta;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.OrbmentGem;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.OrbmentSpec;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.Pair;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.TotemSpec;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.dto.SigilDto;
import com.academy.arena.dto.SpecialShopDtos.SpecialChoiceDto;
import com.academy.arena.dto.SpecialShopDtos.SpecialGrantedItemDto;
import com.academy.arena.dto.SpecialShopDtos.SpecialProductDto;
import com.academy.arena.dto.SpecialShopDtos.SpecialShopBuyRequest;
import com.academy.arena.dto.SpecialShopDtos.SpecialShopBuyResultDto;
import com.academy.arena.dto.SpecialShopDtos.SpecialShopOverviewDto;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Shop Đặc Biệt tại Topmenu Thành Chính — cung cấp 12 danh mục vật phẩm cao cấp:
 * 1. Hộp Duel Disk tự chọn thẻ Truyền Thuyết
 * 2. Búp bê 6 sao tự chọn (tất cả các hệ)
 * 3. Búp bê 9 sao tự chọn (tất cả các hệ)
 * 4. Búp bê 10 sao tự chọn (tất cả các hệ)
 * 5. Thẻ Tarot tự chọn
 * 6. Ấn Ký Vàng ngẫu nhiên
 * 7. Máy Dẫn Lực tự chọn
 * 8. Đá cho Máy Dẫn Lực tự chọn (cấp tối đa Lv.10)
 * 9. Nguyên liệu Máy Dẫn Lực tự chọn
 * 10. Trọn Bộ Thần Trang
 * 11. Trọn Bộ Bảo Khí tự chọn (1 trong 12 bộ, đủ 4 món Hoàn Mỹ 1★)
 * 12. Gói Huyễn Hồn Thần (đủ kích hoạt 1 Thần Khí Ảo Hóa)
 */
@Service
public class SpecialShopService {

    public static final String CAT_DUEL_DISK_LEGENDARY = "duel_disk_legendary";
    public static final String CAT_DOLL_6 = "doll_6";
    public static final String CAT_DOLL_9 = "doll_9";
    public static final String CAT_DOLL_10 = "doll_10";
    public static final String CAT_TAROT = "tarot";
    public static final String CAT_GOLD_SIGIL_RANDOM = "gold_sigil_random";
    public static final String CAT_ORBMENT = "orbment";
    public static final String CAT_ORBMENT_GEM_MAX = "orbment_gem_max";
    public static final String CAT_ORBMENT_MATERIAL = "orbment_material";
    public static final String CAT_RED_EQUIP_SET = "red_equip_set";
    public static final String CAT_TREASURE_SET = "treasure_set";
    public static final String CAT_ARTIFACT_SOUL = "artifact_soul";

    /** Phẩm (3 = Hoàn Mỹ) và sao của gói Bảo Khí cả bộ. */
    private static final int TREASURE_SET_GRADE = 3;
    private static final int TREASURE_SET_STAR = 1;
    private static final long TREASURE_SET_PRICE = 1_000L;

    /** Gói Huyễn Hồn Thần: đúng số cần để kích hoạt 1 Ảo Hóa (TAB_ArtifactTrans.u_ActCost). */
    private static final int ARTIFACT_SOUL_COUNT = 6_000;
    private static final long ARTIFACT_SOUL_PRICE = 10_000L;

    private static final int[] DOLL_6_IDS = {10037, 10026, 10027, 10028, 10029, 10030};
    private static final int[] DOLL_9_IDS = {10031, 10032, 10033, 10034, 10035, 10036};
    private static final int[] DOLL_10_IDS = {10038, 10039, 10040, 10041, 10042, 10043};

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDuelDiskCatalog duelDiskCatalog;
    private final OriginalHeroExpansionCatalog expansionCatalog;
    private final OriginalRewardService rewards;
    private final SigilService sigilService;
    private final OriginalC10Catalog treasureCatalog;

    public SpecialShopService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalItemCatalog itemCatalog,
            OriginalDuelDiskCatalog duelDiskCatalog,
            OriginalHeroExpansionCatalog expansionCatalog,
            OriginalRewardService rewards,
            SigilService sigilService,
            OriginalC10Catalog treasureCatalog) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.itemCatalog = itemCatalog;
        this.duelDiskCatalog = duelDiskCatalog;
        this.expansionCatalog = expansionCatalog;
        this.rewards = rewards;
        this.sigilService = sigilService;
        this.treasureCatalog = treasureCatalog;
    }

    @Transactional(readOnly = true)
    public SpecialShopOverviewDto getOverview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return buildOverview(p);
    }

    @Transactional
    public SpecialShopBuyResultDto buy(SpecialShopBuyRequest req) {
        if (req == null || req.categoryId() == null || req.categoryId().isBlank()) {
            throw new IllegalArgumentException("Vui lòng chọn mặt hàng trong Shop Đặc Biệt.");
        }
        int qty = req.quantity() == null ? 1 : req.quantity();
        if (qty < 1 || qty > 99) {
            throw new IllegalArgumentException("Số lượng mua hợp lệ từ 1 đến 99.");
        }

        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        SpecialShopOverviewDto before = buildOverview(p);
        SpecialProductDto product = before.products().stream()
                .filter(pr -> pr.categoryId().equals(req.categoryId()))
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy danh mục Shop Đặc Biệt: " + req.categoryId()));

        long totalCost = product.priceGems() * qty;
        if (p.getGems() < totalCost) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + totalCost + " KC, hiện có " + p.getGems() + " KC).");
        }

        List<SpecialGrantedItemDto> granted = new ArrayList<>();
        List<SigilDto> mintedSigils = new ArrayList<>();
        String msg;

        if (CAT_RED_EQUIP_SET.equals(req.categoryId())) {
            p.setGems(p.getGems() - totalCost);
            OriginalRewardService.GrantResult grantResult = rewards.grant(p, List.of(
                    new OriginalDropService.ItemStack(1400117, qty),
                    new OriginalDropService.ItemStack(1400217, qty),
                    new OriginalDropService.ItemStack(1400317, qty),
                    new OriginalDropService.ItemStack(1400417, qty)
            ));
            playerRepo.save(p);
            for (OriginalRewardService.GrantedItem item : grantResult.items()) {
                granted.add(new SpecialGrantedItemDto(
                        item.itemId(), item.name(), item.icon(), item.quality(), item.count()
                ));
            }
            msg = "Đã nhận trọn bộ Thần Trang tối đa 6★ ×" + qty + "!";
        } else if (CAT_ARTIFACT_SOUL.equals(req.categoryId())) {
            p.setGems(p.getGems() - totalCost);
            for (OriginalRewardService.GrantedItem item : rewards.grant(p, List.of(new OriginalDropService.ItemStack(
                    OriginalArtifactSkinService.SOUL, (long) ARTIFACT_SOUL_COUNT * qty))).items()) {
                granted.add(new SpecialGrantedItemDto(item.itemId(), item.name(), item.icon(), item.quality(), item.count()));
            }
            playerRepo.save(p);
            msg = "Đã nhận Huyễn Hồn Thần ×" + ARTIFACT_SOUL_COUNT * qty + "!";
        } else if ("RANDOM_SIGIL".equals(product.mode())) {
            p.setGems(p.getGems() - totalCost);
            playerRepo.save(p);
            SigilType[] types = SigilType.values();
            int goldRuneItemId = OriginalC10Catalog.runeItemIdForGrade(SigilGrade.GOLD);
            OriginalItemCatalog.Item runeDef = itemCatalog.get(goldRuneItemId);
            long runeIcon = runeDef != null ? runeDef.icon() : goldRuneItemId;
            for (int i = 0; i < qty; i++) {
                SigilType t = types[ThreadLocalRandom.current().nextInt(types.length)];
                SigilDto dto = sigilService.grantSelectedSigil(p.getId(), t, SigilGrade.GOLD);
                mintedSigils.add(dto);
                granted.add(new SpecialGrantedItemDto(
                        goldRuneItemId,
                        dto.typeName() + " (Vàng · " + dto.skill1Name()
                                + (dto.skill2Name() != null ? " / " + dto.skill2Name() : "") + ")",
                        runeIcon,
                        6,
                        1L
                ));
            }
            SigilDto first = mintedSigils.get(0);
            msg = qty == 1
                    ? "Nhận Ấn Ký Vàng [" + first.typeName() + "]: " + first.skill1Name()
                      + (first.skill2Name() != null ? " + " + first.skill2Name() : "") + "!"
                    : "Đã mở " + qty + " Ấn Ký Vàng ngẫu nhiên vào kho Ấn Ký!";
        } else {
            if (req.choiceId() == null) {
                throw new IllegalArgumentException("Vui lòng chọn vật phẩm cụ thể trong hộp tự chọn.");
            }
            SpecialChoiceDto choice = product.choices().stream()
                    .filter(c -> c.choiceId() == req.choiceId())
                    .findFirst()
                    .orElseThrow(() -> new IllegalArgumentException("Lựa chọn #" + req.choiceId() + " không hợp lệ."));

            p.setGems(p.getGems() - totalCost);
            if (CAT_TREASURE_SET.equals(product.categoryId())) {
                List<OriginalDropService.ItemStack> set = treasureSet(choice.choiceId()).stream()
                        .map(t -> new OriginalDropService.ItemStack(t.configId(), qty)).toList();
                Map<Integer, SpecialGrantedItemDto> merged = new java.util.LinkedHashMap<>();
                for (OriginalRewardService.GrantedItem g : rewards.grant(p, set).items()) {
                    merged.merge(g.itemId(), new SpecialGrantedItemDto(g.itemId(), g.name(), g.icon(), g.quality(), g.count()),
                            (a, b) -> new SpecialGrantedItemDto(a.itemId(), a.name(), a.icon(), a.quality(), a.count() + b.count()));
                }
                playerRepo.save(p);
                granted.addAll(merged.values());
                return new SpecialShopBuyResultDto("Đã nhận trọn bộ Bảo Khí " + choice.name() + " ×" + qty + "!",
                        p.getGems(), p.getGold(), granted, mintedSigils, buildOverview(p));
            }
            long totalGrantCount = (long) choice.packCount() * qty;
            if (choice.itemId() == OriginalRewardService.BREAK_STONE) {
                p.setBreakthroughStones(p.getBreakthroughStones() + totalGrantCount);
            } else {
                rewards.addStack(p.getId(), choice.itemId(), totalGrantCount);
            }
            playerRepo.save(p);

            granted.add(new SpecialGrantedItemDto(
                    choice.itemId(),
                    choice.name(),
                    choice.icon(),
                    choice.quality(),
                    totalGrantCount
            ));
            msg = "Đã mua [" + choice.name() + "] ×" + totalGrantCount + "!";
        }

        return new SpecialShopBuyResultDto(
                msg,
                p.getGems(),
                p.getGold(),
                granted,
                mintedSigils,
                buildOverview(p)
        );
    }

    private SpecialShopOverviewDto buildOverview(PlayerProfile p) {
        Map<Integer, Long> stacks = rewards.stackMap(p.getId());
        List<SpecialProductDto> products = new ArrayList<>(10);

        // 1. Hộp Duel Disk tự chọn thẻ Truyền Thuyết (10 dòng Truyền Thuyết gốc: 3110..4010 / item 1730101..1731001)
        List<SpecialChoiceDto> duelChoices = duelDiskCatalog.cards().stream()
                .filter(c -> c.quality() == 4 && c.star() == 1 && c.evoLevel() == 0)
                .sorted(Comparator.comparingInt(CardSpec::sequence).thenComparingInt(CardSpec::id))
                .map(c -> new SpecialChoiceDto(
                        c.itemId(),
                        c.itemId(),
                        c.name(),
                        "Thẻ Truyền Thuyết · 1★",
                        c.primarySkillName() + (c.primarySkillDesc().isBlank() ? "" : ": " + c.primarySkillDesc()),
                        c.icon(),
                        4,
                        1,
                        stacks.getOrDefault(c.itemId(), 0L)
                ))
                .toList();
        products.add(new SpecialProductDto(
                CAT_DUEL_DISK_LEGENDARY,
                "Hộp Duel Disk Truyền Thuyết",
                "Tự Chọn 10 Thẻ",
                "Tự chọn 1 trong 10 Thẻ Quyết Đấu phẩm Truyền Thuyết (Rồng Trắng, Obelisk, Exodia, Osiris, Ra, Thần Quỷ…).",
                "SELECTOR",
                3503L,
                5,
                1_000L,
                duelChoices
        ));

        // 2. Búp bê 6 sao tự chọn (tất cả các hệ)
        products.add(new SpecialProductDto(
                CAT_DOLL_6,
                "Búp Bê 6 Sao Tự Chọn",
                "Đa Hệ + 5 Hệ",
                "Tự chọn Búp Bê phôi 6★ bất kỳ hệ nào (Đa Hệ, Khoa Học, Ma Pháp, Chiến Đấu, Thần Minh, Ác Ma).",
                "SELECTOR",
                3019L,
                5,
                400L,
                buildDollChoices(DOLL_6_IDS, stacks)
        ));

        // 3. Búp bê 9 sao tự chọn (tất cả các hệ)
        products.add(new SpecialProductDto(
                CAT_DOLL_9,
                "Búp Bê 9 Sao Tự Chọn",
                "Đa Hệ + 5 Hệ",
                "Tự chọn Búp Bê phôi 9★ bất kỳ hệ nào dùng làm nguyên liệu Thức Tỉnh 10★–13★.",
                "SELECTOR",
                10031L,
                5,
                1_200L,
                buildDollChoices(DOLL_9_IDS, stacks)
        ));

        // 4. Búp bê 10 sao tự chọn (tất cả các hệ)
        products.add(new SpecialProductDto(
                CAT_DOLL_10,
                "Búp Bê 10 Sao Tự Chọn",
                "Đa Hệ + 5 Hệ",
                "Tự chọn Búp Bê phôi 10★ tất cả các hệ dùng làm nguyên liệu Thức Tỉnh & Giải Phóng cao cấp.",
                "SELECTOR",
                10031L,
                6,
                2_000L,
                buildDollChoices(DOLL_10_IDS, stacks)
        ));

        // 5. Thẻ Tarot tự chọn
        List<SpecialChoiceDto> tarotChoices = expansionCatalog.allTotems().stream()
                .map((TotemSpec t) -> new SpecialChoiceDto(
                        t.icon(),
                        t.icon(),
                        t.name(),
                        "Thẻ Tarot · Luật 86",
                        t.desc(),
                        t.icon(),
                        5,
                        1,
                        stacks.getOrDefault(t.icon(), 0L)
                ))
                .toList();
        products.add(new SpecialProductDto(
                CAT_TAROT,
                "Thẻ Tarot Tự Chọn",
                "Tự Chọn 16 Lá",
                "Tự chọn 1 trong 16 Thẻ Tarot chính bản gốc (Tank, Chính Nghĩa, Mặt Trời, Giáo Hoàng, Tử Thần…).",
                "SELECTOR",
                1701104L,
                5,
                800L,
                tarotChoices
        ));

        // 6. Ấn Ký Vàng ngẫu nhiên
        int goldRuneItemId = OriginalC10Catalog.runeItemIdForGrade(SigilGrade.GOLD);
        OriginalItemCatalog.Item runeDef = itemCatalog.get(goldRuneItemId);
        long runeIcon = runeDef != null ? runeDef.icon() : goldRuneItemId;
        products.add(new SpecialProductDto(
                CAT_GOLD_SIGIL_RANDOM,
                "Ấn Ký Vàng Ngẫu Nhiên",
                "Phẩm Vàng · 2 Kỹ Năng",
                "Nhận ngẫu nhiên 1 Ấn Ký phẩm Vàng (Sinh Mệnh / Tấn Công / Tốc Độ / Bạo Kích / Thủ Hộ / Khống Chế) kèm 2 kỹ năng cao cấp.",
                "RANDOM_SIGIL",
                runeIcon,
                6,
                1_000L,
                List.of()
        ));

        // 7. Máy Dẫn Lực tự chọn
        List<SpecialChoiceDto> orbChoices = expansionCatalog.allOrbments().stream()
                .map((OrbmentSpec o) -> new SpecialChoiceDto(
                        o.icon(),
                        o.icon(),
                        o.name(),
                        o.groupName(),
                        "Trang bị lên tướng để mở mạch khảm Bảo Thạch và tăng mạnh lực chiến.",
                        o.icon(),
                        o.group() >= 4 ? 5 : (o.group() == 3 ? 4 : 3),
                        1,
                        stacks.getOrDefault(o.icon(), 0L)
                ))
                .toList();
        products.add(new SpecialProductDto(
                CAT_ORBMENT,
                "Máy Dẫn Lực Tự Chọn",
                "11 Loại Cũ/Mới/Chiến Thuật",
                "Tự chọn 1 trong 11 Máy Dẫn Lực (Loại Cũ, Loại Mới, Chiến Thuật) dùng trang bị và nâng sao.",
                "SELECTOR",
                3640L,
                5,
                1_000L,
                orbChoices
        ));

        // 8. Đá cho Máy Dẫn Lực tự chọn (cấp tối đa Lv.10)
        List<SpecialChoiceDto> maxGemChoices = expansionCatalog.allOrbmentGems().stream()
                .filter(g -> g.level() == 10)
                .sorted(Comparator.comparingInt(OrbmentGem::type))
                .map(g -> new SpecialChoiceDto(
                        g.itemId(),
                        g.itemId(),
                        g.name(),
                        gemTypeLabel(g.type()) + " · Cấp Tối Đa Lv.10",
                        formatGemAttrs(g.attributes()),
                        g.itemId(),
                        6,
                        1,
                        stacks.getOrDefault(g.itemId(), 0L)
                ))
                .toList();
        products.add(new SpecialProductDto(
                CAT_ORBMENT_GEM_MAX,
                "Đá Máy Dẫn Lực (Cấp 10)",
                "Tự Chọn Đá Tối Đa",
                "Tự chọn 1 trong 4 Bảo Thạch Máy Dẫn Lực cấp tối đa (Cấp 10): Bạo Kích, Khống Chế, Né, Được Trị Liệu.",
                "SELECTOR",
                3650L,
                6,
                1_500L,
                maxGemChoices
        ));

        // 9. Nguyên liệu Máy Dẫn Lực tự chọn
        List<SpecialChoiceDto> matChoices = new ArrayList<>();
        // 11 phôi nâng sao Máy Dẫn Lực (dùng trực tiếp cho TAB_OrbmentStar u_Cost & mở ô tướng)
        for (OrbmentSpec o : expansionCatalog.allOrbments()) {
            matChoices.add(new SpecialChoiceDto(
                    o.icon(),
                    o.icon(),
                    "Phôi " + o.name(),
                    "Nguyên liệu Nâng Sao · " + o.groupName(),
                    "Dùng trực tiếp để nâng sao Máy Dẫn Lực & mở khóa thêm ô mạch Bảo Thạch.",
                    o.icon(),
                    o.group() >= 4 ? 5 : (o.group() == 3 ? 4 : 3),
                    1,
                    stacks.getOrDefault(o.icon(), 0L)
            ));
        }
        // Bảo Thạch nguyên liệu ghép (Lv.1 ×10, Lv.5 ×3, Lv.9 ×2)
        int[][] gemPacks = {
                {1, 10, 2},
                {5, 3, 4},
                {9, 2, 5}
        };
        for (int[] gp : gemPacks) {
            int lv = gp[0], packCnt = gp[1], q = gp[2];
            expansionCatalog.allOrbmentGems().stream()
                    .filter(g -> g.level() == lv)
                    .sorted(Comparator.comparingInt(OrbmentGem::type))
                    .forEach(g -> matChoices.add(new SpecialChoiceDto(
                            g.itemId(),
                            g.itemId(),
                            g.name() + " (×" + packCnt + ")",
                            "Nguyên liệu ghép Bảo Thạch · " + gemTypeLabel(g.type()),
                            "Dùng khảm hoặc ghép Bảo Thạch lên cấp cao hơn (" + formatGemAttrs(g.attributes()) + ").",
                            g.itemId(),
                            q,
                            packCnt,
                            stacks.getOrDefault(g.itemId(), 0L)
                    )));
        }
        // Đá Tiến Bậc ×100
        matChoices.add(new SpecialChoiceDto(
                OriginalRewardService.BREAK_STONE,
                OriginalRewardService.BREAK_STONE,
                "Đá Tiến Bậc (×100)",
                "Nguyên liệu đột phá bổ trợ",
                "Đá Tiến Bậc bổ trợ dưỡng Anh Hùng và Máy Dẫn Lực.",
                1001L,
                4,
                100,
                p.getBreakthroughStones()
        ));
        products.add(new SpecialProductDto(
                CAT_ORBMENT_MATERIAL,
                "Nguyên Liệu Máy Dẫn Lực",
                "Phôi Sao & Đá Ghép",
                "Tự chọn phôi nâng sao Máy Dẫn Lực (11 loại) hoặc gói Bảo Thạch Lv.1/Lv.5/Lv.9 để ghép đá nâng cấp.",
                "SELECTOR",
                3645L,
                5,
                300L,
                matChoices
        ));

        products.add(new SpecialProductDto(
                CAT_RED_EQUIP_SET,
                "Trọn Bộ Thần Trang",
                "Đủ 4 món · 6★ tối đa",
                "Mua 1 lần nhận ngay đủ Vũ Khí, Giáp, Giày và Mũ phẩm 6★ cấp tối đa: Súng Ion, Áo Bảo Hộ, Giày Chiến Ion và Kính Bảo Hộ.",
                "FIXED_PACK",
                1400117L,
                6,
                10_000L,
                List.of()
        ));

        // 11. Trọn bộ Bảo Khí tự chọn: mỗi lựa chọn là 1 trong 12 bộ, nhận đủ 4 ô
        List<SpecialChoiceDto> suitChoices = treasureCatalog.getTreasureSets().stream().map(s -> {
            List<OriginalC10Catalog.TreasureDef> set = treasureSet(s.setType());
            String bonus = treasureCatalog.suitBonuses(s.setType(), TREASURE_SET_STAR).stream()
                    .map(b -> b[0] + " món: " + treasureCatalog.suitBonusText(b)).collect(java.util.stream.Collectors.joining(" · "));
            return new SpecialChoiceDto(s.setType(), set.get(0).configId(), s.name(), "Đủ 4 món Hoàn Mỹ 1★", bonus,
                    set.get(0).icon(), set.get(0).quality(), 1, 0L);
        }).toList();
        products.add(new SpecialProductDto(
                CAT_TREASURE_SET,
                "Trọn Bộ Bảo Khí Tự Chọn",
                "Tự Chọn 12 Bộ",
                "Tự chọn 1 trong 12 bộ Bảo Khí, nhận đủ Chủ Thủ, Phụ Thủ, Lễ Trang, Trang Sức phẩm Hoàn Mỹ 1★.",
                "SELECTOR",
                suitChoices.get(suitChoices.size() - 1).icon(),
                suitChoices.get(0).quality(),
                TREASURE_SET_PRICE,
                suitChoices
        ));

        // 12. Huyễn Hồn Thần để kích hoạt / tăng cấp Thần Khí Ảo Hóa; packCount cho client hiện số lượng mỗi gói
        OriginalItemCatalog.Item soul = itemCatalog.get(OriginalArtifactSkinService.SOUL);
        products.add(new SpecialProductDto(
                CAT_ARTIFACT_SOUL,
                "Gói Huyễn Hồn Thần",
                "Mở 1 Ảo Hóa",
                "Nhận 6.000 Huyễn Hồn Thần, đủ kích hoạt 1 Thần Khí Ảo Hóa hoặc 6 lần tăng cấp Ảo Hóa.",
                "FIXED_PACK",
                soul.icon(),
                soul.quality(),
                ARTIFACT_SOUL_PRICE,
                List.of(new SpecialChoiceDto(soul.id(), soul.id(), soul.name().trim(), "Vật liệu Thần Khí Ảo Hóa", soul.describe(),
                        soul.icon(), soul.quality(), ARTIFACT_SOUL_COUNT, stacks.getOrDefault(soul.id(), 0L)))
        ));

        return new SpecialShopOverviewDto(p.getGems(), p.getGold(), products);
    }

    private List<OriginalC10Catalog.TreasureDef> treasureSet(int setType) {
        return java.util.stream.IntStream.rangeClosed(1, 4)
                .mapToObj(pos -> treasureCatalog.getTreasure((100 + setType) * 1000 + TREASURE_SET_GRADE * 100 + TREASURE_SET_STAR * 10 + pos))
                .toList();
    }

    private List<SpecialChoiceDto> buildDollChoices(int[] ids, Map<Integer, Long> stacks) {
        List<SpecialChoiceDto> out = new ArrayList<>(ids.length);
        for (int id : ids) {
            OriginalItemCatalog.Item it = itemCatalog.get(id);
            if (it == null) continue;
            // item_10037.png không có trong res/icon/Item của APK -> dùng icon Búp Bê Đa Hệ 10031 (hoặc 3019) để không 404
            long safeIcon = it.icon() == 10037L ? 3019L : it.icon();
            out.add(new SpecialChoiceDto(
                    it.id(),
                    it.id(),
                    it.name().trim(),
                    raceLabel(it.race()) + " · " + it.star() + "★",
                    it.describe().isBlank() ? ("Phôi Búp Bê " + it.star() + "★ hệ " + raceLabel(it.race())) : it.describe(),
                    safeIcon,
                    Math.max(4, it.quality()),
                    1,
                    stacks.getOrDefault(it.id(), 0L)
            ));
        }
        return out;
    }

    private String formatGemAttrs(List<Pair> attrs) {
        if (attrs == null || attrs.isEmpty()) return "Tăng thuộc tính mạch dẫn lực";
        StringBuilder sb = new StringBuilder();
        for (Pair a : attrs) {
            if (!sb.isEmpty()) sb.append(" · ");
            AttrMeta m = expansionCatalog.attr(a.id());
            String val = m.percent()
                    ? String.format("+%.1f%%", a.val() / 100.0)
                    : ("+" + a.val());
            sb.append(m.name()).append(" ").append(val);
        }
        return sb.toString();
    }

    private static String gemTypeLabel(int type) {
        return switch (type) {
            case 1 -> "Hệ Bạo Kích";
            case 2 -> "Hệ Khống Chế";
            case 3 -> "Hệ Né Tránh";
            case 4 -> "Hệ Trị Liệu";
            default -> "Hệ #" + type;
        };
    }

    private static String raceLabel(int race) {
        return switch (race) {
            case 0 -> "Đa Hệ (Bất Kỳ)";
            case 1 -> "Khoa Học";
            case 2 -> "Ma Pháp";
            case 3 -> "Chiến Đấu";
            case 4 -> "Thần Minh";
            case 5 -> "Ác Ma";
            default -> "Hệ #" + race;
        };
    }
}
