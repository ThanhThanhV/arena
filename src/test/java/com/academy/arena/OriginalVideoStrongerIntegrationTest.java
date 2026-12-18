package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalVideoStrongerCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerOverviewDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoActionDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoFeedDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoReplayDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.WorldLevelDto;
import com.academy.arena.service.OriginalCampaignService;
import com.academy.arena.service.OriginalHeroSummonService;
import com.academy.arena.service.OriginalStrongerService;
import com.academy.arena.service.OriginalVideoService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Kiểm thử tích hợp G7 (UIVideo / TAB_ReVideo) & G8 (UIStronger / UIStrongerRefer / UIWorldLv).
 */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalVideoStrongerIntegrationTest {

    @Autowired private OriginalVideoStrongerCatalog catalog;
    @Autowired private OriginalVideoService videoService;
    @Autowired private OriginalStrongerService strongerService;
    @Autowired private OriginalCampaignService campaignService;
    @Autowired private OriginalHeroSummonService summonService;
    @Autowired private PlayerBootstrapService bootstrapService;

    @Test
    void catalogLoadsAuthenticApkTablesForVideoStrongerAndWorldLv() {
        assertThat(catalog.getReVideoConfig().dailyPraiseLimit()).isEqualTo(3);
        assertThat(catalog.getReVideoConfig().praiseGoldReward()).isEqualTo(3000);
        assertThat(catalog.getReVideoConfig().maxPersonalRecords()).isEqualTo(20);
        assertThat(catalog.getReVideoConfig().maxCollectRecords()).isEqualTo(20);

        assertThat(catalog.getWorldLevelDaysCount()).isEqualTo(276);
        assertThat(catalog.getWorldLevelForDay(1)).isEqualTo(21);

        assertThat(catalog.getCategories()).hasSize(8);
        assertThat(catalog.getStrongerHeroes()).hasSize(9);
        assertThat(catalog.getRecommendLineups()).hasSize(8);
        assertThat(catalog.getStrongerItems()).hasSize(9);
        assertThat(catalog.getStrongerFaqs()).hasSize(8);
    }

    @Test
    void campaignBattleAutoRecordsReplayAndSupportsLikeCollectAndStrongerEvaluation() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        summonService.summon(SummonBanner.NORMAL, 1);

        // Chạy ải 1 → tự động lưu bản phát lại vào original_battle_videos
        campaignService.challenge(1);

        VideoFeedDto personal = videoService.getPersonalRecords();
        assertThat(personal.videos()).isNotEmpty();
        Long videoId = personal.videos().get(0).id();

        // Xem phát lại trận
        VideoReplayDto replay = videoService.watchReplay(videoId);
        assertThat(replay.video().viewsCount()).isGreaterThanOrEqualTo(1);
        assertThat(replay.report()).isNotNull();
        assertThat(replay.report().initialUnits()).isNotEmpty();

        // Thích lần 1 → nhận đúng +3.000 Vàng từ TAB_ReVideo
        long goldBefore = bootstrapService.getOrCreateDefaultPlayer().getGold();
        VideoActionDto liked = videoService.likeVideo(videoId);
        assertThat(liked.goldRewarded()).isEqualTo(3000L);
        assertThat(liked.dailyPraiseUsed()).isEqualTo(1);
        assertThat(liked.video().praisedByMe()).isTrue();
        assertThat(bootstrapService.getOrCreateDefaultPlayer().getGold()).isEqualTo(goldBefore + 3000L);

        // Không được thích trùng cùng 1 video
        assertThatThrownBy(() -> videoService.likeVideo(videoId))
                .isInstanceOf(IllegalStateException.class);

        // Lưu & bỏ lưu Bộ sưu tập
        VideoActionDto collected = videoService.toggleCollect(videoId);
        assertThat(collected.video().collectedByMe()).isTrue();
        assertThat(videoService.getCollected().videos()).extracting(v -> v.id()).contains(videoId);

        VideoActionDto uncollected = videoService.toggleCollect(videoId);
        assertThat(uncollected.video().collectedByMe()).isFalse();

        // Chia sẻ video lên Kênh Thế Giới → tăng sharesCount
        VideoActionDto shared = videoService.shareVideo(videoId, "WORLD");
        assertThat(shared.video().sharesCount()).isGreaterThanOrEqualTo(1);
        assertThat(shared.message()).contains("Kênh Thế Giới");

        // G8 Mạnh Hơn & Cấp Thế Giới
        StrongerOverviewDto stronger = strongerService.getOverview();
        assertThat(stronger.heroScores()).isNotEmpty();
        assertThat(stronger.heroScores().get(0).heroName()).doesNotStartWith("Anh Hùng #");
        assertThat(stronger.heroScores().get(0).categories()).hasSize(8);
        assertThat(stronger.recommendedTeams()).hasSize(9);
        assertThat(stronger.recommendedTeams().get(0).members().get(0).name()).doesNotStartWith("Anh Hùng #");
        assertThat(stronger.recommendLineups()).hasSize(8);
        assertThat(stronger.resourceGuides()).hasSize(9);
        assertThat(stronger.faqs()).hasSize(8);

        WorldLevelDto wl = strongerService.getWorldLevel();
        assertThat(wl.worldLevel()).isGreaterThanOrEqualTo(21);
        assertThat(wl.rules()).isNotEmpty();
    }
}
