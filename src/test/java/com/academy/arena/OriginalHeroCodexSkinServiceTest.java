package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexClaimResultDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexOverviewDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalHeroSkinsDto;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.OriginalHeroCodexSkinService;
import com.academy.arena.service.OriginalHeroFormationService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@Transactional
class OriginalHeroCodexSkinServiceTest {

    @Autowired
    private OriginalHeroCodexSkinService codexSkinService;

    @Autowired
    private OriginalHeroFormationService formationService;

    @Autowired
    private CombatTeamBuilderService teamBuilder;

    @Autowired
    private PlayerBootstrapService bootstrapService;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private OriginalHeroInstanceRepository instanceRepo;

    private PlayerProfile player;

    @BeforeEach
    void setup() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        instanceRepo.deleteByPlayerId(player.getId());
        player.setGems(2_000L);
        player.setOriginalCodexClaimedIds(null);
        player.setOriginalOwnedModelIds(null);
        playerRepo.saveAndFlush(player);
    }

    @Test
    void codexTracks95PlayableHeroesAndAwardsGemsOncePerOwnedHero() {
        OriginalCodexOverviewDto initial = codexSkinService.getCodex();
        assertThat(initial.totalPlayable()).isEqualTo(97);
        assertThat(initial.unlockedCount()).isEqualTo(0);

        assertThatThrownBy(() -> codexSkinService.claimCodex(41514L))
                .isInstanceOf(IllegalStateException.class);

        OriginalHeroInstance tohka = new OriginalHeroInstance();
        tohka.setPlayerId(player.getId());
        tohka.setOriginalHeroId(41514L);
        tohka.setLevel(1);
        tohka.setBreakthrough(0);
        tohka.setStars(5);
        tohka.setShards(0);
        instanceRepo.saveAndFlush(tohka);

        OriginalCodexOverviewDto unlocked = codexSkinService.getCodex();
        assertThat(unlocked.unlockedCount()).isEqualTo(1);
        assertThat(unlocked.claimableGems()).isEqualTo(50L);
        var tohkaEntry = unlocked.entries().stream()
                .filter(e -> e.originalHeroId() == 41514L)
                .findFirst().orElseThrow();
        assertThat(tohkaEntry.sex()).isEqualTo("Nữ");
        assertThat(tohkaEntry.weapon()).isEqualTo("Sandalphon");
        assertThat(tohkaEntry.born()).isEqualTo("Tengu");
        assertThat(tohkaEntry.biography()).contains("Tinh Linh Kiếm");

        OriginalCodexClaimResultDto claim = codexSkinService.claimCodex(41514L);
        assertThat(claim.gemsAwarded()).isEqualTo(50L);
        assertThat(claim.totalGems()).isEqualTo(2_050L);

        assertThatThrownBy(() -> codexSkinService.claimCodex(41514L))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void skinUnlockEquipPersistsModelIdAndPropagatesToCanonicalBattleTeam() {
        OriginalHeroInstance mikasa = new OriginalHeroInstance();
        mikasa.setPlayerId(player.getId());
        mikasa.setOriginalHeroId(11512L); // Có skin mặc định 115121 và skin 115121_1
        mikasa.setLevel(1);
        mikasa.setBreakthrough(0);
        mikasa.setStars(5);
        mikasa.setShards(0);
        mikasa = instanceRepo.saveAndFlush(mikasa);

        OriginalHeroSkinsDto before = codexSkinService.getSkins(mikasa.getId());
        assertThat(before.defaultModelId()).isEqualTo("115121");
        assertThat(before.equippedModelId()).isEqualTo("115121");
        assertThat(before.skins()).hasSize(2);

        long instanceId = mikasa.getId();
        assertThatThrownBy(() -> codexSkinService.equipSkin(instanceId, "115121_1"))
                .isInstanceOf(IllegalStateException.class);

        OriginalHeroSkinsDto unlocked = codexSkinService.unlockSkin(instanceId, "115121_1");
        assertThat(unlocked.playerGems()).isEqualTo(1_500L);

        OriginalHeroSkinsDto equipped = codexSkinService.equipSkin(instanceId, "115121_1");
        assertThat(equipped.equippedModelId()).isEqualTo("115121_1");

        formationService.updateFormation(new OriginalHeroFormationUpdateRequest(
                FormationPattern.APK_RING_WIND,
                List.of(new OriginalHeroFormationUpdateRequest.SlotAssignment(0, instanceId))
        ));
        var team = teamBuilder.buildActiveFormationTeam(player);
        assertThat(team.units()).hasSize(1);
        assertThat(team.units().get(0).toSnapshot().assetKey()).isEqualTo("sanim_115121_1");
    }
}
