package com.academy.arena;

import com.academy.arena.repository.PlayerProfileRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.FileTime;
import java.util.zip.CRC32;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** /client/files.txt: app Android đối chiếu file trong máy với file đang dùng trên server. */
@SpringBootTest
@AutoConfigureMockMvc
class ClientPackIntegrationTest {

    @TempDir static Path dir;

    @DynamicPropertySource
    static void props(DynamicPropertyRegistry r) throws Exception {
        Files.createDirectories(dir.resolve("res/sanim"));
        Files.createDirectories(dir.resolve("res/plist"));
        Files.writeString(dir.resolve("res/sanim/sanim_1.json"), "cu");
        Files.writeString(dir.resolve("res/plist/khong_dung.png"), "x");
        r.add("academy.classic.game-dir", () -> dir.toString());
        r.add("academy.client.crc-file", () -> dir.resolve("crc.txt").toString());
    }

    @Autowired private MockMvc mvc;
    @Autowired private PlayerProfileRepository players;

    private String list() throws Exception {
        return mvc.perform(get("/client/files.txt")).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    }

    private static String line(byte[] data, String path) {
        CRC32 crc = new CRC32();
        crc.update(data);
        return Long.toHexString(crc.getValue()) + " " + data.length + " " + path + "\n";
    }

    @Test
    void listsUsedFilesAndCreatesNoGuest() throws Exception {
        long before = players.count();
        String body = list();
        String ui = "/assets/hvbv-pack/ui/layouts/UILoading.json";
        assertTrue(body.contains(line(new ClassPathResource("static" + ui).getContentAsByteArray(), ui)));
        assertTrue(body.contains(" /classic-game/res/sanim/sanim_1.json\n"));
        assertFalse(body.contains("khong_dung"), "Chỉ gồm thư mục client có dùng");
        assertTrue(body.lines().allMatch(l -> l.matches("[0-9a-f]{1,8} \\d+ /(assets/hvbv-pack|classic-game/res)/.+")));
        assertEquals(before, players.count(), "Không được tạo hồ sơ Khách");
    }

    @Test
    void noticesAnOverwrittenFileWithoutRestart() throws Exception {
        String path = "/classic-game/res/sanim/sanim_2.json";
        Path f = dir.resolve("res/sanim/sanim_2.json");
        Files.writeString(f, "aa");
        assertTrue(list().contains(line("aa".getBytes(), path)));
        Files.writeString(f, "bb"); // cùng cỡ, chỉ khác giờ sửa
        Files.setLastModifiedTime(f, FileTime.fromMillis(Files.getLastModifiedTime(f).toMillis() + 5_000));
        assertTrue(list().contains(line("bb".getBytes(), path)));
        Files.delete(f);
        assertFalse(list().contains(path));
    }
}
