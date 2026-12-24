package com.heroidle.lab;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;
import java.util.concurrent.Executors;

/**
 * Phòng thử trận: phục vụ client đã build và API tính trận. Chỉ để phát triển, chỉ nghe trên máy này.
 * Tham số: cổng (mặc định 8090), thư mục client (mặc định client/dist).
 */
public final class LabServer {
    private static final int MAX_BODY = 64 * 1024;
    private static final Map<String, String> TYPES = Map.of("html", "text/html; charset=utf-8", "js", "text/javascript", "css", "text/css",
            "png", "image/png", "jpg", "image/jpeg", "woff2", "font/woff2", "woff", "font/woff", "svg", "image/svg+xml");
    private static final String JSON = "application/json; charset=utf-8";

    private final LabApi api = new LabApi();
    private final Path web;

    private LabServer(Path web) { this.web = web.toAbsolutePath().normalize(); }

    public static void main(String[] args) throws IOException {
        int port = args.length > 0 ? Integer.parseInt(args[0]) : 8090;
        HttpServer server = start(port, Path.of(args.length > 1 ? args[1] : "client/dist"));
        System.out.println("Battle lab: http://localhost:" + server.getAddress().getPort());
    }

    static HttpServer start(int port, Path web) throws IOException {
        LabServer lab = new LabServer(web);
        HttpServer server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), port), 0);
        server.createContext("/", lab::handle);
        server.setExecutor(Executors.newVirtualThreadPerTaskExecutor());
        server.start();
        return server;
    }

    private void handle(HttpExchange x) throws IOException {
        try (x) {
            String route = x.getRequestMethod() + " " + x.getRequestURI().getPath();
            try {
                switch (route) {
                    case "GET /api/data" -> send(x, 200, JSON, api.gameData());
                    case "POST /api/battle" -> send(x, 200, JSON, api.battle(body(x)));
                    default -> file(x);
                }
            } catch (IllegalArgumentException e) {
                send(x, 400, "text/plain; charset=utf-8", e.getMessage());
            }
        }
    }

    private static String body(HttpExchange x) throws IOException {
        byte[] b = x.getRequestBody().readNBytes(MAX_BODY + 1);
        if (b.length > MAX_BODY) throw new IllegalArgumentException("Dữ liệu gửi lên quá lớn");
        return new String(b, StandardCharsets.UTF_8);
    }

    private void file(HttpExchange x) throws IOException {
        String path = x.getRequestURI().getPath();
        Path f = web.resolve(path.equals("/") ? "index.html" : path.substring(1)).normalize();
        if (!x.getRequestMethod().equals("GET") || !f.startsWith(web) || !Files.isRegularFile(f)) {
            send(x, 404, "text/plain; charset=utf-8", path.equals("/") ? "Chưa build client: vào thư mục client, chạy npm ci rồi npm run build" : "Không có " + path);
            return;
        }
        String name = f.getFileName().toString();
        send(x, 200, TYPES.getOrDefault(name.substring(name.lastIndexOf('.') + 1), "application/octet-stream"), Files.readAllBytes(f));
    }

    private static void send(HttpExchange x, int code, String type, String text) throws IOException { send(x, code, type, text.getBytes(StandardCharsets.UTF_8)); }

    private static void send(HttpExchange x, int code, String type, byte[] body) throws IOException {
        x.getResponseHeaders().set("Content-Type", type);
        x.getResponseHeaders().set("Cache-Control", "no-cache");
        x.sendResponseHeaders(code, body.length == 0 ? -1 : body.length);
        x.getResponseBody().write(body);
    }
}
