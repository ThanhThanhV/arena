package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalArenaState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.repository.OriginalArenaStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;

/**
 * Đội đối thủ máy của các chế độ (Thủ Vệ Xeno, Mê Cung…): lấy tên và tướng của người chơi trong Đấu Trường,
 * thiếu người thì dùng tướng gốc ngẫu nhiên, rồi chỉnh chỉ số cho đúng lực chiến mà chế độ yêu cầu (Q53).
 */
@Service
public class RivalSquadService {

    public record SquadHero(long heroId, int cell, int level, int stars, int breakthrough, double hpPct) {
        SquadHero withHp(double pct) { return new SquadHero(heroId, cell, level, stars, breakthrough, pct); }
    }

    /** scale: hệ số nhân HP / Công / Thủ so với tướng cùng cấp sao không trang bị. */
    public record Squad(String name, int level, String headModel, long power, double scale, List<SquadHero> heroes) {
        public Squad withHeroes(List<SquadHero> h) { return new Squad(name, level, headModel, power, scale, h); }
    }

    public record Built(List<CombatUnit> units, FactionAuraDto aura) { }

    /** Tướng hiện trên giao diện; cell 0..8. */
    public record HeroDto(long originalHeroId, String name, String modelId, int quality, int race, int stars, int level, int cell, int hpPercent, boolean dead) { }

    private static final List<String> NAMES = List.of("Thủ Vệ Không Gian", "Lính Gác Tinh Hà", "Kẻ Du Hành", "Đội Trưởng Xeno", "Bóng Đêm Vũ Trụ",
            "Người Giữ Cổng", "Chiến Binh Lạc Lối", "Kỵ Sĩ Hư Không", "Thợ Săn Tinh Vân", "Pháp Sư Ngoại Vực");

    private final OriginalArenaOpponentFactory factory;
    private final OriginalHeroCatalog heroCatalog;
    private final StatCalculatorService statCalc;
    private final OriginalArenaStateRepository arenaRepo;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;

    public RivalSquadService(OriginalArenaOpponentFactory factory, OriginalHeroCatalog heroCatalog, StatCalculatorService statCalc,
                             OriginalArenaStateRepository arenaRepo, PlayerProfileRepository playerRepo, OriginalHeroInstanceRepository heroRepo) {
        this.factory = factory;
        this.heroCatalog = heroCatalog;
        this.statCalc = statCalc;
        this.arenaRepo = arenaRepo;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
    }

    /** Dựng nhiều đội một lúc để chỉ đọc danh sách người chơi một lần. powers: lực chiến từng đội. */
    public List<Squad> create(PlayerProfile me, List<Long> powers, int heroLevel, int stars, Random rng) {
        List<Long> others = new ArrayList<>(arenaRepo.findAllByOrderByScoreDescIdAsc().stream().map(OriginalArenaState::getPlayerId)
                .filter(id -> !id.equals(me.getId())).limit(100).toList());
        Collections.shuffle(others, rng);
        List<Squad> out = new ArrayList<>();
        for (int i = 0; i < powers.size(); i++) {
            PlayerProfile rival = i < others.size() ? playerRepo.findById(others.get(i)).orElse(null) : null;
            out.add(one(rival, powers.get(i), heroLevel, stars, rng));
        }
        return out;
    }

