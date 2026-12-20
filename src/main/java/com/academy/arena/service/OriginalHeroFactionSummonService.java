package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.CrystalSpec;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.ExchangeCandidate;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.ExchangeGroup;
import com.academy.arena.domain.catalog.OriginalFactionSummonCatalog.ShopEntry;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.CrystalHeroPreviewDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.CrystalOptionDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionShopEntryDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonResultDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonStateDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.PendingTransmuteDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.TransmutableHeroDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ canonical (97 tướng gốc) bám bảng APK:
 * TAB_ProphetCrystal, TAB_ProphetExchange, TAB_ActivityHeroExchange.
 */
@Service
public class OriginalHeroFactionSummonService {

    public static final int CARDS_PER_SUMMON = 10;
    /** Chuẩn TAB_Drop[5011..5042] DropGroupID=2: mỗi lượt Triệu Hồi Hệ chắc chắn nhận kèm 30 Lệnh Xuyên Không (1009). */
    public static final int ORDERS_PER_SUMMON = 30;

    private static final String[] CRYSTAL_NAMES = {
            "",
            "Hệ Khoa Học",
            "Hệ Ma Pháp",
            "Hệ Chiến Đấu",
            "Hệ Thần Minh & Ác Ma"
    };

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository instanceRepo;
    private final FormationSlotRepository slotRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalFactionSummonCatalog factionCatalog;
    private final QuestService questService;
    private final ObjectMapper mapper = new ObjectMapper();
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

    private OriginalSummonStorageService storageService;

    @Autowired(required = false)
    public void setStorageService(OriginalSummonStorageService storageService) {
        this.storageService = storageService;
    }

