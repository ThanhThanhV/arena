package com.academy.arena.service;

import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Comparator;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class EquipmentService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final HeroInstanceRepository heroRepo;
    private final StatCalculatorService statCalc;

    public EquipmentService(PlayerBootstrapService bootstrapService,
                            PlayerProfileRepository playerRepo,
                            EquipmentInstanceRepository equipmentRepo,
                            HeroInstanceRepository heroRepo,
                            StatCalculatorService statCalc) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.equipmentRepo = equipmentRepo;
        this.heroRepo = heroRepo;
        this.statCalc = statCalc;
    }

    @Transactional
    public EquipmentDto equip(Long equipmentId, Long heroId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        EquipmentInstance eq = equipmentRepo.findByIdAndPlayerId(equipmentId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy trang bị #" + equipmentId));
        HeroInstance hero = heroRepo.findByIdAndPlayerId(heroId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy tướng #" + heroId));

        // Auto-unequip any existing piece in the same slot on this hero
        List<EquipmentInstance> currentOnHero = equipmentRepo.findByPlayerIdAndEquippedHeroId(profile.getId(), hero.getId());
        for (EquipmentInstance other : currentOnHero) {
            if (!other.getId().equals(eq.getId()) && other.getSlotType() == eq.getSlotType()) {
                other.setEquippedHeroId(null);
                equipmentRepo.save(other);
            }
        }

        eq.setEquippedHeroId(hero.getId());
        eq = equipmentRepo.save(eq);
        return toDto(eq, countUnequippedByGrade(profile.getId()));
    }

    @Transactional
    public EquipmentDto unequip(Long equipmentId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        EquipmentInstance eq = equipmentRepo.findByIdAndPlayerId(equipmentId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy trang bị #" + equipmentId));
        eq.setEquippedHeroId(null);
        eq = equipmentRepo.save(eq);
        return toDto(eq, countUnequippedByGrade(profile.getId()));
    }

    @Transactional
    public EquipmentDto enhance(Long equipmentId, int times) {
        int steps = Math.max(1, Math.min(10, times));
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        EquipmentInstance eq = equipmentRepo.findByIdAndPlayerId(equipmentId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy trang bị #" + equipmentId));

        int maxEnhance = eq.getGrade().getMaxEnhanceLevel();
        if (eq.getEnhanceLevel() >= maxEnhance) {
            throw new IllegalStateException("Trang bị đã đạt cường hóa tối đa +" + maxEnhance + " của bậc " + eq.getGrade().getDisplayName() + ".");
        }

        int upgraded = 0;
        for (int i = 0; i < steps; i++) {
            if (eq.getEnhanceLevel() >= maxEnhance) break;
            long cost = statCalc.getEquipmentEnhanceGoldCost(eq.getGrade(), eq.getEnhanceLevel());
            if (profile.getGold() < cost) {
                if (upgraded == 0) {
                    throw new IllegalStateException("Không đủ Vàng (" + cost + ") để cường hóa.");
                }
                break;
            }
            profile.setGold(profile.getGold() - cost);
            eq.setEnhanceLevel(eq.getEnhanceLevel() + 1);
            upgraded++;
        }

        playerRepo.save(profile);
        eq = equipmentRepo.save(eq);
        return toDto(eq, countUnequippedByGrade(profile.getId()));
    }

    @Transactional
    public EquipmentDto forgeUpgrade(Long equipmentId) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        EquipmentInstance target = equipmentRepo.findByIdAndPlayerId(equipmentId, profile.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy trang bị #" + equipmentId));

        EquipmentGrade nextGrade = target.getGrade().nextGrade();
        if (nextGrade == null) {
            throw new IllegalStateException("Trang bị đã đạt phẩm chất tối đa (Vàng).");
        }

        long goldCost = statCalc.getEquipmentForgeGoldCost(target.getGrade());
        if (profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng để Rèn nâng bậc.");
        }

        final Long targetId = target.getId();
        final EquipmentGrade targetGrade = target.getGrade();
        List<EquipmentInstance> fodderPool = equipmentRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .filter(e -> !e.getId().equals(targetId))
                .filter(e -> e.getEquippedHeroId() == null)
                .filter(e -> e.getGrade() == targetGrade)
                .sorted(Comparator.comparingInt(EquipmentInstance::getEnhanceLevel).thenComparingLong(EquipmentInstance::getId))
                .toList();

        if (fodderPool.size() < 2) {
            throw new IllegalStateException("Cần thêm 2 trang bị chưa mặc cùng phẩm chất " + target.getGrade().getDisplayName() + " làm nguyên liệu Rèn.");
        }

        EquipmentInstance fodder1 = fodderPool.get(0);
        EquipmentInstance fodder2 = fodderPool.get(1);
        long enhanceRefund = statCalc.calculateEquipmentEnhanceInvestment(fodder1.getGrade(), fodder1.getEnhanceLevel())
                + statCalc.calculateEquipmentEnhanceInvestment(fodder2.getGrade(), fodder2.getEnhanceLevel());

        profile.setGold(profile.getGold() - goldCost + enhanceRefund);
        playerRepo.save(profile);

        equipmentRepo.delete(fodder1);
        equipmentRepo.delete(fodder2);

        target.setGrade(nextGrade);
        target = equipmentRepo.save(target);
        return toDto(target, countUnequippedByGrade(profile.getId()));
    }

    @Transactional
    public EquipmentDto grantRandomDrop(Long playerId, int stageNumber) {
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        EquipmentSlotType[] slots = EquipmentSlotType.values();
        EquipmentSetType[] sets = EquipmentSetType.values();

        EquipmentGrade grade = (stageNumber >= 6 && rng.nextDouble() < 0.40)
                ? EquipmentGrade.BLUE
                : EquipmentGrade.GREEN;

        EquipmentInstance eq = new EquipmentInstance();
        eq.setPlayerId(playerId);
        eq.setSlotType(slots[rng.nextInt(slots.length)]);
        eq.setSetType(sets[rng.nextInt(sets.length)]);
        eq.setGrade(grade);
        eq.setEnhanceLevel(0);
        eq.setEquippedHeroId(null);
        eq = equipmentRepo.save(eq);
        return toDto(eq, countUnequippedByGrade(playerId));
    }

    @Transactional
    public EquipmentDto grantChestEquipment(Long playerId, EquipmentGrade baseGrade, double upgradeChance) {
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        EquipmentSlotType[] slots = EquipmentSlotType.values();
        EquipmentSetType[] sets = EquipmentSetType.values();

        EquipmentGrade grade = baseGrade;
        if (baseGrade.nextGrade() != null && rng.nextDouble() < upgradeChance) {
            grade = baseGrade.nextGrade();
        }

        EquipmentInstance eq = new EquipmentInstance();
        eq.setPlayerId(playerId);
        eq.setSlotType(slots[rng.nextInt(slots.length)]);
        eq.setSetType(sets[rng.nextInt(sets.length)]);
        eq.setGrade(grade);
        eq.setEnhanceLevel(0);
        eq.setEquippedHeroId(null);
        eq = equipmentRepo.save(eq);
        return toDto(eq, countUnequippedByGrade(playerId));
    }

    @Transactional
    public List<EquipmentDto> grantEquipmentSet(Long playerId, EquipmentSetType setType, EquipmentGrade grade) {
        if (setType == null || grade == null) {
            throw new IllegalArgumentException("Bộ trang bị hoặc phẩm chất không hợp lệ.");
        }
        List<EquipmentInstance> created = new java.util.ArrayList<>();
        for (EquipmentSlotType slot : EquipmentSlotType.values()) {
            EquipmentInstance eq = new EquipmentInstance();
            eq.setPlayerId(playerId);
            eq.setSlotType(slot);
            eq.setSetType(setType);
            eq.setGrade(grade);
            eq.setEnhanceLevel(0);
            eq.setEquippedHeroId(null);
            created.add(equipmentRepo.save(eq));
        }
        Map<EquipmentGrade, Long> counts = countUnequippedByGrade(playerId);
        return created.stream().map(e -> toDto(e, counts)).toList();
    }

    public List<EquipmentDto> getAllEquipmentDtos(Long playerId) {
        List<EquipmentInstance> all = equipmentRepo.findByPlayerIdOrderByIdAsc(playerId);
        Map<EquipmentGrade, Long> unequippedCounts = countUnequippedByGrade(all);
        return all.stream()
                .map(eq -> toDto(eq, unequippedCounts))
                .toList();
    }

    public Map<EquipmentGrade, Long> countUnequippedByGrade(Long playerId) {
        return countUnequippedByGrade(equipmentRepo.findByPlayerIdOrderByIdAsc(playerId));
    }

    public Map<EquipmentGrade, Long> countUnequippedByGrade(List<EquipmentInstance> all) {
        Map<EquipmentGrade, Long> counts = new EnumMap<>(EquipmentGrade.class);
        for (EquipmentInstance eq : all) {
            if (eq.getEquippedHeroId() == null) {
                counts.merge(eq.getGrade(), 1L, Long::sum);
            }
        }
        return counts;
    }

    public EquipmentDto toDto(EquipmentInstance eq, Map<EquipmentGrade, Long> unequippedCounts) {
        StatCalculatorService.EquipmentStatValues stats = statCalc.computeEquipmentStats(eq);
        long unequippedSameGrade = unequippedCounts.getOrDefault(eq.getGrade(), 0L);
        long availableFodder = eq.getEquippedHeroId() == null ? Math.max(0L, unequippedSameGrade - 1L) : unequippedSameGrade;
        boolean canForge = eq.getGrade().nextGrade() != null && availableFodder >= 2;
        long forgeCost = eq.getGrade().nextGrade() != null ? statCalc.getEquipmentForgeGoldCost(eq.getGrade()) : 0L;

        return new EquipmentDto(
                eq.getId(),
                eq.getSlotType(),
                eq.getSlotType().getDisplayName(),
                eq.getSlotType().getIcon(),
                eq.getSetType(),
                eq.getSetType().getDisplayName(),
                eq.getGrade(),
                eq.getGrade().getDisplayName(),
                eq.getGrade().getColorHex(),
                eq.getEnhanceLevel(),
                eq.getGrade().getMaxEnhanceLevel(),
                eq.getEquippedHeroId(),
                stats.hp(),
                stats.atk(),
                stats.def(),
                stats.spd(),
                stats.critRate(),
                statCalc.getEquipmentEnhanceGoldCost(eq.getGrade(), eq.getEnhanceLevel()),
                canForge,
                forgeCost
        );
    }
}
