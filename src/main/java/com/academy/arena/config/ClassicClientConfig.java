package com.academy.arena.config;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;
import org.springframework.web.servlet.resource.PathResourceResolver;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;

/**
 * Client "classic" (tái hiện bản gốc HVBV) — chỉ dùng cục bộ.
 * - Phục vụ tài nguyên gốc ở {@code /classic-game/**} nếu có {@code academy.classic.game-dir}.
 * - Hỗ trợ đường dẫn phiên bản {@code /classic/v<ver>/**} ánh xạ về {@code classpath:/static/classic/}
 *   để toàn bộ cây ES module (import tương đối ./ và ../) tự động đồng bộ phiên bản qua Cloudflare CDN.
 */
@Configuration
public class ClassicClientConfig implements WebMvcConfigurer {

    private final String gameDir;
    private final long moduleCacheSeconds;
    private final long textureCacheSeconds;

    public ClassicClientConfig(@Value("${academy.classic.game-dir:}") String gameDir,
                               @Value("${academy.classic.module-cache-seconds:0}") long moduleCacheSeconds,
                               @Value("${academy.classic.texture-cache-seconds:86400}") long textureCacheSeconds) {
        this.gameDir = gameDir;
        this.moduleCacheSeconds = moduleCacheSeconds;
        this.textureCacheSeconds = textureCacheSeconds;
    }

    @Bean
    public FilterRegistrationBean<OncePerRequestFilter> classicCdnNoCacheFilter() {
        FilterRegistrationBean<OncePerRequestFilter> reg = new FilterRegistrationBean<>();
        reg.setFilter(new OncePerRequestFilter() {
            @Override
            protected void doFilterInternal(HttpServletRequest request,
                                            HttpServletResponse response,
                                            FilterChain filterChain) throws ServletException, IOException {
                String uri = request.getRequestURI();
                if (uri != null && (uri.equals("/") || uri.startsWith("/classic/"))) {
                    // Ngăn Cloudflare Edge cache lệch version giữa HTML và các ES module JS/CSS
                    response.setHeader("CDN-Cache-Control", "no-store");
                    response.setHeader("Cloudflare-CDN-Cache-Control", "no-store");
                }
                filterChain.doFilter(request, response);
            }
        });
        reg.addUrlPatterns("/", "/classic/*");
        reg.setOrder(1);
        return reg;
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        // Phục vụ /classic/v<ver>/** -> classpath:/static/classic/** (đồng bộ cache-busting cho toàn bộ 52 ES module)
        // PERF-2: trước đây handler này không đặt Cache-Control nên Spring Security gắn "no-store" → mỗi lần tải trang
        // trình duyệt tải lại toàn bộ ~560 KB JS/JSON. Mặc định giờ là no-cache (hỏi lại bằng Last-Modified → 304),
        // đặt academy.classic.module-cache-seconds > 0 để cache hẳn (an toàn vì URL đã gắn v<N>, nhớ tăng v<N> khi sửa).
        CacheControl moduleCache = moduleCacheSeconds > 0
                ? CacheControl.maxAge(Duration.ofSeconds(moduleCacheSeconds)).cachePublic().immutable()
                : CacheControl.noStore().mustRevalidate();
        registry.addResourceHandler("/classic/v*/**")
                .addResourceLocations("classpath:/static/classic/")
                .setCacheControl(moduleCache)
                .resourceChain(false)
                .addResolver(new PathResourceResolver() {
                    @Override
                    protected Resource getResource(String resourcePath, Resource location) throws IOException {
                        String stripped = resourcePath.replaceFirst("^v[^/]+/", "");
                        return super.getResource(stripped, location);
                    }
                });

        // PERF-2: texture PNG xuất từ APK (~1.500 file, ~9 MB lần đầu) và runtime Spine gần như không đổi → cho trình duyệt
        // giữ 1 ngày thay vì hỏi lại (304) từng ảnh mỗi lần tải trang. Layout JSON vẫn theo mặc định no-cache.
        if (textureCacheSeconds > 0) {
            CacheControl textureCache = CacheControl.maxAge(Duration.ofSeconds(textureCacheSeconds)).cachePublic();
            registry.addResourceHandler("/assets/hvbv-pack/ui/tex/**")
                    .addResourceLocations("classpath:/static/assets/hvbv-pack/ui/tex/")
                    .setCacheControl(textureCache);
            registry.addResourceHandler("/assets/hvbv-pack/vendor/**")
                    .addResourceLocations("classpath:/static/assets/hvbv-pack/vendor/")
                    .setCacheControl(textureCache);
        }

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