    public OriginalHeroFactionSummonService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository instanceRepo,
            FormationSlotRepository slotRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalFactionSummonCatalog factionCatalog,
            QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.instanceRepo = instanceRepo;
        this.slotRepo = slotRepo;
        this.heroCatalog = heroCatalog;
        this.factionCatalog = factionCatalog;
        this.questService = questService;
    }

    @Transactional
    public OriginalFactionSummonStateDto getState() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        return toState(profile);
    }

    @Transactional
    public OriginalFactionSummonResultDto summon(int crystalId, int count) {
        return summon(crystalId, count, false);
    }

    /** toShards = chế độ "Lưu kho" (xem {@link OriginalSummonStorageService}). */
    @Transactional
    public OriginalFactionSummonResultDto summon(int crystalId, int count, boolean toShards) {
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ triệu hồi x1 hoặc x10.");
        }
        CrystalSpec crystal = factionCatalog.getCrystal(crystalId);
        boolean shards = toShards && storageService != null;

        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        long currentCount = instanceRepo.countByPlayerId(p.getId());
        if (!shards && currentCount + count > OriginalHeroSummonService.MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho tướng gốc đã đầy (" + currentCount + "/" + OriginalHeroSummonService.MAX_HERO_SLOTS + ").");
        }
        int cost = crystal.costCount() * count;
        if (p.getMagicCrystals() < cost) {
            throw new IllegalStateException("Không đủ Bảo Thạch Ma Lực (cần " + cost + ", có " + p.getMagicCrystals() + ").");
        }
        p.setMagicCrystals(p.getMagicCrystals() - cost);
        p.setHeroCards(p.getHeroCards() + CARDS_PER_SUMMON * count);
        p.setTransmuteOrders(p.getTransmuteOrders() + ORDERS_PER_SUMMON * count);

        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }

        Map<Integer, Integer> pityMap = readPityMap(p.getFactionPityJson());
        int pity = Math.max(0, pityMap.getOrDefault(crystal.id(), 0));
        int ensurePulls = Math.max(1, crystal.ensurePulls());

        ThreadLocalRandom rng = ThreadLocalRandom.current();
        double fiveStarRate = crystal.id() == 4 ? 0.07 : 0.15;
        List<OriginalSummonPullDto> pulls = new ArrayList<>(count);

        for (int i = 0; i < count; i++) {
            pity++;
            boolean forceFive = pity >= ensurePulls;
            boolean isFive = forceFive || rng.nextDouble() < fiveStarRate;
            List<Long> pool = isFive ? crystal.fiveStarHeroIds() : crystal.fourStarHeroIds();
            long heroId = pool.get(rng.nextInt(pool.size()));
            if (isFive) {
                pity = 0;
            }
            long dropId = forceFive ? crystal.ensureDropId() : crystal.dropId();
            pulls.add(createAndMap(p.getId(), heroId, dropId, ownedBefore, forceFive));
        }

        if (shards) pulls = new ArrayList<>(storageService.storeAsShards(p.getId(), pulls));

        pityMap.put(crystal.id(), pity);
        p.setFactionPityJson(writePityMap(pityMap));
        playerRepo.save(p);
        syncFactionCurrencies(p);
        questService.recordSummon(p.getId(), count);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_FACTION_SUMMON, count);
        }

        String title = crystal.id() >= 1 && crystal.id() < CRYSTAL_NAMES.length
                ? CRYSTAL_NAMES[crystal.id()]
                : "Hệ #" + crystal.id();
        return new OriginalFactionSummonResultDto(
                "Triệu hồi " + title + " ×" + count + " (+" + (CARDS_PER_SUMMON * count)
                        + " Thẻ Anh Hùng, +" + (ORDERS_PER_SUMMON * count) + " Lệnh Xuyên Không)",
                pulls,
                toState(p)
        );
    }

    @Transactional
    public OriginalFactionSummonResultDto transmute(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance inst = instanceRepo.findByIdAndPlayerId(instanceId, p.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể tướng gốc."));
        if (inst.isLocked()) {
            throw new IllegalStateException("Anh hùng đã bị khóa, vui lòng mở khóa trước khi chuyển đổi.");
        }

        boolean deployed = slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                .anyMatch(s -> Objects.equals(s.getOriginalHeroInstanceId(), inst.getId()));
        if (deployed) {
            throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi chuyển đổi.");
        }

        JsonNode currentHero = heroCatalog.getHero(inst.getOriginalHeroId());
        int race = currentHero.path("race").asInt();
        int star = inst.getStars();
        if (star < 4 || star > 5) {
            throw new IllegalStateException("Chỉ hỗ trợ Chuyển Đổi Anh Hùng 4★ hoặc 5★ hệ Khoa Học / Ma Pháp / Chiến Đấu.");
        }
        ExchangeGroup group = factionCatalog.findExchangeGroup(race, star);
        if (group == null) {
            throw new IllegalStateException("Hệ hoặc phẩm sao này không hỗ trợ Chuyển Đổi theo bảng APK.");
        }
        List<ExchangeCandidate> others = group.candidates().stream()
                .filter(c -> c.originalHeroId() != inst.getOriginalHeroId())
                .toList();
        if (others.isEmpty()) {
            throw new IllegalStateException("Không còn tướng khác cùng hệ/sao để chuyển đổi.");
        }

        if (p.getTransmuteOrders() < group.costCount()) {
            throw new IllegalStateException("Không đủ Lệnh Xuyên Không (cần " + group.costCount() + ", có " + p.getTransmuteOrders() + ").");
        }
        p.setTransmuteOrders(p.getTransmuteOrders() - group.costCount());

        int totalWeight = others.stream().mapToInt(ExchangeCandidate::weight).sum();
        int roll = ThreadLocalRandom.current().nextInt(totalWeight);
        int acc = 0;
        long nextHeroId = others.get(others.size() - 1).originalHeroId();
        for (ExchangeCandidate c : others) {
            acc += c.weight();
            if (roll < acc) {
                nextHeroId = c.originalHeroId();
                break;
            }
        }

        String oldName = displayName(currentHero);
        boolean isNew = !instanceRepo.existsByPlayerIdAndOriginalHeroId(p.getId(), nextHeroId);
        inst.setOriginalHeroId(nextHeroId);
        inst.setSelectedModelId(null);
        instanceRepo.save(inst);
        playerRepo.save(p);
        syncFactionCurrencies(p);

        JsonNode nextHero = heroCatalog.getHero(nextHeroId);
        OriginalSummonPullDto dto = new OriginalSummonPullDto(
                inst.getId(),
                nextHeroId,
                displayName(nextHero),
                nextHero.path("originalName").asText(),
                nextHero.path("race").asInt(),
                nextHero.path("type").asInt(),
                nextHero.path("quality").asInt(),
                inst.getStars(),
                nextHero.path("modelId").asText(""),
                0L,
                isNew,
                false,
                false
        );

        return new OriginalFactionSummonResultDto(
                "Đã chuyển đổi " + oldName + " → " + displayName(nextHero) + "!",
                List.of(dto),
                toState(p)
        );
    }

    /** Chuyển đổi 2 bước chuẩn UIHighCall.lua (MSG_PROPHET_EXCHANGE_REQ): trừ Lệnh Xuyên Không và lưu ứng viên chờ Lưu / Hủy. */
    @Transactional
    public OriginalFactionSummonResultDto rollTransmute(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        if (p.getPendingProphetInstanceId() != null && p.getPendingProphetHeroId() != null
                && instanceRepo.findByIdAndPlayerId(p.getPendingProphetInstanceId(), p.getId()).isPresent()) {
            throw new IllegalStateException("Đang có ứng viên Chuyển Đổi chờ xác nhận. Hãy bấm Lưu hoặc Hủy trước.");
        }
        OriginalHeroInstance inst = instanceRepo.findByIdAndPlayerId(instanceId, p.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể tướng gốc."));
        if (inst.isLocked()) {
            throw new IllegalStateException("Anh Hùng này đã khóa, vui lòng mở khóa trước khi chuyển đổi.");
        }
        boolean deployed = slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                .anyMatch(s -> Objects.equals(s.getOriginalHeroInstanceId(), inst.getId()));
        if (deployed) {
            throw new IllegalStateException("Hãy gỡ tướng khỏi đội hình trước khi chuyển đổi.");
        }

        JsonNode currentHero = heroCatalog.getHero(inst.getOriginalHeroId());
        int race = currentHero.path("race").asInt();
        int star = inst.getStars();
        if (star < 4 || star > 5) {
            throw new IllegalStateException("Chỉ hỗ trợ Chuyển Đổi Anh Hùng 4★ hoặc 5★ hệ Khoa Học / Ma Pháp / Chiến Đấu.");
        }
        ExchangeGroup group = factionCatalog.findExchangeGroup(race, star);
        if (group == null) {
            throw new IllegalStateException("Hệ hoặc phẩm sao này không hỗ trợ Chuyển Đổi theo bảng APK.");
        }
        List<ExchangeCandidate> others = group.candidates().stream()
                .filter(c -> c.originalHeroId() != inst.getOriginalHeroId())
                .toList();
        if (others.isEmpty()) {
            throw new IllegalStateException("Không còn tướng khác cùng hệ/sao để chuyển đổi.");
        }
        if (p.getTransmuteOrders() < group.costCount()) {
            throw new IllegalStateException("Không đủ Lệnh Xuyên Không (cần " + group.costCount() + ", có " + p.getTransmuteOrders() + ").");
        }
        p.setTransmuteOrders(p.getTransmuteOrders() - group.costCount());

        int totalWeight = others.stream().mapToInt(ExchangeCandidate::weight).sum();
        int roll = ThreadLocalRandom.current().nextInt(totalWeight);
        int acc = 0;
        long nextHeroId = others.get(others.size() - 1).originalHeroId();
        for (ExchangeCandidate c : others) {
            acc += c.weight();
            if (roll < acc) {
                nextHeroId = c.originalHeroId();
                break;
            }
        }

        p.setPendingProphetInstanceId(inst.getId());
        p.setPendingProphetHeroId(nextHeroId);
        playerRepo.save(p);
        syncFactionCurrencies(p);

        JsonNode nextHero = heroCatalog.getHero(nextHeroId);
        boolean isNew = !instanceRepo.existsByPlayerIdAndOriginalHeroId(p.getId(), nextHeroId);
        OriginalSummonPullDto dto = new OriginalSummonPullDto(
                inst.getId(),
                nextHeroId,
                displayName(nextHero),
                nextHero.path("originalName").asText(),
                nextHero.path("race").asInt(),
                nextHero.path("type").asInt(),
                nextHero.path("quality").asInt(),
                inst.getStars(),
                nextHero.path("modelId").asText(""),
                0L,
                isNew,
                false,
                false
        );

        return new OriginalFactionSummonResultDto(
                "Đã rút ứng viên chuyển đổi: " + displayName(nextHero) + ". Chọn Lưu để thay thế hoặc Hủy!",
                List.of(dto),
                toState(p)
        );
    }

    /** Xác nhận Lưu ứng viên chuyển đổi (MSG_PROPHET_EXCHANGE_SURE_REQ). */
    @Transactional
    public OriginalFactionSummonResultDto saveTransmute() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        Long instId = p.getPendingProphetInstanceId();
        Long nextHeroId = p.getPendingProphetHeroId();
        if (instId == null || nextHeroId == null) {
            throw new IllegalStateException("Không có ứng viên Chuyển Đổi nào đang chờ lưu.");
        }
        OriginalHeroInstance inst = instanceRepo.findByIdAndPlayerId(instId, p.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy Anh Hùng đang chuyển đổi."));
        if (inst.isLocked()) {
            throw new IllegalStateException("Anh Hùng đang bị khóa, vui lòng mở khóa trước khi Lưu.");
        }
        if (inst.getStars() < 4 || inst.getStars() > 5) {
            p.setPendingProphetInstanceId(null);
            p.setPendingProphetHeroId(null);
            playerRepo.save(p);
            throw new IllegalStateException("Anh Hùng đã vượt quá 5★, không thể hoàn tất Chuyển Đổi.");
        }
        boolean deployed = slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                .anyMatch(s -> Objects.equals(s.getOriginalHeroInstanceId(), inst.getId()));
        if (deployed) {
            throw new IllegalStateException("Hãy gỡ Anh Hùng khỏi đội hình trước khi Lưu Chuyển Đổi.");
        }
        String oldName = displayName(heroCatalog.getHero(inst.getOriginalHeroId()));
        boolean isNew = !instanceRepo.existsByPlayerIdAndOriginalHeroId(p.getId(), nextHeroId);
        inst.setOriginalHeroId(nextHeroId);
        inst.setSelectedModelId(null);
        instanceRepo.save(inst);

        p.setPendingProphetInstanceId(null);
        p.setPendingProphetHeroId(null);
        playerRepo.save(p);

        JsonNode nextHero = heroCatalog.getHero(nextHeroId);
        OriginalSummonPullDto dto = new OriginalSummonPullDto(
                inst.getId(),
                nextHeroId,
                displayName(nextHero),
                nextHero.path("originalName").asText(),
                nextHero.path("race").asInt(),
                nextHero.path("type").asInt(),
                nextHero.path("quality").asInt(),
                inst.getStars(),
                nextHero.path("modelId").asText(""),
                0L,
                isNew,
                false,
                false
        );
        return new OriginalFactionSummonResultDto(
                "Đã lưu chuyển đổi: " + oldName + " → " + displayName(nextHero) + "!",
                List.of(dto),
                toState(p)
        );
    }

    /** Hủy bỏ ứng viên chuyển đổi (MSG_PROPHET_EXCHANGE_CANCEL_REQ). */
    @Transactional
    public OriginalFactionSummonResultDto cancelTransmute() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        p.setPendingProphetInstanceId(null);
        p.setPendingProphetHeroId(null);
        playerRepo.save(p);
        return new OriginalFactionSummonResultDto(
                "Đã hủy kết quả chuyển đổi, giữ nguyên Anh Hùng ban đầu.",
                List.of(),
                toState(p)
        );
    }

    /** UISureAgainUnloads: gỡ nhanh tướng đang ra trận khỏi đội hình để chọn Chuyển Đổi. */
    @Transactional
    public OriginalFactionSummonResultDto unloadHeroForTransmute(long instanceId) {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance inst = instanceRepo.findByIdAndPlayerId(instanceId, p.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể tướng gốc."));
        List<FormationSlot> slots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId());
        long activeCount = slots.stream().filter(s -> s.getOriginalHeroInstanceId() != null).count();
        boolean isDeployed = slots.stream().anyMatch(s -> Objects.equals(s.getOriginalHeroInstanceId(), inst.getId()));
        if (!isDeployed) {
            return new OriginalFactionSummonResultDto("Anh Hùng không nằm trong đội hình.", List.of(), toState(p));
        }
        if (activeCount <= 1) {
            throw new IllegalStateException("Đội hình phải giữ lại ít nhất 1 Anh Hùng đang ra trận!");
        }
        for (FormationSlot s : slots) {
            if (Objects.equals(s.getOriginalHeroInstanceId(), inst.getId())) {
                s.setOriginalHeroInstanceId(null);
                slotRepo.save(s);
            }
        }
        String nm = displayName(heroCatalog.getHero(inst.getOriginalHeroId()));
        return new OriginalFactionSummonResultDto("Đã gỡ " + nm + " khỏi đội hình ra trận!", List.of(), toState(p));
    }

    /** Triệu hồi thẻ 5★ chỉ định hệ chuẩn UIHighCallCard.lua (TAB_ProphetCards: 1..3 = 1000 EXP, 4..5 = 2000 EXP). */
    @Transactional
    public OriginalFactionSummonResultDto cardSummon(int cardId) {
        return cardSummon(cardId, false);
    }

    @Transactional
    public OriginalFactionSummonResultDto cardSummon(int cardId, boolean toShards) {
        boolean shards = toShards && storageService != null;
        if (cardId < 1 || cardId > 5) {
            throw new IllegalArgumentException("Chỉ hỗ trợ thẻ hệ 1..5.");
        }
        long cost = cardId <= 3 ? 1000L : 2000L;
        int targetRace = cardId; // 1=Khoa Học, 2=Ma Pháp, 3=Chiến Đấu, 4=Thần Minh, 5=Ác Ma
        CrystalSpec crystal = factionCatalog.getCrystal(cardId <= 3 ? cardId : 4);
        List<Long> pool = crystal.fiveStarHeroIds().stream()
                .filter(id -> heroCatalog.getHero(id).path("race").asInt() == targetRace)
                .toList();
        if (pool.isEmpty()) {
            pool = crystal.fiveStarHeroIds();
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        long currentCount = instanceRepo.countByPlayerId(p.getId());
        if (!shards && currentCount + 1 > OriginalHeroSummonService.MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho tướng gốc đã đầy (" + currentCount + "/" + OriginalHeroSummonService.MAX_HERO_SLOTS + ").");
        }
        if (p.getHeroExp() < cost) {
            throw new IllegalStateException("Không đủ EXP Anh Hùng (cần " + cost + ", có " + p.getHeroExp() + ").");
        }
        p.setHeroExp(p.getHeroExp() - cost);
        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }
        long heroId = pool.get(ThreadLocalRandom.current().nextInt(pool.size()));
        OriginalSummonPullDto pull = createAndMap(p.getId(), heroId, crystal.ensureDropId(), ownedBefore, true);
        if (shards) pull = storageService.storeAsShards(p.getId(), List.of(pull)).get(0);
        playerRepo.save(p);
        return new OriginalFactionSummonResultDto(
                "Triệu hồi Thẻ Hệ thành công: " + pull.name() + " (5★)!",
                List.of(pull),
                toState(p)
        );
    }

    @Transactional
    public OriginalFactionSummonResultDto buyShopHero(long originalHeroId) {
        return buyShopHero(originalHeroId, 1);
    }

    @Transactional
    public OriginalFactionSummonResultDto buyShopHero(long originalHeroId, int count) {
        if (count < 1 || count > 99) {
            throw new IllegalArgumentException("Số lượng đổi phải từ 1 đến 99.");
        }
        ShopEntry entry = factionCatalog.getShopEntry(originalHeroId);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        long currentCount = instanceRepo.countByPlayerId(p.getId());
        if (currentCount + count > OriginalHeroSummonService.MAX_HERO_SLOTS) {
            long remaining = Math.max(0L, OriginalHeroSummonService.MAX_HERO_SLOTS - currentCount);
            throw new IllegalStateException(
                    "Kho tướng gốc không đủ chỗ (còn " + remaining + " ô trống, cần " + count
                            + ", tối đa " + OriginalHeroSummonService.MAX_HERO_SLOTS + ").");
        }
        int totalCost = entry.costCards() * count;
        if (p.getHeroCards() < totalCost) {
            throw new IllegalStateException("Không đủ Thẻ Anh Hùng (cần " + totalCost + ", có " + p.getHeroCards() + ").");
        }
        p.setHeroCards(p.getHeroCards() - totalCost);

        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }
        List<OriginalSummonPullDto> pulls = new ArrayList<>(count);
        for (int i = 0; i < count; i++) {
            pulls.add(createAndMap(p.getId(), originalHeroId, 0L, ownedBefore, false));
        }
        playerRepo.save(p);
        syncFactionCurrencies(p);

        String heroName = pulls.get(0).name();
        String msg = count == 1
                ? "Đã đổi " + heroName + " (5★) bằng " + totalCost + " Thẻ Anh Hùng!"
                : "Đã đổi " + heroName + " (5★) ×" + count + " bằng " + totalCost + " Thẻ Anh Hùng!";
        return new OriginalFactionSummonResultDto(msg, pulls, toState(p));
    }

    private OriginalSummonPullDto createAndMap(long playerId, long heroId, long dropId, Set<Long> ownedBefore, boolean pity) {
        JsonNode hero = heroCatalog.getHero(heroId);
        int stars = hero.path("initialStar").asInt(4);
        OriginalHeroInstance inst = new OriginalHeroInstance();
        inst.setPlayerId(playerId);
        inst.setOriginalHeroId(heroId);
        inst.setLevel(1);
        inst.setBreakthrough(0);
        inst.setStars(stars);
        inst.setShards(0);
        inst = instanceRepo.save(inst);
        boolean isNew = ownedBefore.add(heroId);
        return new OriginalSummonPullDto(
                inst.getId(),
                heroId,
                displayName(hero),
                hero.path("originalName").asText(),
                hero.path("race").asInt(),
                hero.path("type").asInt(),
                hero.path("quality").asInt(),
                stars,
                hero.path("modelId").asText(""),
                dropId,
                isNew,
                pity,
                hero.path("race").asInt() >= 4 && stars >= 5
        );
    }

    private OriginalFactionSummonStateDto toState(PlayerProfile p) {
        Map<Integer, Integer> pityMap = readPityMap(p.getFactionPityJson());
        List<CrystalOptionDto> crystals = factionCatalog.getCrystals().stream()
                .map(c -> {
                    int curPity = Math.max(0, pityMap.getOrDefault(c.id(), 0));
                    int remPity = Math.max(1, c.ensurePulls() - curPity);
                    return new CrystalOptionDto(
                            c.id(),
                            c.id() >= 1 && c.id() < CRYSTAL_NAMES.length ? CRYSTAL_NAMES[c.id()] : "Hệ #" + c.id(),
                            c.races(),
                            c.ensurePulls(),
                            c.fourStarHeroIds().size(),
                            c.fiveStarHeroIds().size(),
                            c.fiveStarHeroIds().stream().map(id -> {
                                JsonNode h = heroCatalog.getHero(id);
                                return new CrystalHeroPreviewDto(id, displayName(h), h.path("race").asInt(), 5, h.path("modelId").asText(""));
                            }).toList(),
                            c.fourStarHeroIds().stream().map(id -> {
                                JsonNode h = heroCatalog.getHero(id);
                                return new CrystalHeroPreviewDto(id, displayName(h), h.path("race").asInt(), 4, h.path("modelId").asText(""));
                            }).toList(),
                            curPity,
                            remPity
                    );
                })
                .toList();

        PendingTransmuteDto pending = null;
        if (p.getPendingProphetInstanceId() != null && p.getPendingProphetHeroId() != null) {
            OriginalHeroInstance pInst = instanceRepo.findByIdAndPlayerId(p.getPendingProphetInstanceId(), p.getId()).orElse(null);
            if (pInst != null && heroCatalog.contains(p.getPendingProphetHeroId())) {
                JsonNode src = heroCatalog.getHero(pInst.getOriginalHeroId());
                JsonNode cand = heroCatalog.getHero(p.getPendingProphetHeroId());
                pending = new PendingTransmuteDto(
                        pInst.getId(),
                        pInst.getOriginalHeroId(),
                        displayName(src),
                        p.getPendingProphetHeroId(),
                        displayName(cand),
                        cand.path("race").asInt(),
                        cand.path("raceName").asText(""),
                        pInst.getStars(),
                        pInst.getLevel(),
                        cand.path("modelId").asText(""),
                        src.path("quality").asInt(12),
                        cand.path("quality").asInt(12)
                );
            }
        }

        Set<Long> deployedIds = new HashSet<>();
        for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId())) {
            if (s.getOriginalHeroInstanceId() != null) {
                deployedIds.add(s.getOriginalHeroInstanceId());
            }
        }

        // Chuẩn UIHighCall.lua:464-556: chỉ tướng 4★..5★ hệ 1..3; giữ cả tướng khóa & đang ra trận xếp cuối danh sách
        List<TransmutableHeroDto> transmutable = new ArrayList<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            int star = inst.getStars();
            if (star < 4 || star > 5) continue;
            JsonNode h = heroCatalog.getHero(inst.getOriginalHeroId());
            ExchangeGroup grp = factionCatalog.findExchangeGroup(h.path("race").asInt(), star);
            if (grp == null) continue;
            transmutable.add(new TransmutableHeroDto(
                    inst.getId(),
                    inst.getOriginalHeroId(),
                    displayName(h),
                    h.path("race").asInt(),
                    h.path("raceName").asText(),
                    star,
                    inst.getLevel(),
                    h.path("modelId").asText(""),
                    grp.costCount(),
                    inst.isLocked(),
                    deployedIds.contains(inst.getId()),
                    h.path("quality").asInt(12)
            ));
        }
        transmutable.sort(Comparator
                .comparing((TransmutableHeroDto t) -> (t.locked() || t.deployed()) ? 1 : 0)
                .thenComparing(Comparator.comparingInt(TransmutableHeroDto::stars).reversed())
                .thenComparing(Comparator.comparingLong(TransmutableHeroDto::originalHeroId).reversed())
                .thenComparingInt(TransmutableHeroDto::level)
                .thenComparingLong(TransmutableHeroDto::instanceId));

        List<OriginalFactionShopEntryDto> shop = factionCatalog.getShopEntries().stream()
                .map(entry -> {
                    JsonNode h = heroCatalog.getHero(entry.originalHeroId());
                    return new OriginalFactionShopEntryDto(
                            entry.originalHeroId(),
                            displayName(h),
                            h.path("race").asInt(),
                            h.path("raceName").asText(),
                            h.path("initialStar").asInt(5),
                            h.path("modelId").asText(""),
                            entry.costCards(),
                            h.path("quality").asInt(15)
                    );
                })
                .toList();

        return new OriginalFactionSummonStateDto(
                p.getMagicCrystals(),
                p.getTransmuteOrders(),
                p.getHeroCards(),
                CARDS_PER_SUMMON,
                ORDERS_PER_SUMMON,
                p.getHeroExp(),
                pending,
                crystals,
                transmutable,
                shop
        );
    }

    private void syncFactionCurrencies(PlayerProfile p) {
        if (rewardService == null) return;
        rewardService.syncProfileItemStack(p.getId(), OriginalRewardService.MAGIC_CRYSTAL, p.getMagicCrystals());
        rewardService.syncProfileItemStack(p.getId(), OriginalRewardService.TRANSMUTE_ORDER, p.getTransmuteOrders());
        rewardService.syncProfileItemStack(p.getId(), OriginalRewardService.HERO_CARD, p.getHeroCards());
    }

    private Map<Integer, Integer> readPityMap(String json) {
        if (json == null || json.isBlank()) return new HashMap<>();
        try {
            return mapper.readValue(json, new TypeReference<Map<Integer, Integer>>() { });
        } catch (Exception ex) {
            return new HashMap<>();
        }
    }

    private String writePityMap(Map<Integer, Integer> map) {
        try {
            return mapper.writeValueAsString(map);
        } catch (Exception ex) {
            return "{}";
        }
    }

    private static String displayName(JsonNode hero) {
        String orig = hero.path("originalName").asText("");
        return !orig.isBlank() ? orig : hero.path("name").asText("");
    }
}
