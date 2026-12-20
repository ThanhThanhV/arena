package com.academy.arena.service;

import com.academy.arena.domain.entity.DuelDiskProfile;
import com.academy.arena.domain.entity.DuelMonsterInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.DuelMonsterCode;
import com.academy.arena.dto.DuelDiskDto;
import com.academy.arena.repository.DuelDiskProfileRepository;
import com.academy.arena.repository.DuelMonsterRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class  DuelDiskService {

    public static final int MAX_TIER = 7;
    public static final int LEVELS_PER_TIER = 30;
    public static final int MAX_LEVEL = MAX_TIER * LEVELS_PER_TIER; // 210
    public static final int MAX_MONSTER_STARS = 5;
    public static final int UNLOCK_SHARDS_COST = 30;
    public static final long APPRAISE_GOLD_PER_PULL = 12_000L;
    public static final long APPRAISE_GEMS_PER_PULL = 40L;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final DuelDiskProfileRepository diskRepo;
    private final DuelMonsterRepository monsterRepo;
    private final QuestService questService;
    private final boolean starterTestMode;

    public DuelDiskService(PlayerBootstrapService bootstrapService,
                           PlayerProfileRepository playerRepo,
                           DuelDiskProfileRepository diskRepo,
                           DuelMonsterRepository monsterRepo,
                           QuestService questService,
                           @Value("${academy.starter.test-mode:true}") boolean starterTestMode) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.diskRepo = diskRepo;
        this.monsterRepo = monsterRepo;
        this.questService = questService;
        this.starterTestMode = starterTestMode;
    }

    public static int getInheritancePct(int tier) {
        int t = Math.max(1, Math.min(MAX_TIER, tier));
        return 5 + t * 5; // Tier 1 = 10%, Tier 2 = 15%, ..., Tier 7 = 40%
    }

    public static int getMaxLevelForTier(int tier) {
        return Math.min(MAX_LEVEL, Math.max(1, tier) * LEVELS_PER_TIER);
    }

    public static long getLevelUpGoldCost(int currentLevel) {
        if (currentLevel >= MAX_LEVEL) return 0L;
        return 2_500L + (long) currentLevel * 450L;
    }

    public static long getLevelUpStoneCost(int currentLevel) {
        if (currentLevel >= MAX_LEVEL) return 0L;
        return 10L + (currentLevel / 5) * 4L;
    }

    public static long getBreakthroughGoldCost(int currentTier) {
        if (currentTier >= MAX_TIER) return 0L;
        return 25_000L * currentTier * currentTier;
    }

    public static long getBreakthroughStoneCost(int currentTier) {
        if (currentTier >= MAX_TIER) return 0L;
        return 120L * currentTier;
    }

    public static int getStarUpShardsCost(boolean unlocked, int currentStars) {
        if (!unlocked) return UNLOCK_SHARDS_COST;
        if (currentStars >= MAX_MONSTER_STARS) return 0;
        return 20 + currentStars * 15;
    }

    public static long getStarUpGoldCost(boolean unlocked, int currentStars) {
        if (!unlocked) return 10_000L;
        if (currentStars >= MAX_MONSTER_STARS) return 0L;
        return 15_000L * currentStars;
    }

    @Transactional
    public DuelDiskProfile ensureInitialized(Long playerId) {
        var existingDisk = diskRepo.findByPlayerId(playerId);
        if (existingDisk.isPresent()
                && monsterRepo.findByPlayerIdOrderByIdAsc(playerId).size() >= DuelMonsterCode.values().length) {
            return existingDisk.get();
        }
        // This method is also used by state-building paths; protect first-time row creation
        // even when a caller did not already acquire the owning player's lock.
        playerRepo.findByIdForUpdate(playerId)
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        List<DuelMonsterInstance> existingMonsters = monsterRepo.findByPlayerIdOrderByIdAsc(playerId);
        Map<DuelMonsterCode, DuelMonsterInstance> byCode = new EnumMap<>(DuelMonsterCode.class);
        for (DuelMonsterInstance m : existingMonsters) {
            byCode.put(m.getMonsterCode(), m);
        }
        for (DuelMonsterCode code : DuelMonsterCode.values()) {
            if (!byCode.containsKey(code)) {
                DuelMonsterInstance m = new DuelMonsterInstance();
                m.setPlayerId(playerId);
                m.setMonsterCode(code);
                boolean starterUnlock = starterTestMode
                        ? (code == DuelMonsterCode.RA_PHOENIX
                            || code == DuelMonsterCode.DARK_MAGICIAN
                            || code == DuelMonsterCode.WINGED_KURIBOH
                            || code == DuelMonsterCode.BLUE_EYES_DRAGON)
                        : (code == DuelMonsterCode.WINGED_KURIBOH);
                m.setUnlocked(starterUnlock);
                if (starterTestMode && starterUnlock) {
                    m.setStars(code == DuelMonsterCode.RA_PHOENIX || code == DuelMonsterCode.BLUE_EYES_DRAGON ? 4 : 3);
                    m.setShards(45);
                } else if (starterTestMode) {
                    m.setStars(1);
                    m.setShards(20);
                } else {
                    m.setStars(1);
                    m.setShards(0);
                }
                byCode.put(code, monsterRepo.save(m));
            }
        }

        return diskRepo.findByPlayerId(playerId).orElseGet(() -> {
            DuelDiskProfile d = new DuelDiskProfile();
            d.setPlayerId(playerId);
            if (starterTestMode) {
                d.setLevel(30);
                d.setTier(2);
                d.setSlot0Monster(DuelMonsterCode.RA_PHOENIX);
                d.setSlot1Monster(DuelMonsterCode.DARK_MAGICIAN);
                d.setSlot2Monster(DuelMonsterCode.WINGED_KURIBOH);
                d.setSlot3Monster(DuelMonsterCode.BLUE_EYES_DRAGON);
            } else {
                d.setLevel(1);
                d.setTier(1);
                d.setSlot0Monster(DuelMonsterCode.WINGED_KURIBOH);
            }
            return diskRepo.save(d);
        });
    }

    public record DuelDiskFlatAura(long hp, long atk, long def, int spd, long extraPower) {
    }

    public DuelDiskFlatAura computeTeamAura(Long playerId) {
        DuelDiskProfile disk = diskRepo.findByPlayerId(playerId).orElse(null);
        if (disk == null) {
            return new DuelDiskFlatAura(0, 0, 0, 0, 0);
        }
        List<DuelMonsterInstance> monsters = monsterRepo.findByPlayerIdOrderByIdAsc(playerId);
        int lv = disk.getLevel();
        int tier = disk.getTier();
        long hp = 320L * lv + 1_800L * tier;
        long atk = 48L * lv + 280L * tier;
        long def = 16L * lv + 90L * tier;
        int spd = 2 + (lv / 8) + tier * 3;
        long extraPower = 0L;

        for (DuelMonsterInstance m : monsters) {
            if (!m.isUnlocked()) continue;
            double mult = 0.6 + m.getStars() * 0.35;
            DuelMonsterCode c = m.getMonsterCode();
            hp += Math.round(c.getBaseHp() * mult * 0.35);
            atk += Math.round(c.getBaseAtk() * mult * 0.35);
            def += Math.round(c.getBaseDef() * mult * 0.35);
            spd += (int) Math.round(c.getBaseSpd() * mult * 0.25);
            extraPower += 350L * m.getStars();
        }
        // Small per-hero aura share (22% of base disk stats per hero so team doesn't explode)
        return new DuelDiskFlatAura(
                Math.round(hp * 0.22),
                Math.round(atk * 0.22),
                Math.round(def * 0.22),
                Math.max(1, (int) Math.round(spd * 0.22)),
                Math.round(extraPower * 0.25)
        );
    }

    public CombatEngineService.DuelDiskCombatSpec buildCombatSpec(PlayerProfile profile, List<CombatUnit> units) {
        if (profile == null) return null;
        long sumHp = 0L;
        long sumAtk = 0L;
        long sumDef = 0L;
        int sumSpd = 0;
        int count = 0;
        if (units != null) {
            for (CombatUnit u : units) {
                sumHp += u.getMaxHp();
                sumAtk += u.getEffectiveAtk();
                sumDef += u.getEffectiveDef();
                sumSpd += u.getEffectiveSpd();
                count++;
            }
        }
        DuelDiskDto dto = buildDto(profile, sumHp, sumAtk, sumDef, sumSpd, count);
        List<CombatEngineService.DuelMonsterCombatSlot> activeSlots = new ArrayList<>();
        for (DuelDiskDto.DuelSlotDto s : dto.slots()) {
            if (s.equipped() && s.monster() != null) {
                DuelDiskDto.DuelMonsterDto m = s.monster();
                activeSlots.add(new CombatEngineService.DuelMonsterCombatSlot(
                        m.code(), m.name(), m.skillName(), m.colorHex(), m.skillLevel()
                ));
            }
        }
        if (activeSlots.isEmpty()) {
            return null;
        }
        return new CombatEngineService.DuelDiskCombatSpec(
                dto.level(), dto.tier(), dto.hp(), dto.atk(), activeSlots
        );
    }

    public DuelDiskDto buildDto(PlayerProfile profile,
                                long deployedSumHp,
                                long deployedSumAtk,
                                long deployedSumDef,
                                int deployedSumSpd,
                                int deployedCount) {
        DuelDiskProfile disk = ensureInitialized(profile.getId());
        List<DuelMonsterInstance> entities = monsterRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<DuelMonsterCode, DuelMonsterInstance> byCode = new EnumMap<>(DuelMonsterCode.class);
        for (DuelMonsterInstance m : entities) {
            byCode.put(m.getMonsterCode(), m);
        }

        Map<DuelMonsterCode, Integer> deployedSlotMap = new EnumMap<>(DuelMonsterCode.class);
        for (int i = 0; i < 4; i++) {
            DuelMonsterCode c = disk.getSlot(i);
            if (c != null) deployedSlotMap.put(c, i);
        }

        int lv = disk.getLevel();
        int tier = disk.getTier();
        int maxLvForTier = getMaxLevelForTier(tier);
        int inhPct = getInheritancePct(tier);
        double inhRatio = inhPct / 100.0;
        int div = Math.max(1, deployedCount > 0 ? Math.max(5, deployedCount) : 5);

        long baseHp = 650L * lv + 5_500L * tier;
        long baseAtk = 110L * lv + 950L * tier;
        long baseDef = 22L * lv + 180L * tier;
        int baseSpd = 24 + lv * 2 + tier * 18;
        long monsterSkillPower = 0L;

        List<DuelDiskDto.DuelMonsterDto> monsterDtos = new ArrayList<>();
        Map<DuelMonsterCode, DuelDiskDto.DuelMonsterDto> dtoByCode = new EnumMap<>(DuelMonsterCode.class);

        for (DuelMonsterCode code : DuelMonsterCode.values()) {
            DuelMonsterInstance inst = byCode.get(code);
            boolean unlocked = inst != null && inst.isUnlocked();
            int stars = inst != null ? inst.getStars() : 1;
            int shards = inst != null ? inst.getShards() : 0;
            double mult = unlocked ? (0.7 + stars * 0.45) : 0.0;
            int mHp = (int) Math.round(code.getBaseHp() * (unlocked ? mult : 1.0));
            int mAtk = (int) Math.round(code.getBaseAtk() * (unlocked ? mult : 1.0));
            int mDef = (int) Math.round(code.getBaseDef() * (unlocked ? mult : 1.0));
            int mSpd = (int) Math.round(code.getBaseSpd() * (unlocked ? mult : 1.0));
            if (unlocked) {
                baseHp += mHp;
                baseAtk += mAtk;
                baseDef += mDef;
                baseSpd += mSpd;
            }
            Integer slotIdx = deployedSlotMap.get(code);
            if (unlocked && slotIdx != null) {
                baseHp += Math.round(mHp * 0.65);
                baseAtk += Math.round(mAtk * 0.65);
                baseDef += Math.round(mDef * 0.65);
                baseSpd += (int) Math.round(mSpd * 0.5);
                monsterSkillPower += 1_200L * stars;
            }
            int nextShards = getStarUpShardsCost(unlocked, stars);
            long nextGold = getStarUpGoldCost(unlocked, stars);
            boolean canUp = (!unlocked || stars < MAX_MONSTER_STARS)
                    && shards >= nextShards
                    && profile.getGold() >= nextGold;

            DuelDiskDto.DuelMonsterDto mdto = new DuelDiskDto.DuelMonsterDto(
                    code,
                    code.getDisplayName(),
                    code.getRarity(),
                    code.getColorHex(),
                    code.getSkillName(),
                    code.getSkillDesc(),
                    unlocked,
                    stars,
                    MAX_MONSTER_STARS,
                    unlocked ? stars : 1,
                    shards,
                    nextShards,
                    nextGold,
                    canUp,
                    slotIdx,
                    mHp,
                    mAtk,
                    mDef,
                    mSpd
            );
            monsterDtos.add(mdto);
            dtoByCode.put(code, mdto);
        }

        // Exact Học Viện Bá Vương inheritance formula: (Sum of deployed heroes base stats / 5) * inheritanceRate
        long totalHp = baseHp + Math.round((deployedSumHp / (double) div) * inhRatio);
        long totalAtk = baseAtk + Math.round((deployedSumAtk / (double) div) * inhRatio);
        long totalDef = baseDef + Math.round((deployedSumDef / (double) div) * inhRatio);
        int totalSpd = baseSpd + (int) Math.round((deployedSumSpd / (double) div) * inhRatio);

        long duelPower = Math.round(totalHp * 0.25 + totalAtk * 2.2 + totalDef * 2.8 + totalSpd * 14.0) + monsterSkillPower;

        List<DuelDiskDto.DuelSlotDto> slots = new ArrayList<>(4);
        for (int i = 0; i < 4; i++) {
            DuelMonsterCode c = disk.getSlot(i);
            DuelDiskDto.DuelMonsterDto md = c != null ? dtoByCode.get(c) : null;
            slots.add(new DuelDiskDto.DuelSlotDto(i, md != null && md.unlocked(), md));
        }

        boolean needsBt = lv >= maxLvForTier && tier < MAX_TIER;
        boolean isMaxed = lv >= MAX_LEVEL && tier >= MAX_TIER;
        long lvGold = getLevelUpGoldCost(lv);
        long lvStone = getLevelUpStoneCost(lv);
        boolean canLv = !needsBt && !isMaxed && profile.getGold() >= lvGold && profile.getBreakthroughStones() >= lvStone;
        long btGold = getBreakthroughGoldCost(tier);
        long btStone = getBreakthroughStoneCost(tier);
        boolean canBt = needsBt && profile.getGold() >= btGold && profile.getBreakthroughStones() >= btStone;

        List<DuelDiskDto.DuelTierPreviewDto> previews = new ArrayList<>(MAX_TIER);
        for (int t = 1; t <= MAX_TIER; t++) {
            previews.add(new DuelDiskDto.DuelTierPreviewDto(
                    t,
                    getMaxLevelForTier(t),
                    getInheritancePct(t),
                    "Cấp tối đa " + getMaxLevelForTier(t) + " • Kế thừa " + getInheritancePct(t) + "%",
                    tier >= t
            ));
        }

        return new DuelDiskDto(
                lv,
                MAX_LEVEL,
                maxLvForTier,
                tier,
                MAX_TIER,
                inhPct,
                totalHp,
                totalAtk,
                totalDef,
                totalSpd,
                duelPower,
                needsBt,
                isMaxed,
                lvGold,
                lvStone,
                canLv,
                btGold,
                btStone,
                canBt,
                slots,
                monsterDtos,
                previews
        );
    }

    @Transactional
    public DuelDiskDto.DuelActionResultDto levelUp(int times) {
        int safeTimes = Math.max(1, Math.min(10, times));
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        DuelDiskProfile disk = ensureInitialized(profile.getId());
        int cap = getMaxLevelForTier(disk.getTier());
        if (disk.getLevel() >= cap) {
            throw new IllegalStateException(disk.getTier() < MAX_TIER
                    ? "Đã đạt giới hạn Bậc " + disk.getTier() + " (" + cap + ")! Hãy Tiến bậc quyết đấu trước."
                    : "Duel Disk đã đạt cấp tối đa (" + MAX_LEVEL + ")!");
        }

        int gained = 0;
        for (int i = 0; i < safeTimes && disk.getLevel() < cap; i++) {
            long gold = getLevelUpGoldCost(disk.getLevel());
            long stones = getLevelUpStoneCost(disk.getLevel());
            if (profile.getGold() < gold || profile.getBreakthroughStones() < stones) {
                if (gained == 0) {
                    throw new IllegalStateException("Cần " + gold + " Vàng và " + stones + " Đá Tiến Bậc để tăng cấp Duel Disk.");
                }
                break;
            }
            profile.setGold(profile.getGold() - gold);
            profile.setBreakthroughStones(profile.getBreakthroughStones() - stones);
            disk.setLevel(disk.getLevel() + 1);
            gained++;
        }

        playerRepo.save(profile);
        diskRepo.save(disk);
        questService.recordHeroUpgrade(profile.getId());
        return new DuelDiskDto.DuelActionResultDto(
                "⚡ Đã tăng +" + gained + " Cấp Quyết Đấu (Lv." + disk.getLevel() + "/" + cap + ")!",
                buildDto(profile, 0, 0, 0, 0, 5)
        );
    }

    @Transactional
    public DuelDiskDto.DuelActionResultDto breakthrough() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        DuelDiskProfile disk = ensureInitialized(profile.getId());
        if (disk.getTier() >= MAX_TIER) {
            throw new IllegalStateException("Duel Disk đã đạt Bậc quyết đấu tối đa (Bậc " + MAX_TIER + ")!");
        }
        int cap = getMaxLevelForTier(disk.getTier());
        if (disk.getLevel() < cap) {
            throw new IllegalStateException("Cần đạt Cấp quyết đấu " + cap + " mới có thể Tiến bậc!");
        }
        long gold = getBreakthroughGoldCost(disk.getTier());
        long stones = getBreakthroughStoneCost(disk.getTier());
        if (profile.getGold() < gold || profile.getBreakthroughStones() < stones) {
            throw new IllegalStateException("Cần " + gold + " Vàng và " + stones + " Đá Tiến Bậc để Tiến bậc Duel Disk.");
        }
        profile.setGold(profile.getGold() - gold);
        profile.setBreakthroughStones(profile.getBreakthroughStones() - stones);
        disk.setTier(disk.getTier() + 1);
        playerRepo.save(profile);
        diskRepo.save(disk);
        questService.recordHeroUpgrade(profile.getId());
        return new DuelDiskDto.DuelActionResultDto(
                "🔥 Tiến bậc Duel Disk lên Bậc " + disk.getTier() + " (Hệ số kế thừa " + getInheritancePct(disk.getTier()) + "%)!",
                buildDto(profile, 0, 0, 0, 0, 5)
        );
    }

    @Transactional
    public DuelDiskDto.DuelActionResultDto deploySlot(int slotIndex, DuelMonsterCode monsterCode) {
        if (slotIndex < 0 || slotIndex > 3) {
            throw new IllegalArgumentException("Ô Duel Disk không hợp lệ (0–3).");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        DuelDiskProfile disk = ensureInitialized(profile.getId());
        if (monsterCode == null) {
            disk.setSlot(slotIndex, null);
            diskRepo.save(disk);
            return new DuelDiskDto.DuelActionResultDto(
                    "Đã gỡ Quái Thú khỏi ô số " + (slotIndex + 1) + ".",
                    buildDto(profile, 0, 0, 0, 0, 5)
            );
        }

        DuelMonsterInstance monster = monsterRepo.findByPlayerIdAndMonsterCode(profile.getId(), monsterCode)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Quái Thú " + monsterCode));
        if (!monster.isUnlocked()) {
            throw new IllegalStateException("Quái Thú [" + monsterCode.getDisplayName() + "] chưa được mở khóa!");
        }

        // If already deployed on another slot, swap cleanly
        DuelMonsterCode prevAtTarget = disk.getSlot(slotIndex);
        for (int i = 0; i < 4; i++) {
            if (i != slotIndex && disk.getSlot(i) == monsterCode) {
                disk.setSlot(i, prevAtTarget);
                break;
            }
        }
        disk.setSlot(slotIndex, monsterCode);
        diskRepo.save(disk);
        return new DuelDiskDto.DuelActionResultDto(
                "🎴 Đã xuất trận [" + monsterCode.getDisplayName() + "] tại ô số " + (slotIndex + 1) + "!",
                buildDto(profile, 0, 0, 0, 0, 5)
        );
    }

    @Transactional
    public DuelDiskDto.DuelActionResultDto rotateSkillOrder() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        DuelDiskProfile disk = ensureInitialized(profile.getId());
        DuelMonsterCode s0 = disk.getSlot(0);
        disk.setSlot(0, disk.getSlot(1));
        disk.setSlot(1, disk.getSlot(2));
        disk.setSlot(2, disk.getSlot(3));
        disk.setSlot(3, s0);
        diskRepo.save(disk);
        return new DuelDiskDto.DuelActionResultDto(
                "🔄 Đã xoay thứ tự thi triển kỹ năng Duel Disk!",
                buildDto(profile, 0, 0, 0, 0, 5)
        );
    }

    @Transactional
    public DuelDiskDto.DuelAppraiseResultDto appraise(int count) {
        int safeCount = Math.max(1, Math.min(5, count));
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ensureInitialized(profile.getId());

        long totalGold = APPRAISE_GOLD_PER_PULL * safeCount;
        long totalGems = APPRAISE_GEMS_PER_PULL * safeCount;
        if (profile.getGold() < totalGold || profile.getGems() < totalGems) {
            throw new IllegalStateException("Cần " + totalGold + " Vàng và " + totalGems + " Kim Cương để Giám định!");
        }
        profile.setGold(profile.getGold() - totalGold);
        profile.setGems(profile.getGems() - totalGems);
        playerRepo.save(profile);

        DuelMonsterCode[] pool = DuelMonsterCode.values();
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        List<DuelDiskDto.DuelAppraiseDropDto> drops = new ArrayList<>(safeCount);

        for (int i = 0; i < safeCount; i++) {
            DuelMonsterCode code = pool[rng.nextInt(pool.length)];
            int shardsGain = "SSR".equals(code.getRarity()) ? rng.nextInt(10, 21) : rng.nextInt(15, 28);
            DuelMonsterInstance inst = monsterRepo.findByPlayerIdAndMonsterCode(profile.getId(), code).orElseThrow();
            inst.setShards(inst.getShards() + shardsGain);
            boolean newlyUnlocked = false;
            if (!inst.isUnlocked() && inst.getShards() >= UNLOCK_SHARDS_COST) {
                inst.setShards(inst.getShards() - UNLOCK_SHARDS_COST);
                inst.setUnlocked(true);
                inst.setStars(1);
                newlyUnlocked = true;
            }
            monsterRepo.save(inst);
            drops.add(new DuelDiskDto.DuelAppraiseDropDto(
                    code, code.getDisplayName(), code.getRarity(), code.getColorHex(), shardsGain, newlyUnlocked
            ));
        }

        return new DuelDiskDto.DuelAppraiseResultDto(
                "🔍 Giám định x" + safeCount + " hoàn tất! Nhận mảnh Quái Thú Quyết Đấu!",
                drops,
                buildDto(profile, 0, 0, 0, 0, 5)
        );
    }

    @Transactional
    public DuelDiskDto.DuelActionResultDto upgradeMonster(DuelMonsterCode code) {
        if (code == null) {
            throw new IllegalArgumentException("Vui lòng chọn Quái Thú Quyết Đấu.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ensureInitialized(profile.getId());
        DuelMonsterInstance inst = monsterRepo.findByPlayerIdAndMonsterCode(profile.getId(), code)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Quái Thú " + code));

        if (inst.isUnlocked() && inst.getStars() >= MAX_MONSTER_STARS) {
            throw new IllegalStateException("[" + code.getDisplayName() + "] đã đạt tối đa " + MAX_MONSTER_STARS + "★!");
        }
        int shardCost = getStarUpShardsCost(inst.isUnlocked(), inst.getStars());
        long goldCost = getStarUpGoldCost(inst.isUnlocked(), inst.getStars());
        if (inst.getShards() < shardCost || profile.getGold() < goldCost) {
            throw new IllegalStateException("Cần " + shardCost + " Mảnh và " + goldCost + " Vàng để nâng cấp [" + code.getDisplayName() + "].");
        }

        inst.setShards(inst.getShards() - shardCost);
        profile.setGold(profile.getGold() - goldCost);
        String msg;
        if (!inst.isUnlocked()) {
            inst.setUnlocked(true);
            inst.setStars(1);
            msg = "✨ Đã kích hoạt Quái Thú [" + code.getDisplayName() + "]!";
        } else {
            inst.setStars(inst.getStars() + 1);
            msg = "⭐ Đã nâng [" + code.getDisplayName() + "] lên " + inst.getStars() + "★ (Kỹ năng Lv." + inst.getStars() + ")!";
        }

        playerRepo.save(profile);
        monsterRepo.save(inst);
        questService.recordHeroUpgrade(profile.getId());
        return new DuelDiskDto.DuelActionResultDto(msg, buildDto(profile, 0, 0, 0, 0, 5));
    }
}
