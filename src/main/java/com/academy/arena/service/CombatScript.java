package com.academy.arena.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Kịch bản chiến đấu gốc: {@code TAB_Skill.s_Script} → {@code TAB_Trigger} → {@code TAB_Buffer} → {@code TAB_Effect}
 * (original-combat-script.json, xuất bởi art-src/tools/hvbv_combat_script_export.py).
 *
 * <p>Cú pháp: {@code $op} chọn mục tiêu, {@code #id} chạy effect, {@code ?id} gắn buffer, {@code &id} đăng ký trigger;
 * {@code ^1(A)(B)} có đồng đội tử vong thì A, không thì B; {@code ~1(A_w)(B_w)} chọn ngẫu nhiên 1 nhánh theo trọng số.
 */
public final class CombatScript {

    /** {@code vals} = u_ParamVal1 {chủ thể 1 người thi triển / 2 người mang, ?, thuộc tính, phần vạn}; {@code cap} = u_ParamVal2. */
    public record Effect(int id, int type, int[] vals, int fixed, int[] cap, int[] params) {
        double pct() { return vals.length > 3 ? vals[3] / 10000.0 : fixed / 10000.0; }

        int owner() { return vals.length > 0 ? vals[0] : 1; }

        int attr() { return vals.length > 2 ? vals[2] : 0; }

        double capAtk() { return cap.length > 3 && cap[0] == 1 && cap[2] == 19 ? cap[3] / 10000.0 : 0.0; }

        int param(int i) { return i < params.length ? params[i] : 0; }
    }

    /** Một dòng TAB_Buffer. {@code flag}: 1 = buff xóa được, 2 = debuff thanh tẩy được, 0 / 3 = không gỡ được. */
    public record Buffer(int id, boolean visible, String name, int flag, int type, int rounds, int icon, int coexist,
                         int coexistValue, List<Effect> effects, List<Trigger> triggers, List<Integer> over) {
        /** u_OverValue {1}, hoặc phần thưởng ẩn một lượt không ghi OverValue ("sát thương lần này tăng"). */
        boolean endsAfterHit() { return over.contains(1) || !visible && type == 0 && rounds == 1 && over.isEmpty(); }

        boolean endsAfterAction() { return over.contains(5); }

        Effect effect(int type) { return effects.stream().filter(e -> e.type() == type).findFirst().orElse(null); }
    }

    /** Một dòng TAB_Trigger. {@code target}: 1 = mục tiêu, 2 = bản thân, 0 = script tự chọn đích. */
    public record Trigger(int[] event, int cond, int[] condArgs, int target, boolean control, double odds, Program script) {
        boolean on(int code) { return event.length > 0 && event[0] == code; }
    }

    public enum NodeKind { EFFECT, BUFFER, TRIGGER }

    public record Node(NodeKind kind, int id) {
        Effect effect() { return DATA.effects.get(id); }

        Buffer buffer() { return DATA.buffer(id); }

        List<Trigger> triggers() { return DATA.trigger(id); }
    }

    /** @param op mã chọn mục tiêu, 0 = theo đích của trigger */
    public record Step(int op, List<Node> nodes) {
        List<Effect> effects() {
            return nodes.stream().filter(n -> n.kind() == NodeKind.EFFECT).map(Node::effect).toList();
        }

        List<Trigger> triggers() {
            return nodes.stream().filter(n -> n.kind() == NodeKind.TRIGGER).flatMap(n -> n.triggers().stream()).toList();
        }
    }

    public record Branch(int weight, List<Step> steps) { }

    /** @param mode 0 = chạy lần lượt, '^' = có đồng đội tử vong, '~' = ngẫu nhiên theo trọng số */
    public record Program(char mode, List<Trigger> shared, List<Branch> branches) {
        static final Program EMPTY = new Program('\0', List.of(), List.of());

        boolean isEmpty() { return branches.isEmpty(); }
    }

    /** Dòng TAB_Skill của thẻ Duel Disk, Tiếp Ứng, Thẻ Tarot, Máy Dẫn Lực, Thế Thân, dạng biến hình. */
    public record Skill(int id, int group, int level, String name, int icon, String describe, String script, int cooldown) { }

    private static final Pattern STEP = Pattern.compile("(?:\\$(\\d+)\\|?)?((?:\\|?[#?&]\\d+)+)");
    private static final Pattern NODE = Pattern.compile("([#?&])(\\d+)");
    private static final Pattern BRANCH = Pattern.compile("\\(([^()]*)\\)");
    private static final Pattern WEIGHT = Pattern.compile("_(\\d+)$");
    private static final Data DATA = new Data();

    private CombatScript() { }

    private static final class Data {
        final Map<Integer, Effect> effects = new HashMap<>();
        final Map<Integer, Skill> skills = new HashMap<>();
        final Map<Integer, List<Integer>> cards = new HashMap<>();
        final JsonNode orbmentLevels;
        final JsonNode bufferRows;
        final JsonNode triggerRows;
        final Map<String, String> scriptFixes = new HashMap<>();
        final Map<Integer, Buffer> buffers = new ConcurrentHashMap<>();
        final Map<Integer, List<Trigger>> triggers = new ConcurrentHashMap<>();
        final Map<String, Program> programs = new ConcurrentHashMap<>();

        Data() {
            JsonNode root;
            try (InputStream in = CombatScript.class.getResourceAsStream("/static/classic/data/original-combat-script.json")) {
                if (in == null) throw new IllegalStateException("Thiếu original-combat-script.json");
                root = new ObjectMapper().readTree(in);
            } catch (IOException e) {
                throw new IllegalStateException("Không đọc được original-combat-script.json", e);
            }
            root.get("effects").fields().forEachRemaining(e -> {
                JsonNode v = e.getValue();
                int id = Integer.parseInt(e.getKey());
                effects.put(id, new Effect(id, v.get(0).asInt(), ints(v.get(1)), v.get(2).asInt(), ints(v.get(3)), ints(v.get(4))));
            });
            root.get("skills").fields().forEachRemaining(e -> {
                JsonNode v = e.getValue();
                int id = Integer.parseInt(e.getKey());
                skills.put(id, new Skill(id, v.get(0).asInt(), v.get(1).asInt(), v.get(2).asText(), v.get(3).asInt(),
                        v.get(4).asText(), v.get(5).asText(), v.get(6).asInt()));
            });
            root.get("cards").fields().forEachRemaining(e -> {
                List<Integer> ids = new ArrayList<>();
                e.getValue().forEach(x -> ids.add(x.asInt()));
                cards.put(Integer.parseInt(e.getKey()), ids);
            });
            orbmentLevels = root.get("orbmentLevels");
            bufferRows = root.get("buffers");
            triggerRows = root.get("triggers");
            root.path("scriptFixes").fields().forEachRemaining(e -> scriptFixes.put(e.getKey(), e.getValue().asText()));
        }

        Buffer buffer(int id) {
            Buffer known = buffers.get(id);
            if (known != null) return known;
            JsonNode v = bufferRows.get(String.valueOf(id));
            if (v == null) throw new IllegalArgumentException("Không có TAB_Buffer " + id);
            List<Effect> fx = new ArrayList<>();
            List<Trigger> tr = new ArrayList<>();
            Matcher m = NODE.matcher(v.get(8).asText());
            while (m.find()) {
                int ref = Integer.parseInt(m.group(2));
                if ("#".equals(m.group(1))) fx.add(effects.get(ref));
                else if ("&".equals(m.group(1))) tr.addAll(trigger(ref));
            }
            List<Integer> over = new ArrayList<>();
            v.get(9).forEach(o -> over.add(o.asInt()));
            Buffer b = new Buffer(id, v.get(0).asInt() == 1, v.get(1).asText(), v.get(2).asInt(), v.get(3).asInt(), v.get(4).asInt(),
                    v.get(5).asInt(), v.get(6).asInt(), v.get(7).asInt(), List.copyOf(fx), List.copyOf(tr), List.copyOf(over));
            buffers.put(id, b);
            return b;
        }

        List<Trigger> trigger(int id) {
            List<Trigger> known = triggers.get(id);
            if (known != null) return known;
            JsonNode rows = triggerRows.get(String.valueOf(id));
            if (rows == null) throw new IllegalArgumentException("Không có TAB_Trigger " + id);
            List<Trigger> out = new ArrayList<>();
            for (JsonNode r : rows) {
                out.add(new Trigger(ints(r.get(0)), r.get(1).asInt(), ints(r.get(2)), r.get(3).asInt(), r.get(4).asInt() == 1,
                        r.get(5).asDouble() / 100.0, program(r.get(6).asText())));
            }
            List<Trigger> frozen = List.copyOf(out);
            triggers.put(id, frozen);
            return frozen;
        }
    }

    private static int[] ints(JsonNode n) {
        List<Integer> out = new ArrayList<>();
        flatten(n, out);
        return out.stream().mapToInt(Integer::intValue).toArray();
    }

    private static void flatten(JsonNode n, List<Integer> out) {
        if (n.isArray()) n.forEach(x -> flatten(x, out));
        else if (n.isNumber()) out.add(n.asInt());
    }

    /** Dịch một s_Script; chuỗi rỗng / "null" trả về {@link Program#EMPTY}. */
    static Program program(String script) {
        if (script == null || script.isBlank() || "null".equalsIgnoreCase(script)) return Program.EMPTY;
        Program known = DATA.programs.get(script);
        if (known != null) return known;
        if (DATA.scriptFixes.containsKey(script)) return program(DATA.scriptFixes.get(script));
        int cut = script.indexOf('~') >= 0 ? script.indexOf('~') : script.indexOf('^');
        Program p;
        if (cut < 0) {
            p = new Program('\0', List.of(), List.of(new Branch(1, steps(script))));
        } else {
            List<Trigger> shared = steps(script.substring(0, cut)).stream().flatMap(s -> s.triggers().stream()).toList();
            List<Branch> branches = new ArrayList<>();
            Matcher m = BRANCH.matcher(script.substring(cut));
            while (m.find()) {
                Matcher w = WEIGHT.matcher(m.group(1));
                boolean weighted = w.find();
                branches.add(new Branch(weighted ? Integer.parseInt(w.group(1)) : 1,
                        steps(weighted ? m.group(1).substring(0, w.start()) : m.group(1))));
            }
            p = new Program(script.charAt(cut), shared, List.copyOf(branches));
        }
        DATA.programs.put(script, p);
        return p;
    }

    private static List<Step> steps(String text) {
        List<Step> out = new ArrayList<>();
        Matcher m = STEP.matcher(text);
        while (m.find()) {
            List<Node> nodes = new ArrayList<>();
            Matcher n = NODE.matcher(m.group(2));
            while (n.find()) {
                NodeKind kind = switch (n.group(1)) {
                    case "#" -> NodeKind.EFFECT;
                    case "?" -> NodeKind.BUFFER;
                    default -> NodeKind.TRIGGER;
                };
                int id = Integer.parseInt(n.group(2));
                // Bảng rỗng (effect 43 dùng chung) không chặn cả script
                if (kind != NodeKind.EFFECT || DATA.effects.containsKey(id)) nodes.add(new Node(kind, id));
            }
            out.add(new Step(m.group(1) == null ? 0 : Integer.parseInt(m.group(1)), List.copyOf(nodes)));
        }
        return List.copyOf(out);
    }

    /** Script dùng được: mọi id đều có trong bảng đã xuất (kỹ năng quái nhập từ nguồn khác có thể thiếu). */
    static boolean isKnown(String script) {
        if (script == null || script.isBlank() || "null".equalsIgnoreCase(script)) return false;
        Matcher m = NODE.matcher(script);
        boolean any = false;
        while (m.find()) {
            any = true;
            String id = m.group(2);
            boolean ok = switch (m.group(1)) {
                case "#" -> DATA.effects.containsKey(Integer.parseInt(id));
                case "?" -> DATA.bufferRows.has(id);
                default -> DATA.triggerRows.has(id);
            };
            if (!ok) return false;
        }
        return any;
    }

    public static Skill skill(int id) { return DATA.skills.get(id); }

    public static Skill skill(int group, int level) {
        return DATA.skills.values().stream().filter(s -> s.group() == group && s.level() == level).findFirst().orElse(null);
    }

    static Buffer buffer(int id) { return DATA.buffer(id); }

    /** Kỹ năng ra trận của thẻ (TAB_DuelCard.u_Skill); kỹ năng tiến hóa có script rỗng vì phần cường hóa đã nằm trong kỹ năng chính. */
    static Skill cardSkill(int cardId) {
        return DATA.cards.getOrDefault(cardId, List.of()).stream().map(DATA.skills::get)
                .filter(s -> s != null && !s.script().isBlank()).findFirst().orElse(null);
    }

    /** Cấp kỹ năng Máy Dẫn Lực theo tổng cấp ngọc đang khảm (TAB_OrbmentSkill.u_TotalLevel). */
    public static Skill orbmentSkill(int group, int totalGemLevel) {
        JsonNode rows = DATA.orbmentLevels.get(String.valueOf(group));
        if (rows == null) return null;
        int level = 0;
        for (JsonNode r : rows) if (totalGemLevel >= r.get(1).asInt()) level = Math.max(level, r.get(0).asInt());
        return skill(group, level);
    }
}
