package com.academy.arena.domain.catalog;

import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/** Sự kiện theo mốc và đổi quà, định nghĩa trong event-goals.json. Mốc và phần thưởng do dự án tự đặt (Q74). */
@Component
public class EventGoalCatalog {

    public enum When { ALWAYS, NEWBIE, WEEK }

    /** Số ngày tới thứ Hai đầu tiên của lịch epoch (1970-01-05). */
    private static final long FIRST_MONDAY = 4;
    private static final int DEFAULT_WEEKS = 4;

    /** counter: mã loại nhiệm vụ, hoặc LEVEL / SPEND / LOGIN; rỗng với hàng đổi quà. day: mốc của ngày thứ mấy (sự kiện tân thủ). */
    public record Row(String counter, int goal, String text, String jump, int day, List<ItemStack> cost, List<ItemStack> award) { }

    /** slot / weeks: mở ở tuần thứ slot trong vòng weeks tuần; days: số ngày của sự kiện tân thủ. */
    public record Event(String id, String name, String layout, int banner, int icon, int level, When when, int slot, int weeks, int days, String reset, boolean trade, String desc, List<Row> rows) {
        public boolean openOn(LocalDate day) { return when != When.WEEK || Math.floorMod(week(day), weeks) == slot; }
    }

    private final List<Event> events = new ArrayList<>();

    public EventGoalCatalog(ObjectMapper mapper) {
        for (JsonNode n : OriginalMonsterBook.read(mapper, "event-goals.json").path("events")) {
            String[] w = n.path("when").asText().split("[:/]");
            When when = When.valueOf(w[0].toUpperCase());
            List<Row> rows = new ArrayList<>();
            for (JsonNode r : n.path("rows")) {
                String text = r.path("text").asText().replace("{n}", String.format("%,d", r.path("n").asInt()).replace(',', '.'));
                rows.add(new Row(r.path("c").asText(), r.path("n").asInt(), text, r.path("jump").asText(), r.path("day").asInt(), EventStoreCatalog.stacks(r.path("cost")), EventStoreCatalog.stacks(r.path("award"))));
            }
            events.add(new Event(n.path("id").asText(), n.path("name").asText(), n.path("layout").asText(), n.path("banner").asInt(), n.path("icon").asInt(), n.path("level").asInt(), when,
                    when == When.WEEK ? Integer.parseInt(w[1]) : 0, w.length > 2 ? Integer.parseInt(w[2]) : DEFAULT_WEEKS, when == When.NEWBIE ? Integer.parseInt(w[1]) : 0,
                    n.path("reset").asText(), "trade".equals(n.path("kind").asText()), n.path("desc").asText(), List.copyOf(rows)));
        }
    }

    public List<Event> events() { return events; }

    public Event event(String id) {
        return events.stream().filter(e -> e.id().equals(id)).findFirst().orElseThrow(() -> new IllegalArgumentException("Không có sự kiện này."));
    }

    /** Số thứ tự tuần (bắt đầu thứ Hai). */
    public static long week(LocalDate day) { return Math.floorDiv(day.with(DayOfWeek.MONDAY).toEpochDay() - FIRST_MONDAY, 7); }
}
