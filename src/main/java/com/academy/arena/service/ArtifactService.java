package com.academy.arena.service;

import com.academy.arena.domain.catalog.ArtifactDefinition;
import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.entity.ArtifactInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.ArtifactDto;
import com.academy.arena.repository.ArtifactInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class ArtifactService {

    public static final int MAX_ARTIFACT_LEVEL = 20;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final ArtifactInstanceRepository artifactRepo;
    private final GameCatalog catalog;
    private OriginalMissionService missionService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    public ArtifactService(PlayerBootstrapService bootstrapService,
                           PlayerProfileRepository playerRepo,
                           ArtifactInstanceRepository artifactRepo,
                           GameCatalog catalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.artifactRepo = artifactRepo;
        this.catalog = catalog;
    }

    @Transactional
    public ArtifactDto unlock(String code) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArtifactDefinition def = catalog.getArtifact(code);
        if (artifactRepo.findByPlayerIdAndArtifactCode(profile.getId(), code).isPresent()) {
            throw new IllegalStateException("Bạn đã sở hữu Thần Khí này rồi.");
        }
        if (profile.getGems() < def.unlockGems()) {
            throw new IllegalStateException("Cần " + def.unlockGems() + " Kim Cương để mở khóa Thần Khí.");
        }
        profile.setGems(profile.getGems() - def.unlockGems());
        playerRepo.save(profile);

        ArtifactInstance inst = new ArtifactInstance();
        inst.setPlayerId(profile.getId());
        inst.setArtifactCode(code);
        inst.setLevel(1);
        inst = artifactRepo.save(inst);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_ARTIFACT_UNLOCK, 1);
        }
        return toDto(def, inst, profile);
    }

    @Transactional
    public ArtifactDto equip(String code) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArtifactDefinition def = catalog.getArtifact(code);
        ArtifactInstance inst = artifactRepo.findByPlayerIdAndArtifactCode(profile.getId(), code)
                .orElseThrow(() -> new IllegalStateException("Bạn cần mở khóa Thần Khí " + def.name() + " trước."));
        profile.setEquippedArtifactCode(code);
        playerRepo.save(profile);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_ARTIFACT_EQUIP, 1);
        }
        return toDto(def, inst, profile);
    }

    @Transactional
    public ArtifactDto upgrade(String code) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ArtifactDefinition def = catalog.getArtifact(code);
        ArtifactInstance inst = artifactRepo.findByPlayerIdAndArtifactCode(profile.getId(), code)
                .orElseThrow(() -> new IllegalStateException("Bạn chưa sở hữu Thần Khí " + def.name() + "."));

        if (inst.getLevel() >= MAX_ARTIFACT_LEVEL) {
            throw new IllegalStateException("Thần Khí đã đạt cấp tối đa (" + MAX_ARTIFACT_LEVEL + ").");
        }

        long goldCost = getUpgradeGoldCost(inst.getLevel());
        long stoneCost = getUpgradeStoneCost(inst.getLevel());
        if (profile.getGold() < goldCost || profile.getBreakthroughStones() < stoneCost) {
            throw new IllegalStateException("Cần " + goldCost + " Vàng và " + stoneCost + " Đá Tiến Bậc để nâng cấp.");
        }

        profile.setGold(profile.getGold() - goldCost);
        profile.setBreakthroughStones(profile.getBreakthroughStones() - stoneCost);
        playerRepo.save(profile);

        inst.setLevel(inst.getLevel() + 1);
        inst = artifactRepo.save(inst);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_ARTIFACT_UNLOCK, 1);
        }
        return toDto(def, inst, profile);
    }

    public List<ArtifactDto> getArtifactDtos(PlayerProfile profile) {
        List<ArtifactInstance> owned = artifactRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<String, ArtifactInstance> byCode = new HashMap<>();
        owned.forEach(a -> byCode.put(a.getArtifactCode(), a));

        List<ArtifactDto> list = new ArrayList<>();
        for (ArtifactDefinition def : catalog.getAllArtifacts()) {
            list.add(toDto(def, byCode.get(def.code()), profile));
        }
        return list;
    }

    public CombatEngineService.ArtifactCombatSpec getEquippedCombatSpec(PlayerProfile profile) {
        String code = profile.getEquippedArtifactCode();
        if (code == null || code.isBlank()) {
            return null;
        }
        return artifactRepo.findByPlayerIdAndArtifactCode(profile.getId(), code)
                .map(inst -> {
                    ArtifactDefinition def = catalog.getArtifact(inst.getArtifactCode());
                    return new CombatEngineService.ArtifactCombatSpec(
                            def.code(), def.name(), def.colorHex(), inst.getLevel(), def
                    );
                })
                .orElse(null);
    }

    private ArtifactDto toDto(ArtifactDefinition def, ArtifactInstance inst, PlayerProfile profile) {
        boolean unlocked = inst != null;
        int lv = unlocked ? inst.getLevel() : 0;
        boolean equipped = unlocked && def.code().equals(profile.getEquippedArtifactCode());

        int effectiveLv = Math.max(1, lv);
        double scale = 1.0 + (effectiveLv - 1) * 0.08;
        String passiveDesc;
        if (def.passiveAtkPct() > 0) {
            passiveDesc = "Nội tại toàn đội: +" + Math.round(def.passiveAtkPct() * scale * 100) + "% Công";
        } else if (def.passiveHpPct() > 0) {
            passiveDesc = "Nội tại toàn đội: +" + Math.round(def.passiveHpPct() * scale * 100) + "% HP";
        } else {
            passiveDesc = "Nội tại toàn đội: +" + Math.round(def.passiveSpdFlat() * scale) + " Tốc độ";
        }

        return new ArtifactDto(
                def.code(),
                def.name(),
                def.title(),
                def.description(),
                def.colorHex(),
                unlocked,
                equipped,
                lv,
                MAX_ARTIFACT_LEVEL,
                passiveDesc,
                def.unlockGems(),
                unlocked && lv < MAX_ARTIFACT_LEVEL ? getUpgradeGoldCost(lv) : 0L,
                unlocked && lv < MAX_ARTIFACT_LEVEL ? getUpgradeStoneCost(lv) : 0L
        );
    }

    public long getUpgradeGoldCost(int currentLevel) {
        return 1000L * currentLevel;
    }

    public long getUpgradeStoneCost(int currentLevel) {
        return 30L * currentLevel;
    }
}
