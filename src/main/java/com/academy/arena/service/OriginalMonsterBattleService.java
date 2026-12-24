package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.function.LongFunction;

/**
 * Đánh đội hình người chơi với đội quái TAB_Monster gốc (dùng chung cho Chinh chiến, Tháp Vô Tận, Phó bản…).
 * Chỉ số quái u_InitialAttribute là chỉ số cuối; kỹ năng lấy từ TAB_Skill (u_SkillID / NormalAttID);
 * model RoleShapesID; ô 1..9 của TAB_Arrangment → lưới 0..8.
 */
@Service
public class OriginalMonsterBattleService {

    private final CombatTeamBuilderService teamBuilder;
    private final CombatEngineService combatEngine;
    private final OriginalHeroSkillAdapter skillAdapter;
    private final StatCalculatorService statCalc;

    public OriginalMonsterBattleService(CombatTeamBuilderService teamBuilder, CombatEngineService combatEngine,
                                        OriginalHeroSkillAdapter skillAdapter, StatCalculatorService statCalc) {
        this.teamBuilder = teamBuilder;
        this.combatEngine = combatEngine;
        this.skillAdapter = skillAdapter;
        this.statCalc = statCalc;
    }

    public BattleReportDto fight(PlayerProfile p, List<MonsterSpawn> spawns, LongFunction<Monster> monsters,
                                 LongFunction<OriginalHeroSkillLevel> skills, int stageNumber, String stageCode,
                                 String title, int fightGround, boolean bossShow, long seed) {
        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildActiveFormationTeam(p);
        return fightWithTeam(team, "Chưa bày trận", spawns, monsters, skills, stageNumber, stageCode, title, fightGround, bossShow, seed);
    }

    /** Đội Ra Trận, số hiệp theo TAB_FightGround.Round. */
    public BattleReportDto fight(PlayerProfile p, List<MonsterSpawn> spawns, LongFunction<Monster> monsters,
                                 LongFunction<OriginalHeroSkillLevel> skills, int stageNumber, String stageCode,
                                 String title, int fightGround, int maxRounds) {
        return fightWithTeam(teamBuilder.buildActiveFormationTeam(p), "Chưa bày trận", spawns, monsters, skills, stageNumber, stageCode, title, fightGround, false,
                System.nanoTime(), maxRounds, u -> { });
    }

    /** Đánh theo loại đội hình chuẩn {@code lineup_pb.LINEUPTYPE} (tích hợp I4); đội trống trả lỗi "Chưa bày trận". */
    public BattleReportDto fightForLineupType(PlayerProfile p, int lineupType, List<MonsterSpawn> spawns,
                                              LongFunction<Monster> monsters, LongFunction<OriginalHeroSkillLevel> skills,
                                              int stageNumber, String stageCode, String title,
                                              int fightGround, boolean bossShow, long seed) {
        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildModeFormationTeam(p, lineupType);
        return fightWithTeam(team, "Chưa bày trận", spawns, monsters, skills, stageNumber, stageCode, title, fightGround, bossShow, seed);
    }

    public BattleReportDto fightWithTeam(CombatTeamBuilderService.TeamBuild team, String emptyTeamMessage,
                                         List<MonsterSpawn> spawns, LongFunction<Monster> monsters,
                                         LongFunction<OriginalHeroSkillLevel> skills, int stageNumber, String stageCode,
                                         String title, int fightGround, boolean bossShow, long seed) {
        return fightWithTeam(team, emptyTeamMessage, spawns, monsters, skills, stageNumber, stageCode, title, fightGround, bossShow,
                seed, CombatEngineService.MAX_ROUNDS, u -> { });
    }

