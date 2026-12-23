package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalArtifactCatalog;
import com.academy.arena.domain.catalog.OriginalArtifactSkinCatalog;
import com.academy.arena.domain.catalog.OriginalArtifactSkinCatalog.Pair;
import com.academy.arena.domain.catalog.OriginalArtifactSkinCatalog.Skin;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalArtifactState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalArtifactDtos.AttrDto;
import com.academy.arena.dto.OriginalArtifactSkinDtos.SkinDto;
import com.academy.arena.dto.OriginalArtifactSkinDtos.SkinItemDto;
import com.academy.arena.dto.OriginalArtifactSkinDtos.SkinOverviewDto;
import com.academy.arena.repository.OriginalArtifactStateRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * Thần Khí Ảo Hóa (UIMagicMagically.lua, TAB_ArtifactTrans).
 * Ảo Hóa đã mở cộng thuộc tính cho toàn đội dù có đang mang hay không; mang vào Thần Khí thì đổi tên,
 * hình dáng và hiệu ứng ra chiêu trong trận, kỹ năng vẫn là của Thần Khí gốc.
 */
@Service
public class OriginalArtifactSkinService {

    static final int SOUL = 1054;
    static final int BROKEN_SOUL = 1134;

    /** id = dòng TAB_ArtifactTrans; until = epoch ms, 0 là vĩnh viễn. */
    static class Owned {
        public int id;
        public long until;
    }

    static class SkinState {
        public Map<Integer, Owned> owned = new TreeMap<>();
        /** Thần Khí → loại Ảo Hóa đang mang. */
        public Map<Integer, Integer> worn = new TreeMap<>();
    }

    private final OriginalArtifactSkinCatalog catalog;
    private final OriginalArtifactCatalog artifacts;
    private final OriginalItemCatalog items;
    private final OriginalArtifactStateRepository stateRepo;
    private final OriginalRewardService rewards;
    private final PlayerBootstrapService bootstrap;
    private final ObjectProvider<OriginalArtifactService> artifactService;
    private final ObjectMapper om;
    private final boolean testStock;

    public OriginalArtifactSkinService(OriginalArtifactSkinCatalog catalog, OriginalArtifactCatalog artifacts, OriginalItemCatalog items,
                                       OriginalArtifactStateRepository stateRepo, OriginalRewardService rewards,
                                       PlayerBootstrapService bootstrap, ObjectProvider<OriginalArtifactService> artifactService, ObjectMapper om,
                                       @Value("${academy.dev.keep-resources:false}") boolean keepResources,
                                       @Value("${academy.starter.test-mode:false}") boolean starterTestMode) {
        this.catalog = catalog;
        this.artifacts = artifacts;
        this.items = items;
        this.stateRepo = stateRepo;
        this.rewards = rewards;
        this.bootstrap = bootstrap;
        this.artifactService = artifactService;
        this.om = om;
        this.testStock = keepResources || starterTestMode;
    }

    // ------------------------------------------------------------------ dùng trong chỉ số và trận đấu

