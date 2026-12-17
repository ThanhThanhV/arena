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
 * TAB_Mail gốc (114 mẫu thư) + TAB_GlobleValue[60] (tối đa 40 thư) & [61] (hạn 30 ngày).
 * Trích bởi art-src/tools/hvbv_original_tables.py từ APK gốc.
 */
@Component
public class OriginalMailCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-mail.json";

    public record MailTemplate(
            int id,
            String title,
            String content,
            String from,
            List<String> excel,
            List<String> field
    ) { }

    private final int maxMailCount;
    private final int expireDays;
    private final Map<Integer, MailTemplate> templates;

    public OriginalMailCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1 || !root.path("mails").isArray()) {
                throw new IllegalStateException("original-mail.json không hợp lệ");
            }
            this.maxMailCount = Math.max(1, root.path("maxMailCount").asInt(40));
            this.expireDays = Math.max(1, root.path("expireDays").asInt(30));
            Map<Integer, MailTemplate> map = new LinkedHashMap<>();
            for (JsonNode n : root.path("mails")) {
                List<String> excel = new ArrayList<>();
                for (JsonNode e : n.path("excel")) {
                    excel.add(e.asText(""));
                }
                List<String> field = new ArrayList<>();
                for (JsonNode f : n.path("field")) {
                    field.add(f.asText(""));
                }
                MailTemplate tpl = new MailTemplate(
                        n.path("id").asInt(),
                        n.path("title").asText(""),
                        n.path("content").asText(""),
                        n.path("from").asText("Hệ thống"),
                        List.copyOf(excel),
                        List.copyOf(field)
                );
                map.put(tpl.id(), tpl);
            }
            this.templates = Collections.unmodifiableMap(map);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public int maxMailCount() {
        return maxMailCount;
    }

    public int expireDays() {
        return expireDays;
    }

    public int size() {
        return templates.size();
    }

    public MailTemplate get(int configId) {
        return templates.get(configId);
    }

    public boolean contains(int configId) {
        return templates.containsKey(configId);
    }

    /**
     * Khớp UIMail.lua / UIMailReward.lua:
     * nếu configid > 0 và s_Title chứa "%s" thì điền rawTitle vào; ngược lại lấy s_Title.
     */
    public String resolveTitle(int configId, String rawTitle) {
        MailTemplate tpl = templates.get(configId);
        if (configId <= 0 || tpl == null) {
            return (rawTitle == null || rawTitle.isBlank()) ? "Thư hệ thống" : rawTitle;
        }
        if (tpl.title().contains("%s")) {
            return tpl.title().replace("%s", rawTitle == null ? "" : rawTitle);
        }
        return tpl.title();
    }

    public String resolveSender(int configId, String rawSender) {
        MailTemplate tpl = templates.get(configId);
        if (configId <= 0 || tpl == null) {
            return (rawSender == null || rawSender.isBlank()) ? "Hệ thống" : rawSender;
        }
        return (tpl.from() == null || tpl.from().isBlank()) ? "Hệ thống" : tpl.from();
    }

    /**
     * Khớp UIMailReward.lua:37-64: tách tham số theo dấu '=' và thay thế từng '%s' trong s_Content;
     * nếu u_Excel[i] là TAB_Hero thì tra tên tướng gốc theo heroId.
     */
    public String resolveContent(int configId, String rawContext, OriginalHeroCatalog heroCatalog) {
        MailTemplate tpl = templates.get(configId);
        if (configId <= 0 || tpl == null) {
            return rawContext == null ? "" : rawContext;
        }
        String pattern = tpl.content();
        if (!pattern.contains("%s")) {
            return pattern;
        }
        String[] parts = pattern.split("%s", -1);
        String[] args = (rawContext == null || rawContext.isEmpty()) ? new String[0] : rawContext.split("=", -1);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < parts.length; i++) {
            sb.append(parts[i]);
            if (i < parts.length - 1) {
                String val = i < args.length ? args[i] : "";
                sb.append(resolveExcelParam(tpl, i, val, heroCatalog));
            }
        }
        return sb.toString();
    }

    private String resolveExcelParam(MailTemplate tpl, int index, String rawVal, OriginalHeroCatalog heroCatalog) {
        if (rawVal == null || rawVal.isBlank()) {
            return "";
        }
        if (index < tpl.excel().size() && "TAB_Hero".equals(tpl.excel().get(index)) && heroCatalog != null) {
            try {
                int heroId = Integer.parseInt(rawVal.trim());
                if (heroCatalog.contains(heroId)) {
                    return heroCatalog.getHero(heroId).path("name").asText(rawVal);
                }
            } catch (NumberFormatException ignored) {
                // Giữ nguyên chuỗi nếu không phải ID số
            }
        }
        return rawVal;
    }
}
