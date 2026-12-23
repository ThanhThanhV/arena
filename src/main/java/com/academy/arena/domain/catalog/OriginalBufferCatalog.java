package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.StatusEffectType;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;

/**
 * Danh mục read-only trích từ TAB_Buffer_1.lua & TAB_Buffer_2.lua của APK gốc
 * cho toàn bộ 1.569 buffer được 97 tướng canonical tham chiếu trong TAB_Skill.s_Script.
 */
@Component
public class OriginalBufferCatalog {

    private static final String RESOURCE = "classpath:static/classic/data/original-skill-buffers.json";

    public record BufferEntry(
            long id,
            int isShow,
            String showName,
            int flag,
            int type,
            int lastTime,
            int buffIcon,
            int coexistType,
            int coexistValue,
            String script
    ) { }

    private final Map<Long, BufferEntry> buffersById;

    public OriginalBufferCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        this.buffersById = load(mapper, resourceLoader);
    }

    private Map<Long, BufferEntry> load(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = mapper.readTree(input);
            JsonNode rows = root.path("buffers");
            if (root.path("schemaVersion").asInt(-1) != 1 || !rows.isArray() || rows.isEmpty()) {
                throw new IllegalStateException("Invalid original TAB_Buffer JSON at " + RESOURCE);
            }
            Map<Long, BufferEntry> map = new LinkedHashMap<>();
            for (JsonNode row : rows) {
                long id = row.path("id").asLong(0L);
                if (id <= 0L) continue;
                BufferEntry entry = new BufferEntry(
                        id,
                        row.path("isShow").asInt(0),
                        row.path("showName").asText(""),
                        row.path("flag").asInt(0),
                        row.path("type").asInt(0),
                        row.path("lastTime").asInt(0),
                        row.path("buffIcon").asInt(0),
                        row.path("coexistType").asInt(0),
                        row.path("coexistValue").asInt(0),
                        row.path("script").asText("")
                );
                map.put(id, entry);
            }
            return Collections.unmodifiableMap(map);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original TAB_Buffer definitions from " + RESOURCE, ex);
        }
    }

    public Optional<BufferEntry> find(long bufferId) {
        return Optional.ofNullable(buffersById.get(bufferId));
    }

    public int size() {
        return buffersById.size();
    }

    /**
     * Ánh xạ (TAB_Buffer.Type, s_Show) sang StatusEffectType của CombatEngineService.
     * Bảng ánh xạ dựa trên 1.569 buffer thực tế đã audit từ APK gốc.
     */
    public static StatusEffectType mapToStatusEffect(BufferEntry entry) {
        if (entry == null) return null;
        String lower = entry.showName() == null ? "" : entry.showName().toLowerCase(Locale.ROOT);
        if (entry.id() >= 44506310L && entry.id() <= 44506380L && entry.id() % 10L == 0L) {
            return StatusEffectType.DAMAGE_SHARE;
        }
        if (entry.id() >= 11512110L && entry.id() <= 11512180L && entry.id() % 10L == 0L) {
            return StatusEffectType.CALM;
        }
        return switch (entry.type()) {
            case 21 -> (lower.contains("thiêu") || lower.contains("cháy") || lower.contains("hỏa") || lower.contains("lửa"))
                    ? StatusEffectType.BURN
                    : StatusEffectType.BLEED;
            case 22 -> StatusEffectType.STUN;
            case 24 -> StatusEffectType.SPD_DOWN;
            case 27 -> StatusEffectType.DEF_DOWN;
            case 28 -> StatusEffectType.CRIT_UP;
            case 30, 301 -> StatusEffectType.ATK_DOWN;
            case 31, 43 -> StatusEffectType.ATK_UP;
            case 32, 45, 109 -> StatusEffectType.SHIELD;
            case 33 -> StatusEffectType.SILENCE;
            case 38 -> StatusEffectType.HEAL_BLOCK;
            case 39 -> StatusEffectType.PROVOKED;
            case 40 -> lower.contains("miễn s") ? StatusEffectType.DAMAGE_REDUCTION : StatusEffectType.DEF_UP;
            case 46 -> StatusEffectType.POISON;
            case 48 -> StatusEffectType.CURSE; // Lời nguyền: bộc phát trễ sau LastTime lượt, không trừ máu mỗi lượt
            case 56 -> StatusEffectType.FREEZE; // Giam cầm / Đóng băng
            case 63 -> StatusEffectType.ATK_DOWN; // Mù
            case 69 -> StatusEffectType.MAGIC_GUARD_DOWN; // "Tăng ST ma pháp" phải chịu (TAB_EffectShow[47])
            case 72 -> StatusEffectType.SPD_UP;
            default -> mapByNameFallback(lower, entry.flag());
        };
    }

    private static StatusEffectType mapByNameFallback(String lower, int flag) {
        if (lower.isBlank()) return null;
        if (lower.contains("choáng")) return StatusEffectType.STUN;
        if (lower.contains("đóng băng") || lower.contains("giam cầm") || lower.contains("hóa đá")) return StatusEffectType.FREEZE;
        if (lower.contains("trầm mặc") || lower.contains("câm lặng")) return StatusEffectType.SILENCE;
        if (lower.contains("thiêu đốt") || lower.contains("cháy")) return StatusEffectType.BURN;
        if (lower.contains("chảy máu") || lower.contains("mất hp") || lower.contains("xuất huyết")) return StatusEffectType.BLEED;
        if (lower.contains("trúng độc") || lower.contains("độc")) return StatusEffectType.POISON;
        if (lower.contains("phá giáp") || lower.contains("giảm thủ") || lower.contains("giảm phòng")) return StatusEffectType.DEF_DOWN;
        if (lower.contains("giảm công") || lower.contains("giảm tấn công")) return StatusEffectType.ATK_DOWN;
        if (lower.contains("giảm tốc")) return StatusEffectType.SPD_DOWN;
        if (lower.contains("cấm trị liệu") || lower.contains("cấm hồi")) return StatusEffectType.HEAL_BLOCK;
        if (lower.contains("khiêu khích")) return StatusEffectType.PROVOKED;
        if (lower.contains("khiên")) return StatusEffectType.SHIELD;
        if (lower.contains("miễn dịch") || lower.contains("miễn khống")) return StatusEffectType.IMMUNITY;
        if (lower.contains("tăng tấn công") || lower.contains("tăng công") || lower.contains("tăng s.thương")) return StatusEffectType.ATK_UP;
        if (lower.contains("tăng bạo")) return StatusEffectType.CRIT_UP;
        if (lower.contains("tăng tốc")) return StatusEffectType.SPD_UP;
        if (lower.contains("tăng thủ") || lower.contains("miễn s.thương")) return StatusEffectType.DEF_UP;
        return null;
    }
}