    /** maxRounds theo TAB_FightGround.Round; prepareEnemy chỉnh quái trước trận (máu còn lại, thuộc tính thêm). */
    public BattleReportDto fightWithTeam(CombatTeamBuilderService.TeamBuild team, String emptyTeamMessage,
                                         List<MonsterSpawn> spawns, LongFunction<Monster> monsters,
                                         LongFunction<OriginalHeroSkillLevel> skills, int stageNumber, String stageCode,
                                         String title, int fightGround, boolean bossShow, long seed, int maxRounds,
                                         java.util.function.Consumer<CombatUnit> prepareEnemy) {
        if (team == null || team.units().isEmpty()) {
            throw new IllegalArgumentException(emptyTeamMessage != null ? emptyTeamMessage : "Chưa bày trận");
        }
        List<CombatUnit> enemies = new ArrayList<>();
        List<Faction> factions = new ArrayList<>();
        for (MonsterSpawn s : spawns) {
            Monster m = monsters.apply(s.monsterId());
            if (m != null) factions.add(OriginalHeroStatCalculatorService.mapRaceToFaction(m.race()));
        }
        FactionAuraDto enemyAura = statCalc.computeFactionAura(factions);
        for (MonsterSpawn s : spawns) {
            Monster m = monsters.apply(s.monsterId());
            if (m == null) continue;
            enemies.add(monsterUnit(m, s.position(), bossShow && m.monsterType() != 0, skills));
        }
        if (enemies.isEmpty()) throw new IllegalStateException(title + " không có quái trong bảng gốc.");
        enemies.forEach(prepareEnemy);
        return combatEngine.simulateBattle(stageNumber, stageCode, title, "fightground_" + fightGround,
                team.units(), enemies, team.aura(), enemyAura, seed,
                new CombatEngineService.SideLoadout(team.artifactSpec(), team.duelDiskSpec(), team.supportSpec(),
                        team.vehicleSpec(), team.reinforcementUnit()),
                CombatEngineService.SideLoadout.NONE, maxRounds);
    }

