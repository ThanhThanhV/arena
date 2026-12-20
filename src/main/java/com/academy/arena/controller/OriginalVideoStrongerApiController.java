package com.academy.arena.controller;

import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerOverviewDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoActionDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoFeedDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoReplayDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoShareRequest;
import com.academy.arena.dto.OriginalVideoStrongerDtos.WorldLevelDto;
import com.academy.arena.service.OriginalStrongerService;
import com.academy.arena.service.OriginalVideoService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * REST API cho G7 (UIVideo / UIVideoRecords / UIVideoCollect) & G8 (UIStronger / UIStrongerRefer / UIWorldLv).
 */
@RestController
@RequestMapping("/api/original")
public class OriginalVideoStrongerApiController {

    private final OriginalVideoService videoService;
    private final OriginalStrongerService strongerService;

    public OriginalVideoStrongerApiController(OriginalVideoService videoService,
                                              OriginalStrongerService strongerService) {
        this.videoService = videoService;
        this.strongerService = strongerService;
    }

    @GetMapping("/videos")
    public VideoFeedDto getVideoFeed(@RequestParam(name = "tab", defaultValue = "ALL") String tab,
                                     @RequestParam(name = "nearLevel", defaultValue = "false") boolean nearLevel) {
        return videoService.getFeed(tab, nearLevel);
    }

    @GetMapping("/videos/personal")
    public VideoFeedDto getPersonalVideos() {
        return videoService.getPersonalRecords();
    }

    @GetMapping("/videos/collected")
    public VideoFeedDto getCollectedVideos() {
        return videoService.getCollected();
    }

    @GetMapping("/videos/{videoId}/replay")
    public VideoReplayDto watchVideoReplay(@PathVariable Long videoId) {
        return videoService.watchReplay(videoId);
    }

    @PostMapping("/videos/{videoId}/like")
    public VideoActionDto likeVideo(@PathVariable Long videoId) {
        return videoService.likeVideo(videoId);
    }

    @PostMapping("/videos/{videoId}/collect")
    public VideoActionDto toggleCollectVideo(@PathVariable Long videoId) {
        return videoService.toggleCollect(videoId);
    }

    @PostMapping("/videos/{videoId}/share")
    public VideoActionDto shareVideo(@PathVariable Long videoId,
                                     @RequestParam(name = "channel", required = false) String channelParam,
                                     @RequestBody(required = false) VideoShareRequest body) {
        String channel = (body != null && body.channel() != null && !body.channel().isBlank())
                ? body.channel()
                : channelParam;
        return videoService.shareVideo(videoId, channel);
    }

    @GetMapping("/stronger")
    public StrongerOverviewDto getStrongerOverview() {
        return strongerService.getOverview();
    }

    @GetMapping("/world-level")
    public WorldLevelDto getWorldLevel() {
        return strongerService.getWorldLevel();
    }
}
