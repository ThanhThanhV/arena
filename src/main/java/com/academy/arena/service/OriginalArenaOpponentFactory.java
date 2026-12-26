package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalArenaState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.OriginalArenaDtos.HeroPreviewDto;
import com.academy.arena.dto.OriginalArenaDtos.RivalDto;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Builds canonical opponent teams (real players and original-hero NPC squads) for Original Arena.
 */
@Component
public class OriginalArenaOpponentFactory {

    public record BotSeed(
            String key,
            String name,
            String title,
            int score,
            int level,
            int heroLevel,
            int heroStars,
            int heroBreakthrough,
            int squadSize,
            int heroOffset
    ) { }

    public record BuiltOpponent(
            RivalDto summary,
            List<CombatUnit> enemyUnits,
            FactionAuraDto enemyAura,
            Long realPlayerId,
            CombatEngineService.SideLoadout loadout
    ) {
        /** Bot và bản tóm tắt hiển thị: không có trang bị ngoài tướng. */
        public BuiltOpponent(RivalDto summary, List<CombatUnit> enemyUnits, FactionAuraDto enemyAura, Long realPlayerId) {
            this(summary, enemyUnits, enemyAura, realPlayerId, CombatEngineService.SideLoadout.NONE);
        }
    }

    private static final List<BotSeed> BOT_ROSTER = List.of(
            new BotSeed("BOT_1", "Đấu Sĩ Học Viện #1", "Quán Quân Mùa Trước", 1620, 120, 120, 8, 5, 5, 0),
            new BotSeed("BOT_2", "Thủ Lĩnh Đội 2", "Á Quân Đấu Trường", 1520, 110, 105, 7, 4, 5, 5),
            new BotSeed("BOT_3", "Đội Trưởng Chiến Thuật", "Hạng Ba Mùa Trước", 1430, 100, 92, 7, 4, 5, 10),
            new BotSeed("BOT_4", "Tiên Phong Tinh Anh", "Top 10 Đấu Trường", 1340, 90, 80, 6, 3, 5, 15),
            new BotSeed("BOT_5", "Đội Phòng Tuyến", "Học Viên Cấp Cao", 1250, 75, 66, 6, 3, 5, 20),
            new BotSeed("BOT_6", "Biệt Đội Bão Táp", "Cao Thủ Sân Đấu", 1170, 62, 54, 5, 2, 5, 25),
            new BotSeed("BOT_7", "Chiến Đội Sao Mai", "Tinh Anh Học Viện", 1090, 48, 40, 5, 2, 4, 30),
            new BotSeed("BOT_8", "Nhóm Huấn Luyện", "Tân Tinh Sân Đấu", 1020, 35, 28, 5, 1, 4, 35),
            new BotSeed("BOT_9", "Đội Thực Tập A", "Học Viên Tập Sự", 960, 22, 16, 4, 0, 4, 40),
            new BotSeed("BOT_10", "Đội Thực Tập B", "Tân Binh Học Viện", 900, 14, 10, 4, 0, 3, 45),
            new BotSeed("BOT_11", "Tổ Khởi Đầu A", "Tập Luyện Cơ Bản", 850, 8, 5, 4, 0, 3, 50),
            new BotSeed("BOT_12", "Tổ Khởi Đầu B", "Nhập Môn Đấu Trường", 810, 5, 2, 3, 0, 2, 55)
    );

    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroCombatProfileService combatProfiles;
    private final OriginalHeroStatCalculatorService statCalc;
    private final OriginalHeroSkillAdapter skillAdapter;
    private final StatCalculatorService legacyStatCalc;
    private volatile List<Long> playableHeroIds;

    public OriginalArenaOpponentFactory(
            OriginalHeroCatalog heroCatalog,
            OriginalHeroCombatProfileService combatProfiles,
            OriginalHeroStatCalculatorService statCalc,
            OriginalHeroSkillAdapter skillAdapter,
            StatCalculatorService legacyStatCalc) {
        this.heroCatalog = heroCatalog;
        this.combatProfiles = combatProfiles;
        this.statCalc = statCalc;
        this.skillAdapter = skillAdapter;
        this.legacyStatCalc = legacyStatCalc;
    }

