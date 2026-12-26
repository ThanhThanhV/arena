package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.OriginalHeroLoadoutDtos.OriginalHeroLoadoutDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroExpansionService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalHeroSoulService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.ResonanceService;
import com.academy.arena.service.ResonanceService.InheritKind;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

/** Kế Thừa Trang Bị (Luật 108): tướng Con dùng toàn bộ đồ của tướng Cha, đổi loại theo nghề và khóa ô. */
@SpringBootTest
@Transactional
class OriginalEquipInheritanceIntegrationTest {

    @Autowired private PlayerBootstrapService bootstrap;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private SigilRepository sigilRepo;
    @Autowired private TalentItemRepository talentRepo;
    @Autowired private RelicRepository relicRepo;
    @Autowired private FormationSlotRepository formationRepo;
    @Autowired private OriginalHeroExpansionStateRepository expansionRepo;
    @Autowired private OriginalEquipmentCatalog equipmentCatalog;
    @Autowired private OriginalHeroSourceCatalog sourceCatalog;
    @Autowired private OriginalC10Catalog c10;
    @Autowired private ResonanceService resonance;
    @Autowired private com.academy.arena.service.CombatTeamBuilderService teamBuilder;
    @Autowired private OriginalHeroLoadoutService loadouts;
    @Autowired private OriginalHeroSoulService souls;
    @Autowired private OriginalHeroCombatProfileService profiles;
    @Autowired private OriginalHeroExpansionService expansions;

    private long playerId;
    private OriginalHeroInstance parent; // Pháp Công
    private OriginalHeroInstance child;  // Vật Công

