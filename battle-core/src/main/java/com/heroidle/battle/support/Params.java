package com.heroidle.battle.support;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Đọc một object cấu hình có kiểm tra. Gọi {@link #done()} sau khi đọc xong: trường nào không ai đọc là gõ sai tên,
 * báo lỗi ngay lúc nạp thay vì âm thầm bỏ qua.
 */
public final class Params {
    private final String where;
    private final Map<?, ?> map;
    private final Set<String> read = new HashSet<>();

    public Params(String where, Object value) {
        this.where = where;
        if (!(value instanceof Map<?, ?> m)) throw new IllegalArgumentException(where + ": phải là object");
        this.map = m;
    }

    public IllegalArgumentException error(String message) { return new IllegalArgumentException(where + ": " + message); }
    public boolean has(String key) { read.add(key); return map.get(key) != null; }

    private Object raw(String key) { read.add(key); return map.get(key); }

    private <T> T typed(String key, Class<T> type) {
        Object v = raw(key);
        if (!type.isInstance(v)) throw error("'" + key + "' thiếu hoặc sai kiểu");
        return type.cast(v);
    }

    public String string(String key) { return typed(key, String.class); }
    public String string(String key, String fallback) { return has(key) ? string(key) : fallback; }
    public double number(String key) { return typed(key, Double.class); }
    public double number(String key, double fallback) { return has(key) ? number(key) : fallback; }
    public boolean flag(String key) { return has(key) && typed(key, Boolean.class); }

    public int integer(String key, int fallback, int min) {
        double v = number(key, fallback);
        if (v != Math.rint(v) || v < min) throw error("'" + key + "' phải là số nguyên từ " + min);
        return (int) v;
    }

    /** Tỷ lệ trong khoảng 0 đến 1. */
    public double chance(String key, double fallback) {
        double v = number(key, fallback);
        if (v < 0 || v > 1) throw error("'" + key + "' phải từ 0 đến 1");
        return v;
    }

    public <E extends Enum<E>> E choice(String key, Class<E> type) {
        String v = string(key);
        try { return Enum.valueOf(type, v); }
        catch (IllegalArgumentException e) { throw error("'" + key + "' = " + v + " không có trong " + Arrays.toString(type.getEnumConstants())); }
    }
    public <E extends Enum<E>> E choice(String key, Class<E> type, E fallback) { return has(key) ? choice(key, type) : fallback; }

    public Params object(String key) { return new Params(where + "." + key, raw(key)); }

    public List<Params> objects(String key) {
        List<Params> out = new ArrayList<>();
        if (!has(key)) return out;
        for (Object o : typed(key, List.class)) out.add(new Params(where + "." + key + "[" + out.size() + "]", o));
        return out;
    }
    public List<String> strings(String key) {
        List<String> out = new ArrayList<>();
        if (!has(key)) return out;
        for (Object o : typed(key, List.class)) out.add((String) o);
        return out;
    }

    public void done() {
        for (Object k : map.keySet()) if (!read.contains((String) k)) throw error("trường lạ '" + k + "'");
    }
}