    public List<BotSeed> botRoster() {
        return BOT_ROSTER;
    }

    public BotSeed findBot(String key) {
        for (BotSeed b : BOT_ROSTER) {
            if (b.key().equals(key)) return b;
        }
        return null;
    }

    /** Tướng thêm sau bộ APK đầu: đội máy chọn theo vị trí trong danh sách, thêm vào sẽ xê dịch đội hình của mọi đội máy. */
    private static final java.util.Set<Long> ADDED_LATER = java.util.Set.of(11515L, 51518L);

    private List<Long> getPlayableHeroIds() {
        List<Long> cached = playableHeroIds;
        if (cached != null) return cached;
        List<Long> ids = new ArrayList<>();
        for (JsonNode n : heroCatalog.getAllHeroes()) {
            if (n.path("playable").asBoolean(false) && n.path("initialStar").asInt(1) >= 5
                    && !ADDED_LATER.contains(n.path("id").asLong())) {
                ids.add(n.path("id").asLong());
            }
        }
        if (ids.isEmpty()) {
            for (JsonNode n : heroCatalog.getAllHeroes()) {
                if (n.path("playable").asBoolean(false)) {
                    ids.add(n.path("id").asLong());
                }
            }
        }
        ids.sort(Comparator.naturalOrder());
        playableHeroIds = List.copyOf(ids);
        return playableHeroIds;
    }

    public BuiltOpponent buildBotOpponent(BotSeed bot, int rank) {
        return buildBotOpponent(bot, rank, false);
    }

    /** playerSide = true: đội bot đứng bên trái (Giải Vô Địch có trận bot gặp bot). */
    public BuiltOpponent buildBotOpponent(BotSeed bot, int rank, boolean playerSide) {
        List<Long> pool = getPlayableHeroIds();
        FormationPattern pattern = FormationPattern.APK_RING_WIND;
        List<Faction> factions = new ArrayList<>();
        List<Long> chosen = new ArrayList<>();
        for (int i = 0; i < bot.squadSize() && !pool.isEmpty(); i++) {
            long hid = pool.get((bot.heroOffset() + i * 3) % pool.size());
            chosen.add(hid);
            JsonNode j = heroCatalog.getHero(hid);
            factions.add(OriginalHeroStatCalculatorService.mapRaceToFaction(j.path("race").asInt(1)));
        }
        FactionAuraDto aura = legacyStatCalc.computeFactionAura(factions);
        List<CombatUnit> units = new ArrayList<>();
        List<HeroPreviewDto> previews = new ArrayList<>();
        long totalPower = 0L;
        String leadModel = "";

        for (int i = 0; i < chosen.size(); i++) {
            long hid = chosen.get(i);
            JsonNode heroJson = heroCatalog.getHero(hid);
            int initStar = heroJson.path("initialStar").asInt(5);
            int maxStar = heroJson.path("maxStar").asInt(Math.max(initStar, 10));
            int stars = Math.min(maxStar, Math.max(initStar, bot.heroStars()));
            int gridCell = pattern.getGridCellForSlot(i);
            CombatUnit unit = heroUnit(hid, bot.heroLevel(), stars, bot.heroBreakthrough(), gridCell, pattern, aura, playerSide);
            String modelId = heroJson.path("modelId").asText("");
            if (leadModel.isEmpty()) leadModel = modelId;
            units.add(unit);
            totalPower += unit.getCombatPower();
            previews.add(new HeroPreviewDto(hid, unit.getTemplate().name(), modelId, heroJson.path("race").asInt(1), unit.getLevel(), stars, unit.getCombatPower()));
        }

        RivalDto summary = new RivalDto(
                bot.key(), false, null,
                bot.name(), bot.title(), bot.level(), bot.score(), rank,
                totalPower, leadModel, previews);
        return new BuiltOpponent(summary, units, aura, null);
    }

