package com.academy.arena.client;

import java.net.URI;
import java.net.URISyntaxException;
import java.util.Locale;

/** Chuẩn hóa địa chỉ server người chơi gõ vào thành dạng scheme://host[:port]. Không phụ thuộc Android để kiểm thử được. */
final class ServerAddress {

    private static final int LOCAL_PORT = 8080;

    private ServerAddress() {
    }

    /** @return địa chỉ gốc không có dấu / cuối, hoặc null nếu không hợp lệ. */
    static String normalize(String input) {
        String s = input == null ? "" : input.trim();
        if (s.isEmpty() || s.contains(" ")) {
            return null;
        }
        boolean typedScheme = s.contains("://");
        URI uri;
        try {
            uri = new URI(typedScheme ? s : "http://" + s);
        } catch (URISyntaxException e) {
            return null;
        }
        String host = uri.getHost();
        if (host == null || uri.getUserInfo() != null || uri.getPort() > 65535) {
            return null;
        }
        host = host.toLowerCase(Locale.ROOT);
        String scheme = uri.getScheme().toLowerCase(Locale.ROOT);
        int port = uri.getPort();
        if (!typedScheme) {
            // Gõ gọn "192.168.1.5" = server chạy ở nhà, cổng 8080; tên miền = server đã public qua HTTPS.
            boolean local = isLocal(host);
            scheme = local || port > 0 ? "http" : "https";
            if (local && port < 0) {
                port = LOCAL_PORT;
            }
        }
        if (!scheme.equals("http") && !scheme.equals("https")) {
            return null;
        }
        return scheme + "://" + host + (port > 0 ? ":" + port : "");
    }

    static boolean sameServer(String base, String url) {
        return base != null && url != null
                && (url.equals(base) || url.startsWith(base + "/") || url.startsWith(base + "?") || url.startsWith(base + "#"));
    }

    private static boolean isLocal(String host) {
        return host.equals("localhost") || host.endsWith(".local") || host.matches("\\d{1,3}(\\.\\d{1,3}){3}");
    }
}
