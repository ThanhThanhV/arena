package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.SigilShardDecomposeResultDto;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.HeroSigilSlotDto;
import com.academy.arena.dto.SigilActionResultDto;
import com.academy.arena.dto.SigilDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.SigilRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class SigilService {

    public static final int SLOT_COUNT = 2;
    public static final int[] SLOT_REQUIRED_STARS = {5, 9};
    public static final String[] SLOT_LABELS = {"Ấn Ký 1", "Ấn Ký 2"};
    public static final int SYNTHESIZE_REQUIRED_FODDER = 2; // 1 chính + 2 phôi cùng phẩm = 3 -> phẩm kế tiếp
    public static final int REFORGE_PITY_MAX = 25;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final SigilRepository sigilRepo;
    private final HeroService heroService;
    private final QuestService questService;

    private OriginalMissionService missionService;
    private OriginalRewardService rewardService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setRewardService(OriginalRewardService rewardService) {
        this.rewardService = rewardService;
    }

    public SigilService(PlayerBootstrapService bootstrapService,
                        PlayerProfileRepository playerRepo,
                        HeroInstanceRepository heroRepo,
                        SigilRepository sigilRepo,
                        HeroService heroService,
                        QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.sigilRepo = sigilRepo;
        this.heroService = heroService;
        this.questService = questService;
    }

    public static int getRequiredStarsForSlot(int slotIndex) {
        if (slotIndex < 0 || slotIndex >= SLOT_COUNT) {
            throw new IllegalArgumentException("Ô Ấn Ký không hợp lệ: " + slotIndex);
        }
        return SLOT_REQUIRED_STARS[slotIndex];
    }

    public static long getCraftGoldCost(SigilGrade grade) {
        return switch (grade) {
            case GREEN -> 3_000L;
            case BLUE -> 8_000L;
            case PURPLE -> 20_000L;
            default -> 0L;
        };
    }

    /**
     * Mảnh Ấn Ký nhận khi tách 1 Ấn Ký — theo bảng phân giải Ấn Ký II..VI của game gốc
     * (Lục=II 300, Lam=III 1.500, Tím=IV 7.500, Đỏ=V 50.000, Vàng=VI 50.000).
     */
    public static long getDecomposeShards(SigilGrade grade) {
        SigilGrade g = grade == null ? SigilGrade.GREEN : grade;
        return switch (g) {
            case GREEN -> 300L;
            case BLUE -> 1_500L;
            case PURPLE -> 7_500L;
            case RED, GOLD -> 50_000L;
        };
    }

    public static long getCraftEssenceCost(SigilGrade grade) {
        return switch (grade) {
            case GREEN -> 30L;
            case BLUE -> 80L;
            case PURPLE -> 200L;
            default -> 0L;
        };
    }

    public static String describeSigilStats(SigilType type, SigilGrade grade) {
        double m = grade.getStatMultiplier();
        return switch (type) {
            case LIFE -> "+" + Math.round(4.0 * m) + "% HP • +" + Math.round(450 * m) + " HP";
            case ATTACK -> "+" + Math.round(4.0 * m) + "% Công • +" + Math.round(95 * m) + " Công";
            case SPEED -> "+" + Math.round(10 * m) + " Tốc Độ • +" + Math.round(2.5 * m) + "% HP";
            case CRIT -> "+" + Math.round(3.0 * m) + "% Bạo kích • +" + Math.round(6.0 * m) + "% ST Bạo";
            case GUARD -> "+" + Math.round(5.0 * m) + "% Thủ • +" + Math.round(2.5 * m) + "% Miễn Thương";
            case CONTROL -> "+" + Math.round(4.0 * m) + "% CX Hiệu ứng • +" + Math.round(4.0 * m) + "% Kháng Hiệu ứng";
        };
    }

    public static List<SigilDto.StatLineDto> buildStatLines(SigilType type, SigilGrade grade) {
        double m = grade.getStatMultiplier();
        return switch (type) {
            case LIFE -> List.of(
                    new SigilDto.StatLineDto("❤️", "HP", Math.round(4.0 * m) + "%"),
                    new SigilDto.StatLineDto("❤️", "HP", String.valueOf(Math.round(450 * m)))
            );
            case ATTACK -> List.of(
                    new SigilDto.StatLineDto("⚔️", "Công", Math.round(4.0 * m) + "%"),
                    new SigilDto.StatLineDto("⚔️", "Công", String.valueOf(Math.round(95 * m)))
            );
            case SPEED -> List.of(
                    new SigilDto.StatLineDto("⚡", "Tốc Độ", "+" + Math.round(10 * m)),
                    new SigilDto.StatLineDto("❤️", "HP", Math.round(2.5 * m) + "%")
            );
            case CRIT -> List.of(
                    new SigilDto.StatLineDto("💥", "Bạo kích", Math.round(3.0 * m) + "%"),
                    new SigilDto.StatLineDto("⚡", "ST Bạo", Math.round(6.0 * m) + "%")
            );
            case GUARD -> List.of(
                    new SigilDto.StatLineDto("🛡️", "Thủ", Math.round(5.0 * m) + "%"),
                    new SigilDto.StatLineDto("🛡️", "Miễn Thương", Math.round(2.5 * m) + "%")
            );
            case CONTROL -> List.of(
                    new SigilDto.StatLineDto("🔮", "CX Hiệu ứng", Math.round(4.0 * m) + "%"),
                    new SigilDto.StatLineDto("💎", "Kháng H.Ứng", Math.round(4.0 * m) + "%")
            );
        };
    }

    public record SigilKey(SigilType sigilType, SigilGrade grade) {
    }

    public static boolean isUnequipped(SigilInstance s) {
        return s != null
                && s.getEquippedHeroId() == null
                && s.getEquippedOriginalHeroInstanceId() == null;
    }

    public static Map<SigilKey, Integer> countUnequippedByTypeAndGrade(List<SigilInstance> allSigils) {
        Map<SigilKey, Integer> counts = new HashMap<>();
        if (allSigils != null) {
            for (SigilInstance s : allSigils) {
                if (isUnequipped(s)) {
                    counts.merge(new SigilKey(s.getSigilType(), s.getGrade()), 1, Integer::sum);
                }
            }
        }
        return counts;
    }

    public static SigilDto toDto(SigilInstance s, long playerGold, Map<SigilKey, Integer> unequippedByKey) {
        SigilGrade g = s.getGrade();
        SigilGrade next = g.nextGrade();
        int sameKeyBag = unequippedByKey.getOrDefault(new SigilKey(s.getSigilType(), g), 0);
        int availFodder = isUnequipped(s) ? Math.max(0, sameKeyBag - 1) : sameKeyBag;
        boolean canSynth = next != null && availFodder >= SYNTHESIZE_REQUIRED_FODDER && playerGold >= g.getSynthesizeGoldCost();

        TalentCode s1 = s.getSkill1Code();
        int s1g = Math.max(1, Math.min(TalentCode.MAX_GRADE, s.getSkill1Grade()));
        TalentCode s2 = s.getSkill2Code();
        Integer s2g = s2 != null && s.getSkill2Grade() != null
                ? Math.max(1, Math.min(TalentCode.MAX_GRADE, s.getSkill2Grade())) : null;

        SigilDto.PendingReforgeDto pendingDto = null;
        if (s.hasPendingReforge()) {
            SigilType pType = s.getPendingSigilType();
            TalentCode ps1 = s.getPendingSkill1Code();
            int ps1g = Math.max(1, Math.min(TalentCode.MAX_GRADE, s.getPendingSkill1Grade()));
            TalentCode ps2 = s.getPendingSkill2Code();
            Integer ps2g = ps2 != null && s.getPendingSkill2Grade() != null
                    ? Math.max(1, Math.min(TalentCode.MAX_GRADE, s.getPendingSkill2Grade())) : null;
            pendingDto = new SigilDto.PendingReforgeDto(
                    pType,
                    pType.getDisplayName(),
                    pType.getIcon(),
                    describeSigilStats(pType, g),
                    buildStatLines(pType, g),
                    ps1,
                    ps1.getDisplayName(),
                    ps1.getIcon(),
                    ps1g,
                    TalentCode.gradeLabel(ps1g),
                    TalentCode.gradeColor(ps1g),
                    ps1.getDescription(ps1g),
                    ps2,
                    ps2 != null ? ps2.getDisplayName() : null,
                    ps2 != null ? ps2.getIcon() : null,
                    ps2g,
                    ps2g != null ? TalentCode.gradeLabel(ps2g) : null,
                    ps2g != null ? TalentCode.gradeColor(ps2g) : null,
                    ps2 != null && ps2g != null ? ps2.getDescription(ps2g) : null
            );
        }

        int itemId = s.getOriginalItemId() != null
                ? s.getOriginalItemId()
                : OriginalC10Catalog.runeItemIdForGrade(g);
        int refLv = s.getRefineLevel();
        boolean canRef = (g == SigilGrade.RED || g == SigilGrade.GOLD) && refLv < 3;
        String refSum = switch (refLv) {
            case 1 -> "Tinh luyện +1: +47.756 HP • +4.746 Công • +708 Thủ • +102 Tốc";
            case 2 -> "Tinh luyện +2: +47.756 HP, +5% HP • +4.746 Công, +3% Công • +5% Thủ • +5% ST Bạo";
            case 3 -> "Tinh luyện +3 (Tối đa): Toàn bộ chỉ số + kỹ năng Ấn Ký +1 bậc";
            default -> (g == SigilGrade.RED || g == SigilGrade.GOLD)
                    ? "Có thể Tinh Luyện (TAB_RuneRefine +1..+3)"
                    : "Tinh Luyện mở từ Ấn Ký Đỏ trở lên";
        };

        return new SigilDto(
                s.getId(),
                s.getSigilType(),
                s.getSigilType().getDisplayName(),
                s.getSigilType().getIcon(),
                s.getSigilType().getColorHex(),
                g,
                g.getDisplayName(),
                g.getColorHex(),
                g.getTier(),
                describeSigilStats(s.getSigilType(), g),
                buildStatLines(s.getSigilType(), g),
                s1,
                s1.getDisplayName(),
                s1.getIcon(),
                s1g,
                TalentCode.gradeLabel(s1g),
                TalentCode.gradeColor(s1g),
                s1.getDescription(s1g),
                s2,
                s2 != null ? s2.getDisplayName() : null,
                s2 != null ? s2.getIcon() : null,
                s2g,
                s2g != null ? TalentCode.gradeLabel(s2g) : null,
                s2g != null ? TalentCode.gradeColor(s2g) : null,
                s2 != null && s2g != null ? s2.getDescription(s2g) : null,
                s.getEquippedHeroId(),
                s.getEquippedOriginalHeroInstanceId(),
                s.getEquippedSlotIndex(),
                availFodder,
                SYNTHESIZE_REQUIRED_FODDER,
                g.getSynthesizeGoldCost(),
                next != null ? next.getDisplayName() : null,
                canSynth,
                g.getReforgeGoldCost(),
                g.getReforgeShardCost(),
                s.getReforgePity(),
                REFORGE_PITY_MAX,
                pendingDto,
                itemId,
                refLv,
                canRef,
                refSum
        );
    }

    public static List<HeroSigilSlotDto> buildSlotDtos(HeroInstance hero,
                                                       PlayerProfile profile,
                                                       List<SigilInstance> heroSigils,
                                                       Map<SigilKey, Integer> unequippedByKey) {
        Map<Integer, SigilInstance> bySlot = new HashMap<>();
        if (heroSigils != null) {
            for (SigilInstance s : heroSigils) {
                if (s.getEquippedSlotIndex() != null) {
                    bySlot.put(s.getEquippedSlotIndex(), s);
                }
            }
        }
        List<HeroSigilSlotDto> slots = new ArrayList<>(SLOT_COUNT);
        for (int i = 0; i < SLOT_COUNT; i++) {
            int reqStars = SLOT_REQUIRED_STARS[i];
            boolean unlocked = hero.getStars() >= reqStars;
            SigilInstance eq = bySlot.get(i);
            slots.add(new HeroSigilSlotDto(
                    i,
                    SLOT_LABELS[i],
                    reqStars,
                    unlocked,
                    eq != null,
                    eq != null ? toDto(eq, profile.getGold(), unequippedByKey) : null
            ));
        }
        return slots;
    }

    public static void rollSkillsForGrade(SigilInstance sigil, SigilGrade grade) {
        TalentCode[] pool = TalentCode.sigilPool(); // bản gốc: kỹ năng Độc quyền không có trên Ấn Ký
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        TalentCode first = pool[rng.nextInt(pool.length)];
        int firstGrade = rollSkillGrade(grade, rng);
        sigil.setSkill1Code(first);
        sigil.setSkill1Grade(firstGrade);

        if (grade.getSkillSlots() >= 2) {
            TalentCode second = first;
            for (int tries = 0; tries < 10 && second == first; tries++) {
                second = pool[rng.nextInt(pool.length)];
            }
            if (second == first) {
                second = TalentCode.nextInSigilPool(first);
            }
            sigil.setSkill2Code(second);
            sigil.setSkill2Grade(rollSkillGrade(grade, rng));
        } else {
            sigil.setSkill2Code(null);
            sigil.setSkill2Grade(null);
        }
    }

    private static int rollSkillGrade(SigilGrade grade, ThreadLocalRandom rng) {
        int min = grade.getMinSkillGrade();
        int max = grade.getMaxSkillGrade();
        if (min >= max) return min;
        return rng.nextDouble() < 0.42 ? max : min;
    }

    @Transactional
    public HeroDto equipSigil(Long heroId, int slotIndex, Long sigilId) {
        if (sigilId == null) {
            throw new IllegalArgumentException("Vui lòng chọn Ấn Ký để trang bị.");
        }
        int requiredStars = getRequiredStarsForSlot(slotIndex);
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        if (hero.getStars() < requiredStars) {
            throw new IllegalStateException("Ô [" + SLOT_LABELS[slotIndex] + "] cần tướng đạt " + requiredStars + "★ để mở khóa.");
        }

        SigilInstance sigil = sigilRepo.findByIdAndPlayerId(sigilId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Ấn Ký #" + sigilId));

        if (sigil.getEquippedOriginalHeroInstanceId() != null
                || (sigil.getEquippedHeroId() != null && !sigil.getEquippedHeroId().equals(heroId))) {
            throw new IllegalStateException("Ấn Ký này đang được trang bị trên tướng khác. Hãy tháo ra trước!");
        }

        List<SigilInstance> currentHeroSigils = sigilRepo.findByPlayerIdAndEquippedHeroIdOrderByEquippedSlotIndexAsc(profile.getId(), heroId);
        SigilInstance existingInSlot = null;
        for (SigilInstance s : currentHeroSigils) {
            if (Integer.valueOf(slotIndex).equals(s.getEquippedSlotIndex())) {
                existingInSlot = s;
            } else if (s.getId().equals(sigil.getId())) {
                // Moving sigil between slot 0 and slot 1 on the same hero
                s.setEquippedSlotIndex(slotIndex);
            }
        }

        if (existingInSlot != null && existingInSlot.getId().equals(sigil.getId())) {
            return heroService.toDto(hero, profile);
        }
        if (existingInSlot != null) {
            existingInSlot.setEquippedHeroId(null);
            existingInSlot.setEquippedSlotIndex(null);
            sigilRepo.save(existingInSlot);
        }

        sigil.setEquippedHeroId(heroId);
        sigil.setEquippedSlotIndex(slotIndex);
        sigilRepo.save(sigil);
        return heroService.toDto(hero, profile);
    }

    @Transactional
    public HeroDto unequipSigil(Long heroId, int slotIndex) {
        getRequiredStarsForSlot(slotIndex);
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        SigilInstance sigil = sigilRepo.findByPlayerIdAndEquippedHeroIdAndEquippedSlotIndex(profile.getId(), heroId, slotIndex)
                .orElseThrow(() -> new IllegalStateException("Ô Ấn Ký này hiện đang trống."));

        sigil.setEquippedHeroId(null);
        sigil.setEquippedSlotIndex(null);
        sigilRepo.save(sigil);
        return heroService.toDto(hero, profile);
    }

    public static final long REFORGE_LOCK_GEM_COST = 1_000L;

    /**
     * Đúc Lại Ấn Ký chuẩn Học Viện Bá Vương:
     * Lắc trước thuộc tính cơ bản + kỹ năng vào bản xem trước (Sau khi đúc lại) để so sánh trực tiếp,
     * chỉ ghi đè thật khi người chơi bấm Lưu! Hỗ trợ Đúc Lại May Mắn (×2 chi phí, tăng tỷ lệ bậc cao +2/25 bảo hiểm)
     * và Khóa thuộc tính/kỹ năng (1.000 Kim Cương cho mỗi dòng khóa).
     */
    @Transactional
    public SigilActionResultDto reforgeSigil(Long sigilId, boolean lucky) {
        return reforgeSigil(sigilId, lucky, false, false, false);
    }

    @Transactional
    public SigilActionResultDto reforgeSigil(Long sigilId, boolean lucky, boolean lockBase, boolean lockSkill1, boolean lockSkill2) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        SigilInstance sigil = sigilRepo.findByIdAndPlayerId(sigilId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Ấn Ký #" + sigilId));

        SigilGrade g = sigil.getGrade();
        boolean hasSkill2 = g.getSkillSlots() >= 2 && sigil.getSkill2Code() != null;
        boolean effectiveLockSkill2 = hasSkill2 && lockSkill2;

        if (lockBase && lockSkill1 && (!hasSkill2 || effectiveLockSkill2)) {
            throw new IllegalStateException("Không thể khóa toàn bộ thuộc tính và kỹ năng — hãy để ít nhất 1 dòng thay đổi khi Đúc Lại.");
        }

        int lockCount = (lockBase ? 1 : 0) + (lockSkill1 ? 1 : 0) + (effectiveLockSkill2 ? 1 : 0);
        long lockGemCost = lockCount * REFORGE_LOCK_GEM_COST;

        int mult = lucky ? 2 : 1;
        long goldCost = g.getReforgeGoldCost() * mult;
        long shardCost = g.getReforgeShardCost() * mult;
        if (profile.getGold() < goldCost || profile.getSigilShards() < shardCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng và " + shardCost + " Mảnh Ấn Ký để "
                    + (lucky ? "Đúc Lại May Mắn" : "Đúc Lại") + " Ấn Ký.");
        }
        if (lockGemCost > 0 && profile.getGems() < lockGemCost) {
            throw new IllegalStateException("Cần " + lockGemCost + " Kim Cương để khóa " + lockCount
                    + " dòng thuộc tính/kỹ năng (1.000 KC/dòng, hiện có " + profile.getGems() + " KC).");
        }

        profile.setGold(profile.getGold() - goldCost);
        profile.setSigilShards(profile.getSigilShards() - shardCost);
        if (lockGemCost > 0) {
            profile.setGems(profile.getGems() - lockGemCost);
        }
        if (rewardService != null) rewardService.syncSigilShardsStack(profile.getId(), profile.getSigilShards());

        int nextPity = sigil.getReforgePity() + (lucky ? 2 : 1);
        boolean guaranteedRare = nextPity >= REFORGE_PITY_MAX;
        sigil.setReforgePity(guaranteedRare ? 0 : nextPity);

        ThreadLocalRandom rng = ThreadLocalRandom.current();
        SigilType[] types = SigilType.values();
        SigilType rolledType = lockBase ? sigil.getSigilType() : types[rng.nextInt(types.length)];

        TalentCode[] pool = TalentCode.sigilPool(); // bản gốc: kỹ năng Độc quyền không có trên Ấn Ký
        TalentCode lockedS2Code = effectiveLockSkill2 ? sigil.getSkill2Code() : null;

        TalentCode first;
        int firstGrade;
        if (lockSkill1) {
            first = sigil.getSkill1Code();
            firstGrade = sigil.getSkill1Grade();
        } else {
            first = pool[rng.nextInt(pool.length)];
            for (int tries = 0; tries < 10 && first == lockedS2Code; tries++) {
                first = pool[rng.nextInt(pool.length)];
            }
            if (first == lockedS2Code) {
                first = TalentCode.nextInSigilPool(lockedS2Code);
            }
            firstGrade = guaranteedRare ? g.getMaxSkillGrade() : rollSkillGradeWithBonus(g, rng, lucky);
        }

        sigil.setPendingSigilType(rolledType);
        sigil.setPendingSkill1Code(first);
        sigil.setPendingSkill1Grade(firstGrade);

        if (g.getSkillSlots() >= 2) {
            if (effectiveLockSkill2) {
                sigil.setPendingSkill2Code(sigil.getSkill2Code());
                sigil.setPendingSkill2Grade(sigil.getSkill2Grade());
            } else {
                TalentCode second = first;
                for (int tries = 0; tries < 10 && second == first; tries++) {
                    second = pool[rng.nextInt(pool.length)];
                }
                if (second == first) {
                    second = TalentCode.nextInSigilPool(first);
                }
                sigil.setPendingSkill2Code(second);
                sigil.setPendingSkill2Grade(guaranteedRare ? g.getMaxSkillGrade() : rollSkillGradeWithBonus(g, rng, lucky));
            }
        } else {
            sigil.setPendingSkill2Code(null);
            sigil.setPendingSkill2Grade(null);
        }

        playerRepo.save(profile);
        sigil = sigilRepo.save(sigil);
        questService.recordHeroUpgrade(profile.getId());

        List<SigilInstance> all = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        SigilDto dto = toDto(sigil, profile.getGold(), countUnequippedByTypeAndGrade(all));
        String rareNote = guaranteedRare ? " 🌟 [BẢO HIỂM KỸ NĂNG HIẾM!]" : "";
        String lockNote = lockCount > 0 ? " (Đã khóa " + lockCount + " dòng · -" + lockGemCost + " KC)" : "";
        return new SigilActionResultDto(
                "🔮 Đúc lại xong!" + rareNote + lockNote + " Hãy so sánh và bấm Lưu để áp dụng.",
                dto
        );
    }

    private static int rollSkillGradeWithBonus(SigilGrade grade, ThreadLocalRandom rng, boolean lucky) {
        int min = grade.getMinSkillGrade();
        int max = grade.getMaxSkillGrade();
        if (min >= max) return min;
        double chance = lucky ? 0.80 : 0.42;
        return rng.nextDouble() < chance ? max : min;
    }

    @Transactional
    public SigilActionResultDto savePendingReforge(Long sigilId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        SigilInstance sigil = sigilRepo.findByIdAndPlayerId(sigilId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Ấn Ký #" + sigilId));

        if (!sigil.hasPendingReforge()) {
            throw new IllegalStateException("Chưa có kết quả Đúc lại nào để lưu. Hãy bấm Đúc lại trước!");
        }

        sigil.setSigilType(sigil.getPendingSigilType());
        sigil.setSkill1Code(sigil.getPendingSkill1Code());
        sigil.setSkill1Grade(sigil.getPendingSkill1Grade());
        sigil.setSkill2Code(sigil.getPendingSkill2Code());
        sigil.setSkill2Grade(sigil.getPendingSkill2Grade());
        sigil.clearPendingReforge();
        sigil = sigilRepo.save(sigil);

        List<SigilInstance> all = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        SigilDto dto = toDto(sigil, profile.getGold(), countUnequippedByTypeAndGrade(all));
        return new SigilActionResultDto(
                "✅ Đã lưu thuộc tính & kỹ năng mới cho [" + dto.typeName() + " - " + dto.gradeName() + "]!",
                dto
        );
    }

    /**
     * Hợp Thành Ấn Ký (3 -> 1): Tiêu hao 2 Ấn Ký cùng phẩm chất chưa mặc trong túi + Vàng để nâng Ấn Ký chính lên phẩm kế tiếp.
     */
    @Transactional
    public SigilActionResultDto synthesizeSigil(Long targetSigilId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        SigilInstance target = sigilRepo.findByIdAndPlayerId(targetSigilId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Ấn Ký #" + targetSigilId));

        SigilGrade curGrade = target.getGrade();
        SigilGrade nextGrade = curGrade.nextGrade();
        if (nextGrade == null) {
            throw new IllegalStateException("Ấn Ký [" + target.getSigilType().getDisplayName() + "] đã đạt phẩm tối đa (Vàng)!");
        }

        long goldCost = curGrade.getSynthesizeGoldCost();
        if (profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng để Hợp Thành Ấn Ký lên phẩm " + nextGrade.getDisplayName() + ".");
        }

        final Long targetId = target.getId();
        final SigilType curType = target.getSigilType();
        List<SigilInstance> fodders = sigilRepo
                .findByPlayerIdAndSigilTypeAndGradeAndEquippedHeroIdIsNullOrderByIdAsc(profile.getId(), curType, curGrade)
                .stream()
                .filter(s -> isUnequipped(s) && !s.getId().equals(targetId))
                .limit(SYNTHESIZE_REQUIRED_FODDER)
                .toList();

        if (fodders.size() < SYNTHESIZE_REQUIRED_FODDER) {
            throw new IllegalStateException("Cần thêm " + (SYNTHESIZE_REQUIRED_FODDER - fodders.size())
                    + " [" + curType.getDisplayName() + " - " + curGrade.getDisplayName() + "] cùng loại chưa trang bị trong túi để Hợp Thành (3→1).");
        }

        sigilRepo.deleteAll(fodders);
        profile.setGold(profile.getGold() - goldCost);
        target.setGrade(nextGrade);
        target.setOriginalItemId(OriginalC10Catalog.runeItemIdForGrade(nextGrade));
        target.clearPendingReforge();
        // Preserve skill 1 (upgrading its grade if below nextGrade's min) and roll skill 2 if unlocked
        target.setSkill1Grade(Math.max(target.getSkill1Grade(), nextGrade.getMinSkillGrade()));
        if (nextGrade.getSkillSlots() >= 2 && target.getSkill2Code() == null) {
            TalentCode[] pool = TalentCode.sigilPool(); // bản gốc: kỹ năng Độc quyền không có trên Ấn Ký
            ThreadLocalRandom rng = ThreadLocalRandom.current();
            TalentCode second = target.getSkill1Code();
            for (int tries = 0; tries < 10 && second == target.getSkill1Code(); tries++) {
                second = pool[rng.nextInt(pool.length)];
            }
            if (second == target.getSkill1Code()) {
                second = TalentCode.nextInSigilPool(target.getSkill1Code());
            }
            target.setSkill2Code(second);
            target.setSkill2Grade(rollSkillGrade(nextGrade, rng));
        } else if (target.getSkill2Code() != null && target.getSkill2Grade() != null) {
            target.setSkill2Grade(Math.max(target.getSkill2Grade(), nextGrade.getMinSkillGrade()));
        }

        playerRepo.save(profile);
        target = sigilRepo.save(target);
        questService.recordHeroUpgrade(profile.getId());
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_CRAFT_SIGIL, 1);
        }

        List<SigilInstance> all = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        SigilDto dto = toDto(target, profile.getGold(), countUnequippedByTypeAndGrade(all));
        return new SigilActionResultDto(
                "✨ Hợp Thành thành công [" + dto.typeName() + "] lên phẩm " + dto.gradeName() + "!",
                dto
        );
    }

    /**
     * Tách (phân giải) 1 Ấn Ký trong túi thành Mảnh Ấn Ký. Ấn Ký đang gắn trên tướng phải gỡ trước.
     * Tách từng cái một vì mỗi Ấn Ký có kỹ năng ngẫu nhiên riêng.
     */
    @Transactional
    public SigilShardDecomposeResultDto decomposeSigil(Long sigilId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        SigilInstance sigil = sigilRepo.findByIdAndPlayerId(sigilId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Ấn Ký #" + sigilId));
        if (!isUnequipped(sigil)) {
            throw new IllegalStateException("Ấn Ký [" + sigil.getSigilType().getDisplayName()
                    + "] đang gắn trên tướng — hãy gỡ ra túi trước khi tách.");
        }
        long gained = getDecomposeShards(sigil.getGrade());
        String label = sigil.getSigilType().getDisplayName() + " - " + sigil.getGrade().getDisplayName();
        sigilRepo.delete(sigil);
        profile.setSigilShards(profile.getSigilShards() + gained);
        if (rewardService != null) rewardService.syncSigilShardsStack(profile.getId(), profile.getSigilShards());
        playerRepo.save(profile);
        return new SigilShardDecomposeResultDto(
                "Đã tách [" + label + "] → +" + gained + " Mảnh Ấn Ký.",
                1,
                gained,
                profile.getSigilShards()
        );
    }

    /**
     * Đúc / Đổi Ấn Ký mới (Lục / Lam / Tím) trong Tiệm Ấn Ký.
     */
    @Transactional
    public SigilActionResultDto craftSigil(SigilType type, SigilGrade grade) {
        if (type == null) {
            throw new IllegalArgumentException("Vui lòng chọn loại Ấn Ký muốn đúc.");
        }
        SigilGrade safeGrade = grade == null ? SigilGrade.BLUE : grade;
        if (safeGrade != SigilGrade.GREEN && safeGrade != SigilGrade.BLUE && safeGrade != SigilGrade.PURPLE) {
            throw new IllegalArgumentException("Chỉ có thể đúc Ấn Ký phẩm Lục, Lam hoặc Tím (phẩm Đỏ/Vàng cần Hợp Thành 3→1).");
        }
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        long goldCost = getCraftGoldCost(safeGrade);
        long essenceCost = getCraftEssenceCost(safeGrade);
        if (profile.getGold() < goldCost || profile.getTalentEssence() < essenceCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng và " + essenceCost + " Tinh Hoa để đúc Ấn Ký phẩm " + safeGrade.getDisplayName() + ".");
        }

        profile.setGold(profile.getGold() - goldCost);
        profile.setTalentEssence(profile.getTalentEssence() - essenceCost);
        playerRepo.save(profile);

        SigilInstance s = new SigilInstance();
        s.setPlayerId(profile.getId());
        s.setSigilType(type);
        s.setGrade(safeGrade);
        s.setOriginalItemId(OriginalC10Catalog.runeItemIdForGrade(safeGrade));
        s.setRefineLevel(0);
        rollSkillsForGrade(s, safeGrade);
        s = sigilRepo.save(s);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_CRAFT_SIGIL, 1);
        }

        List<SigilInstance> all = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        SigilDto dto = toDto(s, profile.getGold(), countUnequippedByTypeAndGrade(all));
        return new SigilActionResultDto(
                "🔮 Đúc thành công [" + dto.typeName() + " - " + dto.gradeName() + "] (" + dto.skill1Name() + " C." + dto.skill1Grade() + ")!",
                dto
        );
    }

    @Transactional
    public SigilDto grantSelectedSigil(Long playerId, SigilType type, SigilGrade grade) {
        if (type == null || grade == null) {
            throw new IllegalArgumentException("Loại Ấn Ký hoặc phẩm chất không hợp lệ.");
        }
        SigilInstance s = new SigilInstance();
        s.setPlayerId(playerId);
        s.setSigilType(type);
        s.setGrade(grade);
        s.setOriginalItemId(OriginalC10Catalog.runeItemIdForGrade(grade));
        s.setRefineLevel(0);
        rollSkillsForGrade(s, grade);
        s = sigilRepo.save(s);

        PlayerProfile profile = playerRepo.findById(playerId).orElse(null);
        long gold = profile != null ? profile.getGold() : 0L;
        List<SigilInstance> all = sigilRepo.findByPlayerIdOrderByIdAsc(playerId);
        return toDto(s, gold, countUnequippedByTypeAndGrade(all));
    }
}
