package com.academy.arena.controller;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.core.io.Resource;
import org.springframework.core.io.support.PathMatchingResourcePatternResolver;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.zip.CRC32;

/**
 * Danh sách tài nguyên server đang dùng cho app Android: app so CRC với file trong máy, tải phần khác một lần rồi lưu lại.
 * Không nằm dưới /api/ để khỏi tạo hồ sơ Khách.
 */
@RestController
public class ClientPackController {

    private static final Logger log = LoggerFactory.getLogger(ClientPackController.class);
    private static final String UI = "/assets/hvbv-pack/";
    private static final String GAME = "/classic-game/";
    /** Thư mục client có dùng, cùng danh sách với android-client/tools/add_assets.py. */
    private static final List<String> GAME_DIRS =
            List.of("sanim", "seffect", "sbuff", "sbody", "uieffect", "music", "icon", "images");

    private record Entry(long modified, long size, String crc) { }

    @FunctionalInterface
    private interface Source {
        InputStream open() throws IOException;
    }

    private final Path gameDir;
    private final Path crcFile;
    /** CRC đã tính, chỉ tính lại khi cỡ hoặc giờ sửa đổi. Lưu ra đĩa vì đọc hết ~1 GB sau mỗi lần bật server thì chậm. */
    private Map<String, Entry> known;

    public ClientPackController(@Value("${academy.classic.game-dir:}") String gameDir,
                                @Value("${academy.client.crc-file:${java.io.tmpdir}/academy-arena-crc.txt}") Path crcFile) {
        this.gameDir = gameDir.isBlank() ? null : Path.of(gameDir.trim());
        this.crcFile = crcFile;
    }

    /** Tính trước ở nền để người mở app đầu tiên không phải chờ. */
    @EventListener(ApplicationReadyEvent.class)
    public void warm() {
        Thread t = new Thread(() -> {
            try {
                list();
            } catch (IOException e) {
                log.warn("Không lập được danh sách tài nguyên cho app Android: {}", e.toString());
            }
        }, "client-pack");
        t.setDaemon(true);
        t.start();
    }

    /** Mỗi dòng: CRC32 dạng hex, cỡ file, đường dẫn. */
    @GetMapping(value = "/client/files.txt", produces = MediaType.TEXT_PLAIN_VALUE + ";charset=UTF-8")
    public ResponseEntity<String> files() throws IOException {
        StringBuilder out = new StringBuilder(1 << 20);
        list().forEach((path, e) -> out.append(e.crc()).append(' ').append(e.size()).append(' ').append(path).append('\n'));
        return ResponseEntity.ok().header("Cache-Control", "no-store").body(out.toString());
    }

    private synchronized Map<String, Entry> list() throws IOException {
        if (known == null) known = load();
        Map<String, Entry> now = new TreeMap<>();
        for (Resource r : new PathMatchingResourcePatternResolver().getResources("classpath*:/static" + UI + "**/*.*")) {
            if (!r.isReadable()) continue;
            String url = r.getURL().getPath();
            add(now, url.substring(url.indexOf(UI)), r.lastModified(), r.contentLength(), r::getInputStream);
        }
        if (gameDir != null) {
            for (String dir : GAME_DIRS) {
                Path top = gameDir.resolve("res").resolve(dir);
                if (!Files.isDirectory(top)) continue;
                Files.walkFileTree(top, new SimpleFileVisitor<>() {
                    @Override
                    public FileVisitResult visitFile(Path f, BasicFileAttributes a) throws IOException {
                        String path = GAME + gameDir.relativize(f).toString().replace('\\', '/');
                        add(now, path, a.lastModifiedTime().toMillis(), a.size(), () -> Files.newInputStream(f));
                        return FileVisitResult.CONTINUE;
                    }
                });
            }
        }
        if (!now.equals(known)) {
            known = now;
            save();
        }
        return now;
    }

    private void add(Map<String, Entry> into, String path, long modified, long size, Source source) throws IOException {
        Entry e = known.get(path);
        if (e == null || e.modified() != modified || e.size() != size) {
            CRC32 crc = new CRC32();
            byte[] buf = new byte[65_536];
            try (InputStream in = source.open()) {
                for (int n; (n = in.read(buf)) > 0; ) crc.update(buf, 0, n);
            }
            e = new Entry(modified, size, Long.toHexString(crc.getValue()));
        }
        into.put(path, e);
    }

    private Map<String, Entry> load() {
        Map<String, Entry> out = new HashMap<>();
        try {
            for (String line : Files.readAllLines(crcFile)) {
                String[] p = line.split(" ", 4);
                out.put(p[3], new Entry(Long.parseLong(p[0]), Long.parseLong(p[1]), p[2]));
            }
        } catch (IOException | RuntimeException e) {
            out.clear(); // chưa có hoặc hỏng: tính lại từ đầu
        }
        return out;
    }

    private void save() {
        StringBuilder out = new StringBuilder(1 << 20);
        known.forEach((path, e) -> out.append(e.modified()).append(' ').append(e.size()).append(' ')
                .append(e.crc()).append(' ').append(path).append('\n'));
        try {
            Files.writeString(crcFile, out);
        } catch (IOException e) {
            log.warn("Không lưu được {}: {}", crcFile, e.toString());
        }
    }
}
