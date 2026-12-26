package com.academy.arena.service;

import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;

/**
 * Persists formations made exclusively from owned original APK hero instances.
 *
 * <p>Hỗ trợ nhiều loại đội hình chuẩn {@code lineup_pb.LINEUPTYPE} (I4):
 * loại {@code 1} ({@link OriginalLineupType#LEVEL}) lưu trên {@code formation_slots} + {@code PlayerProfile.formationPattern};
 * các loại chế độ khác lưu riêng ở {@code original_mode_lineups} để không ghi đè đội Ra Trận.
 */
@Service
public class OriginalHeroFormationService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepository;
    private final OriginalHeroInstanceRepository heroRepository;
    private final FormationSlotRepository slotRepository;
    private OriginalModeLineupRepository modeLineupRepository;
    private OriginalSupportStateRepository supportStateRepository;
    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;

    @Autowired(required = false)
    public void setSupportStateRepository(OriginalSupportStateRepository supportStateRepository) {
        this.supportStateRepository = supportStateRepository;
    }

    @Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

    public OriginalHeroFormationService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepository,
            OriginalHeroInstanceRepository heroRepository,
            FormationSlotRepository slotRepository) {
        this.bootstrapService = bootstrapService;
        this.playerRepository = playerRepository;
        this.heroRepository = heroRepository;
        this.slotRepository = slotRepository;
    }

    @Autowired(required = false)
    public void setModeLineupRepository(OriginalModeLineupRepository modeLineupRepository) {
        this.modeLineupRepository = modeLineupRepository;
    }

    @Transactional
    public FormationDto getFormation() {
        return getFormation(OriginalLineupType.LEVEL.getCode());
    }

    @Transactional
    public FormationDto getFormation(int lineupTypeCode) {
        OriginalLineupType type = OriginalLineupType.fromCode(lineupTypeCode);
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        if (type.isMainCampaign()) {
            return getOrInitializeMainFormation(player);
        }
        if (modeLineupRepository != null) {
            var savedOpt = modeLineupRepository.findByPlayerIdAndLineupType(player.getId(), type.getCode());
            if (savedOpt.isPresent()) {
                OriginalModeLineup saved = savedOpt.get();
                Set<Long> ownedIds = ownedInstanceIdSet(player.getId());
                if (hasAnyOwnedHero(saved, ownedIds)) {
                    return toModeDto(player, type, saved, ownedIds);
                }
            }
        }
        // QUY ƯỚC: khi người chơi chưa tùy chỉnh đội hình riêng cho chế độ này, hiển thị bản sao đội Ra Trận (loại 1)
        // với customized=false; khi lưu sẽ ghi riêng vào original_mode_lineups mà không đè loại 1.
        FormationDto main = getOrInitializeMainFormation(player);
        return new FormationDto(type.getCode(), type.getDisplayName(), false,
                main.pattern(), main.playerLevel(), main.slots(), main.reliefOriginalHeroInstanceId());
    }

    @Transactional
    public List<FormationDto> listAllFormations() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        List<FormationDto> list = new ArrayList<>();
        list.add(getOrInitializeMainFormation(player));
        if (modeLineupRepository != null) {
            Set<Long> ownedIds = ownedInstanceIdSet(player.getId());
            for (OriginalModeLineup saved : modeLineupRepository.findByPlayerIdOrderByLineupTypeAsc(player.getId())) {
                if (saved.getLineupType() == OriginalLineupType.LEVEL.getCode()) continue;
                try {
                    OriginalLineupType type = OriginalLineupType.fromCode(saved.getLineupType());
                    if (hasAnyOwnedHero(saved, ownedIds)) {
                        list.add(toModeDto(player, type, saved, ownedIds));
                    }
                } catch (IllegalArgumentException ignored) {
                    // Bỏ qua loại đội hình không hợp lệ nếu có dữ liệu cũ
                }
            }
        }
        return List.copyOf(list);
    }

    @Transactional
    public FormationDto updateFormation(OriginalHeroFormationUpdateRequest request) {
        return updateFormation(OriginalLineupType.LEVEL.getCode(), request);
    }

    @Transactional
    public FormationDto updateFormation(int lineupTypeCode, OriginalHeroFormationUpdateRequest request) {
        OriginalLineupType type = OriginalLineupType.fromCode(lineupTypeCode);
        if (request == null || request.pattern() == null || request.slots() == null) {
            throw new IllegalArgumentException("Dữ liệu đội hình tướng gốc không hợp lệ.");
        }

        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        if (!request.pattern().isOriginalApkArrangement()) {
            throw new IllegalArgumentException("Chỉ chấp nhận 6 trận pháp trong TAB_Arrangment của APK gốc.");
        }
        if (player.getPlayerLevel() < request.pattern().getRequiredPlayerLevel()) {
            throw new IllegalStateException("Trận pháp " + request.pattern().getDisplayName()
                    + " mở ở cấp " + request.pattern().getRequiredPlayerLevel() + ".");
        }

        Set<Long> ownedInstanceIds = ownedInstanceIdSet(player.getId());

        Map<Integer, Long> assignedBySlot = new HashMap<>();
        Set<Integer> seenSlots = new HashSet<>();
        Set<Long> usedInstances = new HashSet<>();
        for (OriginalHeroFormationUpdateRequest.SlotAssignment assignment : request.slots()) {
            if (assignment == null) {
                throw new IllegalArgumentException("Vị trí đội hình không hợp lệ.");
            }
            int slotIndex = assignment.slotIndex();
            if (slotIndex < 0 || slotIndex >= FormationPattern.MAX_TEAM_SIZE) {
                throw new IllegalArgumentException("Vị trí ô đội hình không hợp lệ: " + slotIndex);
            }
            if (!seenSlots.add(slotIndex)) {
                throw new IllegalArgumentException("Không thể gán trùng vị trí ô đội hình: " + slotIndex);
            }

            Long instanceId = assignment.originalHeroInstanceId();
            if (instanceId != null) {
                if (!ownedInstanceIds.contains(instanceId)) {
                    throw new IllegalArgumentException(
                            "Tướng gốc instance #" + instanceId + " không thuộc sở hữu của bạn.");
                }
                if (!usedInstances.add(instanceId)) {
                    throw new IllegalArgumentException("Không thể xếp trùng cùng một tướng gốc vào nhiều ô.");
                }
            }
            assignedBySlot.put(slotIndex, instanceId);
        }

        Long reliefId = request.reliefOriginalHeroInstanceId();
        if (reliefId != null) {
            if (supportStateRepository != null && !supportStateRepository.findByPlayerId(player.getId())
                    .map(OriginalSupportState::isReliefUnlocked).orElse(false)) {
                throw new IllegalStateException(OriginalSupportVehicleService.RELIEF_LOCKED);
            }
            if (!ownedInstanceIds.contains(reliefId)) {
                throw new IllegalArgumentException(
                        "Tướng Viện Quân instance #" + reliefId + " không thuộc sở hữu của bạn.");
            }
            if (usedInstances.contains(reliefId)) {
                throw new IllegalArgumentException("Không thể xếp trùng tướng Viện Quân với 5 tướng ra trận.");
            }
            // UILine.lua haveSameConfig: Viện Quân không được cùng tướng gốc với người đã ra trận
            Map<Long, Long> heroIdByInstance = new HashMap<>();
            for (OriginalHeroInstance hero : heroRepository.findByPlayerIdOrderByIdAsc(player.getId())) {
                heroIdByInstance.put(hero.getId(), hero.getOriginalHeroId());
            }
            Long reliefHeroId = heroIdByInstance.get(reliefId);
            if (usedInstances.stream().anyMatch(id -> Objects.equals(heroIdByInstance.get(id), reliefHeroId))) {
                throw new IllegalArgumentException("Tướng Viện Quân trùng với một tướng đang ra trận.");
            }
        }

        if (usedInstances.isEmpty()) {
            throw new IllegalStateException("Đội hình phải có ít nhất 1 tướng gốc ra trận.");
        }
        Set<Long> conflictCheckSet = new HashSet<>(usedInstances);
        if (reliefId != null) conflictCheckSet.add(reliefId);
        // TAB_Arrang.IsResonance = 1: Tháp Phe, Edo Tensei... cho cả chuỗi kế thừa ra trận chung
        if (resonanceServiceProvider != null && !com.academy.arena.domain.catalog.OriginalResonanceCatalog.lineupAllowsChain(type.getCode())) {
            ResonanceService rs = resonanceServiceProvider.getIfAvailable();
            String conflict = rs != null ? rs.findInheritLineupConflict(player.getId(), conflictCheckSet) : null;
            if (conflict != null) {
                throw new org.springframework.web.server.ResponseStatusException(
                        org.springframework.http.HttpStatus.CONFLICT, conflict);
            }
        }

        if (type.isMainCampaign()) {
            player.setFormationPattern(request.pattern());
            playerRepository.save(player);

            Map<Integer, FormationSlot> existingByIndex = new HashMap<>();
            for (FormationSlot slot : slotRepository.findByPlayerIdOrderBySlotIndexAsc(player.getId())) {
                existingByIndex.put(slot.getSlotIndex(), slot);
            }

            List<FormationSlot> updated = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
            for (int slotIndex = 0; slotIndex < FormationPattern.MAX_TEAM_SIZE; slotIndex++) {
                FormationSlot slot = existingByIndex.get(slotIndex);
                if (slot == null) {
                    slot = new FormationSlot();
                    slot.setPlayerId(player.getId());
                    slot.setSlotIndex(slotIndex);
                }
                slot.setHeroInstanceId(null);
                slot.setOriginalHeroInstanceId(assignedBySlot.get(slotIndex));
                updated.add(slotRepository.save(slot));
            }
            if (supportStateRepository != null) {
                OriginalSupportState st = supportStateRepository.findByPlayerId(player.getId())
                        .orElseGet(() -> {
                            OriginalSupportState created = new OriginalSupportState(player.getId());
                            created.setHeartensJson("{\"101\":{\"lv\":1,\"exp\":0,\"sealCount\":0,\"skillLv\":1,\"refineLv\":0}}");
                            created.setEquipsJson("{\"1\":0,\"2\":0,\"3\":0,\"4\":0}");
                            created.setDeployedHeartenId(101);
                            created.setFreeCount(5);
                            created.setLastFreeRegenAt(Instant.now());
                            return created;
                        });
                st.setReliefOriginalHeroInstanceId(reliefId);
                supportStateRepository.save(st);
            }
            return toMainDto(player, updated, reliefId);
        }

        if (modeLineupRepository == null) {
            throw new IllegalStateException("Chưa cấu hình kho lưu đội hình theo chế độ.");
        }
        OriginalModeLineup lineup = modeLineupRepository
                .findByPlayerIdAndLineupType(player.getId(), type.getCode())
                .orElseGet(() -> {
                    OriginalModeLineup created = new OriginalModeLineup();
                    created.setPlayerId(player.getId());
                    created.setLineupType(type.getCode());
                    return created;
                });
        lineup.setFormationPattern(request.pattern());
        for (int slotIndex = 0; slotIndex < FormationPattern.MAX_TEAM_SIZE; slotIndex++) {
            lineup.setSlotInstanceId(slotIndex, assignedBySlot.get(slotIndex));
        }
        lineup.setReliefInstanceId(reliefId);
        lineup.setUpdatedAt(Instant.now());
        OriginalModeLineup saved = modeLineupRepository.save(lineup);
        return toModeDto(player, type, saved, ownedInstanceIds);
    }

    /**
     * QUY ƯỚC (F02): Khi tài khoản mới nhận tướng hướng dẫn (12516 Angewomon), tự xếp vào ô giữa (slot 2)
     * của đội Ra Trận (loại 1) nếu đội hình hiện đang trống hoàn toàn.
     */
    @Transactional
    public void ensureHeroDeployedIfEmpty(long playerId, long instanceId) {
        List<FormationSlot> slots = slotRepository.findByPlayerIdOrderBySlotIndexAsc(playerId);
        boolean hasAny = slots.stream().anyMatch(slot -> slot.getOriginalHeroInstanceId() != null);
        if (hasAny) {
            return;
        }
        Map<Integer, FormationSlot> existingByIndex = new HashMap<>();
        for (FormationSlot slot : slots) {
            existingByIndex.put(slot.getSlotIndex(), slot);
        }
        for (int index = 0; index < FormationPattern.MAX_TEAM_SIZE; index++) {
            FormationSlot slot = existingByIndex.get(index);
            if (slot == null) {
                slot = new FormationSlot();
                slot.setPlayerId(playerId);
                slot.setSlotIndex(index);
            }
            slot.setHeroInstanceId(null);
            slot.setOriginalHeroInstanceId(index == 2 ? instanceId : null);
            slotRepository.save(slot);
        }
        playerRepository.findById(playerId).ifPresent(player -> {
            if (player.getFormationPattern() == null || !player.getFormationPattern().isOriginalApkArrangement()) {
                player.setFormationPattern(FormationPattern.APK_RING_WIND);
                playerRepository.save(player);
            }
        });
    }

    /**
     * Tích hợp I13: khi tướng bị tiêu hao / điều trả / xuyên không, gỡ khỏi cả đội Ra Trận (loại 1)
     * lẫn mọi đội hình chế độ trong {@code original_mode_lineups}.
     */
    @Transactional
    public void unloadHeroFromAllLineups(long playerId, long instanceId) {
        for (FormationSlot slot : slotRepository.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (Objects.equals(slot.getOriginalHeroInstanceId(), instanceId)) {
                slot.setOriginalHeroInstanceId(null);
                slotRepository.save(slot);
            }
        }
        if (supportStateRepository != null) {
            supportStateRepository.findByPlayerId(playerId).ifPresent(st -> {
                if (Objects.equals(st.getReliefOriginalHeroInstanceId(), instanceId)) {
                    st.setReliefOriginalHeroInstanceId(null);
                    supportStateRepository.save(st);
                }
            });
        }
        if (modeLineupRepository != null) {
            for (OriginalModeLineup lineup : modeLineupRepository.findByPlayerIdOrderByLineupTypeAsc(playerId)) {
                if (lineup.clearHeroInstance(instanceId)) {
                    lineup.setUpdatedAt(Instant.now());
                    modeLineupRepository.save(lineup);
                }
            }
        }
    }

    private FormationDto getOrInitializeMainFormation(PlayerProfile player) {
        List<FormationSlot> slots = slotRepository.findByPlayerIdOrderBySlotIndexAsc(player.getId());
        boolean hasOriginalHero = slots.stream().anyMatch(slot -> slot.getOriginalHeroInstanceId() != null);
        if (!hasOriginalHero) {
            List<OriginalHeroInstance> ownedHeroes =
                    heroRepository.findByPlayerIdOrderByIdAsc(player.getId());
            if (!ownedHeroes.isEmpty()) {
                // QUY ƯỚC dự án: tự đưa tướng hướng dẫn vào vị trí giữa của đội hình 5 ô.
                OriginalHeroInstance defaultHero = ownedHeroes.stream()
                        .filter(hero -> hero.getOriginalHeroId() == 12516L)
                        .findFirst()
                        .orElse(ownedHeroes.getFirst());
                Map<Integer, FormationSlot> existingByIndex = new HashMap<>();
                for (FormationSlot slot : slots) existingByIndex.put(slot.getSlotIndex(), slot);
                List<FormationSlot> initialized = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
                for (int index = 0; index < FormationPattern.MAX_TEAM_SIZE; index++) {
                    FormationSlot slot = existingByIndex.get(index);
                    if (slot == null) {
                        slot = new FormationSlot();
                        slot.setPlayerId(player.getId());
                        slot.setSlotIndex(index);
                    }
                    slot.setHeroInstanceId(null);
                    slot.setOriginalHeroInstanceId(index == 2 ? defaultHero.getId() : null);
                    initialized.add(slotRepository.save(slot));
                }
                slots = initialized;
                hasOriginalHero = true;
            }
        } else if (slots.stream().anyMatch(slot -> slot.getHeroInstanceId() != null)) {
            // Dọn tham chiếu prototype còn sót trên các slot đã chuyển sang tướng gốc.
            for (FormationSlot slot : slots) {
                if (slot.getHeroInstanceId() != null) {
                    slot.setHeroInstanceId(null);
                    slotRepository.save(slot);
                }
            }
        }
        if (hasOriginalHero && (player.getFormationPattern() == null
                || !player.getFormationPattern().isOriginalApkArrangement())) {
            player.setFormationPattern(FormationPattern.APK_RING_WIND);
            playerRepository.save(player);
        }
        return toMainDto(player, slots);
    }

    private Set<Long> ownedInstanceIdSet(long playerId) {
        Set<Long> ownedIds = new HashSet<>();
        for (OriginalHeroInstance hero : heroRepository.findByPlayerIdOrderByIdAsc(playerId)) {
            ownedIds.add(hero.getId());
        }
        return ownedIds;
    }

    private static boolean hasAnyOwnedHero(OriginalModeLineup lineup, Set<Long> ownedIds) {
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            Long id = lineup.getSlotInstanceId(i);
            if (id != null && ownedIds.contains(id)) {
                return true;
            }
        }
        return false;
    }

    private FormationDto toMainDto(PlayerProfile player, List<FormationSlot> slots) {
        Long reliefId = null;
        if (supportStateRepository != null) {
            reliefId = supportStateRepository.findByPlayerId(player.getId())
                    .map(OriginalSupportState::getReliefOriginalHeroInstanceId)
                    .orElse(null);
        }
        if (reliefId != null && !ownedInstanceIdSet(player.getId()).contains(reliefId)) {
            reliefId = null;
        }
        return toMainDto(player, slots, reliefId);
    }

    private FormationDto toMainDto(PlayerProfile player, List<FormationSlot> slots, Long reliefId) {
        FormationPattern pattern = player.getFormationPattern();
        if (pattern == null || !pattern.isOriginalApkArrangement()) {
            pattern = FormationPattern.APK_RING_WIND;
        }
        Map<Integer, Long> instanceBySlot = new HashMap<>();
        for (FormationSlot slot : slots) {
            if (slot.getSlotIndex() >= 0 && slot.getSlotIndex() < FormationPattern.MAX_TEAM_SIZE) {
                instanceBySlot.put(slot.getSlotIndex(), slot.getOriginalHeroInstanceId());
            }
        }
        List<SlotDto> result = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        for (int index = 0; index < FormationPattern.MAX_TEAM_SIZE; index++) {
            result.add(new SlotDto(index, pattern.getGridCellForSlot(index),
                    instanceBySlot.get(index)));
        }
        return new FormationDto(
                OriginalLineupType.LEVEL.getCode(),
                OriginalLineupType.LEVEL.getDisplayName(),
                true,
                pattern,
                player.getPlayerLevel(),
                List.copyOf(result),
                reliefId
        );
    }

    private FormationDto toModeDto(PlayerProfile player, OriginalLineupType type,
                                   OriginalModeLineup lineup, Set<Long> ownedIds) {
        FormationPattern pattern = lineup.getFormationPattern();
        if (pattern == null || !pattern.isOriginalApkArrangement()) {
            pattern = FormationPattern.APK_RING_WIND;
        }
        List<SlotDto> result = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        for (int index = 0; index < FormationPattern.MAX_TEAM_SIZE; index++) {
            Long id = lineup.getSlotInstanceId(index);
            if (id != null && !ownedIds.contains(id)) {
                id = null;
            }
            result.add(new SlotDto(index, pattern.getGridCellForSlot(index), id));
        }
        Long reliefId = lineup.getReliefInstanceId();
        if (reliefId != null && !ownedIds.contains(reliefId)) {
            reliefId = null;
        }
        return new FormationDto(
                type.getCode(),
                type.getDisplayName(),
                true,
                pattern,
                player.getPlayerLevel(),
                List.copyOf(result),
                reliefId
        );
    }

    public record FormationDto(
            int lineupType,
            String lineupTypeName,
            boolean customized,
            FormationPattern pattern,
            int playerLevel,
            List<SlotDto> slots,
            Long reliefOriginalHeroInstanceId
    ) {
        public FormationDto(int lineupType, String lineupTypeName, boolean customized,
                            FormationPattern pattern, int playerLevel, List<SlotDto> slots) {
            this(lineupType, lineupTypeName, customized, pattern, playerLevel, slots, null);
        }

        public FormationDto(FormationPattern pattern, int playerLevel, List<SlotDto> slots) {
            this(OriginalLineupType.LEVEL.getCode(), OriginalLineupType.LEVEL.getDisplayName(),
                    true, pattern, playerLevel, slots, null);
        }
    }

    public record SlotDto(int slotIndex, int gridCell, Long originalHeroInstanceId) { }
}