    /** Tướng gốc không trang bị, dựng theo cấp / sao / đột phá; cell là ô 0..8. */
    public CombatUnit heroUnit(long hid, int level, int stars, int breakthrough, int gridCell, FormationPattern pattern, FactionAuraDto aura,
                               boolean playerSide) {
        return heroUnit(hid, level, stars, breakthrough, List.of(), Map.of(), null, gridCell, pattern, aura, playerSide);
    }

    /** talentSkills: id thiên phú 6109xxx; attrs, artifact: thuộc tính và nội tại Thần Khí cộng cho tướng (Đấu Trường Toàn Dân). */
    public CombatUnit heroUnit(long hid, int level, int stars, int breakthrough, List<Integer> talentSkills, Map<Integer, Long> attrs,
                               CombatEngineService.ArtifactCombatSpec artifact, int gridCell, FormationPattern pattern, FactionAuraDto aura, boolean playerSide) {
        var profile = combatProfiles.buildSyntheticProfile(hid, level, stars, breakthrough);
        var base = profile.base();
        OriginalHeroSkillAdapter.CompiledKit kit = skillAdapter.compile(profile);
        Map<TalentCode, Integer> talents = new EnumMap<>(TalentCode.class);
        for (int id : talentSkills) {
            TalentCode code = TalentCode.ofMonsterSkill(id, kit.magicDamage());
            if (code != null) talents.merge(code, Math.max(1, Math.min(TalentCode.MAX_GRADE, id % 10)), Math::max);
        }
        List<TalentItemInstance> chips = talents.entrySet().stream().map(e -> {
            TalentItemInstance t = new TalentItemInstance();
            t.setTalentCode(e.getKey());
            t.setGrade(e.getValue());
            return t;
        }).toList();
        HeroStatsDto stats = statCalc.computeHeroStats(profile, List.of(), chips, List.of(), List.of(), 0);
        if (!attrs.isEmpty()) stats = statCalc.applyOriginalAttrMap(stats, attrs, kit.magicDamage());
        stats = statCalc.finishStats(stats, artifact, gridCell, pattern, aura);
        stats = StatCalculatorService.applyInBattleTalents(stats, talents, false);
        Faction faction = OriginalHeroStatCalculatorService.mapRaceToFaction(base.race());
        HeroRole role = OriginalHeroStatCalculatorService.mapHeroTypeToRole(base.type());
        String modelId = heroCatalog.getHero(hid).path("modelId").asText("");

        HeroTemplate shell = new HeroTemplate(
                "ORIGINAL_" + hid,
                base.name(), base.description(), faction, role,
                base.quality() >= 16 ? Rarity.SSR : base.quality() >= 12 ? Rarity.SR : Rarity.R,
                (int) Math.min(Integer.MAX_VALUE, stats.hp()),
                (int) Math.min(Integer.MAX_VALUE, stats.atk()),
                (int) Math.min(Integer.MAX_VALUE, stats.def()),
                stats.spd(), stats.critRate(), kit.normalAttackName(),
                kit.activeSkill1(), kit.ultimateSkill(),
                kit.passiveName(), kit.passiveDesc(),
                0.0, 0.0, 0.0, 0, 0.0,
                kit.combatPassiveType(), kit.passive2Name(), kit.passive2Desc(), kit.passive2Value(),
                "sanim_" + modelId, faction.getColorHex(), "#ef4444");

        CombatUnit unit = new CombatUnit(
                (playerSide ? "P_" : "E_") + gridCell, playerSide, gridCell, shell,
                profile.level(), Math.max(1, profile.breakthrough() + 1), 1, false,
                stats, talents, true, kit.magicDamage());
        unit.setPassiveCounterChance(kit.passiveCounterChance());
        unit.setGojoKit(skillAdapter.buildGojoKit(profile));
        unit.setCurseKit(skillAdapter.buildCurseKit(profile)); unit.setSkillExtras(skillAdapter.buildSkillExtras(profile));
        unit.setPassiveKit(skillAdapter.buildPassiveKit(profile));
        unit.setThorAssistSpec(skillAdapter.buildThorAssistSpec(profile));
        unit.setSoulBarrierExpireHealPct(skillAdapter.buildSoulBarrierExpireHealPct(profile));
        unit.setTransformKit(skillAdapter.buildTransformKit(profile, "sanim_" + modelId));
        return unit;
    }

