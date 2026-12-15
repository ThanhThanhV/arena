package com.academy.arena.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.nio.file.Files;
import java.nio.file.Path;

/**
 * Client "classic" (tái hiện bản gốc HVBV) — chỉ dùng cục bộ.
 * Nếu đặt {@code academy.classic.game-dir} (thư mục {@code assets} của APK gốc đã giải nén),
 * server phục vụ nguyên trạng tài nguyên gốc ở {@code /classic-game/**} (res/sanim, res/csb..., src/data).
 * Không đặt thì tắt hoàn toàn; tài nguyên gốc không bao giờ nằm trong repo.
 */
@Configuration
public class ClassicClientConfig implements WebMvcConfigurer {

    private final String gameDir;

    public ClassicClientConfig(@Value("${academy.classic.game-dir:}") String gameDir) {
        this.gameDir = gameDir;
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        if (gameDir == null || gameDir.isBlank()) {
            return;
        }
        Path dir = Path.of(gameDir.trim());
        if (!Files.isDirectory(dir)) {
            return;
        }
        String location = dir.toUri().toString();
        if (!location.endsWith("/")) {
            location += "/";
        }
        registry.addResourceHandler("/classic-game/**")
                .addResourceLocations(location)
                .setCachePeriod(86_400);
    }
}
