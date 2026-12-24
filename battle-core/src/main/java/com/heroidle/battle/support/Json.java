package com.heroidle.battle.support;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Đọc / ghi JSON tối giản để core không phụ thuộc thư viện nào. Số đọc ra là Double. */
public final class Json {
    private final String s;
    private int i;

    private Json(String s) { this.s = s; }

    public static Object parse(String text) {
        Json p = new Json(text);
        Object v = p.value();
        p.ws();
        if (p.i != p.s.length()) throw p.err("thừa ký tự");
        return v;
    }

    private IllegalArgumentException err(String m) { return new IllegalArgumentException("JSON: " + m + " tại vị trí " + i); }
    private void ws() { while (i < s.length() && Character.isWhitespace(s.charAt(i))) i++; }
    private char peek() { ws(); if (i >= s.length()) throw err("hết dữ liệu"); return s.charAt(i); }
    private void eat(char c) { if (peek() != c) throw err("cần '" + c + "'"); i++; }

    private Object value() {
        char c = peek();
        if (c == '{') {
            Map<String, Object> m = new LinkedHashMap<>();
            i++;
            if (peek() == '}') { i++; return m; }
            while (true) {
                peek();
                String k = string();
                eat(':');
                if (m.containsKey(k)) throw err("trùng khóa " + k);
                m.put(k, value());
                if (peek() == ',') { i++; continue; }
                eat('}');
                return m;
            }
        }
        if (c == '[') {
            List<Object> l = new ArrayList<>();
            i++;
            if (peek() == ']') { i++; return l; }
            while (true) {
                l.add(value());
                if (peek() == ',') { i++; continue; }
                eat(']');
                return l;
            }
        }
        if (c == '"') return string();
        for (String w : new String[]{"true", "false", "null"}) {
            if (s.startsWith(w, i)) { i += w.length(); return w.equals("null") ? null : (Object) w.equals("true"); }
        }
        int b = i;
        while (i < s.length() && "+-.eE0123456789".indexOf(s.charAt(i)) >= 0) i++;
        if (b == i) throw err("giá trị lạ");
        return Double.valueOf(s.substring(b, i));
    }

    private String string() {
        eat('"');
        StringBuilder b = new StringBuilder();
        while (true) {
            if (i >= s.length()) throw err("chuỗi chưa đóng");
            char c = s.charAt(i++);
            if (c == '"') return b.toString();
            if (c != '\\') { b.append(c); continue; }
            char e = s.charAt(i++);
            switch (e) {
                case 'n' -> b.append('\n');
                case 't' -> b.append('\t');
                case 'r' -> b.append('\r');
                case 'b' -> b.append('\b');
                case 'f' -> b.append('\f');
                case 'u' -> { b.append((char) Integer.parseInt(s.substring(i, i + 4), 16)); i += 4; }
                default -> b.append(e);
            }
        }
    }

    public static String write(Object v) {
        StringBuilder b = new StringBuilder();
        write(v, b);
        return b.toString();
    }

    private static void write(Object v, StringBuilder b) {
        if (v instanceof Map<?, ?> m) {
            b.append('{');
            String sep = "";
            for (var e : m.entrySet()) { b.append(sep); write(String.valueOf(e.getKey()), b); b.append(':'); write(e.getValue(), b); sep = ","; }
            b.append('}');
        } else if (v instanceof Iterable<?> l) {
            b.append('[');
            String sep = "";
            for (Object o : l) { b.append(sep); write(o, b); sep = ","; }
            b.append(']');
        } else if (v == null || v instanceof Number || v instanceof Boolean) {
            b.append(v);
        } else {
            b.append('"');
            for (char c : v.toString().toCharArray()) {
                if (c == '"' || c == '\\') b.append('\\').append(c);
                else if (c < 32) b.append(String.format("\\u%04x", (int) c));
                else b.append(c);
            }
            b.append('"');
        }
    }
}
