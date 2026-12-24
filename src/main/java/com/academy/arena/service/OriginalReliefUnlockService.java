package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalMissionCatalog.MainTask;
import com.academy.arena.domain.catalog.OriginalSupportVehicleCatalog;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalSupportVehicleDtos.ReliefClaimDto;
import com.academy.arena.dto.OriginalSupportVehicleDtos.ReliefTaskDto;
import com.academy.arena.dto.OriginalSupportVehicleDtos.ReliefUnlockDto;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;
import java.util.Set;

/**
 * Mở khóa Viện Quân: đủ cấp 90 ({@code TAB_Source[114]}) thì hiện 4 nhiệm vụ {@code TAB_SupportTask} ({@code UIHelpTask}),
 * nhận thưởng cả 4 thì được xếp tướng thứ 6 ({@code MissionCache.isRelieferOpen}).
 */
@Service
public class OriginalReliefUnlockService {

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalSupportStateRepository stateRepo;
    private final OriginalSupportVehicleCatalog catalog;
    private final OriginalMissionService missions;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;

    public OriginalReliefUnlockService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo,
                                       OriginalSupportStateRepository stateRepo, OriginalSupportVehicleCatalog catalog,
                                       OriginalMissionService missions, OriginalDropService drops, OriginalRewardService rewards) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.missions = missions;
        this.drops = drops;
        this.rewards = rewards;
    }

    @Transactional
    public ReliefUnlockDto view() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        return view(p, stateRepo.findByPlayerId(p.getId()).orElse(null));
    }

    @Transactional
    public ReliefClaimDto claim(int taskId) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        MainTask task = catalog.reliefTasks().stream().filter(t -> t.id() == taskId).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không có nhiệm vụ Viện Quân #" + taskId + "."));
        if (p.getPlayerLevel() < catalog.reliefNeedLevel()) {
            throw new IllegalStateException("Cần cấp " + catalog.reliefNeedLevel() + " để mở nhiệm vụ Viện Quân.");
        }
        OriginalSupportState st = stateRepo.findByPlayerId(p.getId()).orElseGet(() -> OriginalSupportState.starter(p.getId()));
        Set<Integer> claimed = st.reliefTasksClaimed();
        if (st.isReliefUnlocked() || claimed.contains(taskId)) throw new IllegalStateException("Nhiệm vụ này đã nhận thưởng.");
        int[] progress = missions.taskProgress(p, List.of(task)).get(0);
        if (progress[0] < progress[1]) {
            throw new IllegalStateException("Chưa hoàn thành nhiệm vụ (" + progress[0] + "/" + progress[1] + ").");
        }
        var granted = rewards.grant(p, drops.roll(task.dropId(), new Random()));
        claimed.add(taskId);
        st.setReliefTasksClaimed(claimed);
        boolean opened = catalog.reliefTasks().stream().allMatch(t -> claimed.contains(t.id()));
        if (opened) st.unlockRelief();
        playerRepo.save(p);
        stateRepo.save(st);
        return new ReliefClaimDto(opened, granted.items(), view(p, st));
    }

    private ReliefUnlockDto view(PlayerProfile p, OriginalSupportState st) {
        boolean unlocked = st != null && st.isReliefUnlocked();
        int need = catalog.reliefNeedLevel();
        if (unlocked || p.getPlayerLevel() < need) return new ReliefUnlockDto(unlocked, need, p.getPlayerLevel(), List.of());
        Set<Integer> claimed = st == null ? Set.of() : st.reliefTasksClaimed();
        List<MainTask> tasks = catalog.reliefTasks();
        List<int[]> progress = missions.taskProgress(p, tasks);
        List<ReliefTaskDto> out = new ArrayList<>();
        for (int i = 0; i < tasks.size(); i++) {
            MainTask t = tasks.get(i);
            int have = progress.get(i)[0];
            int target = progress.get(i)[1];
            boolean done = claimed.contains(t.id());
            var reward = drops.preview(t.dropId()).get(0);
            out.add(new ReliefTaskDto(t.id(), t.type(), t.description(), Math.min(have, target), target, done, !done && have >= target,
                    reward.itemId(), reward.count()));
        }
        return new ReliefUnlockDto(false, need, p.getPlayerLevel(), out);
    }
}
