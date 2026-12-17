package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Dữ liệu VIP gốc trích từ TAB_VipPrivilege (22 mốc VIP 0..21), TAB_Vip (đặc quyền theo cấp),
 * TAB_VipShow (biểu ngữ theo cấp nhân vật) và TAB_GlobleValue[10393] (ngưỡng SVIP = 18).
 */
@Component
public class OriginalVipCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-vip.json";

    public record PrivilegeRule(String text, boolean isNew, boolean isUp) { }

    public record VipTier(
            int vip,
            long vipExp,
            int giftsId,
            int weekGiftsId,
            int costItemId,
            long costAmount,
            long originalCost,
            String title,
            int maxShowVip,
            int hangUpHours,
            int hangUpPlayerExpBonusPct,
            int hangUpHeroExpBonusPct,
            int fastFightBuy,
            int towerSweepBuy,
            int instanceBuy,
            List<PrivilegeRule> privileges
    ) { }

    public record VipShowBanner(int id, int roleLv, int minVip, int maxVip, int show, String description) { }

    private final int svipThreshold;
    private final List<VipTier> tiers;
    private final Map<Integer, VipTier> byVip;
    private final List<VipShowBanner> shows;

    public OriginalVipCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1 || !root.path("tiers").isArray()) {
                throw new IllegalStateException("original-vip.json không hợp lệ");
            }
            this.svipThreshold = Math.max(1, root.path("svipThreshold").asInt(18));
            List<VipTier> list = new ArrayList<>();
            Map<Integer, VipTier> map = new LinkedHashMap<>();
            for (JsonNode n : root.path("tiers")) {
                List<PrivilegeRule> rules = new ArrayList<>();
                for (JsonNode r : n.path("privileges")) {
                    rules.add(new PrivilegeRule(
                            r.path("text").asText(""),
                            r.path("isNew").asBoolean(false),
                            r.path("isUp").asBoolean(false)
                    ));
                }
                VipTier t = new VipTier(
                        n.path("vip").asInt(),
                        n.path("vipExp").asLong(),
                        n.path("giftsId").asInt(),
                        n.path("weekGiftsId").asInt(),
                        n.path("costItemId").asInt(8002),
                        n.path("costAmount").asLong(0),
                        n.path("originalCost").asLong(0),
                        n.path("title").asText(""),
                        n.path("maxShowVip").asInt(10),
                        n.path("hangUpHours").asInt(12),
                        n.path("hangUpPlayerExpBonusPct").asInt(0),
                        n.path("hangUpHeroExpBonusPct").asInt(0),
                        n.path("fastFightBuy").asInt(3),
                        n.path("towerSweepBuy").asInt(3),
                        n.path("instanceBuy").asInt(0),
                        List.copyOf(rules)
                );
                list.add(t);
                map.put(t.vip(), t);
            }
            List<VipShowBanner> showList = new ArrayList<>();
            for (JsonNode s : root.path("shows")) {
                showList.add(new VipShowBanner(
                        s.path("id").asInt(),
                        s.path("roleLv").asInt(),
                        s.path("minVip").asInt(),
                        s.path("maxVip").asInt(),
                        s.path("show").asInt(),
                        s.path("description").asText("")
                ));
            }
            this.tiers = Collections.unmodifiableList(list);
            this.byVip = Collections.unmodifiableMap(map);
            this.shows = Collections.unmodifiableList(showList);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public int svipThreshold() {
        return svipThreshold;
    }

    public int maxVipLevel() {
        return tiers.isEmpty() ? 0 : tiers.get(tiers.size() - 1).vip();
    }

    public List<VipTier> allTiers() {
        return tiers;
    }

    public VipTier get(int vipLevel) {
        return byVip.get(vipLevel);
    }

    public int vipLevelForExp(long vipExp) {
        int lv = 0;
        for (VipTier t : tiers) {
            if (vipExp >= t.vipExp()) {
                lv = t.vip();
            }
        }
        return lv;
    }

    public long nextVipExpForLevel(int currentVip) {
        VipTier next = byVip.get(currentVip + 1);
        if (next != null) {
            return next.vipExp();
        }
        VipTier cur = byVip.get(currentVip);
        return cur == null ? 0L : cur.vipExp();
    }

    /** Khớp g_checkShowSvip: VIP 0..18 là "VIP N", VIP > 18 là "SVIP (N-18)". */
    public String displayLabel(int vipLevel) {
        if (vipLevel > svipThreshold) {
            return "SVIP " + (vipLevel - svipThreshold);
        }
        return "VIP " + Math.max(0, vipLevel);
    }

    /** Tìm gợi ý TAB_VipShow phù hợp nhất với cấp nhân vật & cấp VIP hiện tại. */
    public String bannerFor(int playerLevel, int vipLevel) {
        VipShowBanner matched = null;
        for (VipShowBanner b : shows) {
            if (playerLevel >= b.roleLv() && vipLevel >= b.minVip() && vipLevel <= b.maxVip()) {
                matched = b;
            }
        }
        return matched == null ? "" : matched.description();
    }
}