    private Squad one(PlayerProfile rival, long power, int heroLevel, int stars, Random rng) {
        List<Long> ids = new ArrayList<>();
        Set<Long> seen = new HashSet<>();
        if (rival != null) {
            heroRepo.findByPlayerIdOrderByIdAsc(rival.getId()).stream()
                    .filter(h -> heroCatalog.getHero(h.getOriginalHeroId()).path("playable").asBoolean(false))
                    .sorted(Comparator.comparingInt((OriginalHeroInstance h) -> h.getStars() * 40 + h.getLevel()).reversed())
                    .forEach(h -> { if (ids.size() < 5 && seen.add(h.getOriginalHeroId())) ids.add(h.getOriginalHeroId()); });
        }
        List<Long> pool = factory.playableHeroes();
        while (ids.size() < 5 && seen.size() < pool.size()) {
            long id = pool.get(rng.nextInt(pool.size()));
            if (seen.add(id)) ids.add(id);
        }
        // Tank đứng hàng trước
        ids.sort(Comparator.comparingInt(id -> heroCatalog.getHero(id).path("type").asInt() == 3 ? 0 : 1));
        List<FormationPattern> patterns = java.util.Arrays.stream(FormationPattern.values()).filter(FormationPattern::isOriginalApkArrangement).toList();
        FormationPattern pattern = patterns.get(rng.nextInt(patterns.size()));
        List<Integer> cells = new ArrayList<>();
        for (int i = 0; i < 5; i++) cells.add(pattern.getGridCellForSlot(i));
        cells.sort(Comparator.comparingInt(c -> c / 3));
        List<SquadHero> heroes = new ArrayList<>();
        for (int i = 0; i < ids.size(); i++) {
            heroes.add(new SquadHero(ids.get(i), cells.get(i), Math.max(1, heroLevel), clampStars(ids.get(i), stars), 0, 1.0));
        }
        String name = rival == null || rival.getUsername() == null || rival.getUsername().isBlank() ? NAMES.get(rng.nextInt(NAMES.size())) : rival.getUsername();
        Squad raw = new Squad(name, rival == null ? heroLevel : rival.getPlayerLevel(), heroCatalog.getHero(ids.get(0)).path("modelId").asText(""), power, 1.0, heroes);
        long natural = build(raw).units().stream().mapToLong(CombatUnit::getCombatPower).sum();
        return new Squad(raw.name(), raw.level(), raw.headModel(), power, natural <= 0 ? 1.0 : (double) power / natural, heroes);
    }

    public List<Long> playable() { return factory.playableHeroes(); }

    public int clampStars(long heroId, int stars) {
        JsonNode h = heroCatalog.getHero(heroId);
        int init = h.path("initialStar").asInt(5);
        return Math.min(h.path("maxStar").asInt(Math.max(init, 10)), Math.max(init, stars));
    }

    /** Chỉ dựng tướng còn sống, đúng HP đang mang. */
    public Built build(Squad squad) {
        List<SquadHero> alive = squad.heroes().stream().filter(h -> h.hpPct() > 0).toList();
        List<Faction> factions = alive.stream()
                .map(h -> OriginalHeroStatCalculatorService.mapRaceToFaction(heroCatalog.getHero(h.heroId()).path("race").asInt(1))).toList();
        FactionAuraDto aura = statCalc.computeFactionAura(factions);
        List<CombatUnit> units = new ArrayList<>();
        for (SquadHero h : alive) units.add(unit(h, squad.scale(), aura, false));
        return new Built(units, aura);
    }

    public CombatUnit unit(SquadHero h, double scale, FactionAuraDto aura, boolean playerSide) {
        CombatUnit u = factory.heroUnit(h.heroId(), h.level(), h.stars(), h.breakthrough(), h.cell(), FormationPattern.APK_RING_WIND,
                aura == null ? statCalc.computeFactionAura(List.of()) : aura, playerSide);
        if (scale != 1.0) {
            for (int attr = 2; attr <= 4; attr++) u.boostStat(attr, scale - 1.0);
            u.setCombatPower(Math.round(u.getCombatPower() * scale));
        }
        u.carryIn(h.hpPct(), u.getSkill1Cd(), u.getSkill2Cd());
        return u;
    }

    /** HP còn lại sau trận; units là danh sách của {@link #build}. */
    public Squad after(Squad squad, List<CombatUnit> units) {
        var it = units.iterator();
        return squad.withHeroes(squad.heroes().stream().map(h -> h.hpPct() > 0 ? h.withHp(hpOf(it.next())) : h).toList());
    }

    static double hpOf(CombatUnit u) {
        return u.isAlive() ? Math.min(1.0, Math.max(0.0001, (double) u.getCurrentHp() / Math.max(1L, u.getMaxHp()))) : 0.0;
    }

    public HeroDto dto(SquadHero h) {
        JsonNode j = heroCatalog.getHero(h.heroId());
        return new HeroDto(h.heroId(), j.path("originalName").asText(), j.path("modelId").asText(), j.path("quality").asInt(), j.path("race").asInt(),
                h.stars(), h.level(), h.cell(), (int) Math.ceil(h.hpPct() * 100), h.hpPct() <= 0);
    }
}