    /** Quái TAB_Monster → đơn vị chiến đấu: chỉ số u_InitialAttribute là chỉ số cuối (2 HP, 3 Công, 4 Thủ, 5 Tốc, 102.. mở rộng). */
    public CombatUnit monsterUnit(Monster m, int position, boolean boss, LongFunction<OriginalHeroSkillLevel> skills) {
        Map<Integer, Long> a = m.attributes();
        long hp = Math.max(1L, a.getOrDefault(2, 1L));
        long atk = Math.max(1L, a.getOrDefault(3, 1L));
        long def = Math.max(0L, a.getOrDefault(4, 0L));
        int spd = (int) Math.max(1L, a.getOrDefault(5, 1L));
        List<OriginalHeroSkillLevel> active = new ArrayList<>();
        List<OriginalHeroSkillLevel> passive = new ArrayList<>();
        for (Long id : m.skillIds()) {
            OriginalHeroSkillLevel sk = skills.apply(id);
            if (sk != null && sk.type() == 2) active.add(sk);
            if (sk != null && sk.type() == 3) passive.add(sk);
        }
        active.sort(Comparator.comparingInt(OriginalHeroSkillLevel::startRound)
                .thenComparingInt(OriginalHeroSkillLevel::position));
        SkillDefinition s1 = active.size() >= 1 ? skillAdapter.compileActiveSkill(active.get(0)) : OriginalHeroSkillAdapter.unavailableSkill();
        SkillDefinition s2 = active.size() >= 2 ? skillAdapter.compileActiveSkill(active.get(1)) : OriginalHeroSkillAdapter.unavailableSkill();
        OriginalHeroSkillLevel normal = skills.apply(m.normalAttackId());
        long magic = active.stream().filter(k -> k.hurtType() == 2).count();
        long phys = active.stream().filter(k -> k.hurtType() == 1).count();
        boolean isMagic = magic != phys ? magic > phys : (normal != null && normal.hurtType() == 2);

        Map<TalentCode, Integer> talents = new java.util.EnumMap<>(TalentCode.class);
        for (Long id : m.skillIds()) {
            TalentCode code = TalentCode.ofMonsterSkill(id, isMagic);
            if (code != null) talents.merge(code, (int) Math.max(1L, Math.min(TalentCode.MAX_GRADE, id % 10L)), Math::max);
        }
        // u_InitialAttribute chưa gồm thiên phú (6.729 quái mang Kháng Bạo đều có thuộc tính 103 = 0)
        int swift = talents.getOrDefault(TalentCode.SWIFT_WIND, 0);
        if (swift > 0) {
            spd = (int) Math.round(spd * (1.0 + TalentCode.SWIFT_WIND.getPrimaryValue(swift)) + TalentCode.SWIFT_WIND.getSecondaryValue(swift));
        }
        double s = 10_000.0;
        HeroStatsDto stats = new HeroStatsDto(hp, atk, def, spd,
                a.getOrDefault(102, 0L) / s, a.getOrDefault(103, 0L) / s, a.getOrDefault(106, 15_000L) / s,
                a.getOrDefault(105, 10_000L) / s, a.getOrDefault(104, 0L) / s, 0.0,
                a.getOrDefault(109, 0L) / s, a.getOrDefault(110, 0L) / s, a.getOrDefault(107, 0L) / s,
                a.getOrDefault(108, 0L) / s, 0.0, a.getOrDefault(111, 0L) / s, m.fightValue());

        Faction faction = OriginalHeroStatCalculatorService.mapRaceToFaction(m.race());
        HeroRole role = OriginalHeroStatCalculatorService.mapHeroTypeToRole(m.heroType());
        HeroTemplate shell = new HeroTemplate("MONSTER_" + m.id(), m.name(), "", faction, role,
                m.quality() >= 5 ? Rarity.SSR : m.quality() >= 4 ? Rarity.SR : Rarity.R,
                (int) Math.min(Integer.MAX_VALUE, hp), (int) Math.min(Integer.MAX_VALUE, atk),
                (int) Math.min(Integer.MAX_VALUE, def), spd, stats.critRate(),
                normal == null || normal.name().isBlank() ? "Đánh thường" : normal.name(), s1, s2, "", "",
                0.0, 0.0, 0.0, 0, 0.0, null, "", "", 0.0,
                "sanim_" + m.shapeId(), faction.getColorHex(), "#ef4444");
        // TAB_Monster.u_Point/TAB_Arrangment dùng ô 1..9 → lưới 0..8 (ô 2,4,6,7,9 của Nhẫn Phong = 1,3,5,6,8).
        int cell = Math.max(0, Math.min(8, position - 1));
        CombatUnit enemy = new CombatUnit("E_" + cell, false, cell, shell, m.level(), Math.max(1, m.star()), 1, boss, stats,
                talents, false, isMagic);
        enemy.setCurseKit(skillAdapter.buildCurseKit(passive));
        List<OriginalHeroSkillLevel> allSkills = new ArrayList<>(active);
        allSkills.addAll(passive);
        enemy.setSkillExtras(skillAdapter.buildSkillExtras(allSkills));
        enemy.setThorAssistSpec(skillAdapter.buildThorAssistSpec(allSkills));
        enemy.setSoulBarrierExpireHealPct(skillAdapter.buildSoulBarrierExpireHealPct(allSkills));
        // Boss Hỗn Loạn 12511..12551: chữ số hàng chục là hệ bị nhắm, TAB_Effect[125x10] = 2500 (mô tả 12551 chép nhầm "Khoa Học")
        m.skillIds().stream().filter(id -> id >= 12511 && id <= 12551 && id % 10 == 1).findFirst().ifPresent(id ->
                enemy.setFactionSlayer(OriginalHeroStatCalculatorService.mapRaceToFaction((int) (id / 10 % 10)), 0.25));
        List<OriginalHeroSkillLevel> withNormal = new ArrayList<>(allSkills);
        withNormal.add(normal);
        enemy.setPassiveKit(HeroPassiveKit.of(withNormal));
        if (m.shapeId() >= 100000L && skillAdapter != null) {
            long heroId = m.shapeId() / 10L;
            if (heroId == 51502L || heroId == 51519L || heroId == 52513L || heroId == 43517L) {
                enemy.setTransformKit(skillAdapter.buildTransformKitForHeroId(heroId, Math.max(1, m.star()), "sanim_" + m.shapeId()));
            }
        }
        return enemy;
    }
}
