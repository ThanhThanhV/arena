package com.academy.arena.service;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Đội đi nhiều trận liên tiếp (Khiêu Chiến Giới Hạn, Xâm Lược Xeno, Mê Cung…): HP còn lại, người đã gục và lượt hồi chiêu
 * được giữ sang trận sau; có thể mang theo tướng mượn của người chơi khác.
 */
@Service
public class RunTeamService {

    /** slot 0..4 đội chính, 5 Viện Quân. ownerId null = tướng của mình. */
    public record Member(int slot, long heroId, Long ownerId, double hpPct, int cd1, int cd2) {
        public boolean alive() { return hpPct > 0; }
        public Member healed(double pct) { return alive() ? new Member(slot, heroId, ownerId, Math.min(1.0, hpPct + pct), cd1, cd2) : this; }
        public Member revived(double pct) { return new Member(slot, heroId, ownerId, Math.max(hpPct, pct), alive() ? cd1 : 0, alive() ? cd2 : 0); }
    }

    public record RunTeam(String pattern, List<Member> members) {
        public boolean anyAlive() { return members.stream().anyMatch(m -> m.slot() < RELIEF && m.alive()); }
        public RunTeam map(Function<Member, Member> f) { return new RunTeam(pattern, members.stream().map(f).toList()); }
    }

    public static final int RELIEF = 5;
    /** ownerId của tướng do chế độ tự dựng (đánh thuê), không phải tướng của người chơi nào. */
    public static final long GUEST = -1L;

    /** Tướng hiện trên giao diện của một chặng. */
    public record MemberDto(int slot, long heroId, long originalHeroId, String name, String modelId, int quality, int race, int stars, int level, boolean leased,
                            int hpPercent, boolean dead) { }

    private final CombatTeamBuilderService teamBuilder;
    private final OriginalHeroInstanceRepository heroRepo;
    private final PlayerProfileRepository playerRepo;
    private final ObjectMapper mapper;
    private final OriginalSupportVehicleService vehicles;
    private final com.academy.arena.domain.catalog.OriginalHeroCatalog heroCatalog;

    /** Hình đang chọn, chưa chọn thì hình mặc định của tướng. */
    static String modelOf(OriginalHeroInstance h, com.fasterxml.jackson.databind.JsonNode json) {
        String own = h.getSelectedModelId();
        return own == null || own.isBlank() ? json.path("modelId").asText() : own;
    }

    public RunTeamService(CombatTeamBuilderService teamBuilder, OriginalHeroInstanceRepository heroRepo,
                          PlayerProfileRepository playerRepo, ObjectMapper mapper, OriginalSupportVehicleService vehicles,
                          com.academy.arena.domain.catalog.OriginalHeroCatalog heroCatalog) {
        this.heroCatalog = heroCatalog;
        this.teamBuilder = teamBuilder;
        this.heroRepo = heroRepo;
        this.playerRepo = playerRepo;
        this.mapper = mapper;
        this.vehicles = vehicles;
    }

    /** Chưa mở khóa Viện Quân thì ô thứ 6 bị bỏ qua. */
    public boolean reliefOpen(PlayerProfile p) { return vehicles.isReliefUnlocked(p.getId()); }

