package com.academy.arena.client;

/** Nhận ra đường dẫn thuộc server game. Không phụ thuộc Android để kiểm thử được. */
final class ServerAddress {

    private ServerAddress() {
    }

    static boolean sameServer(String base, String url) {
        return base != null && url != null
                && (url.equals(base) || url.startsWith(base + "/") || url.startsWith(base + "?") || url.startsWith(base + "#"));
    }
}
