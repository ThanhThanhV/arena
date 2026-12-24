package com.academy.arena.client;

import android.content.res.AssetManager;
import android.net.Uri;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

/** Trả hình ảnh, âm thanh, bố cục có trong máy cho WebView; file không có trong máy thì WebView tự tải từ server. */
final class LocalPack {

    static final String SERVER_LIST = "/client/files.txt";
    private static final String DIR = "pack";

    private final AssetManager assets;
    final PackStore store;
    /** APK bản nhẹ không kèm tài nguyên: mọi thứ tải từ server như trình duyệt, không lưu vào máy. */
    final boolean empty;

    LocalPack(AssetManager assets, File root) {
        this.assets = assets;
        Map<String, String> bundled = new HashMap<String, String>();
        try {
            for (PackStore.Item i : PackStore.read(assets.open(DIR + "/index.txt"))) {
                bundled.put(i.path, i.crc);
            }
        } catch (IOException e) {
            bundled.clear();
        }
        empty = bundled.isEmpty();
        store = new PackStore(bundled, root);
    }

    /** @return null để WebView tự tải từ server. Chạy trên luồng nền của WebView. */
    WebResourceResponse open(String server, WebResourceRequest request) {
        Uri url = request.getUrl();
        String path = url.getPath();
        if (path == null || !"GET".equals(request.getMethod()) || !ServerAddress.sameServer(server, url.toString())) {
            return null;
        }
        File file = store.onDisk(path);
        if (file == null && !store.inApk(path)) {
            return null;
        }
        for (String header : request.getRequestHeaders().keySet()) {
            if ("Range".equalsIgnoreCase(header)) {
                return null; // thẻ <audio> đòi từng đoạn: để server trả
            }
        }
        try {
            InputStream in = file != null ? new FileInputStream(file) : assets.open(DIR + path, AssetManager.ACCESS_STREAMING);
            WebResourceResponse r = new WebResourceResponse(mime(path), null, in);
            r.setStatusCodeAndReasonPhrase(200, "OK");
            r.setResponseHeaders(Collections.singletonMap("Cache-Control", "no-cache"));
            return r;
        } catch (IOException e) {
            return null;
        }
    }

    static String mime(String path) {
        String ext = path.substring(path.lastIndexOf('.') + 1);
        switch (ext) {
            case "png": return "image/png";
            case "jpg": return "image/jpeg";
            case "json": return "application/json";
            case "js": return "text/javascript";
            case "ogg": return "audio/ogg";
            case "mp3": return "audio/mpeg";
            case "ttf": return "font/ttf";
            default: return "text/plain"; // .atlas, .fnt, .txt
        }
    }
}
