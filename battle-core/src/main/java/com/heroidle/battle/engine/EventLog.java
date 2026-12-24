package com.heroidle.battle.engine;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** Ghi sự kiện cho client và bộ đếm cho mô phỏng. */
public final class EventLog {
    private final List<Map<String, Object>> events = new ArrayList<>();
    private final Map<String, Integer> counters = new TreeMap<>();

    /** Cặp có giá trị null thì bỏ qua. */
    public void add(String type, Object... keyValues) {
        Map<String, Object> e = new LinkedHashMap<>();
        e.put("t", type);
        for (int i = 0; i < keyValues.length; i += 2) if (keyValues[i + 1] != null) e.put((String) keyValues[i], keyValues[i + 1]);
        events.add(e);
    }

    void count(String key) { counters.merge(key, 1, Integer::sum); }

    List<Map<String, Object>> events() { return events; }
    Map<String, Integer> counters() { return counters; }
}