    /** Id tướng gốc dùng được cho đội máy (ưu tiên từ 5 sao). */
    public List<Long> playableHeroes() { return getPlayableHeroIds(); }

    public BuiltOpponent buildRealOpponent(
            PlayerProfile defender,
            OriginalArenaState defState,
            int rank,
            CombatTeamBuilderService.TeamBuild defBuild) {
        List<HeroPreviewDto> previews = new ArrayList<>();
        String leadModel = "";
        for (CombatUnit u : defBuild.units()) {
            String rawModel = u.getTemplate().assetKey();
            String modelId = rawModel != null && rawModel.startsWith("sanim_") ? rawModel.substring(6) : "";
            if (leadModel.isEmpty()) leadModel = modelId;
            long hid = 0L;
            String code = u.getTemplate().code();
            if (code != null && code.startsWith("ORIGINAL_")) {
                try { hid = Long.parseLong(code.substring("ORIGINAL_".length())); } catch (NumberFormatException ignored) { }
            }
            int race = 1;
            if (hid > 0 && heroCatalog.contains(hid)) {
                race = heroCatalog.getHero(hid).path("race").asInt(1);
            }
            previews.add(new HeroPreviewDto(
                    hid, u.getTemplate().name(), modelId, race,
                    u.getLevel(), 5, u.getCombatPower()));
        }
        String name = defender.getUsername() != null && !defender.getUsername().isBlank()
                ? defender.getUsername() : ("Học Viên #" + defender.getId());
        RivalDto summary = new RivalDto(
                "PLAYER_" + defender.getId(), true, defender.getId(),
                name, "Người chơi", defender.getPlayerLevel(), defState.getScore(), rank,
                defBuild.totalPower(), leadModel, previews);
        return new BuiltOpponent(summary, defBuild.units(), defBuild.aura(), defender.getId(),
                CombatEngineService.SideLoadout.of(defBuild));
    }

    public List<String> pickFourRivalKeys(int myScore, List<RivalDto> candidates, Random rng) {
        if (candidates.isEmpty()) return List.of();
        List<RivalDto> sorted = new ArrayList<>(candidates);
        sorted.sort(Comparator.comparingInt(RivalDto::score).thenComparingLong(RivalDto::power));
        List<RivalDto> easier = sorted.stream().filter(c -> c.score() <= myScore).toList();
        List<RivalDto> harder = sorted.stream().filter(c -> c.score() > myScore).toList();

        List<String> picked = new ArrayList<>();
        if (!easier.isEmpty()) {
            int idx = Math.max(0, easier.size() - 1 - rng.nextInt(Math.min(3, easier.size())));
            picked.add(easier.get(idx).rivalKey());
            if (easier.size() >= 2) {
                int idx2 = Math.max(0, easier.size() - 2 - rng.nextInt(Math.min(2, easier.size() - 1)));
                String k2 = easier.get(idx2).rivalKey();
                if (!picked.contains(k2)) picked.add(k2);
            }
        }
        for (int i = 0; i < harder.size() && picked.size() < 4; i++) {
            int step = Math.min(harder.size() - 1, i + rng.nextInt(Math.min(2, harder.size() - i)));
            String k = harder.get(step).rivalKey();
            if (!picked.contains(k)) picked.add(k);
        }
        for (RivalDto c : sorted) {
            if (picked.size() >= 4) break;
            if (!picked.contains(c.rivalKey())) picked.add(c.rivalKey());
        }
        return picked;
    }
}