    @BeforeEach
    void setUp() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        p.setPlayerLevel(200);
        playerRepo.save(p);
        playerId = p.getId();
        parent = hero(heroOfClass(true), 13);
        child = hero(heroOfClass(false), 13);
        for (int type = 4001; type <= 4004; type++) equip(parent, type, 5, 3);
        sigil(parent, 0, SigilGrade.RED, TalentCode.SOUL_FOCUS, TalentCode.GREED);
        talent(parent, 0, TalentCode.ARCANE_POWER, 4);
        talent(parent, 1, TalentCode.SWIFT_WIND, 3);
        talent(parent, 2, TalentCode.GREED, 2); // dưới Cao Cấp
        relic(parent, RelicSlotType.CROWN);
        parent.writeSoulHoles(new int[]{2, 0, -1, -1});
        heroRepo.save(parent);
        OriginalHeroExpansionState st = expansionRepo.findByHeroInstanceId(parent.getId())
                .orElseGet(() -> new OriginalHeroExpansionState(playerId, parent.getId()));
        st.setTotemId(1);
        st.setTotemLevel(5);
        st.setOrbmentId(1);
        st.setOrbmentStar(2);
        expansionRepo.save(st);
    }

    @Test
    void childUsesEverythingFromParentWithConvertedClassSkillsAndLockedSlots() {
        SigilInstance ownSigil = sigil(child, 0, SigilGrade.GOLD, TalentCode.BRUTAL_CRIT, null);
        link();

        OriginalHeroLoadoutDto l = loadouts.getLoadout(child.getId());
        assertEquals(parent.getId(), l.inheritParentId());
        assertTrue(l.equipmentSlots().stream().allMatch(s -> s.inherited() && s.equipped() != null));
        assertTrue(l.runeSlots().stream().allMatch(s -> s.inherited()));
        assertEquals("VALOR", l.runeSlots().get(0).equipped().skill1Code(), "Chuyên Chú → Anh Dũng");
        assertEquals("LIFE_STEAL", l.runeSlots().get(0).equipped().skill2Code(), "Tham Lam → Hấp Thu");
        assertEquals("DAMAGE_AMP", l.talentSlots().get(0).talentCode(), "Ma Lực → Thần Lực");
        assertEquals(4, l.talentSlots().get(0).grade());
        assertEquals("SWIFT_WIND", l.talentSlots().get(1).talentCode());
        assertNull(l.talentSlots().get(2).talentCode(), "Thiên Phú dưới Cao Cấp không kế thừa được");
        assertTrue(l.talentSlots().get(2).inherited());
        assertEquals(1, l.equippedRelics().size());
        assertEquals(4, l.inheritedRelicSlots().size());

        // Phụ Linh của Cha cộng vào kỹ năng của Con
        assertEquals(List.of(2, 0, -1, -1), souls.getOverview(child.getId()).soulHoles());
        assertTrue(souls.getOverview(child.getId()).resonating());
        assertEquals(List.of(2, 0, -1, -1), profiles.getOwnedProfile(child.getId(), playerId).soulHoles());

        // Thẻ Tarot, Máy Dẫn Lực
        var exp = expansions.getOverview(child.getId());
        assertTrue(exp.gearInherited());
        assertEquals(1, exp.totem().totemId());
        assertEquals(5, exp.totem().level());
        assertEquals(1, exp.orbment().orbmentId());
        assertFalse(expansions.computeHeroAttrMap(child.getId()).isEmpty());

        // Mọi thao tác trên ô kế thừa bị chặn
        assertThrows(IllegalStateException.class, () -> loadouts.quickEquipEquipment(child.getId()));
        assertThrows(IllegalStateException.class, () -> loadouts.unequipRune(child.getId(), 0));
        assertThrows(IllegalStateException.class, () -> loadouts.forgetTalent(child.getId(), 0));
        assertThrows(IllegalStateException.class, () -> souls.recastHole(child.getId(), 1));
        assertThrows(IllegalStateException.class, () -> expansions.equipTotem(child.getId(), 0));
        assertThrows(IllegalStateException.class, () -> expansions.starUpOrbment(child.getId()));

        // Ra trận: Con mang đúng thiên phú đã đổi nghề
        formationRepo.deleteAll(formationRepo.findByPlayerIdOrderBySlotIndexAsc(playerId));
        formationRepo.flush();
        deploy(0, child);
        var unit = teamBuilder.buildModeFormationTeam(playerRepo.findById(playerId).orElseThrow(), 1).units().get(0);
        assertTrue(unit.hasTalent(TalentCode.DAMAGE_AMP));
        assertTrue(unit.hasTalent(TalentCode.VALOR));
        assertFalse(unit.hasTalent(TalentCode.ARCANE_POWER));

        // Đồ của Cha không bị đổi loại hay đổi chủ
        OriginalHeroLoadoutDto from = loadouts.getLoadout(parent.getId());
        assertEquals("ARCANE_POWER", from.talentSlots().get(0).talentCode());
        assertNull(from.inheritParentId());

        // Chuyển riêng ô Ấn Ký 1 về đồ của mình
        resonance.toggleEquipChildInheritance(1, 1, InheritKind.RUNE, 1, true);
        l = loadouts.getLoadout(child.getId());
        assertFalse(l.runeSlots().get(0).inherited());
        assertEquals(ownSigil.getId(), l.runeSlots().get(0).equipped().id());
        assertTrue(l.runeSlots().get(1).inherited());

        // Gỡ kế thừa: trở về đồ của mình
        resonance.removeEquipChild(1, 1);
        l = loadouts.getLoadout(child.getId());
        assertNull(l.inheritParentId());
        assertTrue(l.equipmentSlots().stream().allMatch(s -> s.equipped() == null));
        assertEquals(0, expansions.getOverview(child.getId()).totem().totemId());
    }

    @Test
    void relicDamageLineFollowsChildClass() {
        RelicInstance r = relic(parent, RelicSlotType.CHALICE);
        var def = c10.resolveTreasure(r);
        var magic = c10.getRandomAtts().stream().filter(a -> a.attType() == 15 && a.id() / 100 == 3).findFirst().orElseThrow();
        var other = c10.getRandomAtts().stream().filter(a -> a.attType() == 102 && a.id() / 100 == 3).findFirst().orElseThrow();
        List<OriginalC10Catalog.TreasureProp> props = new java.util.ArrayList<>();
        for (int i = 0; i < def.randomAtt().size(); i++) {
            props.add(new OriginalC10Catalog.TreasureProp(i == 0 ? magic.id() : other.id(), 100, 0));
        }
        r.setProps(OriginalC10Catalog.formatProps(props));
        relicRepo.save(r);
        link();

        RelicInstance seen = resonance.resolveEffectiveLoadout(playerId, child.getId(), List.of(), List.of(), List.of(), List.of())
                .relics().stream().filter(x -> x.getSlotType() == RelicSlotType.CHALICE).findFirst().orElseThrow();
        assertEquals(14, c10.getRandomAtt(c10.propsOf(seen, def).get(0).id()).attType());
        assertEquals(100, c10.propsOf(seen, def).get(0).value());
        assertEquals(15, c10.getRandomAtt(c10.propsOf(r, def).get(0).id()).attType());
    }

    @Test
    void assigningChildInSameLineupNeedsUnload() {
        formationRepo.deleteAll(formationRepo.findByPlayerIdOrderBySlotIndexAsc(playerId));
        formationRepo.flush();
        deploy(0, parent);
        FormationSlot slot = deploy(1, child);
        resonance.assignEquipParent(1, parent.getId());
        assertEquals(List.of("Đội Ra Trận"), resonance.checkChildLineups(1, child.getId()));
        assertThrows(IllegalStateException.class, () -> resonance.assignEquipChild(1, 1, child.getId(), false));
        resonance.assignEquipChild(1, 1, child.getId(), true);
        assertNull(formationRepo.findById(slot.getId()).orElseThrow().getOriginalHeroInstanceId());
    }

    private void link() {
        resonance.assignEquipParent(1, parent.getId());
        resonance.assignEquipChild(1, 1, child.getId(), true);
    }

    private long heroOfClass(boolean magic) {
        for (long id : new long[]{11512L, 11513L, 11514L, 21512L, 22513L, 31510L, 31511L, 12516L, 23509L}) {
            var b = sourceCatalog.getBaseProfile(id);
            if ((b.type() == 2 || b.type() == 4) == magic && b.talentSlots().size() >= 3 && b.runeSlots().size() >= 2) return id;
        }
        throw new AssertionError("Không có tướng mẫu");
    }

    private OriginalHeroInstance hero(long id, int stars) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(id);
        h.setLevel(340);
        h.setBreakthrough(6);
        h.setStars(stars);
        return heroRepo.save(h);
    }

    private void equip(OriginalHeroInstance h, int type, int quality, int star) {
        OriginalEquipmentInstance e = new OriginalEquipmentInstance();
        e.setPlayerId(playerId);
        e.setConfigId(equipmentCatalog.getByType(type).stream()
                .filter(d -> d.quality() == quality && d.star() == star).findFirst().orElseThrow().configId());
        e.setEquippedOriginalHeroInstanceId(h.getId());
        e.setEquippedSlotIndex(type - 4001);
        equipRepo.save(e);
    }

    private SigilInstance sigil(OriginalHeroInstance h, int slot, SigilGrade grade, TalentCode a, TalentCode b) {
        SigilInstance s = new SigilInstance();
        s.setPlayerId(playerId);
        s.setSigilType(SigilType.ATTACK);
        s.setGrade(grade);
        s.setSkill1Code(a);
        s.setSkill1Grade(3);
        s.setSkill2Code(b);
        s.setSkill2Grade(b == null ? null : 2);
        s.setRefineLevel(1);
        s.setEquippedOriginalHeroInstanceId(h.getId());
        s.setEquippedSlotIndex(slot);
        return sigilRepo.save(s);
    }

    private void talent(OriginalHeroInstance h, int slot, TalentCode code, int grade) {
        TalentItemInstance t = new TalentItemInstance();
        t.setPlayerId(playerId);
        t.setTalentCode(code);
        t.setGrade(grade);
        t.setEquippedOriginalHeroInstanceId(h.getId());
        t.setEquippedSlotIndex(slot);
        talentRepo.save(t);
    }

    private RelicInstance relic(OriginalHeroInstance h, RelicSlotType slot) {
        RelicInstance r = new RelicInstance();
        r.setPlayerId(playerId);
        r.setSlotType(slot);
        r.setSetType(RelicSetType.values()[0]);
        r.setGrade(RelicGrade.LEGENDARY);
        r.setStars(3);
        r.setEquippedOriginalHeroInstanceId(h.getId());
        return relicRepo.save(r);
    }

    private FormationSlot deploy(int index, OriginalHeroInstance h) {
        FormationSlot s = new FormationSlot();
        s.setPlayerId(playerId);
        s.setSlotIndex(index);
        s.setOriginalHeroInstanceId(h.getId());
        return formationRepo.save(s);
    }
}