    /** Tổng thuộc tính của mọi Ảo Hóa còn hiệu lực (theo id TAB_Attribute). */
    public Map<Integer, Long> attrs(OriginalArtifactState st) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        long now = System.currentTimeMillis();
        for (Owned o : read(st).owned.values()) {
            Skin s = catalog.skin(o.id);
            if (s != null && active(o, now)) s.attrs().forEach(a -> sum.merge(a.id(), a.value(), Long::sum));
        }
        return sum;
    }

    /** Ảo Hóa mà Thần Khí này đang mang, null nếu không có hoặc đã hết hạn. */
    public Skin wornBy(OriginalArtifactState st, int artifactId) {
        SkinState s = read(st);
        Integer type = s.worn.get(artifactId);
        Owned o = type == null ? null : s.owned.get(type);
        return o != null && active(o, System.currentTimeMillis()) ? catalog.skin(o.id) : null;
    }

    private static boolean active(Owned o, long now) {
        return o.until == 0 || o.until > now;
    }

    // ------------------------------------------------------------------ API

    @Transactional
    public SkinOverviewDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = open(p);
        if (testStock) {
            topUp(p, SOUL, 60_000L);
            topUp(p, BROKEN_SOUL, 1_000L);
            catalog.types().stream().map(catalog::trial).filter(java.util.Objects::nonNull).forEach(t -> topUp(p, t.itemId(), 1L));
        }
        return dto(p, st, null);
    }

    /** ARTIFACT_SKIN_ACTIVATE: mở vĩnh viễn bằng Huyễn Hồn Thần; đang dùng thử thì thay bằng bản vĩnh viễn. */
    @Transactional
    public SkinOverviewDto activate(int type) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = open(p);
        SkinState s = read(st);
        Skin first = requireType(type);
        Owned had = s.owned.get(type);
        if (had != null && had.until == 0) throw new IllegalStateException(first.name() + " đã mở khóa vĩnh viễn.");
        pay(p, first.activate());
        Owned o = new Owned();
        o.id = first.id();
        s.owned.put(type, o);
        write(st, s);
        return dto(p, st, "Kích hoạt thành công " + first.name());
    }

    /** Dùng thẻ 7 ngày: có hiệu lực ngay, hết hạn trả lại Huyễn Hồn Thần theo u_Return. */
    @Transactional
    public SkinOverviewDto useTrial(int type) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = open(p);
        SkinState s = read(st);
        requireType(type);
        Skin trial = catalog.trial(type);
        if (trial == null) throw new IllegalStateException("Ảo Hóa này không có bản dùng thử.");
        if (s.owned.containsKey(type)) throw new IllegalStateException(trial.name() + " đang có hiệu lực.");
        pay(p, new Pair(trial.itemId(), 1L));
        Owned o = new Owned();
        o.id = trial.id();
        o.until = System.currentTimeMillis() + trial.hours() * 3_600_000L;
        s.owned.put(type, o);
        write(st, s);
        return dto(p, st, "Kích hoạt thành công " + trial.name());
    }

    /** ARTIFACT_SKIN_LV: costIndex 0 trả Huyễn Hồn Thần, 1 trả Ảo Hồn khuyết thiếu (usetype của client gốc). */
    @Transactional
    public SkinOverviewDto levelUp(int type, int costIndex) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = open(p);
        SkinState s = read(st);
        Owned o = s.owned.get(type);
        Skin cur = o == null ? null : catalog.skin(o.id);
        if (cur == null) throw new IllegalStateException("Cần kích hoạt Ảo Hóa trước.");
        if (!cur.permanent()) throw new IllegalStateException("Bản dùng thử không tăng cấp được, hãy chuyển sang vĩnh viễn.");
        Skin next = catalog.permanent(type, cur.level() + 1);
        if (next == null) throw new IllegalStateException(cur.name() + " đã đạt cấp tối đa.");
        if (costIndex < 0 || costIndex >= cur.upCosts().size()) throw new IllegalArgumentException("Loại nguyên liệu không hợp lệ.");
        pay(p, cur.upCosts().get(costIndex));
        o.id = next.id();
        write(st, s);
        return dto(p, st, next.name() + " đạt cấp " + next.level());
    }

    /** ARTIFACT_SKIN_CHANG: mỗi hình dáng chỉ ở trên một Thần Khí; type = 0 là hủy ảo hóa. */
    @Transactional
    public SkinOverviewDto wear(int artifactId, int type) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalArtifactState st = open(p);
        SkinState s = read(st);
        OriginalArtifactCatalog.ArtifactDef def = artifacts.artifact(artifactId);
        if (def == null) throw new IllegalArgumentException("Không tìm thấy Thần Khí #" + artifactId);
        if (!artifactService.getObject().isUnlocked(st, artifactId)) throw new IllegalStateException("Cần mở khóa Thần Khí " + def.name() + " trước.");
        String msg;
        if (type == 0) {
            s.worn.remove(artifactId);
            msg = def.name() + " đã hủy ảo hóa";
        } else {
            Owned o = s.owned.get(type);
            if (o == null) throw new IllegalStateException("Cần kích hoạt Ảo Hóa trước.");
            s.worn.values().removeIf(t -> t == type);
            s.worn.put(artifactId, type);
            msg = def.name() + " đã ảo hóa thành " + catalog.skin(o.id).name();
        }
        write(st, s);
        return dto(p, st, msg);
    }

    // ------------------------------------------------------------------ nội bộ

    private OriginalArtifactState open(PlayerProfile p) {
        OriginalArtifactState st = artifactService.getObject().ensureInitialized(p);
        SkinState s = read(st);
        long now = System.currentTimeMillis();
        List<Integer> expired = s.owned.entrySet().stream().filter(e -> !active(e.getValue(), now)).map(Map.Entry::getKey).toList();
        if (expired.isEmpty()) return st;
        List<OriginalDropService.ItemStack> back = new ArrayList<>();
        for (int type : expired) {
            Skin gone = catalog.skin(s.owned.remove(type).id);
            s.worn.values().removeIf(t -> t == type);
            if (gone != null) gone.refund().forEach(r -> back.add(new OriginalDropService.ItemStack(r.id(), r.value())));
        }
        write(st, s);
        if (!back.isEmpty()) rewards.grant(p, back);
        return st;
    }

    private Skin requireType(int type) {
        Skin s = catalog.permanent(type, 1);
        if (s == null) throw new IllegalArgumentException("Không tìm thấy Ảo Hóa #" + type);
        return s;
    }

    private void pay(PlayerProfile p, Pair cost) {
        rewards.addStack(p.getId(), cost.id(), -cost.value());
    }

    private void topUp(PlayerProfile p, int itemId, long min) {
        long have = rewards.stackCount(p.getId(), itemId);
        if (have < min) rewards.addStack(p.getId(), itemId, min - have);
    }

    private SkinState read(OriginalArtifactState st) {
        if (st == null || st.getSkinsJson() == null || st.getSkinsJson().isBlank()) return new SkinState();
        try {
            return om.readValue(st.getSkinsJson(), SkinState.class);
        } catch (Exception e) {
            throw new IllegalStateException("Không đọc được trạng thái Ảo Hóa.", e);
        }
    }

    private void write(OriginalArtifactState st, SkinState s) {
        try {
            st.setSkinsJson(om.writeValueAsString(s));
            stateRepo.save(st);
        } catch (com.fasterxml.jackson.core.JsonProcessingException e) {
            throw new IllegalStateException("Không lưu được trạng thái Ảo Hóa.", e);
        }
    }

    private SkinItemDto item(PlayerProfile p, Pair c) {
        var it = items.get(c.id());
        return new SkinItemDto(c.id(), it == null ? "#" + c.id() : it.name().trim(), it == null ? c.id() : (int) it.icon(),
                it == null ? 4 : it.quality(), rewards.stackCount(p.getId(), c.id()), c.value());
    }

    AttrDto attrDto(int id, long value) {
        OriginalArtifactSkinCatalog.AttrMeta m = catalog.attr(id);
        return new AttrDto(id, m.name(), m.icon(), m.percent(), value);
    }

    private SkinOverviewDto dto(PlayerProfile p, OriginalArtifactState st, String message) {
        SkinState s = read(st);
        List<SkinDto> out = new ArrayList<>();
        for (int type : catalog.types()) {
            Owned o = s.owned.get(type);
            Skin cur = o == null ? catalog.permanent(type, 1) : catalog.skin(o.id);
            Skin trial = catalog.trial(type);
            boolean forever = o != null && o.until == 0;
            int worn = s.worn.entrySet().stream().filter(e -> e.getValue() == type).map(Map.Entry::getKey).findFirst().orElse(0);
            out.add(new SkinDto(type, cur.id(), cur.name(), cur.shape(), cur.desc(), o != null, o == null ? 0 : o.until,
                    cur.level(), catalog.maxLevel(type), cur.attrs().stream().map(a -> attrDto(a.id(), a.value())).toList(),
                    forever ? null : item(p, catalog.permanent(type, 1).activate()),
                    forever ? cur.upCosts().stream().map(c -> item(p, c)).toList() : List.of(),
                    o != null || trial == null ? null : item(p, new Pair(trial.itemId(), 1L)), worn));
        }
        List<AttrDto> total = attrs(st).entrySet().stream().map(e -> attrDto(e.getKey(), e.getValue())).toList();
        return new SkinOverviewDto(out, total, message);
    }
}
