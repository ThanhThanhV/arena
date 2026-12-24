package com.heroidle.lab;

import com.heroidle.battle.support.Json;
import com.sun.net.httpserver.HttpServer;
import org.junit.After;
import org.junit.Before;
import org.junit.Rule;
import org.junit.Test;
import org.junit.rules.TemporaryFolder;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.file.Files;
import java.util.List;
import java.util.Map;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

public class LabServerTest {
    @Rule public final TemporaryFolder folder = new TemporaryFolder();
    private HttpServer server;

    @Before public void start() throws IOException {
        Files.writeString(folder.newFolder("web").toPath().resolve("index.html"), "trang");
        Files.writeString(folder.getRoot().toPath().resolve("secret.txt"), "kín");
        server = LabServer.start(0, folder.getRoot().toPath().resolve("web"));
    }
    @After public void stop() { server.stop(0); }

    private HttpResponse<String> call(String path, String body) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + server.getAddress().getPort() + path));
        if (body != null) b.POST(HttpRequest.BodyPublishers.ofString(body));
        return HttpClient.newHttpClient().send(b.build(), HttpResponse.BodyHandlers.ofString());
    }
    private static String fight(String hero) {
        return "{\"seed\":5,\"attackers\":[{\"hero\":\"" + hero + "\",\"cell\":1,\"level\":10}],\"defenders\":[{\"hero\":\"bram\",\"cell\":1,\"level\":10}]}";
    }

    @Test public void traDuLieuTuong() throws Exception {
        Map<?, ?> m = (Map<?, ?>) Json.parse(call("/api/data", null).body());
        assertEquals(10, ((List<?>) m.get("heroes")).size());
        assertEquals(39, ((List<?>) m.get("statuses")).size());
    }
    @Test public void tinhTranVaLapLaiDuoc() throws Exception {
        HttpResponse<String> r = call("/api/battle", fight("vex"));
        assertEquals(200, r.statusCode());
        assertTrue(r.body().contains("\"finalHp\""));
        assertEquals(r.body(), call("/api/battle", fight("vex")).body());
    }
    @Test public void duLieuSaiBaoLoi400() throws Exception {
        assertEquals(400, call("/api/battle", fight("nobody")).statusCode());
        assertEquals(400, call("/api/battle", "{}").statusCode());
        assertEquals(400, call("/api/battle", "không phải json").statusCode());
    }
    @Test public void chiPhucVuFileTrongThuMucWeb() throws Exception {
        assertEquals("trang", call("/", null).body());
        assertEquals(404, call("/%2e%2e/secret.txt", null).statusCode());
        assertEquals(404, call("/khong-co.js", null).statusCode());
    }
}
