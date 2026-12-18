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
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;
import org.springframework.web.servlet.resource.PathResourceResolver;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

/**
 * Client "classic" (tái hiện bản gốc HVBV) — chỉ dùng cục bộ.
 * - Phục vụ tài nguyên gốc ở {@code /classic-game/**} nếu có {@code academy.classic.game-dir}.
 * - Hỗ trợ đường dẫn phiên bản {@code /classic/v<ver>/**} ánh xạ về {@code classpath:/static/classic/}
 *   để toàn bộ cây ES module (import tương đối ./ và ../) tự động đồng bộ phiên bản qua Cloudflare CDN.
 */
@Configuration
public class ClassicClientConfig implements WebMvcConfigurer {

    private final String gameDir;

    public ClassicClientConfig(@Value("${academy.classic.game-dir:}") String gameDir) {
        this.gameDir = gameDir;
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
        registry.addResourceHandler("/classic/v*/**")
                .addResourceLocations("classpath:/static/classic/")
                .resourceChain(false)
                .addResolver(new PathResourceResolver() {
                    @Override
                    protected Resource getResource(String resourcePath, Resource location) throws IOException {
                        String stripped = resourcePath.replaceFirst("^v[^/]+/", "");
                        return super.getResource(stripped, location);
                    }
                });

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
