package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * GĐ 6.0c — Catalog nhiệm vụ gốc (original-missions.json: TAB_DailyMission, TAB_DailyActive,
 * TAB_Achievement, TAB_MainTask, TAB_MainQuest, TAB_SigninReward).
 */
@Component
public class OriginalMissionCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-missions.json";

    public record DailyMission(int id, int openLevel, int type, String name, List<Integer> params,
                               int progress, int jumpId, int enliven, int dropId, int order) { }

    public record DailyActiveChest(int id, int enliven, int dropId) { }

    public record Achievement(int id, int openLevel, int type, int group, int index, String name,
                              List<Integer> params, int progress, int dropId, int jumpId,
                              int compareType, int order) { }

    public record MainTask(int id, int type, List<Integer> params, int progress, int dropId,
                           String description, int jump) { }

    public record MainQuest(int id, String title, String description, List<Integer> achievementIds,
                            int rewardItemId, long rewardCount, int jump) { }

    public record SigninDay(int day, int rewardItemId, long rewardCount, List<int[]> sumReward) { }

    private final List<DailyMission> dailyList;
    private final Map<Integer, DailyMission> dailyById;
    private final List<DailyActiveChest> dailyActiveList;
    private final Map<Integer, DailyActiveChest> dailyActiveById;
    private final List<Achievement> achievements;
    private final Map<Integer, Achievement> achievementById;
    private final Map<Integer, List<Achievement>> achievementsByGroup;
    private final List<MainTask> mainTasks;
    private final Map<Integer, MainTask> mainTaskById;
    private final List<MainQuest> mainQuests;
    private final List<SigninDay> signinDays;
    private final Map<Integer, SigninDay> signinByDay;

    public OriginalMissionCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);

            List<DailyMission> dList = new ArrayList<>();
            Map<Integer, DailyMission> dMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("daily")) {
                DailyMission dm = new DailyMission(
                        n.path("id").asInt(), n.path("open").asInt(1), n.path("type").asInt(),
                        n.path("name").asText(""), readIntList(n.path("param")),
                        Math.max(1, n.path("progress").asInt(1)), n.path("jumpId").asInt(),
                        n.path("enliven").asInt(), n.path("dropId").asInt(), n.path("order").asInt()
                );
                dList.add(dm);
                dMap.put(dm.id(), dm);
            }
            dList.sort(Comparator.comparingInt(DailyMission::order).thenComparingInt(DailyMission::id));

            List<DailyActiveChest> daList = new ArrayList<>();
            Map<Integer, DailyActiveChest> daMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("dailyActive")) {
                DailyActiveChest c = new DailyActiveChest(
                        n.path("id").asInt(), n.path("enliven").asInt(), n.path("dropId").asInt()
                );
                daList.add(c);
                daMap.put(c.id(), c);
            }
            daList.sort(Comparator.comparingInt(DailyActiveChest::enliven));

            List<Achievement> aList = new ArrayList<>();
            Map<Integer, Achievement> aMap = new LinkedHashMap<>();
            Map<Integer, List<Achievement>> aGroups = new LinkedHashMap<>();
            for (JsonNode n : root.path("achievements")) {
                Achievement a = new Achievement(
                        n.path("id").asInt(), n.path("open").asInt(1), n.path("type").asInt(),
                        n.path("group").asInt(), n.path("index").asInt(), n.path("name").asText(""),
                        readIntList(n.path("param")), Math.max(1, n.path("progress").asInt(1)),
                        n.path("dropId").asInt(), n.path("jumpId").asInt(),
                        n.path("compareType").asInt(), n.path("order").asInt()
                );
                aList.add(a);
                aMap.put(a.id(), a);
                aGroups.computeIfAbsent(a.group(), k -> new ArrayList<>()).add(a);
            }
            Map<Integer, List<Achievement>> frozenGroups = new LinkedHashMap<>();
            aGroups.forEach((g, list) -> {
                list.sort(Comparator.comparingInt(Achievement::index).thenComparingInt(Achievement::id));
                frozenGroups.put(g, Collections.unmodifiableList(list));
            });

            List<MainTask> mtList = new ArrayList<>();
            Map<Integer, MainTask> mtMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("mainTasks")) {
                MainTask mt = new MainTask(
                        n.path("id").asInt(), n.path("type").asInt(), readIntList(n.path("param")),
                        Math.max(1, n.path("progress").asInt(1)), n.path("dropId").asInt(),
                        n.path("description").asText(""), n.path("jump").asInt()
                );
                mtList.add(mt);
                mtMap.put(mt.id(), mt);
            }
            mtList.sort(Comparator.comparingInt(MainTask::id));

            List<MainQuest> mqList = new ArrayList<>();
            for (JsonNode n : root.path("mainQuests")) {
                JsonNode rew = n.path("levelUpReward");
                int rItem = rew.isArray() && rew.size() >= 1 ? rew.get(0).asInt(0) : 0;
                long rCnt = rew.isArray() && rew.size() >= 2 ? rew.get(1).asLong(0) : 0;
                mqList.add(new MainQuest(
                        n.path("id").asInt(), n.path("title").asText(""), n.path("description").asText(""),
                        readIntList(n.path("achievementIds")), rItem, rCnt, n.path("jump").asInt()
                ));
            }
            mqList.sort(Comparator.comparingInt(MainQuest::id));

            List<SigninDay> sList = new ArrayList<>();
            Map<Integer, SigninDay> sMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("signin")) {
                int day = n.path("day").asInt();
                JsonNode rew = n.path("reward");
                int rItem = rew.isArray() && rew.size() >= 1 ? rew.get(0).asInt(8001) : 8001;
                long rCnt = rew.isArray() && rew.size() >= 2 ? rew.get(1).asLong(1) : 1;
                List<int[]> sumList = new ArrayList<>();
                JsonNode sumNode = n.path("sumReward");
                if (sumNode.isArray()) {
                    for (JsonNode pair : sumNode) {
                        if (pair.isArray() && pair.size() >= 2 && pair.get(0).asInt(0) > 0 && pair.get(1).asInt(0) > 0) {
                            sumList.add(new int[]{pair.get(0).asInt(), pair.get(1).asInt()});
                        }
                    }
                }
                SigninDay sd = new SigninDay(day, rItem, rCnt, Collections.unmodifiableList(sumList));
                sList.add(sd);
                sMap.put(day, sd);
            }
            sList.sort(Comparator.comparingInt(SigninDay::day));

            this.dailyList = Collections.unmodifiableList(dList);
            this.dailyById = Collections.unmodifiableMap(dMap);
            this.dailyActiveList = Collections.unmodifiableList(daList);
            this.dailyActiveById = Collections.unmodifiableMap(daMap);
            this.achievements = Collections.unmodifiableList(aList);
            this.achievementById = Collections.unmodifiableMap(aMap);
            this.achievementsByGroup = Collections.unmodifiableMap(frozenGroups);
            this.mainTasks = Collections.unmodifiableList(mtList);
            this.mainTaskById = Collections.unmodifiableMap(mtMap);
            this.mainQuests = Collections.unmodifiableList(mqList);
            this.signinDays = Collections.unmodifiableList(sList);
            this.signinByDay = Collections.unmodifiableMap(sMap);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, ex);
        }
    }

    private static List<Integer> readIntList(JsonNode arr) {
        if (arr == null || !arr.isArray()) return List.of();
        List<Integer> out = new ArrayList<>(arr.size());
        for (JsonNode x : arr) out.add(x.asInt());
        return Collections.unmodifiableList(out);
    }

    public List<DailyMission> daily() { return dailyList; }
    public DailyMission dailyById(int id) { return dailyById.get(id); }
    public List<DailyActiveChest> dailyActive() { return dailyActiveList; }
    public DailyActiveChest dailyActiveById(int id) { return dailyActiveById.get(id); }
    public List<Achievement> achievements() { return achievements; }
    public Achievement achievementById(int id) { return achievementById.get(id); }
    public Map<Integer, List<Achievement>> achievementsByGroup() { return achievementsByGroup; }
    public List<MainTask> mainTasks() { return mainTasks; }
    public MainTask mainTaskById(int id) { return mainTaskById.get(id); }
    public List<MainQuest> mainQuests() { return mainQuests; }
    public List<SigninDay> signinDays() { return signinDays; }
    public SigninDay signinByDay(int day) { return signinByDay.get(day); }
}