    /** Lập đội mới. leaseSlot: ô đặt tướng mượn (null nếu không mượn). */
    public RunTeam create(PlayerProfile p, String pattern, List<Long> slots, Long reliefId, Integer leaseSlot,
                          Long leaseOwnerId, Long leaseHeroId) {
        FormationPattern.valueOf(pattern);
        Map<Long, OriginalHeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .collect(Collectors.toMap(OriginalHeroInstance::getId, h -> h));
        List<Member> members = new ArrayList<>();
        java.util.Set<Long> seen = new java.util.HashSet<>();
        for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, slots.size()); i++) {
            if (leaseSlot != null && leaseSlot == i && leaseHeroId != null) {
                members.add(new Member(i, leaseHeroId, leaseOwnerId, 1.0, 0, 0));
                continue;
            }
            Long id = slots.get(i);
            if (id == null || id <= 0) continue;
            if (!owned.containsKey(id) || !seen.add(id)) throw new IllegalArgumentException("Đội hình có tướng không hợp lệ.");
            members.add(new Member(i, id, null, 1.0, 0, 0));
        }
        if (members.isEmpty()) throw new IllegalArgumentException("Chưa bày trận");
        if (reliefId != null && reliefOpen(p) && owned.containsKey(reliefId) && seen.add(reliefId)) members.add(new Member(RELIEF, reliefId, null, 1.0, 0, 0));
        return new RunTeam(pattern, List.copyOf(members));
    }

    /** Dựng đơn vị chiến đấu cho những tướng còn sống, đúng HP và hồi chiêu đang mang. */
    public Built build(PlayerProfile p, RunTeam team) { return build(p, team, m -> null); }

    /** guest dựng tướng của chế độ (ownerId = {@link #GUEST}); trả về null thì bỏ qua ô đó. */
    public Built build(PlayerProfile p, RunTeam team, Function<Member, CombatUnit> guest) {
        FormationPattern pattern = FormationPattern.valueOf(team.pattern());
        Long[] mine = new Long[FormationPattern.MAX_TEAM_SIZE];
        List<Member> main = team.members().stream().filter(m -> m.slot() < RELIEF && m.alive()).toList();
        main.stream().filter(m -> m.ownerId() == null).forEach(m -> mine[m.slot()] = m.heroId());
        Member relief = team.members().stream().filter(m -> m.slot() == RELIEF && m.alive()).findFirst().orElse(null);
        CombatTeamBuilderService.TeamBuild base = teamBuilder.buildOriginalPreviewTeam(p, Arrays.asList(mine), pattern,
                relief == null ? null : relief.heroId());
        List<CombatUnit> units = new ArrayList<>(base.units());
        List<Member> order = new ArrayList<>(main.stream().filter(m -> m.ownerId() == null && exists(p.getId(), m.heroId())).toList());
        for (Member m : main) {
            if (m.ownerId() == null) continue;
            if (m.ownerId() == GUEST) {
                CombatUnit g = guest.apply(m);
                if (g != null) {
                    units.add(g);
                    order.add(m);
                }
                continue;
            }
            PlayerProfile owner = playerRepo.findById(m.ownerId()).orElse(null);
            if (owner == null || !exists(m.ownerId(), m.heroId())) continue;
            Long[] slot = new Long[FormationPattern.MAX_TEAM_SIZE];
            slot[m.slot()] = m.heroId();
            units.addAll(teamBuilder.buildOriginalPreviewTeam(owner, Arrays.asList(slot), pattern, null).units());
            order.add(m);
        }
        if (units.isEmpty() || units.size() != order.size()) throw new IllegalStateException("Chưa bày trận");
        for (int i = 0; i < units.size(); i++) units.get(i).carryIn(order.get(i).hpPct(), order.get(i).cd1(), order.get(i).cd2());
        CombatUnit reliefUnit = relief == null ? null : base.reinforcementUnit();
        if (reliefUnit != null) reliefUnit.carryIn(relief.hpPct(), relief.cd1(), relief.cd2());
        var aura = base.aura() != null ? base.aura()
                : new com.academy.arena.dto.FactionAuraDto("Đội hình gốc", "Chưa kích hoạt Hào Quang hệ.", 0.0, 0.0, 0.0);
        var build = new CombatTeamBuilderService.TeamBuild(units, aura, base.artifactSpec(), base.duelDiskSpec(),
                units.stream().mapToLong(CombatUnit::getCombatPower).sum() + (reliefUnit == null ? 0L : reliefUnit.getCombatPower()), base.supportSpec(), base.vehicleSpec(), reliefUnit);
        return new Built(team, build, order, relief);
    }

    private boolean exists(Long playerId, long heroId) {
        return heroRepo.findById(heroId).filter(h -> playerId.equals(h.getPlayerId())).isPresent();
    }

    public static final class Built {
        private final RunTeam before;
        private final CombatTeamBuilderService.TeamBuild team;
        private final List<Member> order;
        private final Member relief;

        private Built(RunTeam before, CombatTeamBuilderService.TeamBuild team, List<Member> order, Member relief) {
            this.before = before;
            this.team = team;
            this.order = order;
            this.relief = relief;
        }

        public CombatTeamBuilderService.TeamBuild team() { return team; }

        public List<CombatUnit> all() {
            List<CombatUnit> out = new ArrayList<>(team.units());
            if (team.reinforcementUnit() != null) out.add(team.reinforcementUnit());
            return out;
        }

        /** Đọc lại HP và hồi chiêu sau trận. */
        public RunTeam after() {
            Map<Integer, Member> next = new java.util.HashMap<>();
            for (int i = 0; i < order.size(); i++) next.put(order.get(i).slot(), carry(order.get(i), team.units().get(i)));
            if (relief != null && team.reinforcementUnit() != null) next.put(RELIEF, carry(relief, team.reinforcementUnit()));
            return before.map(m -> next.getOrDefault(m.slot(), m));
        }

        private static Member carry(Member m, CombatUnit u) {
            double pct = u.isAlive() ? Math.max(0.0001, (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp())) : 0.0;
            return new Member(m.slot(), m.heroId(), m.ownerId(), Math.min(1.0, pct), u.getSkill1Cd(), u.getSkill2Cd());
        }
    }

    public List<MemberDto> view(RunTeam team) {
        if (team == null) return List.of();
        Map<Long, OriginalHeroInstance> heroes = heroRepo.findAllById(team.members().stream().map(Member::heroId).toList()).stream()
                .collect(Collectors.toMap(OriginalHeroInstance::getId, h -> h));
        return team.members().stream().filter(m -> heroes.containsKey(m.heroId())).map(m -> {
            OriginalHeroInstance h = heroes.get(m.heroId());
            var json = heroCatalog.getHero(h.getOriginalHeroId());
            return new MemberDto(m.slot(), m.heroId(), h.getOriginalHeroId(), json.path("originalName").asText(), modelOf(h, json),
                    json.path("quality").asInt(), json.path("race").asInt(), h.getStars(), h.getLevel(),
                    m.ownerId() != null, (int) Math.ceil(m.hpPct() * 100), !m.alive());
        }).toList();
    }

    public String write(RunTeam team) {
        if (team == null) return null;
        try {
            return mapper.writeValueAsString(team);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
    }

    public RunTeam read(String json) {
        if (json == null || json.isBlank()) return null;
        try {
            return mapper.readValue(json, RunTeam.class);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Dữ liệu đội hình của chặng bị hỏng", e);
        }
    }
}
