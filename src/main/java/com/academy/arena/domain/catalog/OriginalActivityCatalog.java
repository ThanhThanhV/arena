package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Catalog dữ liệu gốc cho C13 (Huy Hiệu Thợ Săn TAB_MainQuest + TAB_MainQuestAdv & Chiến Lệnh UIActivityFund)
 * và C11 (Quà Đăng Nhập 8 Ngày TAB_ActivityEightdays).
 */
@Component
public class OriginalActivityCatalog {

    public record ItemEntry(int itemId, long count) { }

    public record HunterTierDef(
            int id,
            String title,
            String desc,
            List<Integer> missionIds,
            int rewardItemId,
            long rewardCount,
            int picId,
            int banId,
            int jump
    ) { }

    public record HunterMissionDef(
            int id,
            int open,
            int type,
            int group,
            int index,
            String name,
            int param,
            int target,
            int dropId,
            int jumpId,
            int compareType,
            int order
    ) { }

    public record EightDayDef(
            int day,
            String title,
            boolean highlight,
            long heroId,
            String heroHead,
            List<ItemEntry> rewards
    ) { }

    public record WarPassTierDef(
            int level,
            int needExp,
            List<ItemEntry> freeRewards,
            List<ItemEntry> eliteRewards
    ) { }

    public record WarPassConfig(
            int eliteUnlockGemCost,
            int buyLevelGemCost,
            int expPerLevel,
            List<WarPassTierDef> tiers
    ) { }

    private final List<HunterTierDef> hunterTiers;
    private final Map<Integer, HunterTierDef> hunterTierById;
    private final List<HunterMissionDef> hunterMissions;
    private final Map<Integer, HunterMissionDef> hunterMissionById;
    private final List<EightDayDef> eightDays;
    private final Map<Integer, EightDayDef> eightDayByDay;
    private final WarPassConfig warPass;

    public OriginalActivityCatalog(ObjectMapper mapper) {
        try (InputStream is = new ClassPathResource("static/classic/data/original-activity.json").getInputStream()) {
            JsonNode root = mapper.readTree(is);

            List<HunterTierDef> tiers = new ArrayList<>();
            Map<Integer, HunterTierDef> tierMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("hunterTiers")) {
                List<Integer> mids = new ArrayList<>();
                for (JsonNode idNode : n.path("missionIds")) mids.add(idNode.asInt());
                HunterTierDef def = new HunterTierDef(
                        n.path("id").asInt(),
                        n.path("title").asText(""),
                        n.path("desc").asText(""),
                        Collections.unmodifiableList(mids),
                        n.path("rewardItemId").asInt(),
                        n.path("rewardCount").asLong(),
                        n.path("picId").asInt(),
                        n.path("banId").asInt(),
                        n.path("jump").asInt()
                );
                tiers.add(def);
                tierMap.put(def.id(), def);
            }
            this.hunterTiers = Collections.unmodifiableList(tiers);
            this.hunterTierById = Collections.unmodifiableMap(tierMap);

            List<HunterMissionDef> missions = new ArrayList<>();
            Map<Integer, HunterMissionDef> missionMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("hunterMissions")) {
                HunterMissionDef def = new HunterMissionDef(
                        n.path("id").asInt(),
                        n.path("open").asInt(),
                        n.path("type").asInt(),
                        n.path("group").asInt(),
                        n.path("index").asInt(),
                        n.path("name").asText(""),
                        n.path("param").asInt(),
                        Math.max(1, n.path("target").asInt(1)),
                        n.path("dropId").asInt(),
                        n.path("jumpId").asInt(),
                        n.path("compareType").asInt(1),
                        n.path("order").asInt()
                );
                missions.add(def);
                missionMap.put(def.id(), def);
            }
            this.hunterMissions = Collections.unmodifiableList(missions);
            this.hunterMissionById = Collections.unmodifiableMap(missionMap);

            List<EightDayDef> days = new ArrayList<>();
            Map<Integer, EightDayDef> dayMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("eightDays")) {
                EightDayDef def = new EightDayDef(
                        n.path("day").asInt(),
                        n.path("title").asText(""),
                        n.path("highlight").asBoolean(false),
                        n.path("heroId").asLong(0L),
                        n.path("heroHead").asText(""),
                        parseItems(n.path("rewards"))
                );
                days.add(def);
                dayMap.put(def.day(), def);
            }
            this.eightDays = Collections.unmodifiableList(days);
            this.eightDayByDay = Collections.unmodifiableMap(dayMap);

            JsonNode wp = root.path("warPass");
            List<WarPassTierDef> wpTiers = new ArrayList<>();
            for (JsonNode n : wp.path("tiers")) {
                wpTiers.add(new WarPassTierDef(
                        n.path("level").asInt(),
                        n.path("needExp").asInt(),
                        parseItems(n.path("freeRewards")),
                        parseItems(n.path("eliteRewards"))
                ));
            }
            this.warPass = new WarPassConfig(
                    wp.path("eliteUnlockGemCost").asInt(1280),
                    wp.path("buyLevelGemCost").asInt(100),
                    wp.path("expPerLevel").asInt(100),
                    Collections.unmodifiableList(wpTiers)
            );
        } catch (IOException e) {
            throw new IllegalStateException("Không thể nạp original-activity.json", e);
        }
    }

    private static List<ItemEntry> parseItems(JsonNode arr) {
        List<ItemEntry> list = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode x : arr) {
                int id = x.path("itemId").asInt(0);
                long cnt = x.path("count").asLong(0L);
                if (id > 0 && cnt > 0) list.add(new ItemEntry(id, cnt));
            }
        }
        return Collections.unmodifiableList(list);
    }

    public List<HunterTierDef> hunterTiers() { return hunterTiers; }
    public HunterTierDef hunterTier(int id) { return hunterTierById.get(id); }
    public int maxHunterLevel() { return hunterTiers.isEmpty() ? 32 : hunterTiers.get(hunterTiers.size() - 1).id(); }
    public List<HunterMissionDef> hunterMissions() { return hunterMissions; }
    public HunterMissionDef hunterMission(int id) { return hunterMissionById.get(id); }
    public List<EightDayDef> eightDays() { return eightDays; }
    public EightDayDef eightDay(int day) { return eightDayByDay.get(day); }
    public WarPassConfig warPass() { return warPass; }
}
